import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../core/network/json_utils.dart';
import '../domain/live_comment_text.dart';
import '../domain/live_room_client.dart';
import '../domain/live_viewers.dart';
import '../domain/live_room_event.dart';
import 'live_likes_batcher.dart';

typedef LiveSocketAccess = ({String wsUrl, String token});

class SocketLiveRoomClient implements LiveRoomClient {
  SocketLiveRoomClient(
    this._access, {
    required this.refreshAccess,
    this.onLikesPending,
    this.viewer = false,
  });

  // The seller HUD shares the controller's existing publisher connection.
  static final _publishers = <String, SocketLiveRoomClient>{};

  static Future<LiveViewerList> viewersFor(String liveId) async {
    final publisher = _publishers[liveId];
    if (publisher == null) throw StateError('Live desconectado');
    return publisher.listViewers();
  }

  Future<LiveViewerList> listViewers() async {
    final socket = _socket;
    if (viewer || _closed || socket == null || !socket.connected) {
      throw StateError('Live desconectado');
    }
    final payload = await socket
        .timeout(5000)
        .emitWithAckAsync('viewers:list', <String, Object>{});
    return LiveViewerList.fromJson(asJson(payload));
  }

  void _forgetPublisher() {
    if (!viewer) {
      _publishers.removeWhere((_, client) => identical(client, this));
    }
  }

  final bool viewer;
  final Future<LiveSocketAccess> Function() refreshAccess;
  final void Function(bool)? onLikesPending;
  static final _likesClock = Stopwatch()..start();
  static final _likesBudget = LiveLikesBudget(() => _likesClock.elapsed);
  LiveSocketAccess _access;
  final _events = StreamController<LiveRoomEvent>.broadcast();
  final _clock = Stopwatch()..start();
  io.Socket? _socket;
  Timer? _presence;
  late final _likes = LiveLikesBatcher(
    (count) => _socket!.emit('like.send', {'count': count}),
    onPendingChanged: onLikesPending,
    budget: _likesBudget,
  );
  Duration? _lastComment;
  bool _refreshing = false;
  bool _closed = false;

  @override
  Stream<LiveRoomEvent> get events => _events.stream;

  void _emit(LiveRoomEvent event) {
    if (!_closed) _events.add(event);
  }

  @override
  void connect() {
    if (_closed || _socket != null || _refreshing) return;
    final socket = _socket = io.io(
      _access.wsUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': _access.token})
          .disableAutoConnect()
          .enableForceNew()
          .build(),
    );
    socket.onConnect((_) {
      _emit(const LiveConnectionChanged(LiveConnection.connected));
      _likes.resume();
      _presence?.cancel();
      _presence = Timer.periodic(
        const Duration(seconds: 30),
        (_) => socket.emit('presence.ping', <String, Object>{}),
      );
    });
    socket.onDisconnect((reason) {
      _forgetPublisher();
      _stopTimers();
      _emit(
        LiveConnectionChanged(
          reason == 'io server disconnect'
              ? LiveConnection.disconnected
              : LiveConnection.reconnecting,
        ),
      );
    });
    socket.onConnectError((data) => unawaited(_onConnectError(data)));
    for (final name in const [
      'live.state',
      'activity.batch',
      'comment.new',
      'comment.deleted',
      'comment.pinned',
      'comment.unpinned',
      'like.burst',
      'likers.top',
      'likers.visibility',
      'viewers.update',
      'gift.sent',
      'product.pinned',
      'product.unpinned',
      'catalog.updated',
      'product.stock',
      'live.product.stock',
      'order.purchased',
      'moderation.muted',
      'moderation.kicked',
      'live.ending',
      'live.ended',
      'error',
    ]) {
      socket.on(name, (data) {
        if (!viewer && name == 'live.state' && !_closed) {
          final id = asString(asJson(data)['liveId']);
          if (id.isNotEmpty) _publishers[id] = this;
        }
        final event = LiveRoomEvent.decode(name, data, viewer: viewer);
        if (event == null) return;
        _emit(event);
        if (event is LiveEnded || event is LiveKicked) dispose();
      });
    }
    socket.connect();
  }

  Future<void> _onConnectError(Object? data) async {
    if (_closed || _refreshing) return;
    final json = asJson(data);
    final code = asString(
      asJson(json['data'])['code'] ?? json['code'] ?? json['message'] ?? data,
    );
    if (!viewer && publisherBusy(code)) {
      _emit(LiveRoomError(code, publisherBusyMessage));
      dispose();
      return;
    }
    switch (code) {
      case 'ROOM_CLOSED':
        _emit(const LiveEnded('ROOM_CLOSED'));
        dispose();
      case 'KICKED':
        _emit(const LiveKicked());
        dispose();
      case 'TOKEN_INVALID':
        _emit(const LiveRoomError('TOKEN_INVALID'));
        _emit(const LiveConnectionChanged(LiveConnection.disconnected));
        dispose();
      case 'TOKEN_EXPIRED':
        _refreshing = true;
        _emit(const LiveConnectionChanged(LiveConnection.reconnecting));
        _disconnect();
        try {
          final access = await refreshAccess();
          if (_closed) return;
          _access = access;
          _refreshing = false;
          connect();
        } catch (_) {
          _emit(const LiveRoomError('TOKEN_EXPIRED'));
          _emit(const LiveConnectionChanged(LiveConnection.disconnected));
        } finally {
          _refreshing = false;
        }
      default:
        _emit(const LiveConnectionChanged(LiveConnection.reconnecting));
    }
  }

  static const _denied = (
    ok: false,
    id: null,
    error: LiveCommentError.notAllowed,
  );

  Future<LiveCommentResult> _ack(String event, Json data) async {
    final socket = _socket;
    if (_closed || socket == null || !socket.connected) return _denied;
    try {
      final payload = await socket.timeout(5000).emitWithAckAsync(event, data);
      final json = asJson(payload);
      final ok = asBool(json['ok']);
      return (
        ok: ok,
        id: asStringOrNull(json['id']),
        error: ok ? null : LiveCommentError.fromCode(asString(json['error'])),
      );
    } catch (_) {
      return _denied;
    }
  }

  @override
  Future<LiveCommentResult> sendComment(String text, {String? replyTo}) async {
    text = normalizeLiveComment(text);
    if (!validLiveCommentLength(text) || _socket?.connected != true) {
      return _denied;
    }
    final now = _clock.elapsed;
    final last = _lastComment;
    if (last != null && now - last < const Duration(seconds: 2)) {
      return (ok: false, id: null, error: LiveCommentError.rateLimited);
    }
    _lastComment = now;
    return _ack('comment.send', {
      'text': text,
      if (replyTo != null) 'replyTo': replyTo,
    });
  }

  @override
  Future<String?> setTopLikersVisible(bool visible) async {
    const failure = 'No se pudo cambiar la visibilidad del top de corazones';
    final socket = _socket;
    if (_closed || socket == null || !socket.connected) return failure;
    try {
      final payload = await socket.timeout(5000).emitWithAckAsync(
        'likers.visibility',
        {'visible': visible},
      );
      final json = asJson(payload);
      if (json['ok'] == true) return null;
      final message = json['message'];
      if (message is String && message.trim().isNotEmpty) return message;
    } catch (_) {
      return failure;
    }
    return failure;
  }

  @override
  void share() {
    final socket = _socket;
    if (viewer && !_closed && socket != null && socket.connected) {
      socket.emit('live.share', <String, Object>{});
    }
  }

  @override
  void sendLikes(int count) {
    if (!_closed) _likes.add(count);
  }

  @override
  Future<LiveCommentResult> report(String commentId, String reason) =>
      _ack('comment.report', {'commentId': commentId, 'reason': reason});

  @override
  Future<LiveCommentResult> pinComment(String? commentId) => viewer
      ? Future.value(_denied)
      : _ack('comment.pin', {'commentId': commentId});

  @override
  Future<LiveCommentResult> deleteComment(String commentId) =>
      _ack('comment.delete', {'commentId': commentId});

  void _stopTimers() {
    _presence?.cancel();
    _likes.pause();
  }

  void _disconnect() {
    _forgetPublisher();
    _stopTimers();
    final socket = _socket;
    _socket = null;
    socket?.clearListeners();
    socket?.dispose();
  }

  @override
  void dispose() {
    if (_closed) return;
    _closed = true;
    _disconnect();
    _likes.clear();
    unawaited(_events.close());
  }
}
