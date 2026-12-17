import '../../../core/network/dto/live_programming.dart';
import '../../../core/network/dto/dto.dart';
import '../../../core/network/json_utils.dart';

enum LiveConnection { connecting, connected, reconnecting, disconnected }

enum LiveCommentError {
  rateLimited,
  muted,
  filtered,
  notAllowed;

  static LiveCommentError fromCode(String code) => switch (code) {
    'RATE_LIMITED' => rateLimited,
    'MUTED' => muted,
    'FILTERED' => filtered,
    _ => notAllowed,
  };
}

typedef LiveCommentResult = ({bool ok, String? id, LiveCommentError? error});

typedef LiveComment = ({
  String id,
  String userId,
  String name,
  String? avatarUrl,
  bool isSeller,
  String text,
  DateTime? at,
});

typedef LiveGift = ({
  String id,
  String typeId,
  String name,
  String? imageUrl,
  String? animationUrl,
  int quantity,
  int coinsTotal,
  String userId,
  String senderName,
  String? avatarUrl,
});

/// Ícono local para mostrar cuando el regalo no tiene una imagen.
String liveGiftEmoji(String name) => switch (name.trim().toLowerCase()) {
  'rosa' => '🌹',
  'brillo' => '✨',
  'corazón' => '❤️',
  'estrella' => '⭐',
  'doble corazón' => '💕',
  'chispa' => '🎆',
  _ => '🎁',
};

Iterable<LiveComment> _recentComments(Object? raw, bool viewer) {
  if (raw is! List) return const [];
  final start = viewer && raw.length > 50 ? raw.length - 50 : 0;
  return raw.skip(start).map((item) => LiveRoomEvent._comment(asJson(item)));
}

sealed class LiveRoomEvent {
  const LiveRoomEvent();

  static LiveRoomEvent? decode(
    String event,
    Object? payload, {
    bool viewer = false,
  }) {
    final json = asJson(payload);
    return switch (event) {
      'live.state' => LiveSnapshot(
        asString(json['liveId']),
        asString(json['status']),
        asInt(json['viewerCount']),
        asInt(json['likesCount']),
        json['pinnedComment'] is Map
            ? _comment(asJson(json['pinnedComment']))
            : null,
        List.unmodifiable(_recentComments(json['lastComments'], viewer)),
        json['media'] is Map
            ? MediaTokenDto.fromJson(asJson(json['media']))
            : null,
        topLikersVisible: json['topLikersVisible'] == true,
        topLikers: TopLiker.listFromJson(json['topLikers']),
      ),
      'likers.top' when json['visible'] is bool => LiveTopLikers(
        asString(json['liveId']),
        json['visible'] == true,
        TopLiker.listFromJson(json['top']),
      ),
      'likers.visibility' when json['visible'] is bool =>
        LiveTopLikersVisibility(
          asString(json['liveId']),
          json['visible'] == true,
        ),
      'comment.new' => LiveCommentAdded(_comment(json)),
      'comment.deleted' => LiveCommentDeleted(asString(json['id'])),
      'comment.pinned' => LiveCommentPinned(
        json['comment'] is Map ? _comment(asJson(json['comment'])) : null,
      ),
      'like.burst' => LiveLikes(
        asInt(json['delta']),
        asInt(json['likesCount']),
      ),
      'viewers.update' => LiveViewers(asInt(json['viewerCount'])),
      'gift.sent' => LiveGiftSent(_gift(json)),
      'product.pinned' => LiveProductPinned(
        LiveProductDto.fromJson(asJson(json['product'])),
      ),
      'product.unpinned' => const LiveProductPinned(null),
      'catalog.updated' => _catalog(json),
      'product.stock' || 'live.product.stock' => LiveProductStock.fromDto(
        LiveProductStockDto.fromJson(json),
      ),
      'order.purchased' => LiveOrderPurchased(
        asString(json['productId']),
        asString(json['title']),
        asInt(json['quantity']),
      ),
      'moderation.muted' => LiveMuted(json['muted'] != false),
      'moderation.kicked' => const LiveKicked(),
      'live.ending' || 'live.ended' => LiveEnded(asString(json['reason'])),
      'error' => LiveRoomError(
        asString(json['code']),
        asStringOrNull(json['message']),
      ),
      _ => null,
    };
  }

  static LiveCatalogUpdated _catalog(Json json) {
    final products = asJsonList(json['products']);
    return LiveCatalogUpdated(
      List.unmodifiable(products.map(LiveProductDto.fromJson)),
      includesPinnedFlags: products.any(
        (product) => product.containsKey('pinned'),
      ),
    );
  }

  static LiveComment _comment(Json json) {
    final user = asJson(json['user']);
    return (
      id: asString(json['id']),
      userId: asString(user['userId']),
      name: asString(user['name']),
      avatarUrl: asStringOrNull(user['avatarUrl']),
      isSeller: asBool(user['isSeller']),
      text: asString(json['text']),
      at: asDate(json['at']),
    );
  }

  static LiveGift _gift(Json json) {
    final sender = asJson(json['sender']);
    return (
      id: asString(json['giftId']),
      typeId: asString(json['giftTypeId']),
      name: asString(json['name']),
      imageUrl: asStringOrNull(json['imageUrl']),
      animationUrl: asStringOrNull(json['animationUrl']),
      quantity: asInt(json['quantity']),
      coinsTotal: asInt(json['coinsTotal']),
      userId: asString(sender['userId']),
      senderName: asString(sender['displayName']),
      avatarUrl: asStringOrNull(sender['avatarUrl']),
    );
  }
}

class LiveSnapshot extends LiveRoomEvent {
  const LiveSnapshot(
    this.liveId,
    this.status,
    this.viewerCount,
    this.likesCount,
    this.pinnedComment,
    this.comments,
    this.media, {
    this.topLikersVisible = false,
    this.topLikers = const [],
  });
  final String liveId, status;
  final int viewerCount, likesCount;
  final LiveComment? pinnedComment;
  final List<LiveComment> comments;
  final MediaTokenDto? media;
  final bool topLikersVisible;
  final List<TopLiker> topLikers;
}

class LiveTopLikers extends LiveRoomEvent {
  const LiveTopLikers(this.liveId, this.visible, this.top);

  final String liveId;
  final bool visible;
  final List<TopLiker> top;
}

class LiveTopLikersVisibility extends LiveRoomEvent {
  const LiveTopLikersVisibility(this.liveId, this.visible);

  final String liveId;
  final bool visible;
}

class LiveConnectionChanged extends LiveRoomEvent {
  const LiveConnectionChanged(this.connection);
  final LiveConnection connection;
}

class LiveCommentAdded extends LiveRoomEvent {
  const LiveCommentAdded(this.comment);
  final LiveComment comment;
}

class LiveCommentDeleted extends LiveRoomEvent {
  const LiveCommentDeleted(this.id);
  final String id;
}

class LiveCommentPinned extends LiveRoomEvent {
  const LiveCommentPinned(this.comment);
  final LiveComment? comment;
}

class LiveLikes extends LiveRoomEvent {
  const LiveLikes(this.delta, this.likesCount);
  final int delta, likesCount;
}

class LiveViewers extends LiveRoomEvent {
  const LiveViewers(this.viewerCount);
  final int viewerCount;
}

class LiveGiftSent extends LiveRoomEvent {
  const LiveGiftSent(this.gift);
  final LiveGift gift;
}

class LiveProductPinned extends LiveRoomEvent {
  const LiveProductPinned(this.product);
  final LiveProductDto? product;
}

class LiveCatalogUpdated extends LiveRoomEvent {
  const LiveCatalogUpdated(this.products, {this.includesPinnedFlags = true});
  final bool includesPinnedFlags;
  final List<LiveProductDto> products;
}

class LiveProductStock extends LiveRoomEvent {
  const LiveProductStock(
    this.productId,
    this.stockAvailable, {
    this.liveId,
    this.reserved,
  });

  LiveProductStock.fromDto(LiveProductStockDto dto)
    : this(
        dto.productId,
        dto.stockAvailable,
        liveId: dto.liveId,
        reserved: dto.reserved,
      );

  final String? liveId;
  final int? reserved;
  final String productId;
  final int stockAvailable;
}

class LiveOrderPurchased extends LiveRoomEvent {
  const LiveOrderPurchased(this.productId, this.title, this.quantity);
  final String productId, title;
  final int quantity;
}

class LiveMuted extends LiveRoomEvent {
  const LiveMuted(this.muted);
  final bool muted;
}

class LiveKicked extends LiveRoomEvent {
  const LiveKicked();
}

class LiveEnded extends LiveRoomEvent {
  const LiveEnded(this.reason);
  final String reason;
}

class LiveRoomError extends LiveRoomEvent {
  const LiveRoomError(this.code, [this.message]);
  final String code;
  final String? message;
}
