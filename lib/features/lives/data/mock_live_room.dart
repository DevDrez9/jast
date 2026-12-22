import 'dart:async';
import 'dart:math';

import '../../../core/config/app_features.dart';
import '../../../core/mock/fixtures/lives_fixtures.dart';
import '../../../core/network/dto/dto.dart';
import '../domain/live_comment_text.dart';
import '../domain/live_room_client.dart';
import '../domain/live_room_event.dart';

class MockLiveRoom implements LiveRoomClient {
  MockLiveRoom(this.live, {
    required this.isOwner,
    required this.commentIdentity,
  }) : _random = Random(
        live.id.codeUnits.fold<int>(
          0,
          (seed, unit) => (seed * 31 + unit) & 0x7fffffff,
        ),
      ),
      _viewers = live.viewerCount,
      _likes = live.likesCount;

  final LiveDetailDto live;
  final bool isOwner;
  final ({String name, String? avatarUrl}) Function() commentIdentity;
  final Random _random;
  final _events = StreamController<LiveRoomEvent>.broadcast();
  final _clock = Stopwatch()..start();
  final _comments = <String, LiveComment>{};
  final _muted = <String>{};
  final _kicked = <String>{};
  final _reports = <String, String>{};
  Timer? _activity;
  Timer? _presence;
  Duration? _lastComment;
  String? _pinnedId;
  int _viewers, _likes;
  int _sequence = 0;
  bool _connected = false;

  static const _nombres = [
    'Micaela V.',
    'Daniela M.',
    'Andrea R.',
    'Claudia L.',
    'Valeria C.',
  ];
  static const _mensajes = [
    '¿Viene en otros colores?',
    '¿Hacen envíos a Santa Cruz?',
    '¿Qué talla usas?',
    AppFeatures.paymentsEnabled
        ? '¿Puedo pagar por QR?'
        : '¿Podemos acordar el pago por chat?',
    '¿Tienen entregas en El Alto?',
    'Ya les compré antes, ¡todo llegó bien!',
    '¿Hasta cuándo vale el precio del live?',
    'Saludos desde Cochabamba 🇧🇴',
  ];

  @override
  Stream<LiveRoomEvent> get events => _events.stream;

  void _emit(LiveRoomEvent event) {
    if (_connected) _events.add(event);
  }

  @override
  void connect() {
    if (_connected || _events.isClosed) return;
    _connected = true;
    _emit(const LiveConnectionChanged(LiveConnection.connected));
    _emit(
      LiveSnapshot(live.id, 'LIVE', _viewers, _likes, null, const [], null),
    );
    _scheduleActivity();
    _presence = Timer.periodic(const Duration(seconds: 5), (_) {
      _viewers = max(1, _viewers + _random.nextInt(41) - 20);
      _emit(LiveViewers(_viewers));
    });
  }

  @override
  Future<String?> setTopLikersVisible(bool visible) async {
    if (!isOwner || !_connected) return 'No puedes administrar este live';
    _emit(LiveTopLikersVisibility(live.id, visible));
    return null;
  }

  void _scheduleActivity() {
    _activity = Timer(Duration(seconds: 2 + _random.nextInt(4)), () {
      final user = _random.nextInt(_nombres.length);
      final userId = 'demo-viewer-$user';
      if (!_kicked.contains(userId)) {
        if (!_muted.contains(userId)) {
          _addComment(
            userId,
            _nombres[user],
            _mensajes[_random.nextInt(_mensajes.length)],
          );
          sendLikes(3 + _random.nextInt(35));
        }
        if (_random.nextInt(5) == 0) {
          final gifts = LivesFixtures.gifts.data;
          sendGift(
            gifts[_random.nextInt(gifts.length)],
            1,
            userId: userId,
            senderName: _nombres[user],
          );
        }
        if (live.products.isNotEmpty && _random.nextInt(7) == 0) {
          final product = live.products[_random.nextInt(live.products.length)];
          _emit(LiveOrderPurchased(product.productId, product.title, 1));
        }
      }
      _scheduleActivity();
    });
  }

  String _addComment(
    String userId,
    String name,
    String text, {
    String? replyTo,
    String? avatarUrl,
  }) {
    final parent = _comments[replyTo];
    final id = '${live.id}-comentario-${++_sequence}';
    final isSeller = userId == 'user_1' && isOwner;
    final comment = (
      id: id,
      userId: userId,
      name: name,
      avatarUrl: avatarUrl,
      sellerId: isSeller ? live.store.id : null,
      replyTo: parent == null
          ? null
          : (
              commentId: parent.id,
              userId: parent.userId,
              name: parent.name,
              text: parent.text,
            ),
      isSeller: isSeller,
      text: text,
      at: DateTime.now(),
    );
    if (_comments.length == 200) _comments.remove(_comments.keys.first);
    _comments[id] = comment;
    _emit(LiveCommentAdded(comment));
    return id;
  }

  static LiveCommentResult _ok([String? id]) => (ok: true, id: id, error: null);
  static const _denied = (
    ok: false,
    id: null,
    error: LiveCommentError.notAllowed,
  );

  @override
  Future<LiveCommentResult> sendComment(String text, {String? replyTo}) async {
    text = normalizeLiveComment(text);
    if (!_connected || !validLiveCommentLength(text)) return _denied;
    final now = _clock.elapsed;
    final last = _lastComment;
    if (last != null && now - last < const Duration(seconds: 2)) {
      return (ok: false, id: null, error: LiveCommentError.rateLimited);
    }
    _lastComment = now;
    final identity = commentIdentity();
    return _ok(
      _addComment(
        'user_1',
        identity.name,
        text,
        replyTo: replyTo,
        avatarUrl: identity.avatarUrl,
      ),
    );
  }

  @override
  void share() {}

  @override
  void sendLikes(int count) {
    if (!_connected || count <= 0) return;
    _likes += count;
    _emit(LiveLikes(count, _likes));
  }

  void sendGift(
    GiftTypeDto gift,
    int quantity, {
    String userId = 'user_1',
    String senderName = 'Tú',
    String? id,
  }) {
    _emit(
      LiveGiftSent((
        id: id ?? '${live.id}-regalo-${++_sequence}',
        typeId: gift.id,
        name: gift.name,
        imageUrl: gift.imageUrl,
        animationUrl: gift.animationUrl,
        quantity: quantity,
        coinsTotal: quantity * gift.coins,
        userId: userId,
        senderName: senderName,
        avatarUrl: null,
      )),
    );
  }

  @override
  Future<LiveCommentResult> report(String commentId, String reason) async {
    if (!_connected ||
        !_comments.containsKey(commentId) ||
        reason.trim().isEmpty) {
      return _denied;
    }
    _reports[commentId] = reason.trim();
    return _ok();
  }

  @override
  Future<LiveCommentResult> pinComment(String? commentId) async {
    final comment = _comments[commentId];
    if (!_connected || !isOwner || (commentId != null && comment == null))
      return _denied;
    _pinnedId = commentId;
    _emit(LiveCommentPinned(comment));
    return _ok();
  }

  @override
  Future<LiveCommentResult> deleteComment(String commentId) async {
    if (!_connected || !isOwner || _comments.remove(commentId) == null) {
      return _denied;
    }
    _reports.remove(commentId);
    _emit(LiveCommentDeleted(commentId));
    if (_pinnedId == commentId) {
      _pinnedId = null;
      _emit(const LiveCommentPinned(null));
    }
    return _ok();
  }

  void moderate(String userId, String action) {
    if (!_connected || !isOwner) return;
    switch (action) {
      case 'MUTE':
        _muted.add(userId);
      case 'UNMUTE':
        _muted.remove(userId);
      case 'KICK':
        _kicked.add(userId);
    }
  }

  @override
  void dispose() {
    if (_events.isClosed) return;
    _connected = false;
    _activity?.cancel();
    _presence?.cancel();
    unawaited(_events.close());
  }
}
