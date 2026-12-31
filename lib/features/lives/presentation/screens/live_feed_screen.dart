import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/auth/require_login.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../cart_checkout/presentation/screens/checkout_screen.dart';
import '../../../videos/application/videos_providers.dart';
import '../../../videos/data/video_models.dart';
import '../../../videos/presentation/video_player_screen.dart';
import '../../application/feed_pagination.dart';
import '../../application/feed_providers.dart';
import '../../application/live_discovery.dart';
import '../../application/live_room_controller.dart';
import '../../application/live_viewer_prefs.dart';
import '../../application/lives_providers.dart';
import '../../application/viewer_rooms.dart';
import '../../data/feed_models.dart';
import '../widgets/live_discovery_widgets.dart';
import '../widgets/live_glass.dart';
import '../widgets/live_room_header.dart';
import '../widgets/live_immersive.dart';
import '../widgets/live_video_view.dart';
import 'live_buyer_room.dart';

void precacheLiveNeighbors(
  List<LiveDto?> rooms,
  int index,
  int width,
  void Function(ImageProvider) load,
) {
  for (final page in [index + 1, index - 1]) {
    if (page < 0 || page >= rooms.length) continue;
    final url = rooms[page]?.coverUrl;
    if (url != null && url.isNotEmpty) {
      load(ResizeImage.resizeIfNeeded(width, null, NetworkImage(url)));
    }
  }
}

class LiveFeedScreen extends ConsumerStatefulWidget {
  const LiveFeedScreen({super.key, this.initialId});
  final String? initialId;

  @override
  ConsumerState<LiveFeedScreen> createState() => _LiveFeedEntryState();
}

class _LiveFeedEntryState extends ConsumerState<LiveFeedScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(liveViewerPrefsProvider);
    final id = widget.initialId;
    if (id == null) return;
    final detail = liveDetailProvider(id);
    if (ref.read(detail).asData?.value.status == 'SCHEDULED') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(detail);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.initialId;
    if (id == null) return const _LiveRoomFeed();
    final detail = liveDetailProvider(id);
    return ref
        .watch(detail)
        .when(
          loading: () => const Scaffold(
            backgroundColor: AppColors.liveBackdrop,
            body: Center(child: liveRowsSkeleton),
          ),
          error: (error, _) => Scaffold(
            appBar: AppBar(),
            body: ErrorState.fromError(
              error,
              onRetry: () => ref.invalidate(detail),
            ),
          ),
          data: (live) =>
              live.status != 'SCHEDULED' && live.status != 'CANCELLED'
              ? _LiveRoomFeed(key: ValueKey(id), initialLive: live)
              : Scaffold(
                  appBar: AppBar(title: const Text('Live')),
                  body: ListView(
                    children: [
                      LiveListingTile(live: live, open: false),
                      if (live.description case final description?)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.margin),
                          child: Text(description),
                        ),
                      if (live.status == 'SCHEDULED')
                        TextButton(
                          onPressed: () => ref.invalidate(detail),
                          child: const Text('Actualizar estado'),
                        ),
                    ],
                  ),
                ),
        );
  }
}

class _LiveRoomFeed extends ConsumerStatefulWidget {
  const _LiveRoomFeed({super.key, this.initialLive});
  final LiveDto? initialLive;

  @override
  ConsumerState<_LiveRoomFeed> createState() => _LiveFeedScreenState();
}

class LiveFeedOrder {
  final _byId = <String, LiveDto>{};
  final _listed = <String>{};
  final ended = <String>{};

  List<LiveDto> update(List<LiveDto>? snapshot, {LiveDto? initial}) {
    if (initial != null) _byId.putIfAbsent(initial.id, () => initial);
    if (snapshot != null) {
      final active = <String>{};
      for (final live in snapshot) {
        if (live.status != 'LIVE') continue;
        active.add(live.id);
        _byId[live.id] = live;
      }
      ended.addAll(_listed.difference(active));
      ended.removeAll(active);
      _listed.addAll(active);
    }
    return _byId.values.toList(growable: false);
  }
}

class _LiveFeedScreenState extends ConsumerState<_LiveRoomFeed>
    with WidgetsBindingObserver {
  final _display = LiveImmersive();
  static bool _hintShown = false;
  static const _dwellThreshold = Duration(milliseconds: 3001);
  static const _fallbackReason = 'En vivo ahora';
  final _pages = PageController(keepPage: false);
  final _recommendations = LiveRecommendationEvents();
  String? _visibleId;
  String? _candidate;
  String? _settled;
  String? _warmId;
  LiveRoomController? _activeRoom;
  LiveRoomController? _warmRoom;
  int _direction = 1;
  Timer? _activation;
  int _activationRevision = 0;

  void _activateAfterDwell(String? id) {
    if (_candidate == id) return;
    _candidate = id;
    _settled = null;
    _activation?.cancel();
    final revision = ++_activationRevision;
    if (id == null) return;
    if (id == _warmId) {
      _settled = id;
      return;
    }
    _activation = Timer(const Duration(milliseconds: 400), () async {
      final stopped = _videoStopped;
      if (stopped != null) await stopped;
      if (mounted && revision == _activationRevision) {
        setState(() => _settled = id);
      }
    });
  }

  Timer? _dwell;
  Offset? _pointerStart;
  double _horizontalDrag = 0;
  late FeedTab _tab;
  bool _foreground = true;
  bool _legacy = false;
  FeedPagination? _pagination;
  int? _generation;
  int _tabTapRevision = 0;
  bool _includeInitialLive = true;
  Future<void>? _videoStopped;
  var _order = LiveFeedOrder();
  String? _currentKey;
  Set<String> _seenDeletedVideos = const {};
  (String?, String?, int)? _neighbors;
  bool _checkout = false;
  bool _checkoutCovered = false;
  bool _showHint = false;
  Timer? _hintTimer;
  Timer? _feedRefresh;

  Future<void> _mode(bool immersive) => _display.set(immersive);

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    _foreground =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
    _tab = widget.initialLive == null ? FeedTab.foryou : FeedTab.lives;
    unawaited(_mode(true));
    _feedRefresh = Timer.periodic(const Duration(seconds: 20), (timer) {
      if (_checkout ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          ModalRoute.of(context)?.isCurrent == false ||
          !TickerMode.getNotifier(context).value) {
        return;
      }
      if (!_legacy) {
        // Cada minuto: sin esto, al llegar al final no aparecerían lives nuevos.
        if (timer.tick % 3 == 0) unawaited(_pagination?.pollLatest());
        return;
      }
      if (_tab == FeedTab.following) return;
      if (!ref.read(livesFeedProvider).isLoading) {
        ref.invalidate(livesFeedProvider);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (_foreground == foreground) return;
    setState(() {
      _foreground = foreground;
      if (foreground) return;
      _activeRoom?.suspendViewer();
      _warmRoom?.suspendViewer();
      _warmId = null;
      _activateAfterDwell(null);
      _trackVisible(null);
    });
  }

  void _resetPage() {
    _dwell?.cancel();
    _visibleId = null;
    _activateAfterDwell(null);
    _direction = 1;
    _warmId = null;
    _order = LiveFeedOrder();
    _currentKey = null;
    _showHint = false;
  }

  void _select(FeedTab tab, {bool refresh = false}) {
    if (_tab == tab && !refresh) return;
    setState(() {
      _tab = tab;
      if (refresh) {
        _resetPage();
        _tabTapRevision++;
        if (tab == FeedTab.lives) _includeInitialLive = false;
      }
    });
    if (!refresh ||
        (tab == FeedTab.following && ref.read(authProvider) is! AuthAuthenticated)) {
      return;
    }
    final pagination = ref.read(feedPaginationProvider(tab));
    unawaited(_refreshTab(tab, pagination));
  }

  Future<void> _refreshTab(FeedTab tab, FeedPagination? pagination) async {
    if (pagination?.legacy != true) {
      await pagination?.refresh();
      return;
    }
    final provider = tab == FeedTab.following
        ? followingLivesProvider
        : livesFeedProvider;
    if (ref.read(provider).isLoading) return;
    try {
      final _ = await ref.refresh(provider.future);
    } catch (_) {
      // El proveedor publica el error para la pantalla.
    }
  }

  void _trackVisible(LiveDto? live) {
    if (live?.id == _visibleId) return;
    _visibleId = live?.id;
    _dwell?.cancel();
    if (live == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _visibleId != live.id) return;
      _recommendations.record(
        ref,
        live,
        'impression',
        fallbackReason: _fallbackReason,
      );
      _dwell = Timer(_dwellThreshold, () {
        if (mounted &&
            _visibleId == live.id &&
            ModalRoute.isCurrentOf(context) != false) {
          _recommendations.record(
            ref,
            live,
            'click',
            fallbackReason: _fallbackReason,
          );
        }
      });
    });
  }

  void _startHint(int roomCount) {
    if (_hintShown || roomCount < 2) return;
    _hintShown = true;
    _showHint = true;
    _hintTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showHint = false);
    });
  }

  Future<void> _exit() async {
    // Usa el mismo flujo que Atrás. Un enlace directo puede no tener ruta anterior.
    final handled = await GoRouter.of(context).routerDelegate.popRoute();
    if (mounted && !handled) context.go('/home');
  }

  Future<void> _checkoutWith(BuyNowRequest request) async {
    if (_checkout) return;
    setState(() => _checkout = true);
    await _mode(false);
    if (!mounted) return;
    try {
      await context.push<void>('/checkout', extra: request);
    } finally {
      // El QR y el comprobante reemplazan la ruta anterior. El live recupera
      // la orientación solo cuando vuelve a ser la ruta visible.
      if (mounted && ModalRoute.of(context)?.isCurrent == true) _resume();
    }
  }

  void _resume() {
    if (!mounted || !_checkout || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    setState(() {
      _checkout = false;
      _checkoutCovered = false;
    });
    unawaited(_mode(true));
  }

  Future<T?> _inPortrait<T>(Future<T> Function() action) async {
    await _mode(false);
    if (!mounted) return null;
    try {
      return await action();
    } finally {
      if (mounted && !_checkout) unawaited(_mode(true));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dwell?.cancel();
    _hintTimer?.cancel();
    _feedRefresh?.cancel();
    _activation?.cancel();
    _pages.dispose();
    unawaited(_mode(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentRoute = ModalRoute.isCurrentOf(context) ?? true;
    if (_checkout && !currentRoute) _checkoutCovered = true;
    if (_checkout && _checkoutCovered && currentRoute) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _resume());
    }
    final signedIn = ref.watch(authProvider) is AuthAuthenticated;
    final following = _tab == FeedTab.following;
    final canLoad = !following || signedIn;
    // Mantiene los cursores de las pestañas visitadas al cambiar de vista.
    final tabs = {
      for (final tab in FeedTab.values)
        if (tab != FeedTab.following || signedIn)
          tab: ref.watch(feedPaginationProvider(tab)),
    };
    final pagination = tabs[_tab];
    final generation = pagination?.generation;
    if (_pagination != pagination || _generation != generation) {
      _resetPage();
      _pagination = pagination;
      _generation = generation;
    }
    _legacy = pagination?.legacy == true;
    final initial = _tab == FeedTab.lives && _includeInitialLive
        ? widget.initialLive
        : null;
    final activeProvider = following
        ? followingLivesProvider
        : livesFeedProvider;
    final hasLegacy = tabs.values.any((tab) => tab.legacy);
    final publicLegacy = hasLegacy ? ref.watch(livesFeedProvider) : null;
    final privateLegacy = hasLegacy && signedIn
        ? ref.watch(followingLivesProvider)
        : null;
    final legacyFeed = following ? privateLegacy : publicLegacy;
    final otherLegacy = following ? publicLegacy : privateLegacy;
    final sourceItems = _legacy
        ? _order
              .update(legacyFeed?.asData?.value, initial: initial)
              .map(FeedLive.new)
              .toList()
        : <FeedItem>[
            if (initial != null) FeedLive(initial),
            for (final item in pagination?.items ?? const <FeedItem>[])
              if (item is! FeedLive || item.live.id != initial?.id) item,
          ];
    final deleted = ref.watch(deletedVideoIdsProvider);
    final items = [
      for (final item in sourceItems)
        if (item is! FeedVideo || !deleted.contains(item.video.id)) item,
    ];
    final previous = sourceItems.indexWhere((item) => item.key == _currentKey);
    final current = items.indexWhere((item) => item.key == _currentKey);
    final deletionChanged = !identical(_seenDeletedVideos, deleted);
    _seenDeletedVideos = deleted;
    if (deletionChanged && previous >= 0 && current != previous) {
      final target = current >= 0
          ? current
          : sourceItems.take(previous).where((item) =>
              item is! FeedVideo || !deleted.contains(item.video.id)).length;
      final next = items.isEmpty ? 0 : target.clamp(0, items.length - 1);
      _currentKey = items.elementAtOrNull(next)?.key;
      final key = _currentKey;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _currentKey == key && _pages.hasClients &&
            _pages.page?.round() != next) {
          _pages.jumpToPage(next);
        }
      });
    }
    _currentKey ??= items.firstOrNull?.key;
    final selectedPage = items.indexWhere((item) => item.key == _currentKey);
    final index = selectedPage < 0 ? 0 : selectedPage;
    final videos = <StoreVideo>[];
    final videoIndexes = <String, int>{};
    final covers = <LiveDto?>[];
    for (final item in items) {
      switch (item) {
        case FeedVideo(:final video):
          videoIndexes[item.key] = videos.length;
          videos.add(video);
          covers.add(null);
        case FeedLive(:final live):
          covers.add(live);
      }
    }

    // TickerMode se desactiva cuando otra pantalla cubre el feed. Las hojas
    // del chat y del catálogo pueden seguir usando la sala que las abrió.
    final visible = _foreground && !_checkout && TickerMode.of(context);
    final live = covers.elementAtOrNull(index);
    final finished = _order.ended.contains(live?.id);
    if (visible && live != null) _startHint(items.length);
    _activateAfterDwell(visible && !finished ? live?.id : null);
    final active = _settled;
    _warmId = null;
    _warmRoom = null;
    _activeRoom = null;
    if (active != null) {
      final provider = liveRoomProvider(active);
      _activeRoom = ref.watch(provider.notifier)?..activate();
      final ready = ref.watch(
        provider.select(
          (room) =>
              room.videoReady && !room.ended && !room.kicked && !room.isOwner,
        ),
      );
      final target = index + _direction;
      final neighbor = target < 0 ? null : covers.elementAtOrNull(target);
      if (ready &&
          neighbor != null &&
          neighbor.id != active &&
          !_order.ended.contains(neighbor.id)) {
        _warmId = neighbor.id;
        _warmRoom = ref.watch(liveRoomProvider(neighbor.id).notifier)
          ?..preload();
      }
    }
    final width = liveCoverWidth(context);
    final neighbors = (
      covers.elementAtOrNull(index + 1)?.coverUrl,
      index > 0 ? covers[index - 1]?.coverUrl : null,
      width,
    );
    if (_neighbors != neighbors) {
      _neighbors = neighbors;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || neighbors != _neighbors) return;
        precacheLiveNeighbors(covers, index, width, (image) {
          unawaited(precacheImage(image, context, onError: (_, _) {}));
        });
      });
    }

    _trackVisible(
      visible &&
              currentRoute &&
              !finished &&
              !following &&
              live?.status == 'LIVE'
          ? live
          : null,
    );
    if (pagination != null &&
        pagination.hasMore &&
        !pagination.loading &&
        pagination.error == null &&
        visible &&
        index >= items.length - 2) {
      final requestedTab = _tab;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            _tab == requestedTab &&
            identical(pagination, _pagination) &&
            _foreground) {
          unawaited(pagination.loadNext());
        }
      });
    }

    final videoIndex = videoIndexes[_currentKey];
    final viewerRooms = ref.read(viewerRoomsProvider);
    final error = _legacy ? legacyFeed?.error : pagination?.error;
    final loading = _legacy
        ? legacyFeed?.isLoading == true || otherLegacy?.isLoading == true
        : pagination?.hasMore == true && error == null;
    final otherHasLives =
        otherLegacy?.asData?.value.any((live) => live.status == 'LIVE') == true;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.liveBackdrop,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _horizontalDrag = 0,
        onHorizontalDragUpdate: (details) =>
            _horizontalDrag += details.delta.dx,
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          final drag = velocity.abs() > 500 ? velocity : _horizontalDrag;
          if (velocity.abs() > 500 || _horizontalDrag.abs() > 48) {
            final target = _tab.index + (drag > 0 ? -1 : 1);
            if (target >= 0 && target < FeedTab.values.length) {
              _select(FeedTab.values[target]);
            }
          }
        },
        child: RefreshIndicator(
          notificationPredicate: (notification) =>
              canLoad && notification.depth == 0,
          onRefresh: () async {
            if (canLoad) await _refreshTab(_tab, pagination);
          },
          child: VideoPlaybackDeck(
            key: ValueKey((pagination, generation)),
            videos: videos,
            index: videoIndex,
            onStop: (stopped) => _videoStopped = stopped,
            beforePlay: () async {
              await WidgetsBinding.instance.endOfFrame;
              await _videoStopped;
              await viewerRooms.waitForVisibleClosures();
            },
            builder: (context, videoPage) => Stack(
              fit: StackFit.expand,
              children: [
                if (items.isNotEmpty)
                  PageView.builder(
                    key: ValueKey((_tab, pagination, generation, _tabTapRevision)),
                    controller: _pages,
                    scrollDirection: Axis.vertical,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: items.length,
                    onPageChanged: (page) => setState(() {
                      _direction = page < index ? -1 : 1;
                      _currentKey = items[page].key;
                      _showHint = false;
                    }),
                    itemBuilder: (context, page) {
                      final item = items[page];
                      return switch (item) {
                        FeedVideo() => videoPage(videoIndexes[item.key]!),
                        FeedLive(:final live) => _livePage(
                          live,
                          page,
                          index,
                          items.length,
                          width,
                        ),
                      };
                    },
                  )
                else
                  _empty(
                    canLoad: canLoad,
                    error: error,
                    loading: loading,
                    following: following,
                    otherHasLives: otherHasLives,
                    retry: () {
                      if (_legacy) {
                        ref.invalidate(activeProvider);
                      } else {
                        unawaited(pagination!.loadNext());
                      }
                    },
                  ),
                // Las pestañas y «Volver» son blancas: sin esto se pierden sobre un
                // video claro.
                if (videoIndex != null)
                  Align(
                    alignment: Alignment.topCenter,
                    child: IgnorePointer(
                      child: SizedBox(
                        height: 160,
                        width: double.infinity,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.scrim,
                                AppColors.scrim.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (active == null)
                  SafeArea(
                    bottom: false,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: _tabs(),
                    ),
                  ),
                if (videoIndex != null)
                  SafeArea(
                    bottom: false,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              color: AppColors.textInverse,
                              tooltip: 'Volver',
                              onPressed: _exit,
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                            const VideoSoundButton(),
                          ],
                        ),
                      ),
                    ),
                  ),
                // En un live ese lugar es de la X para salir.
                if (active == null)
                SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: LiveRoomHeader.tabsHeight,
                        end: AppSpacing.sm,
                      ),
                      child: IconButton(
                        tooltip: 'Subir video',
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textInverse,
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: _openVideoUpload,
                        icon: const Icon(Icons.video_call_outlined),
                      ),
                    ),
                  ),
                ),
                if (items.isNotEmpty && error != null && !_legacy)
                  SafeArea(
                    bottom: false,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(
                          top: LiveRoomHeader.tabsHeight,
                        ),
                        child: LiveButton(
                          'Reintentar carga',
                          () => unawaited(pagination!.loadNext()),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openVideoUpload() async {
    final signedIn = await requireLogin(
      context,
      ref,
      reason: 'Inicia sesión para subir un video.',
    );
    if (!signedIn || !mounted) return;
    await context.push<void>('/store/videos?upload=1');
  }

  Widget _livePage(LiveDto entry, int page, int index, int length, int width) {
    if (_order.ended.contains(entry.id)) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _stateText('Este live terminó'),
            LiveButton('Salir', _exit, outlined: true),
          ],
        ),
      );
    }
    if (page != index || _settled != entry.id) {
      return AppNetworkImage(url: entry.coverUrl, cacheWidth: width);
    }
    return Listener(
      key: ValueKey(entry.id),
      onPointerDown: (event) => _pointerStart = event.position,
      onPointerCancel: (_) => _pointerStart = null,
      onPointerUp: (event) {
        final start = _pointerStart;
        _pointerStart = null;
        if (start != null &&
            (event.position - start).distance < AppSpacing.sm &&
            _visibleId == entry.id) {
          _recommendations.record(
            ref,
            entry,
            'click',
            fallbackReason: _fallbackReason,
          );
        }
      },
      child: LiveBuyerRoom(
        id: entry.id,
        preview: entry,
        tabs: _tabs(),
        showHint: _showHint,
        exit: _exit,
        checkout: _checkoutWith,
        inPortrait: _inPortrait,
        next: length < 2
            ? null
            : () {
                final target = (index + 1) % length;
                if (AppMotion.reduced(context) || target == 0) {
                  _pages.jumpToPage(target);
                } else {
                  unawaited(
                    _pages.animateToPage(
                      target,
                      duration: AppMotion.base,
                      curve: AppMotion.easeOut,
                    ),
                  );
                }
              },
      ),
    );
  }

  Widget _empty({
    required bool canLoad,
    required Object? error,
    required bool loading,
    required bool following,
    required bool otherHasLives,
    required VoidCallback retry,
  }) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        LiveRoomHeader.tabsHeight,
        AppSpacing.margin,
        0,
      ),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!canLoad) ...[
                    _stateText(
                      'Inicia sesión para ver los lives y videos de las tiendas que sigues',
                    ),
                    LiveButton('Iniciar sesión', () {
                      final from = GoRouterState.of(context).uri.toString();
                      unawaited(
                        _inPortrait(
                          () => context.push<void>(
                            '/auth/login?from=${Uri.encodeComponent(from)}',
                          ),
                        ),
                      );
                    }),
                  ] else if (error != null) ...[
                    _stateText(apiErrorText(error)),
                    LiveButton('Reintentar', retry),
                  ] else if (loading) ...[
                    const SkeletonPulse(
                      child: SkeletonBox(width: 216, height: 112),
                    ),
                  ] else if (following && (!_legacy || otherHasLives)) ...[
                    _stateText(
                      _legacy
                          ? 'Ninguna tienda que sigues está en vivo ahora'
                          : 'No hay publicaciones de las cuentas que sigues',
                    ),
                    LiveButton('Ver Para ti', () => _select(FeedTab.foryou)),
                  ] else if (_tab == FeedTab.foryou && otherHasLives) ...[
                    _stateText('No hay lives en Para ti ahora'),
                    LiveButton(
                      'Ver Siguiendo',
                      () => _select(FeedTab.following),
                    ),
                  ] else ...[
                    _stateText(
                      _legacy || _tab == FeedTab.lives
                          ? 'No hay lives en vivo ahora'
                          : 'No hay publicaciones en Para ti',
                    ),
                    LiveButton('Salir', _exit, outlined: true),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
  Widget _stateText(String label) => Text(
    label,
    textAlign: TextAlign.center,
    style: Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(color: AppColors.textInverse),
  );

  Widget _tabs() => SizedBox(
    key: const ValueKey('live-feed-tabs'),
    width:
        (MediaQuery.sizeOf(context).width -
                2 * (kMinInteractiveDimension + AppSpacing.sm))
            .clamp(0, 248)
            .toDouble(),
    height: LiveRoomHeader.tabsHeight,
    child: Row(
      children: [
        Expanded(child: _tabButton('Siguiendo', FeedTab.following)),
        Expanded(child: _tabButton('Para ti', FeedTab.foryou)),
        Expanded(child: _tabButton('Lives', FeedTab.lives)),
      ],
    ),
  );

  Widget _tabButton(String label, FeedTab tab) {
    final selected = _tab == tab;
    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: () => _select(tab, refresh: true),
        style: TextButton.styleFrom(
          foregroundColor: selected
              ? AppColors.textInverse
              : AppColors.textInverseMuted,
          minimumSize: const Size(0, LiveRoomHeader.tabsHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: selected
                        ? AppColors.textInverse
                        : AppColors.textInverseMuted,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              width: AppSpacing.xl,
              height: 2,
              child: selected
                  ? const ColoredBox(color: AppColors.textInverse)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
