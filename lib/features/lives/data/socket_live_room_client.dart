import 'dart:async';
import 'dart:math';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../core/network/json_utils.dart';
import '../domain/live_room_client.dart';
import '../domain/live_room_event.dart';

typedef LiveSocketAccess = ({String wsUrl, String token});

class SocketLiveRoomClient implements LiveRoomClient {
  SocketLiveRoomClient(this._access, {required this.refreshAccess});

  final Future<LiveSocketAccess> Function() refreshAccess;
  LiveSocketAccess _access;
  final _events = StreamController<LiveRoomEvent>.broadcast();
  final _clock = Stopwatch()..start();
  io.Socket? _socket;
  Timer? _presence;
  Timer? _likesTimer;
  int _pendingLikes = 0;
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
      _presence?.cancel();
      _presence = Timer.periodic(
        const Duration(seconds: 30),
        (_) => socket.emit('presence.ping', <String, Object>{}),
      );
    });
    socket.onDisconnect((reason) {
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
      'comment.new',
      'comment.deleted',
      'comment.pinned',
      'like.burst',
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
        final event = LiveRoomEvent.decode(name, data);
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
  Future<LiveCommentResult> sendComment(String text) async {
    text = text.trim();
    if (text.isEmpty || text.length > 200 || _socket?.connected != true) {
      return _denied;
    }
    final now = _clock.elapsed;
    final last = _lastComment;
    if (last != null && now - last < const Duration(seconds: 2)) {
      return (ok: false, id: null, error: LiveCommentError.rateLimited);
    }
    _lastComment = now;
    return _ack('comment.send', {'text': text});
  }

  @override
  void sendLikes(int count) {
    if (_closed || _socket?.connected != true || count <= 0) return;
    _pendingLikes += count;
    _likesTimer ??= Timer(const Duration(seconds: 1), _flushLikes);
  }

  void _flushLikes() {
    _likesTimer = null;
    final socket = _socket;
    if (socket == null || !socket.connected || _pendingLikes == 0) return;
    final sent = min(20, _pendingLikes);
    _pendingLikes -= sent;
    socket.emit('like.send', {'count': sent});
    if (_pendingLikes > 0) {
      _likesTimer = Timer(const Duration(seconds: 1), _flushLikes);
    }
  }

  @override
  Future<LiveCommentResult> report(String commentId, String reason) =>
      _ack('comment.report', {'commentId': commentId, 'reason': reason});

  @override
  Future<LiveCommentResult> pinComment(String commentId) =>
      _ack('comment.pin', {'commentId': commentId});

  @override
  Future<LiveCommentResult> deleteComment(String commentId) =>
      _ack('comment.delete', {'commentId': commentId});

  void _stopTimers() {
    _presence?.cancel();
    _likesTimer?.cancel();
    _likesTimer = null;
    _pendingLikes = 0;
  }

  void _disconnect() {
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
    unawaited(_events.close());
  }
}
