import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart' show DioException;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/config/app_features.dart';
import '../../../core/config/app_env.dart';
import '../../../core/mock/mock_seeds.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/network/api/live_media_api.dart';
import '../../../core/network/api/lives_api.dart';
import '../../../core/network/api_call.dart';
import '../../../core/network/dto/dto.dart';
import '../../../core/providers/orders_provider.dart';
import '../data/mock_live_room.dart';
import '../data/socket_live_room_client.dart';
import '../domain/live_comment_identity.dart';
import '../domain/live_comment_text.dart';
import '../domain/live_room_client.dart';
import '../domain/live_room_event.dart';
import '../domain/live_room_state.dart';
import 'lives_providers.dart';
import 'live_programming.dart';
import 'live_viewer_batch.dart';
import 'seller_live_mock.dart';
import 'viewer_rooms.dart';

enum LiveModerationAction { mute, unmute, kick }

final liveRoomProvider = StateNotifierProvider.autoDispose
    .family<LiveRoomController, LiveRoomState, String>((ref, id) {
      ref.watch(sessionScopeProvider);
      if (AppEnv.useMock) {
        ref.watch(authProvider.select((auth) => auth is AuthAuthenticated));
      }
      final detail = ref.read(liveDetailProvider(id).future);
      void Function()? releasePublishing;
      void Function()? releaseLikes;
      final controller = LiveRoomController(
        ref,
        id,
        detail,
        (active) {
          if (active) {
            releasePublishing ??= ref.keepAlive().close;
          } else {
            releasePublishing?.call();
            releasePublishing = null;
          }
        },
        onLikesPending: (pending) {
          if (pending) {
            releaseLikes ??= ref.keepAlive().close;
          } else {
            releaseLikes?.call();
            releaseLikes = null;
          }
        },
      );
      if (AppEnv.useMock) {
        ref.listen(
          mockLiveStockProvider,
          (_, stock) => controller.applyMockStock(stock),
        );
      }
      return controller;
    });

class LiveRoomController extends StateNotifier<LiveRoomState> {
  LiveRoomController(
    this._ref,
    this.liveId,
    Future<LiveDetailDto> detail,
    this._keepPublishing, {
    this.viewerClient,
    void Function(bool)? onLikesPending,
  }) : _onLikesPending = onLikesPending,
       super(initialLiveRoomState) {
    _ref.onCancel(_leaveViewer);
    _ref.onResume(() {
      if (!_roomClosed || state.ended || state.kicked || state.isOwner) return;
      final detail = state.detail;
      if (detail == null || detail.status != 'LIVE') return;
      _roomClosed = false;
      final session = _session;
      scheduleMicrotask(() {
        if (!mounted || session != _session) return;
        state = initialLiveRoomState;
        unawaited(_open(Future.value(detail)));
      });
    });
    ready = _open(detail);
  }

  late final Future<void> ready;
  final Ref _ref;
  final String liveId;
  final void Function(bool) _keepPublishing;
  final void Function(bool)? _onLikesPending;
  bool _starting = false;
  int _mockPeak = 0;
  int _mockComments = 0;
  final _mockViewers = <String>{};
  final _activity = StreamController<LiveActivityBatch>.broadcast();
  Stream<LiveActivityBatch> get activity => _activity.stream;
  LiveRoomClient? _client;
  StreamSubscription<LiveRoomEvent>? _subscription;
  LiveSocketAccess? _access;
  bool _interactionAllowed = false;
  int _mediaRevision = 0;
  int _session = 0;
  bool _roomClosed = false;
  Timer? _socketTimer, _extrasTimer;
  void Function()? _openSocket;
  bool _loadingMedia = false;
  int _queuedLikes = 0;
  final LiveRoomClient Function(LiveSocketAccess)? viewerClient;

  ViewerSession? viewerSession;
  bool _hidden = false;
  DateTime? _joinExpiry;
  void Function()? _deferredStage;

  // Called synchronously when the feed first watches the adjacent provider.
  void preload() {
    if ((state.detail == null ||
            _client == null && _access == null && _openSocket == null) &&
        !state.isOwner)
      _hidden = true;
  }

  void activate() {
    if (!_hidden) return;
    final session = _session;
    scheduleMicrotask(() {
      if (!mounted || session != _session || state.ended || state.kicked)
        return;
      if (!_hidden) return;
      _hidden = false;
      final stage = _deferredStage;
      _deferredStage = null;
      if (stage == null && state.error == null) return; // Still opening.
      final now = DateTime.now();
      if (_joinExpiry?.isAfter(now) == false || state.error != null) {
        final detail = state.detail;
        _closeRoom();
        state = state.copyWith(media: () => null, error: () => null);
        unawaited(
          _open(
            detail == null
                ? _ref.refresh(liveDetailProvider(liveId).future)
                : Future.value(detail),
          ),
        );
        return;
      }
      final access = _access;
      if (access != null &&
          !_loadingMedia &&
          (state.media == null ||
              state.media?.expiresAt?.isAfter(now) == false ||
              viewerSession?.failed == true)) {
        viewerSession?.close();
        viewerSession = null;
        state = state.copyWith(media: () => null);
        unawaited(_loadMedia(access, ++_mediaRevision));
      } else {
        viewerSession?.activate();
      }
      stage!();
    });
  }

  void _leaveViewer() {
    if (!mounted || state.isOwner || _starting) return;
    // Antes de transmitir, solo el detalle identifica al dueño.
    if (state.detail?.isOwner == false) _closeRoom();
  }

  /// Releases a viewer even when the app stops drawing frames in background.
  void suspendViewer() {
    if (!mounted || _roomClosed || state.isOwner || _starting) return;
    _closeRoom();
  }

  void _stageViewer(LiveRoomClient Function() create) {
    if (_hidden) {
      _deferredStage = () => _stageViewer(create);
      return;
    }
    final session = _session;
    _openSocket = () {
      if (!mounted || session != _session || state.ended || state.kicked) {
        return;
      }
      try {
        state = state.copyWith(chatReady: true);
        _connect(create());
      } catch (error) {
        state = state.copyWith(
          connection: LiveConnection.disconnected,
          error: () => LiveRoomError('JOIN_FAILED', apiErrorText(error)),
        );
        return;
      }
      if (_queuedLikes > 0) {
        _client?.sendLikes(_queuedLikes);
        _queuedLikes = 0;
      }
    };
    _socketTimer = Timer(const Duration(milliseconds: 2500), _startChat);
    _extrasTimer = Timer(const Duration(seconds: 1), () {
      if (mounted && session == _session && !state.ended && !state.kicked) {
        state = state.copyWith(extrasReady: true);
      }
    });
  }

  void videoStarted() {
    if (!mounted ||
        _hidden ||
        state.ended ||
        state.kicked ||
        (_access == null && _openSocket == null))
      return;
    _attempts = 0;
    _retryVideo?.cancel();
    if (!state.videoReady) state = state.copyWith(videoReady: true);
    _startChat();
  }

  void _startChat() {
    _socketTimer?.cancel();
    final open = _openSocket;
    _openSocket = null;
    open?.call();
  }

  int _pinRevision = 0;
  int _topVisibilityRevision = 0;
  bool _changingTopVisibility = false;
  final _shownGiftIds = <String>{};
  final _recentGifts = <LiveGift>[];
  List<LiveGift> get recentGifts => List.unmodifiable(_recentGifts);

  LivesApi get _api => _ref.read(livesApiProvider);

  Future<String?> startPublishing() async {
    if (_starting) return 'El live ya está iniciando';
    _starting = true;
    try {
      return await _startPublishing();
    } finally {
      _starting = false;
    }
  }

  Future<String?> _startPublishing() async {
    await ready;
    if (!mounted) return 'La sala ya está cerrada';
    if (!state.ended &&
        !state.kicked &&
        (state.detail == null || _roomClosed)) {
      state = state.copyWith(error: () => null);
      await _open(_ref.refresh(liveDetailProvider(liveId).future));
      if (!mounted) return 'La sala ya está cerrada';
    }
    final detail = state.detail;
    if (detail == null ||
        _roomClosed ||
        state.ended ||
        state.kicked ||
        !(AppEnv.useMock
            ? _ref.read(sellerLiveMockProvider).owns(detail)
            : detail.isOwner)) {
      return 'No puedes iniciar este live';
    }
    _closeRoom();
    _keepPublishing(true);
    _interactionAllowed = true;
    state = state.copyWith(
      isOwner: true,
      canInteract: true,
      connection: LiveConnection.connecting,
      media: () => null,
    );
    if (AppEnv.useMock) {
      final live = LiveDetailDto.fromJson({
        ...detail.toJson(),
        'status': 'LIVE',
        'startedAt': (detail.startedAt ?? DateTime.now()).toIso8601String(),
        'products': [
          for (final product in detail.products)
            {
              ...product.toJson(),
              'currentPrice': product.livePrice ?? product.currentPrice,
            },
        ],
      });
      _ref.read(sellerLiveMockProvider).save(live);
      _applyDetail(live, true);
      _connect(
        MockLiveRoom(live, isOwner: true, commentIdentity: _commentIdentity),
      );
      _ref.invalidate(myLivesProvider);
      return null;
    }
    return apiTry(() async {
      try {
        final response = await _api.start(liveId);
        if (!mounted || state.ended) return;
        _applyDetail(response.live, true);
        final access = _rememberAccess(
          response.publish.wsUrl,
          response.publish.token,
        );
        _connect(
          SocketLiveRoomClient(access, refreshAccess: _refreshPublisherAccess),
        );
        _ref.invalidate(myLivesProvider);
      } catch (error) {
        if (mounted) {
          _ref.read(captureLiveEligibilityProvider)(error);
          _keepPublishing(false);
          state = state.copyWith(isOwner: false, canInteract: false);
          unawaited(_open(Future.value(detail)));
        }
        if (error is AppException &&
            publisherBusy(error.code ?? error.message)) {
          throw ServerException(publisherBusyMessage);
        }
        rethrow;
      }
    });
  }

  Future<LiveSocketAccess> _refreshPublisherAccess() async {
    if (!_canManage || state.detail?.status != 'LIVE') {
      throw StateError('La transmisión ya terminó');
    }
    final response = await _api.start(liveId);
    if (!mounted || !_canManage) throw StateError('La transmisión ya terminó');
    final access = _rememberAccess(
      response.publish.wsUrl,
      response.publish.token,
    );
    state = state.copyWith(media: () => null);
    return access;
  }

  Future<void> _open(Future<LiveDetailDto> pendingDetail) async {
    final session = _session;
    try {
      final detail = await pendingDetail;
      if (!mounted || session != _session) return;
      _applyDetail(detail, false);
      if (state.ended || detail.status != 'LIVE') {
        state = state.copyWith(connection: LiveConnection.disconnected);
        return;
      }
      if (AppEnv.useMock && viewerClient == null) {
        _interactionAllowed = _ref.read(authProvider) is AuthAuthenticated;
        state = state.copyWith(canInteract: _interactionAllowed);
        _stageViewer(
          () => MockLiveRoom(
            detail,
            isOwner: false,
            commentIdentity: _commentIdentity,
          ),
        );
      } else {
        final access = await _getAccess();
        if (!mounted || session != _session || state.ended || state.kicked) {
          return;
        }
        unawaited(_loadMedia(access, ++_mediaRevision));
        _stageViewer(
          () =>
              viewerClient?.call(access) ??
              SocketLiveRoomClient(
                access,
                refreshAccess: _getAccess,
                onLikesPending: _onLikesPending,
                viewer: true,
              ),
        );
      }
    } catch (error) {
      if (!mounted || session != _session) return;
      state = state.copyWith(
        extrasReady: true,
        connection: LiveConnection.disconnected,
        error: () => LiveRoomError(
          state.detail == null ? 'OPEN_FAILED' : 'JOIN_FAILED',
          apiErrorText(error),
        ),
      );
    }
  }

  void _applyDetail(LiveDetailDto detail, bool owner) {
    _roomClosed = false;
    state = state.copyWith(
      detail: detail,
      extrasReady: owner || detail.status != 'LIVE',
      catalog: AppEnv.useMock
          ? _withMockStock(detail.products, _ref.read(mockLiveStockProvider))
          : detail.products,
      isOwner: owner,
      viewerCount: detail.viewerCount,
      likesCount: detail.likesCount,
      ended: detail.status == 'ENDED' || detail.status == 'CANCELLED',
      endedReason: detail.endedReason,
      playbackUrl: detail.playbackUrl,
    );
  }

  Future<LiveSocketAccess> _getAccess() async {
    final session = _session;
    final response = await _api.join(liveId);
    if (!mounted || session != _session) throw StateError('Sala cerrada');
    if (mounted && !state.ended) {
      _joinExpiry = response.tokenExpiresAt;
      _interactionAllowed = response.canInteract;
      state = state.copyWith(
        playbackUrl: response.playbackUrl,
        canInteract: _interactionAllowed,
      );
    }
    return _rememberAccess(response.wsUrl, response.token);
  }

  LiveSocketAccess _rememberAccess(String? url, String token) {
    if (url == null || url.isEmpty || token.isEmpty) {
      throw StateError('La sala no tiene acceso al socket');
    }
    final access = (wsUrl: url, token: token);
    if (mounted) _access = access;
    return access;
  }

  late final _batch = LiveViewerBatch((likes, views, comments) {
    if (!mounted || state.ended || state.kicked || state.isOwner) return;
    state = state.copyWith(
      likesCount: likes,
      viewerCount: views,
      comments: comments,
    );
  });

  void _connect(LiveRoomClient client) {
    _client = client;
    _subscription = client.events.listen((event) {
      if (!mounted || state.ended || state.kicked) return;
      if (!state.isOwner && _batch.add(event, state.comments)) return;
      handleRoomEvent(event);
    });
    client.connect();
  }

  @visibleForTesting
  void handleRoomEvent(LiveRoomEvent event) {
    if (!mounted || state.ended || state.kicked) return;
    switch (event) {
      case LiveSnapshot():
        _commentRevision++;
        if (event.liveId != liveId) return;
        _batch.clear();
        _topVisibilityRevision++;
        final media = event.media;
        final hasMedia =
            (state.isOwner || state.media == null) &&
            media != null &&
            media.url?.isNotEmpty == true &&
            media.token.isNotEmpty;
        state = state.copyWith(
          streamStatus: event.status,
          viewerCount: event.viewerCount,
          likesCount: event.likesCount,
          topLikersVisible: event.topLikersVisible,
          topLikers: state.isOwner || event.topLikersVisible
              ? event.topLikers
              : const [],
          comments: state.isOwner || event.comments.length <= 50
              ? event.comments
              : event.comments.sublist(event.comments.length - 50),
          pinnedComment: () => event.pinnedComment,
          canInteract: _interactionAllowed,
          error: () => null,
          media: () => hasMedia ? media : state.media,
        );
        if (hasMedia) {
          _mediaRevision++;
          _setViewerMedia(media);
          _loadingMedia = false;
        } else if (state.isOwner || (state.media == null && !_loadingMedia)) {
          final revision = ++_mediaRevision;
          final access = _access;
          if (access != null) unawaited(_loadMedia(access, revision));
        }
      case LiveConnectionChanged():
        state = state.copyWith(connection: event.connection);
      case LiveActivityBatch():
        if (state.isOwner) _activity.add(event);
      case LiveCommentAdded():
        if (AppEnv.useMock && state.isOwner && !event.comment.isSeller) {
          _mockViewers.add(event.comment.userId);
        }
        if (AppEnv.useMock &&
            state.isOwner &&
            !state.comments.any((comment) => comment.id == event.comment.id)) {
          _mockComments++;
        }
        final comments = [
          ...state.comments.where((comment) => comment.id != event.comment.id),
          event.comment,
        ];
        state = state.copyWith(
          comments: comments
              .skip(max(0, comments.length - (state.isOwner ? 200 : 50)))
              .toList(),
        );
      case LiveCommentDeleted():
        _batch.remove(event.id);
        state = state.copyWith(
          comments: state.comments
              .where((comment) => comment.id != event.id)
              .toList(),
          pinnedComment: state.pinnedComment?.id == event.id
              ? () => null
              : null,
        );
      case LiveCommentPinned():
        _commentRevision++;
        state = state.copyWith(pinnedComment: () => event.comment);
      case LiveLikes():
        state = state.copyWith(likesCount: event.likesCount);
      case LiveTopLikers():
        if (event.liveId != liveId) return;
        _topVisibilityRevision++;
        state = state.copyWith(
          topLikersVisible: event.visible,
          topLikers: state.isOwner || event.visible ? event.top : const [],
        );
      case LiveTopLikersVisibility():
        if (event.liveId != liveId) return;
        _topVisibilityRevision++;
        state = state.copyWith(
          topLikersVisible: event.visible,
          topLikers: !state.isOwner && !event.visible ? const [] : null,
        );
      case LiveViewers():
        if (AppEnv.useMock && state.isOwner) {
          _mockPeak = max(_mockPeak, event.viewerCount);
        }
        state = state.copyWith(viewerCount: event.viewerCount);
      case LiveGiftSent():
        if (!AppFeatures.liveGiftsEnabled) break;
        if (state.isOwner && !_shownGiftIds.contains(event.gift.id)) {
          if (AppEnv.useMock) {
            _ref.read(sellerLiveMockProvider).recordGift(liveId, event.gift);
          }
          _ref.invalidate(giftSummaryProvider(liveId));
        }
        _addGift(event.gift);
      case LiveCatalogUpdated():
        _pinRevision++;
        final currentPin = state.pinnedProduct?.productId;
        state = state.copyWith(
          catalog: event.includesPinnedFlags
              ? event.products
              : [
                  for (final product in event.products)
                    _withPin(product, product.productId == currentPin),
                ],
        );
      case LiveProductPinned():
        _pinRevision++;
        _setPinned(event.product);
      case LiveProductStock():
        applyProductStock(event);
      case LiveOrderPurchased():
        state = state.copyWith(lastPurchase: event);
      case LiveMuted():
        state = state.copyWith(muted: event.muted);
      case LiveKicked():
        _finish('KICKED', kicked: true);
      case LiveEnded():
        _finish(event.reason);
      case LiveRoomError():
        if (state.isOwner && publisherBusy(event.code)) {
          _closeRoom();
          _keepPublishing(false);
          state = state.copyWith(
            error: () => LiveRoomError(event.code, publisherBusyMessage),
            isOwner: false,
            canInteract: false,
            connection: LiveConnection.disconnected,
            media: () => null,
          );
          return;
        }
        if (event.code == 'ROOM_CLOSED' || event.code == 'KICKED') {
          _finish(event.code, kicked: event.code == 'KICKED');
          return;
        }
        state = state.copyWith(
          error: () => event,
          muted: event.code == 'MUTED' ? true : null,
        );
    }
  }

  Timer? _retryVideo;
  int _attempts = 0;

  void _retryViewer(int revision) {
    if (!mounted ||
        revision != _mediaRevision ||
        _hidden ||
        state.ended ||
        state.kicked ||
        state.isOwner ||
        _access == null)
      return;
    _retryVideo?.cancel();
    if (_attempts >= 3) {
      state = state.copyWith(
        error: () => const LiveRoomError('VIDEO_FAILED'),
        media: () => null,
      );
      return;
    }
    _retryVideo = Timer(Duration(seconds: 1 << _attempts++), () {
      if (!mounted ||
          revision != _mediaRevision ||
          state.ended ||
          state.kicked ||
          _access == null)
        return;
      viewerSession?.close();
      viewerSession = null;
      state = state.copyWith(media: () => null, videoReady: false);
      unawaited(_loadMedia(_access!, ++_mediaRevision));
    });
  }

  void _setViewerMedia(MediaTokenDto media) {
    if (state.isOwner) return;
    viewerSession?.close();
    final revision = _mediaRevision;
    viewerSession = _ref
        .read(viewerRoomsProvider)
        .open(
          media,
          visible: !_hidden,
          onFailure: () => _retryViewer(revision),
        );
  }

  Future<void> _loadMedia(LiveSocketAccess access, int revision) async {
    try {
      _loadingMedia = true;
      final media = await _ref
          .read(liveMediaApiProvider)
          .token(wsUrl: access.wsUrl, token: access.token);
      if (mounted &&
          revision == _mediaRevision &&
          !state.ended &&
          !state.kicked &&
          media.url?.isNotEmpty == true &&
          media.token.isNotEmpty) {
        _setViewerMedia(media);
        state = state.copyWith(media: () => media);
      }
    } on DioException catch (error) {
      final data = error.response?.data;
      if (mounted &&
          state.isOwner &&
          revision == _mediaRevision &&
          data is Map &&
          publisherBusy(data['code']?.toString())) {
        handleRoomEvent(const LiveRoomError('PUBLISHER_ACTIVE'));
      }
    } catch (_) {
      // El widget conserva la portada si el servicio de medios no responde.
    } finally {
      if (mounted && revision == _mediaRevision) {
        _loadingMedia = false;
        if (viewerSession == null) _retryViewer(revision);
      }
    }
  }

  static LiveProductDto _withPin(LiveProductDto product, bool pinned) =>
      product.pinned == pinned
      ? product
      : LiveProductDto.fromJson({...product.toJson(), 'pinned': pinned});

  void _setPinned(LiveProductDto? product) {
    state = state.copyWith(
      catalog: [
        for (final item in state.catalog)
          if (product != null && item.productId == product.productId)
            LiveProductDto.fromJson({
              ...product.toJson(),
              'pinned': true,
              'sortOrder': item.sortOrder,
            })
          else
            _withPin(item, false),
        if (product != null &&
            !state.catalog.any((item) => item.productId == product.productId))
          _withPin(product, true),
      ],
    );
  }

  static const _denied = (
    ok: false,
    id: null,
    error: LiveCommentError.notAllowed,
  );

  ({String name, String? avatarUrl}) _commentIdentity() {
    final auth = _ref.read(authProvider);
    return liveCommentIdentity(
      user: auth is AuthAuthenticated ? auth : null,
      hostStore: state.detail?.store,
      isHost: state.isOwner,
    );
  }

  Future<LiveCommentResult> comment(String text, {String? replyTo}) async {
    if (state.muted) {
      return (ok: false, id: null, error: LiveCommentError.muted);
    }
    final client = _client;
    if (!state.canInteract || client == null) return _denied;
    if (client is MockLiveRoom) {
      return client.sendComment(text, replyTo: replyTo);
    }

    final userId = Session.userId;
    final isHost = state.isOwner;
    final identity = _commentIdentity();
    final storeId = isHost ? state.detail?.store.id : null;
    final parent = state.comments
        .where((comment) => comment.id == replyTo)
        .firstOrNull;
    final result = await client.sendComment(text, replyTo: replyTo);
    final id = result.id;
    if (!mounted ||
        !identical(client, _client) ||
        state.ended ||
        state.kicked ||
        !result.ok ||
        id == null ||
        id.isEmpty ||
        userId == null ||
        _batch.hasComment(id) ||
        state.comments.any((comment) => comment.id == id)) {
      return result;
    }

    // El eco del servidor reemplaza este comentario por el mismo id.
    final event = LiveCommentAdded((
      id: id,
      userId: userId,
      name: identity.name,
      avatarUrl: identity.avatarUrl,
      isSeller: isHost,
      sellerId: storeId,
      replyTo: parent == null
          ? null
          : (
              commentId: parent.id,
              userId: parent.userId,
              name: parent.name,
              text: parent.text,
            ),
      text: normalizeLiveComment(text),
      at: DateTime.now(),
    ));
    if (isHost) {
      handleRoomEvent(event);
    } else {
      _batch.add(event, state.comments);
    }
    return result;
  }

  void share() {
    if (!state.isOwner && state.connection == LiveConnection.connected) {
      _client?.share();
    }
  }

  void like([int count = 1]) {
    if (!state.canInteract || state.muted) return;
    if (_openSocket != null) {
      _queuedLikes += count;
    } else {
      _client?.sendLikes(count);
    }
  }

  Future<LiveCommentResult> report(String commentId, String reason) async =>
      await _client?.report(commentId, reason) ?? _denied;

  int _commentRevision = 0;
  Future<LiveCommentResult> pinComment(String? commentId) async {
    final client = _client;
    if (!state.isOwner || client == null) return _denied;
    final revision = ++_commentRevision;
    try {
      final result = await client
          .pinComment(commentId)
          .timeout(const Duration(seconds: 6));
      if (mounted &&
          result.ok &&
          revision == _commentRevision &&
          identical(client, _client)) {
        final comment = state.comments
            .where((c) => c.id == commentId)
            .firstOrNull;
        if (commentId == null || comment != null) {
          state = state.copyWith(pinnedComment: () => comment);
        }
      }
      return result;
    } catch (_) {
      return _denied;
    }
  }

  Future<LiveCommentResult> deleteComment(String commentId) async =>
      state.isOwner
      ? await _client?.deleteComment(commentId) ?? _denied
      : _denied;

  void _addGift(LiveGift gift) {
    if (_shownGiftIds.add(gift.id)) {
      if (state.isOwner) {
        _recentGifts.insert(0, gift);
        if (_recentGifts.length > 20) _recentGifts.removeLast();
      }
      state = state.copyWith(
        gifts: [
          ...state.gifts.skip(
            state.isOwner ? max(0, state.gifts.length - 11) : 0,
          ),
          gift,
        ],
      );
    }
  }

  void consumeGift(String giftId) {
    state = state.copyWith(
      gifts: state.gifts.where((gift) => gift.id != giftId).toList(),
    );
  }

  Future<String?> sendGift(
    String giftTypeId,
    int quantity, {
    String? clientRequestId,
  }) async {
    if (state.ended || state.kicked || !state.canInteract) {
      return 'No puedes enviar regalos en este live';
    }
    if (!AppFeatures.liveGiftsEnabled)
      return 'Los regalos en lives están desactivados.';
    if (quantity < 1 || quantity > 99) {
      return 'La cantidad debe estar entre 1 y 99';
    }
    final id = clientRequestId ?? _uuid();
    final wallet = _ref.read(coinWalletProvider.notifier);
    final room = _client;
    if (room is MockLiveRoom) {
      final catalog = MockSeeds.liveGifts.data.where(
        (gift) => gift.id == giftTypeId,
      );
      if (catalog.isEmpty) return 'Regalo no disponible';
      if (_mockGiftIds.contains(id)) return null;
      final gift = catalog.first;
      if (!wallet.spendMock(room.live, gift, quantity, id)) {
        return 'Saldo de monedas insuficiente';
      }
      _mockGiftIds.add(id);
      room.sendGift(gift, quantity, id: id);
      return null;
    }
    if (wallet.isSending) return 'Ya se está enviando un regalo';
    return apiTry(() async {
      final gift = _ref
          .read(giftsCatalogProvider)
          .value
          ?.data
          .where((item) => item.id == giftTypeId)
          .firstOrNull;
      final auth = _ref.read(authProvider);
      await wallet.send(() async {
        final result = await _api.sendGift(
          liveId,
          SendGiftDto(
            giftTypeId: giftTypeId,
            quantity: quantity,
            clientRequestId: id,
          ),
        );
        if (mounted &&
            !state.ended &&
            gift != null &&
            result.giftId.isNotEmpty) {
          _addGift((
            id: result.giftId,
            typeId: gift.id,
            name: gift.name,
            imageUrl: gift.imageUrl,
            animationUrl: gift.animationUrl,
            quantity: result.quantity,
            coinsTotal: result.coinsTotal,
            userId: '',
            senderName: auth is AuthAuthenticated ? auth.name : 'Tú',
            avatarUrl: null,
          ));
        }
        return result;
      });
      if (mounted) _ref.invalidate(coinHistoryProvider);
    });
  }

  final _mockGiftIds = <String>{};

  // UUID v4 con entropía del sistema.
  static String _uuid() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<String?> setTopLikersVisible(bool visible) async {
    final client = _client;
    if (!_canManage || client == null) return 'No puedes administrar este live';
    if (_changingTopVisibility)
      return 'Ya hay un cambio de visibilidad en curso';
    _changingTopVisibility = true;
    final revision = _topVisibilityRevision;
    try {
      final error = await client.setTopLikersVisible(visible);
      if (error == null &&
          mounted &&
          _canManage &&
          identical(client, _client) &&
          revision == _topVisibilityRevision) {
        state = state.copyWith(topLikersVisible: visible);
      }
      return error;
    } finally {
      _changingTopVisibility = false;
    }
  }

  Future<String?> pinProduct(String productId) => _pin(productId);
  Future<String?> unpin() => _pin(null);

  bool get _canManage => state.isOwner && !state.ended && !state.kicked;

  Future<String?> _pin(String? productId) async {
    if (!_canManage) return 'No puedes administrar este live';
    if (AppEnv.useMock) {
      final products = state.catalog.where(
        (product) => product.productId == productId,
      );
      if (productId != null && products.isEmpty) {
        return 'Producto no disponible';
      }
      _setPinned(products.firstOrNull);
      final detail = state.detail!;
      _ref
          .read(sellerLiveMockProvider)
          .save(
            LiveDetailDto.fromJson({
              ...detail.toJson(),
              'products': state.catalog.map((item) => item.toJson()).toList(),
            }),
          );
      return null;
    }
    final revision = ++_pinRevision;
    return apiTry(() async {
      final detail = await _api.pin(
        liveId,
        PinLiveProductDto(productId: productId),
      );
      if (mounted && _canManage && revision == _pinRevision) {
        final pinned = detail.pinnedProduct;
        // El socket lleva los cambios de stock mientras se procesa el fijado.
        final current = state.catalog.where(
          (product) => product.productId == pinned?.productId,
        );
        _setPinned(current.firstOrNull ?? pinned);
      }
    });
  }

  Future<String?> moderate(String userId, LiveModerationAction action) async {
    if (!_canManage) return 'No puedes administrar este live';
    final room = _client;
    if (room is MockLiveRoom) {
      room.moderate(userId, action.name.toUpperCase());
      return null;
    }
    return apiTry(
      () => _api.moderate(
        liveId,
        ModerateLiveDto(userId: userId, action: action.name.toUpperCase()),
      ),
    );
  }

  Future<String?> end() async {
    if (!_canManage) return 'No puedes administrar este live';
    if (AppEnv.useMock) {
      _finish('MANUAL');
      return null;
    }
    return apiTry(() async {
      final detail = await _api.end(liveId);
      if (!mounted || state.kicked) return;
      state = state.copyWith(detail: detail, playbackUrl: detail.playbackUrl);
      _finish(detail.endedReason ?? state.endedReason ?? 'MANUAL');
    });
  }

  void applyCatalog(LiveDetailDto live) {
    if (!mounted || !_canManage) return;
    state = state.copyWith(detail: live, catalog: live.products);
  }

  void applyMockCatalog(LiveDetailDto live) {
    state = state.copyWith(
      detail: live,
      catalog: _withMockStock(live.products, _ref.read(mockLiveStockProvider)),
    );
  }

  void applyProductStock(LiveProductStock event) {
    final id = event.liveId;
    if (id != null && id.isNotEmpty && id != liveId) return;
    state = state.copyWith(
      catalog: [
        for (final product in state.catalog)
          if (product.productId == event.productId)
            LiveProductDto.fromJson({
              ...product.toJson(),
              'stockAvailable': event.stockAvailable,
              'stockReserved': event.reserved ?? product.stockReserved,
              'isReserved':
                  event.stockAvailable == 0 &&
                  (event.reserved != null
                      ? event.reserved! > 0
                      : product.isReserved || product.stockReserved > 0),
              'purchasable':
                  event.stockAvailable > 0 &&
                  (product.purchasable || product.stockAvailable == 0),
            })
          else
            product,
      ],
    );
  }

  void applyMockStock(Map<String, int> stock) {
    state = state.copyWith(catalog: _withMockStock(state.catalog, stock));
  }

  List<LiveProductDto> _withMockStock(
    List<LiveProductDto> catalog,
    Map<String, int> stock,
  ) => [
    for (final item in catalog)
      if (stock[item.productId] case final available?)
        LiveProductDto.fromJson({
          ...item.toJson(),
          'stockAvailable': available,
          'isReserved': available == 0 && item.stockReserved > 0,
          'purchasable': available > 0,
        })
      else
        item,
  ];

  Future<void> _loadFinalDetail() async {
    for (var attempt = 0; attempt < 3 && mounted; attempt++) {
      if (attempt > 0) await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      try {
        final detail = await _api.detail(liveId);
        if (!mounted || state.kicked) return;
        if (detail.status == 'ENDED' || detail.status == 'CANCELLED') {
          state = state.copyWith(detail: detail);
          if (detail.replayUrl?.isNotEmpty == true) return;
        }
      } catch (_) {
        // Se conservan las estadísticas recibidas antes del cierre.
      }
    }
  }

  void _finish(String reason, {bool kicked = false}) {
    final owner = state.isOwner;
    final detail = state.detail;
    if (AppEnv.useMock && owner && detail != null && !state.ended) {
      final mock = _ref.read(sellerLiveMockProvider);
      final ended = LiveDetailDto.fromJson({
        ...detail.toJson(),
        'status': 'ENDED',
        'endedAt': DateTime.now().toIso8601String(),
        'viewerCount': 0,
        'peakViewers': max(
          detail.peakViewers,
          max(_mockPeak, state.viewerCount),
        ),
        'totalViewers': max(
          detail.totalViewers,
          max(_mockViewers.length, max(_mockPeak, state.viewerCount)),
        ),
        'likesCount': state.likesCount,
        'commentsCount': detail.commentsCount + _mockComments,
        if (AppFeatures.liveGiftsEnabled)
          'giftsCoins': mock.summary(liveId).coins,
        'endedReason': reason,
        'products': [
          for (final product in state.catalog)
            _withPin(product, false).toJson(),
        ],
      });
      mock.save(ended);
      state = state.copyWith(detail: ended);
    }
    state = state.copyWith(
      ended: true,
      endedReason: reason,
      kicked: kicked,
      canInteract: false,
      connection: LiveConnection.disconnected,
      media: () => null,
    );
    _closeRoom();
    _keepPublishing(false);
    if (owner) {
      _ref.invalidate(myLivesProvider);
      _ref.invalidate(liveDetailProvider(liveId));
      if (AppFeatures.liveGiftsEnabled) {
        _ref.invalidate(liveEarningsProvider);
        _ref.invalidate(giftSummaryProvider(liveId));
      }
    }
    if (AppEnv.useApi && !kicked && state.detail?.status != 'ENDED') {
      unawaited(_loadFinalDetail());
    }
  }

  void _closeRoom() {
    _roomClosed = true;
    _retryVideo?.cancel();
    _attempts = 0;
    viewerSession?.close();
    viewerSession = null;
    _joinExpiry = null;
    _deferredStage = null;
    _batch.clear();
    _session++;
    _socketTimer?.cancel();
    _extrasTimer?.cancel();
    _openSocket = null;
    _queuedLikes = 0;
    _loadingMedia = false;
    _mediaRevision++;
    _access = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
    _client?.dispose();
    _client = null;
  }

  @override
  void dispose() {
    _closeRoom();
    unawaited(_activity.close());
    super.dispose();
  }
}
