// DTOs manuales de lives, monedas y microlive. Lives no está en el OpenAPI.

import '../json_utils.dart';
import 'dto.dart' show IdNameDto, storeCategoriesFromJson;

final class TopLiker {
  const TopLiker({
    required this.userId,
    required this.name,
    this.avatarUrl,
    required this.count,
  });

  final String userId;
  final String name;
  final String? avatarUrl;
  final int count;

  static TopLiker? fromJson(Object? value) {
    if (value is! Map) return null;
    final userId = value['userId'];
    final name = value['name'];
    final avatarUrl = value['avatarUrl'];
    final count = value['count'];
    if (userId is! String ||
        userId.trim().isEmpty ||
        name is! String ||
        name.trim().isEmpty ||
        (avatarUrl != null && avatarUrl is! String) ||
        count is! int ||
        count < 1) {
      return null;
    }
    final avatar = (avatarUrl as String?)?.trim();
    return TopLiker(
      userId: userId.trim(),
      name: name.trim(),
      avatarUrl: avatar == '' ? null : avatar,
      count: count,
    );
  }

  static List<TopLiker> listFromJson(Object? value) {
    if (value is! List) return const [];
    return List.unmodifiable(value.map(fromJson).whereType<TopLiker>().take(5));
  }

  Json toJson() => {
    'userId': userId,
    'name': name,
    'avatarUrl': avatarUrl,
    'count': count,
  };
}

class LiveStoreDto {
  const LiveStoreDto({
    required this.id,
    required this.storeName,
    this.logoUrl,
    this.city,
    this.bannerUrl,
    this.followersCount,
    this.categories = const [],
  });

  factory LiveStoreDto.fromJson(Json json) => LiveStoreDto(
    id: asString(json['id']),
    storeName: asString(json['storeName']),
    logoUrl: asStringOrNull(json['logoUrl']),
    bannerUrl: asStringOrNull(json['bannerUrl']),
    followersCount: asIntOrNull(json['followersCount']),
    categories: storeCategoriesFromJson(json),
    city: asStringOrNull(json['city']),
  );

  final String id;
  final String storeName;
  final String? logoUrl;
  final String? city;
  final String? bannerUrl;
  final int? followersCount;
  final List<IdNameDto> categories;

  Json toJson() => {
    'id': id,
    'storeName': storeName,
    'logoUrl': logoUrl,
    'city': city,
    'bannerUrl': bannerUrl,
    'followersCount': followersCount,
    'categories': [for (final c in categories) c.toJson()],
  };
}

class LiveCategoryDto {
  const LiveCategoryDto({required this.id, required this.name});

  factory LiveCategoryDto.fromJson(Json json) =>
      LiveCategoryDto(id: asString(json['id']), name: asString(json['name']));

  final String id;
  final String name;

  Json toJson() => {'id': id, 'name': name};
}

/// El estado puede ser LIVE, SCHEDULED, ENDED o CANCELLED.
class LiveDto {
  const LiveDto({
    required this.id,
    required this.title,
    this.description,
    this.coverUrl,
    required this.tags,
    required this.status,
    this.scheduledAt,
    this.startedAt,
    this.endedAt,
    required this.viewerCount,
    required this.likesCount,
    required this.productsCount,
    this.replayUrl,
    required this.store,
    this.category,
    this.matchedInterests,
    this.reason,
    this.scheduleId,
    this.isFollowing = false,
    this.isReminded = false,
  });

  LiveDto.fromJson(Json json)
    : id = asString(json['id']),
      title = asString(json['title']),
      description = asStringOrNull(json['description']),
      coverUrl = asStringOrNull(json['coverUrl']),
      tags = asStringList(json['tags']),
      status = asString(json['status']),
      scheduledAt = asDate(json['scheduledAt']),
      startedAt = asDate(json['startedAt']),
      endedAt = asDate(json['endedAt']),
      viewerCount = asInt(json['viewerCount']),
      likesCount = asInt(json['likesCount']),
      productsCount = asInt(json['productsCount']),
      replayUrl = asStringOrNull(json['replayUrl']),
      store = LiveStoreDto.fromJson(asJson(json['store'])),
      category = json['category'] is Map
          ? LiveCategoryDto.fromJson(asJson(json['category']))
          : null,
      reason = asStringOrNull(json['reason']),
      scheduleId = asStringOrNull(json['scheduleId']),
      isFollowing = asBool(json['isFollowing']),
      isReminded = asBool(json['isReminded']),
      matchedInterests = json['matchedInterests'] == null
          ? null
          : asBool(json['matchedInterests']);

  final String id;
  final String title;
  final String? description;
  final String? coverUrl;
  final List<String> tags;
  final String status;
  final DateTime? scheduledAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final int viewerCount;
  final int likesCount;
  final int productsCount;
  final String? replayUrl;
  final LiveStoreDto store;
  final LiveCategoryDto? category;
  final bool? matchedInterests;
  final String? reason;
  final String? scheduleId;
  final bool isFollowing;
  final bool isReminded;

  Json toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'coverUrl': coverUrl,
    'tags': tags,
    'status': status,
    'scheduledAt': scheduledAt?.toUtc().toIso8601String(),
    'startedAt': startedAt?.toUtc().toIso8601String(),
    'endedAt': endedAt?.toUtc().toIso8601String(),
    'viewerCount': viewerCount,
    'likesCount': likesCount,
    'productsCount': productsCount,
    'replayUrl': replayUrl,
    'store': store.toJson(),
    'category': category?.toJson(),
    'reason': reason,
    'scheduleId': scheduleId,
    'isFollowing': isFollowing,
    'isReminded': isReminded,
    if (matchedInterests != null) 'matchedInterests': matchedInterests,
  };
}

class LiveProductDto {
  const LiveProductDto({
    required this.productId,
    required this.title,
    this.imageUrl,
    required this.price,
    this.livePrice,
    required this.currentPrice,
    required this.stockAvailable,
    this.stockReserved = 0,
    this.isReserved = false,
    required this.purchasable,
    required this.sizes,
    required this.pinned,
    required this.sortOrder,
  });

  factory LiveProductDto.fromJson(Json json) => LiveProductDto(
    productId: asString(json['productId']),
    title: asString(json['title']),
    imageUrl: asStringOrNull(json['imageUrl']),
    price: asDouble(json['price']),
    livePrice: json['livePrice'] == null ? null : asDouble(json['livePrice']),
    currentPrice: asDouble(json['currentPrice']),
    stockReserved: asInt(json['stockReserved']),
    isReserved: asBool(json['isReserved']),
    stockAvailable: asInt(json['stockAvailable']),
    purchasable: asBool(json['purchasable']),
    sizes: asStringList(json['sizes']),
    pinned: asBool(json['pinned']),
    sortOrder: asInt(json['sortOrder']),
  );

  final String productId;
  final String title;
  final String? imageUrl;
  final double price;
  final double? livePrice;
  final double currentPrice;
  final int stockAvailable;
  final int stockReserved;
  final bool isReserved;
  final bool purchasable;
  final List<String> sizes;
  final bool pinned;
  final int sortOrder;

  Json toJson() => {
    'productId': productId,
    'title': title,
    'imageUrl': imageUrl,
    'price': price.toString(),
    'livePrice': livePrice?.toString(),
    'currentPrice': currentPrice.toString(),
    'stockAvailable': stockAvailable,
    'stockReserved': stockReserved,
    'isReserved': isReserved,
    'purchasable': purchasable,
    'sizes': sizes,
    'pinned': pinned,
    'sortOrder': sortOrder,
  };
}

class LiveDetailDto extends LiveDto {
  const LiveDetailDto({
    required super.id,
    required super.title,
    super.description,
    super.coverUrl,
    required super.tags,
    required super.status,
    super.scheduledAt,
    super.startedAt,
    super.endedAt,
    required super.viewerCount,
    required super.likesCount,
    required super.productsCount,
    super.replayUrl,
    required super.store,
    super.category,
    super.matchedInterests,
    super.reason,
    super.scheduleId,
    super.isReminded,
    super.isFollowing,
    required this.isOwner,
    this.roomId,
    this.playbackUrl,
    required this.peakViewers,
    required this.totalViewers,
    required this.commentsCount,
    this.endedReason,
    this.giftsCoins,
    required this.products,
    this.topLikers = const [],
  });

  LiveDetailDto.fromJson(super.json)
    : isOwner = asBool(json['isOwner']),
      roomId = asStringOrNull(json['roomId']),
      playbackUrl = asStringOrNull(json['playbackUrl']),
      peakViewers = asInt(json['peakViewers']),
      totalViewers = asInt(json['totalViewers']),
      commentsCount = asInt(json['commentsCount']),
      endedReason = asStringOrNull(json['endedReason']),
      giftsCoins = json['giftsCoins'] == null
          ? null
          : asInt(json['giftsCoins']),
      topLikers = TopLiker.listFromJson(json['topLikers']),
      products = asJsonList(
        json['products'],
      ).map(LiveProductDto.fromJson).toList(),
      super.fromJson();

  final bool isOwner;
  final String? roomId;
  final String? playbackUrl;
  final int peakViewers;
  final int totalViewers;
  final int commentsCount;
  final String? endedReason;
  final int? giftsCoins;
  final List<LiveProductDto> products;
  final List<TopLiker> topLikers;

  /// El servidor marca el producto fijado dentro del catálogo.
  LiveProductDto? get pinnedProduct {
    for (final product in products) {
      if (product.pinned) return product;
    }
    return null;
  }

  @override
  Json toJson() => {
    ...super.toJson(),
    'isOwner': isOwner,
    'roomId': roomId,
    'playbackUrl': playbackUrl,
    'peakViewers': peakViewers,
    'totalViewers': totalViewers,
    'commentsCount': commentsCount,
    'endedReason': endedReason,
    if (giftsCoins != null) 'giftsCoins': giftsCoins,
    if (topLikers.isNotEmpty)
      'topLikers': topLikers.map((liker) => liker.toJson()).toList(),
    'products': products.map((item) => item.toJson()).toList(),
  };
}

class LivePageMetaDto {
  const LivePageMetaDto({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory LivePageMetaDto.fromJson(Json json) => LivePageMetaDto(
    total: asInt(json['total']),
    page: asInt(json['page']),
    limit: asInt(json['limit']),
    totalPages: asInt(json['totalPages']),
  );

  final int total;
  final int page;
  final int limit;
  final int totalPages;

  Json toJson() => {
    'total': total,
    'page': page,
    'limit': limit,
    'totalPages': totalPages,
  };
}

class LiveListDto {
  const LiveListDto({required this.data, required this.meta});

  factory LiveListDto.fromJson(Json json) => LiveListDto(
    data: asJsonList(json['data']).map(LiveDto.fromJson).toList(),
    meta: LivePageMetaDto.fromJson(asJson(json['meta'])),
  );

  final List<LiveDto> data;
  final LivePageMetaDto meta;

  Json toJson() => {
    'data': data.map((item) => item.toJson()).toList(),
    'meta': meta.toJson(),
  };
}

class RecommendedLivesDto {
  const RecommendedLivesDto({required this.data, required this.personalized});

  factory RecommendedLivesDto.fromJson(Json json) => RecommendedLivesDto(
    data: asJsonList(json['data']).map(LiveDto.fromJson).toList(),
    personalized: asBool(json['personalized']),
  );

  final List<LiveDto> data;
  final bool personalized;

  Json toJson() => {
    'data': data.map((item) => item.toJson()).toList(),
    'personalized': personalized,
  };
}

class LiveJoinDto {
  const LiveJoinDto({
    required this.liveId,
    required this.roomId,
    this.playbackUrl,
    this.wsUrl,
    required this.token,
    this.tokenExpiresAt,
    required this.canInteract,
  });

  factory LiveJoinDto.fromJson(Json json) => LiveJoinDto(
    liveId: asString(json['liveId']),
    roomId: asString(json['roomId']),
    playbackUrl: asStringOrNull(json['playbackUrl']),
    wsUrl: asStringOrNull(json['wsUrl']),
    token: asString(json['token']),
    tokenExpiresAt: asDate(json['tokenExpiresAt']),
    canInteract: asBool(json['canInteract']),
  );

  final String liveId;
  final String roomId;
  final String? playbackUrl;
  final String? wsUrl;
  final String token;
  final DateTime? tokenExpiresAt;
  final bool canInteract;

  Json toJson() => {
    'liveId': liveId,
    'roomId': roomId,
    'playbackUrl': playbackUrl,
    'wsUrl': wsUrl,
    'token': token,
    'tokenExpiresAt': tokenExpiresAt?.toUtc().toIso8601String(),
    'canInteract': canInteract,
  };
}

class LivePublishDto {
  const LivePublishDto({
    this.ingestUrl,
    this.streamKey,
    this.wsUrl,
    required this.token,
    this.tokenExpiresAt,
  });

  factory LivePublishDto.fromJson(Json json) => LivePublishDto(
    ingestUrl: asStringOrNull(json['ingestUrl']),
    streamKey: asStringOrNull(json['streamKey']),
    wsUrl: asStringOrNull(json['wsUrl']),
    token: asString(json['token']),
    tokenExpiresAt: asDate(json['tokenExpiresAt']),
  );

  final String? ingestUrl;
  final String? streamKey;
  final String? wsUrl;
  final String token;
  final DateTime? tokenExpiresAt;

  Json toJson() => {
    'ingestUrl': ingestUrl,
    'streamKey': streamKey,
    'wsUrl': wsUrl,
    'token': token,
    'tokenExpiresAt': tokenExpiresAt?.toUtc().toIso8601String(),
  };
}

class LiveStartDto {
  const LiveStartDto({required this.live, required this.publish});

  factory LiveStartDto.fromJson(Json json) => LiveStartDto(
    live: LiveDetailDto.fromJson(asJson(json['live'])),
    publish: LivePublishDto.fromJson(asJson(json['publish'])),
  );

  final LiveDetailDto live;
  final LivePublishDto publish;

  Json toJson() => {'live': live.toJson(), 'publish': publish.toJson()};
}

class GiftTypeDto {
  const GiftTypeDto({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.animationUrl,
    required this.coins,
    this.platformPercentage,
    this.isActive,
    this.sortOrder,
    this.valueBs,
    this.platformBs,
    this.sellerBs,
  });

  factory GiftTypeDto.fromJson(Json json) => GiftTypeDto(
    id: asString(json['id']),
    name: asString(json['name']),
    imageUrl: asString(json['imageUrl']),
    animationUrl: asStringOrNull(json['animationUrl']),
    coins: asInt(json['coins']),
    platformPercentage: json['platformPercentage'] == null
        ? null
        : asDouble(json['platformPercentage']),
    isActive: json['isActive'] == null ? null : asBool(json['isActive']),
    sortOrder: json['sortOrder'] == null ? null : asInt(json['sortOrder']),
    valueBs: json['valueBs'] == null ? null : asDouble(json['valueBs']),
    platformBs: json['platformBs'] == null
        ? null
        : asDouble(json['platformBs']),
    sellerBs: json['sellerBs'] == null ? null : asDouble(json['sellerBs']),
  );

  final String id;
  final String name;
  final String imageUrl;
  final String? animationUrl;
  final int coins;
  final double? platformPercentage;
  final bool? isActive;
  final int? sortOrder;
  final double? valueBs;
  final double? platformBs;
  final double? sellerBs;

  Json toJson() => {
    'id': id,
    'name': name,
    'imageUrl': imageUrl,
    'animationUrl': animationUrl,
    'coins': coins,
    if (platformPercentage != null)
      'platformPercentage': platformPercentage?.toString(),
    if (isActive != null) 'isActive': isActive,
    if (sortOrder != null) 'sortOrder': sortOrder,
    if (valueBs != null) 'valueBs': valueBs?.toString(),
    if (platformBs != null) 'platformBs': platformBs?.toString(),
    if (sellerBs != null) 'sellerBs': sellerBs?.toString(),
  };
}

class GiftsCatalogDto {
  const GiftsCatalogDto({required this.coinValueBs, required this.data});

  factory GiftsCatalogDto.fromJson(Json json) => GiftsCatalogDto(
    coinValueBs: asDouble(json['coinValueBs']),
    data: asJsonList(json['data']).map(GiftTypeDto.fromJson).toList(),
  );

  final double coinValueBs;
  final List<GiftTypeDto> data;

  Json toJson() => {
    'coinValueBs': coinValueBs,
    'data': data.map((item) => item.toJson()).toList(),
  };
}

class SendGiftDto {
  const SendGiftDto({
    required this.giftTypeId,
    this.quantity,
    required this.clientRequestId,
  });

  factory SendGiftDto.fromJson(Json json) => SendGiftDto(
    giftTypeId: asString(json['giftTypeId']),
    quantity: json['quantity'] == null ? null : asInt(json['quantity']),
    clientRequestId: asString(json['clientRequestId']),
  );

  final String giftTypeId;
  final int? quantity;
  final String clientRequestId;

  Json toJson() => {
    'giftTypeId': giftTypeId,
    if (quantity != null) 'quantity': quantity,
    'clientRequestId': clientRequestId,
  };
}

class SendGiftResponseDto {
  const SendGiftResponseDto({
    required this.giftId,
    required this.liveId,
    required this.quantity,
    required this.coinsTotal,
    required this.clientRequestId,
    this.createdAt,
    this.balance,
    required this.duplicate,
  });

  factory SendGiftResponseDto.fromJson(Json json) => SendGiftResponseDto(
    giftId: asString(json['giftId']),
    liveId: asString(json['liveId']),
    quantity: asInt(json['quantity']),
    coinsTotal: asInt(json['coinsTotal']),
    clientRequestId: asString(json['clientRequestId']),
    createdAt: asDate(json['createdAt']),
    balance: json['balance'] == null ? null : asInt(json['balance']),
    duplicate: asBool(json['duplicate']),
  );

  final String giftId;
  final String liveId;
  final int quantity;
  final int coinsTotal;
  final String clientRequestId;
  final DateTime? createdAt;
  final int? balance;
  final bool duplicate;

  Json toJson() => {
    'giftId': giftId,
    'liveId': liveId,
    'quantity': quantity,
    'coinsTotal': coinsTotal,
    'clientRequestId': clientRequestId,
    'createdAt': createdAt?.toUtc().toIso8601String(),
    'balance': balance,
    'duplicate': duplicate,
  };
}

class CoinPackageDto {
  const CoinPackageDto({
    required this.id,
    required this.name,
    required this.coins,
    required this.bonusCoins,
    required this.totalCoins,
    required this.price,
    required this.isActive,
    required this.sortOrder,
  });

  factory CoinPackageDto.fromJson(Json json) => CoinPackageDto(
    id: asString(json['id']),
    name: asString(json['name']),
    coins: asInt(json['coins']),
    bonusCoins: asInt(json['bonusCoins']),
    totalCoins: asInt(json['totalCoins']),
    price: asDouble(json['price']),
    isActive: asBool(json['isActive']),
    sortOrder: asInt(json['sortOrder']),
  );

  final String id;
  final String name;
  final int coins;
  final int bonusCoins;
  final int totalCoins;
  final double price;
  final bool isActive;
  final int sortOrder;

  Json toJson() => {
    'id': id,
    'name': name,
    'coins': coins,
    'bonusCoins': bonusCoins,
    'totalCoins': totalCoins,
    'price': price.toString(),
    'isActive': isActive,
    'sortOrder': sortOrder,
  };
}

class PendingCoinPurchaseDto {
  const PendingCoinPurchaseDto({
    required this.id,
    this.coins,
    required this.totalAmount,
    this.qrExpiresAt,
  });

  factory PendingCoinPurchaseDto.fromJson(Json json) => PendingCoinPurchaseDto(
    id: asString(json['id']),
    coins: json['coins'] == null ? null : asInt(json['coins']),
    totalAmount: asDouble(json['totalAmount']),
    qrExpiresAt: asDate(json['qrExpiresAt']),
  );

  final String id;
  final int? coins;
  final double totalAmount;
  final DateTime? qrExpiresAt;

  Json toJson() => {
    'id': id,
    'coins': coins,
    'totalAmount': totalAmount.toString(),
    'qrExpiresAt': qrExpiresAt?.toUtc().toIso8601String(),
  };
}

class CoinWalletDto {
  const CoinWalletDto({required this.balance, required this.pendingPurchases});

  factory CoinWalletDto.fromJson(Json json) => CoinWalletDto(
    balance: asInt(json['balance']),
    pendingPurchases: asJsonList(
      json['pendingPurchases'],
    ).map(PendingCoinPurchaseDto.fromJson).toList(),
  );

  final int balance;
  final List<PendingCoinPurchaseDto> pendingPurchases;

  Json toJson() => {
    'balance': balance,
    'pendingPurchases': pendingPurchases.map((item) => item.toJson()).toList(),
  };
}

class CoinHistoryGiftDto {
  const CoinHistoryGiftDto({
    required this.liveId,
    required this.liveTitle,
    required this.name,
    required this.imageUrl,
    required this.quantity,
  });

  factory CoinHistoryGiftDto.fromJson(Json json) => CoinHistoryGiftDto(
    liveId: asString(json['liveId']),
    liveTitle: asString(json['liveTitle']),
    name: asString(json['name']),
    imageUrl: asString(json['imageUrl']),
    quantity: asInt(json['quantity']),
  );

  final String liveId;
  final String liveTitle;
  final String name;
  final String imageUrl;
  final int quantity;

  Json toJson() => {
    'liveId': liveId,
    'liveTitle': liveTitle,
    'name': name,
    'imageUrl': imageUrl,
    'quantity': quantity,
  };
}

class CoinHistoryItemDto {
  const CoinHistoryItemDto({
    required this.id,
    required this.type,
    required this.coins,
    required this.balanceAfter,
    this.note,
    this.createdAt,
    this.gift,
  });

  factory CoinHistoryItemDto.fromJson(Json json) => CoinHistoryItemDto(
    id: asString(json['id']),
    type: asString(json['type']),
    coins: asInt(json['coins']),
    balanceAfter: asInt(json['balanceAfter']),
    note: asStringOrNull(json['note']),
    createdAt: asDate(json['createdAt']),
    gift: json['gift'] is Map
        ? CoinHistoryGiftDto.fromJson(asJson(json['gift']))
        : null,
  );

  final String id;
  final String type;
  final int coins;
  final int balanceAfter;
  final String? note;
  final DateTime? createdAt;
  final CoinHistoryGiftDto? gift;

  Json toJson() => {
    'id': id,
    'type': type,
    'coins': coins,
    'balanceAfter': balanceAfter,
    'note': note,
    'createdAt': createdAt?.toUtc().toIso8601String(),
    'gift': gift?.toJson(),
  };
}

class CoinHistoryDto {
  const CoinHistoryDto({required this.data, required this.meta});

  factory CoinHistoryDto.fromJson(Json json) => CoinHistoryDto(
    data: asJsonList(json['data']).map(CoinHistoryItemDto.fromJson).toList(),
    meta: LivePageMetaDto.fromJson(asJson(json['meta'])),
  );

  final List<CoinHistoryItemDto> data;
  final LivePageMetaDto meta;

  Json toJson() => {
    'data': data.map((item) => item.toJson()).toList(),
    'meta': meta.toJson(),
  };
}

/// Datos del QR de recarga y monedas congeladas al emitir el pago.
class CoinPurchasePaymentDto {
  const CoinPurchasePaymentDto({
    required this.id,
    required this.status,
    required this.totalAmount,
    this.qrCodeUrl,
    this.qrExpiresAt,
    this.coins,
  });

  factory CoinPurchasePaymentDto.fromJson(Json json) => CoinPurchasePaymentDto(
    id: asString(json['id']),
    status: asString(json['status']),
    totalAmount: asDouble(json['totalAmount']),
    qrCodeUrl: asStringOrNull(json['qrCodeUrl']),
    qrExpiresAt: asDate(json['qrExpiresAt']),
    coins: json['coins'] == null ? null : asInt(json['coins']),
  );

  final String id;
  final String status;
  final double totalAmount;
  final String? qrCodeUrl;
  final DateTime? qrExpiresAt;
  final int? coins;

  Json toJson() => {
    'id': id,
    'status': status,
    'totalAmount': totalAmount.toString(),
    'qrCodeUrl': qrCodeUrl,
    'qrExpiresAt': qrExpiresAt?.toUtc().toIso8601String(),
    'coins': coins,
  };
}

class CoinPurchaseResponseDto {
  const CoinPurchaseResponseDto({
    required this.message,
    required this.package,
    required this.payment,
  });

  factory CoinPurchaseResponseDto.fromJson(Json json) =>
      CoinPurchaseResponseDto(
        message: asString(json['message']),
        package: CoinPackageDto.fromJson(asJson(json['package'])),
        payment: CoinPurchasePaymentDto.fromJson(asJson(json['payment'])),
      );

  final String message;
  final CoinPackageDto package;
  final CoinPurchasePaymentDto payment;

  Json toJson() => {
    'message': message,
    'package': package.toJson(),
    'payment': payment.toJson(),
  };
}

class GiftPayoutDto {
  const GiftPayoutDto({
    required this.id,
    required this.amount,
    required this.status,
    this.failureReason,
    this.paidAt,
    this.createdAt,
    this.periodStart,
    this.periodEnd,
    this.store,
    this.attempt,
    this.gifts,
  });

  factory GiftPayoutDto.fromJson(Json json) => GiftPayoutDto(
    id: asString(json['id']),
    amount: asDouble(json['amount']),
    status: asString(json['status']),
    failureReason: asStringOrNull(json['failureReason']),
    paidAt: asDate(json['paidAt']),
    createdAt: asDate(json['createdAt']),
    periodStart: asDate(json['periodStart']),
    periodEnd: asDate(json['periodEnd']),
    store: json['store'] is Map
        ? GiftPayoutStoreDto.fromJson(asJson(json['store']))
        : null,
    attempt: json['attempt'] == null ? null : asInt(json['attempt']),
    gifts: json['gifts'] == null ? null : asInt(json['gifts']),
  );

  final String id;
  final double amount;
  final String status;
  final String? failureReason;
  final DateTime? paidAt;
  final DateTime? createdAt;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final GiftPayoutStoreDto? store;
  final int? attempt;
  final int? gifts;

  Json toJson() => {
    'id': id,
    'amount': amount.toString(),
    'status': status,
    'failureReason': failureReason,
    'paidAt': paidAt?.toUtc().toIso8601String(),
    'createdAt': createdAt?.toUtc().toIso8601String(),
    if (periodStart != null)
      'periodStart': periodStart?.toUtc().toIso8601String(),
    if (periodEnd != null) 'periodEnd': periodEnd?.toUtc().toIso8601String(),
    if (store != null) 'store': store?.toJson(),
    if (attempt != null) 'attempt': attempt,
    if (gifts != null) 'gifts': gifts,
  };
}

class GiftPayoutStoreDto {
  const GiftPayoutStoreDto({required this.id, required this.storeName});

  factory GiftPayoutStoreDto.fromJson(Json json) => GiftPayoutStoreDto(
    id: asString(json['id']),
    storeName: asString(json['storeName']),
  );

  final String id;
  final String storeName;

  Json toJson() => {'id': id, 'storeName': storeName};
}

class PendingLiveEarningsDto {
  const PendingLiveEarningsDto({
    required this.amount,
    required this.coins,
    required this.gifts,
  });

  factory PendingLiveEarningsDto.fromJson(Json json) => PendingLiveEarningsDto(
    amount: asDouble(json['amount']),
    coins: asInt(json['coins']),
    gifts: asInt(json['gifts']),
  );

  final double amount;
  final int coins;
  final int gifts;

  Json toJson() => {
    'amount': amount.toString(),
    'coins': coins,
    'gifts': gifts,
  };
}

class LiveEarningsBreakdownDto {
  const LiveEarningsBreakdownDto({
    required this.liveId, required this.title,
    required this.grossBs, required this.platformBs, required this.netBs,
  });
  factory LiveEarningsBreakdownDto.fromJson(Json json) => LiveEarningsBreakdownDto(
    liveId: asString(json['liveId']), title: asString(json['title']),
    grossBs: asDouble(json['grossBs']), platformBs: asDouble(json['platformBs']),
    netBs: asDouble(json['netBs']),
  );
  final String liveId, title;
  final double grossBs, platformBs, netBs;
  Json toJson() => {
    'liveId': liveId, 'title': title, 'grossBs': grossBs.toString(),
    'platformBs': platformBs.toString(), 'netBs': netBs.toString(),
  };
}

class LiveEarningsDto {
  const LiveEarningsDto({
    required this.pending,
    required this.processing,
    required this.failed,
    required this.paid,
    required this.holdHours,
    required this.minimumBs,
    required this.payouts,
    required this.available,
    required this.canWithdraw,
    required this.missingBs,
    required this.byLive,
  });

  factory LiveEarningsDto.fromJson(Json json) => LiveEarningsDto(
    pending: PendingLiveEarningsDto.fromJson(asJson(json['pending'])),
    processing: asDouble(json['processing']),
    failed: asDouble(json['failed']),
    paid: asDouble(json['paid']),
    holdHours: asInt(json['holdHours']),
    available: asDouble(json['available']),
    canWithdraw: json['canWithdraw'] == true,
    missingBs: asDouble(json['missingBs']),
    byLive: asJsonList(json['byLive']).map(LiveEarningsBreakdownDto.fromJson).toList(),
    minimumBs: asDouble(json['minimumBs'] ?? 1000),
    payouts: asJsonList(json['payouts']).map(GiftPayoutDto.fromJson).toList(),
  );

  final PendingLiveEarningsDto pending;
  final double processing;
  final double failed;
  final double paid;
  final int holdHours;
  final double available, missingBs;
  final bool canWithdraw;
  final List<LiveEarningsBreakdownDto> byLive;
  final double minimumBs;
  final List<GiftPayoutDto> payouts;

  Json toJson() => {
    'pending': pending.toJson(),
    'processing': processing.toString(),
    'failed': failed.toString(),
    'paid': paid.toString(),
    'holdHours': holdHours,
    'available': available.toString(),
    'canWithdraw': canWithdraw,
    'missingBs': missingBs.toString(),
    'byLive': byLive.map((item) => item.toJson()).toList(),
    'minimumBs': minimumBs,
    'payouts': payouts.map((item) => item.toJson()).toList(),
  };
}

class GiftSummarySenderDto {
  const GiftSummarySenderDto({
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    required this.coins,
  });

  factory GiftSummarySenderDto.fromJson(Json json) => GiftSummarySenderDto(
    userId: asString(json['userId']),
    displayName: asString(json['displayName']),
    avatarUrl: asStringOrNull(json['avatarUrl']),
    coins: asInt(json['coins']),
  );

  final String userId;
  final String displayName;
  final String? avatarUrl;
  final int coins;

  Json toJson() => {
    'userId': userId,
    'displayName': displayName,
    'avatarUrl': avatarUrl,
    'coins': coins,
  };
}

class GiftSummaryDto {
  const GiftSummaryDto({
    required this.gifts,
    required this.coins,
    required this.sellerAmount,
    required this.topSenders,
  });

  factory GiftSummaryDto.fromJson(Json json) => GiftSummaryDto(
    gifts: asInt(json['gifts']),
    coins: asInt(json['coins']),
    sellerAmount: asDouble(json['sellerAmount']),
    topSenders: asJsonList(
      json['topSenders'],
    ).map(GiftSummarySenderDto.fromJson).toList(),
  );

  final int gifts;
  final int coins;
  final double sellerAmount;
  final List<GiftSummarySenderDto> topSenders;

  Json toJson() => {
    'gifts': gifts,
    'coins': coins,
    'sellerAmount': sellerAmount.toString(),
    'topSenders': topSenders.map((item) => item.toJson()).toList(),
  };
}

class CreateLiveDto {
  const CreateLiveDto({
    required this.title,
    this.description,
    this.coverUrl,
    this.categoryId,
    this.tags,
    this.scheduledAt,
    this.productIds,
  });

  factory CreateLiveDto.fromJson(Json json) => CreateLiveDto(
    title: asString(json['title']),
    description: asStringOrNull(json['description']),
    coverUrl: asStringOrNull(json['coverUrl']),
    categoryId: asStringOrNull(json['categoryId']),
    tags: json['tags'] == null ? null : asStringList(json['tags']),
    scheduledAt: asDate(json['scheduledAt']),
    productIds: json['productIds'] == null
        ? null
        : asStringList(json['productIds']),
  );

  final String title;
  final String? description;
  final String? coverUrl;
  final String? categoryId;
  final List<String>? tags;
  final DateTime? scheduledAt;
  final List<String>? productIds;

  Json toJson() => {
    'title': title,
    if (description != null) 'description': description,
    if (coverUrl != null) 'coverUrl': coverUrl,
    if (categoryId != null) 'categoryId': categoryId,
    if (tags != null) 'tags': tags,
    if (scheduledAt != null)
      'scheduledAt': scheduledAt?.toUtc().toIso8601String(),
    if (productIds != null) 'productIds': productIds,
  };
}

/// Usa [nullFields] para enviar null explícito en `description`, `coverUrl`, `categoryId`, `scheduledAt`.
class UpdateLiveDto {
  const UpdateLiveDto({
    this.title,
    this.description,
    this.coverUrl,
    this.categoryId,
    this.tags,
    this.scheduledAt,
    this.nullFields = const {},
  });

  factory UpdateLiveDto.fromJson(Json json) => UpdateLiveDto(
    title: asStringOrNull(json['title']),
    description: asStringOrNull(json['description']),
    coverUrl: asStringOrNull(json['coverUrl']),
    categoryId: asStringOrNull(json['categoryId']),
    tags: json['tags'] == null ? null : asStringList(json['tags']),
    scheduledAt: asDate(json['scheduledAt']),
    nullFields: {
      if (json.containsKey('description') && json['description'] == null)
        'description',
      if (json.containsKey('coverUrl') && json['coverUrl'] == null) 'coverUrl',
      if (json.containsKey('categoryId') && json['categoryId'] == null)
        'categoryId',
      if (json.containsKey('scheduledAt') && json['scheduledAt'] == null)
        'scheduledAt',
    },
  );

  final String? title;
  final String? description;
  final String? coverUrl;
  final String? categoryId;
  final List<String>? tags;
  final DateTime? scheduledAt;
  final Set<String> nullFields;

  Json toJson() => {
    if (title != null) 'title': title,
    if (description != null)
      'description': description
    else if (nullFields.contains('description'))
      'description': null,
    if (coverUrl != null)
      'coverUrl': coverUrl
    else if (nullFields.contains('coverUrl'))
      'coverUrl': null,
    if (categoryId != null)
      'categoryId': categoryId
    else if (nullFields.contains('categoryId'))
      'categoryId': null,
    if (tags != null) 'tags': tags,
    if (scheduledAt != null)
      'scheduledAt': scheduledAt?.toUtc().toIso8601String()
    else if (nullFields.contains('scheduledAt'))
      'scheduledAt': null,
  };
}

/// Usa [nullFields] para enviar null explícito en `livePrice`.
class LiveCatalogItemDto {
  const LiveCatalogItemDto({
    required this.productId,
    this.livePrice,
    this.sortOrder,
    this.nullFields = const {},
  });

  factory LiveCatalogItemDto.fromJson(Json json) => LiveCatalogItemDto(
    productId: asString(json['productId']),
    livePrice: json['livePrice'] == null ? null : asDouble(json['livePrice']),
    sortOrder: json['sortOrder'] == null ? null : asInt(json['sortOrder']),
    nullFields: {
      if (json.containsKey('livePrice') && json['livePrice'] == null)
        'livePrice',
    },
  );

  final String productId;
  final double? livePrice;
  final int? sortOrder;
  final Set<String> nullFields;

  Json toJson() => {
    'productId': productId,
    if (livePrice != null)
      'livePrice': livePrice
    else if (nullFields.contains('livePrice'))
      'livePrice': null,
    if (sortOrder != null) 'sortOrder': sortOrder,
  };
}

class SetLiveCatalogDto {
  const SetLiveCatalogDto({required this.items});

  factory SetLiveCatalogDto.fromJson(Json json) => SetLiveCatalogDto(
    items: asJsonList(json['items']).map(LiveCatalogItemDto.fromJson).toList(),
  );

  final List<LiveCatalogItemDto> items;

  Json toJson() => {'items': items.map((item) => item.toJson()).toList()};
}

class PinLiveProductDto {
  const PinLiveProductDto({this.productId});

  factory PinLiveProductDto.fromJson(Json json) =>
      PinLiveProductDto(productId: asStringOrNull(json['productId']));

  final String? productId;

  Json toJson() => {'productId': productId};
}

class EndLiveDto {
  const EndLiveDto({this.reason});

  factory EndLiveDto.fromJson(Json json) =>
      EndLiveDto(reason: asStringOrNull(json['reason']));

  final String? reason;

  Json toJson() => {if (reason != null) 'reason': reason};
}

class ModerateLiveDto {
  const ModerateLiveDto({required this.userId, required this.action});

  factory ModerateLiveDto.fromJson(Json json) => ModerateLiveDto(
    userId: asString(json['userId']),
    action: asString(json['action']),
  );

  final String userId;
  final String action;

  Json toJson() => {'userId': userId, 'action': action};
}

class ListLivesQueryDto {
  final String? scope;
  const ListLivesQueryDto({
    this.scope,
    this.status,
    this.categoryId,
    this.sellerId,
    this.q,
    this.page,
    this.limit,
  });

  factory ListLivesQueryDto.fromJson(Json json) => ListLivesQueryDto(
    scope: asStringOrNull(json['scope']),
    status: asStringOrNull(json['status']),
    categoryId: asStringOrNull(json['categoryId']),
    sellerId: asStringOrNull(json['sellerId']),
    q: asStringOrNull(json['q']),
    page: json['page'] == null ? null : asInt(json['page']),
    limit: json['limit'] == null ? null : asInt(json['limit']),
  );

  final String? status;
  final String? categoryId;
  final String? sellerId;
  final String? q;
  final int? page;
  final int? limit;

  Json toJson() => {
    if (scope != null) 'scope': scope,
    if (status != null) 'status': status,
    if (categoryId != null) 'categoryId': categoryId,
    if (sellerId != null) 'sellerId': sellerId,
    if (q != null) 'q': q,
    if (page != null) 'page': page,
    if (limit != null) 'limit': limit,
  };
}

class RecommendedLivesQueryDto {
  const RecommendedLivesQueryDto({this.interests, this.limit, this.section});

  final String? section;

  factory RecommendedLivesQueryDto.fromJson(Json json) =>
      RecommendedLivesQueryDto(
        section: asStringOrNull(json['section']),
        interests: asStringOrNull(json['interests']),
        limit: json['limit'] == null ? null : asInt(json['limit']),
      );

  final String? interests;
  final int? limit;

  Json toJson() => {
    if (section != null) 'section': section,
    if (interests != null) 'interests': interests,
    if (limit != null) 'limit': limit,
  };
}

class PurchaseCoinsDto {
  const PurchaseCoinsDto({required this.packageId});

  factory PurchaseCoinsDto.fromJson(Json json) =>
      PurchaseCoinsDto(packageId: asString(json['packageId']));

  final String packageId;

  Json toJson() => {'packageId': packageId};
}

class CoinHistoryQueryDto {
  const CoinHistoryQueryDto({this.page, this.limit});

  factory CoinHistoryQueryDto.fromJson(Json json) => CoinHistoryQueryDto(
    page: json['page'] == null ? null : asInt(json['page']),
    limit: json['limit'] == null ? null : asInt(json['limit']),
  );

  final int? page;
  final int? limit;

  Json toJson() => {
    if (page != null) 'page': page,
    if (limit != null) 'limit': limit,
  };
}

class UpsertGiftTypeDto {
  const UpsertGiftTypeDto({
    required this.name,
    required this.imageUrl,
    this.animationUrl,
    required this.coins,
    required this.platformPercentage,
    this.isActive,
    this.sortOrder,
  });

  factory UpsertGiftTypeDto.fromJson(Json json) => UpsertGiftTypeDto(
    name: asString(json['name']),
    imageUrl: asString(json['imageUrl']),
    animationUrl: asStringOrNull(json['animationUrl']),
    coins: asInt(json['coins']),
    platformPercentage: asDouble(json['platformPercentage']),
    isActive: json['isActive'] == null ? null : asBool(json['isActive']),
    sortOrder: json['sortOrder'] == null ? null : asInt(json['sortOrder']),
  );

  final String name;
  final String imageUrl;
  final String? animationUrl;
  final int coins;
  final double platformPercentage;
  final bool? isActive;
  final int? sortOrder;

  Json toJson() => {
    'name': name,
    'imageUrl': imageUrl,
    if (animationUrl != null) 'animationUrl': animationUrl,
    'coins': coins,
    'platformPercentage': platformPercentage,
    if (isActive != null) 'isActive': isActive,
    if (sortOrder != null) 'sortOrder': sortOrder,
  };
}

/// Usa [nullFields] para enviar null explícito en `animationUrl`.
class UpdateGiftTypeDto {
  const UpdateGiftTypeDto({
    this.name,
    this.imageUrl,
    this.animationUrl,
    this.coins,
    this.platformPercentage,
    this.isActive,
    this.sortOrder,
    this.nullFields = const {},
  });

  factory UpdateGiftTypeDto.fromJson(Json json) => UpdateGiftTypeDto(
    name: asStringOrNull(json['name']),
    imageUrl: asStringOrNull(json['imageUrl']),
    animationUrl: asStringOrNull(json['animationUrl']),
    coins: json['coins'] == null ? null : asInt(json['coins']),
    platformPercentage: json['platformPercentage'] == null
        ? null
        : asDouble(json['platformPercentage']),
    isActive: json['isActive'] == null ? null : asBool(json['isActive']),
    sortOrder: json['sortOrder'] == null ? null : asInt(json['sortOrder']),
    nullFields: {
      if (json.containsKey('animationUrl') && json['animationUrl'] == null)
        'animationUrl',
    },
  );

  final String? name;
  final String? imageUrl;
  final String? animationUrl;
  final int? coins;
  final double? platformPercentage;
  final bool? isActive;
  final int? sortOrder;
  final Set<String> nullFields;

  Json toJson() => {
    if (name != null) 'name': name,
    if (imageUrl != null) 'imageUrl': imageUrl,
    if (animationUrl != null)
      'animationUrl': animationUrl
    else if (nullFields.contains('animationUrl'))
      'animationUrl': null,
    if (coins != null) 'coins': coins,
    if (platformPercentage != null) 'platformPercentage': platformPercentage,
    if (isActive != null) 'isActive': isActive,
    if (sortOrder != null) 'sortOrder': sortOrder,
  };
}

class UpsertCoinPackageDto {
  const UpsertCoinPackageDto({
    required this.name,
    required this.coins,
    this.bonusCoins,
    required this.price,
    this.isActive,
    this.sortOrder,
  });

  factory UpsertCoinPackageDto.fromJson(Json json) => UpsertCoinPackageDto(
    name: asString(json['name']),
    coins: asInt(json['coins']),
    bonusCoins: json['bonusCoins'] == null ? null : asInt(json['bonusCoins']),
    price: asDouble(json['price']),
    isActive: json['isActive'] == null ? null : asBool(json['isActive']),
    sortOrder: json['sortOrder'] == null ? null : asInt(json['sortOrder']),
  );

  final String name;
  final int coins;
  final int? bonusCoins;
  final double price;
  final bool? isActive;
  final int? sortOrder;

  Json toJson() => {
    'name': name,
    'coins': coins,
    if (bonusCoins != null) 'bonusCoins': bonusCoins,
    'price': price,
    if (isActive != null) 'isActive': isActive,
    if (sortOrder != null) 'sortOrder': sortOrder,
  };
}

class UpdateCoinPackageDto {
  const UpdateCoinPackageDto({
    this.name,
    this.coins,
    this.bonusCoins,
    this.price,
    this.isActive,
    this.sortOrder,
  });

  factory UpdateCoinPackageDto.fromJson(Json json) => UpdateCoinPackageDto(
    name: asStringOrNull(json['name']),
    coins: json['coins'] == null ? null : asInt(json['coins']),
    bonusCoins: json['bonusCoins'] == null ? null : asInt(json['bonusCoins']),
    price: json['price'] == null ? null : asDouble(json['price']),
    isActive: json['isActive'] == null ? null : asBool(json['isActive']),
    sortOrder: json['sortOrder'] == null ? null : asInt(json['sortOrder']),
  );

  final String? name;
  final int? coins;
  final int? bonusCoins;
  final double? price;
  final bool? isActive;
  final int? sortOrder;

  Json toJson() => {
    if (name != null) 'name': name,
    if (coins != null) 'coins': coins,
    if (bonusCoins != null) 'bonusCoins': bonusCoins,
    if (price != null) 'price': price,
    if (isActive != null) 'isActive': isActive,
    if (sortOrder != null) 'sortOrder': sortOrder,
  };
}

class CoinValueDto {
  const CoinValueDto({required this.coinValueBs});

  factory CoinValueDto.fromJson(Json json) =>
      CoinValueDto(coinValueBs: asDouble(json['coinValueBs']));

  final double coinValueBs;

  Json toJson() => {'coinValueBs': coinValueBs};
}

class AdjustCoinsDto {
  const AdjustCoinsDto({
    required this.userId,
    required this.coins,
    required this.note,
  });

  factory AdjustCoinsDto.fromJson(Json json) => AdjustCoinsDto(
    userId: asString(json['userId']),
    coins: asInt(json['coins']),
    note: asString(json['note']),
  );

  final String userId;
  final int coins;
  final String note;

  Json toJson() => {'userId': userId, 'coins': coins, 'note': note};
}

class AdjustCoinsResponseDto {
  const AdjustCoinsResponseDto({required this.userId, required this.balance});

  factory AdjustCoinsResponseDto.fromJson(Json json) => AdjustCoinsResponseDto(
    userId: asString(json['userId']),
    balance: asInt(json['balance']),
  );

  final String userId;
  final int balance;

  Json toJson() => {'userId': userId, 'balance': balance};
}

class GiftPayoutsQueryDto {
  const GiftPayoutsQueryDto({this.status, this.page, this.limit});

  factory GiftPayoutsQueryDto.fromJson(Json json) => GiftPayoutsQueryDto(
    status: asStringOrNull(json['status']),
    page: json['page'] == null ? null : asInt(json['page']),
    limit: json['limit'] == null ? null : asInt(json['limit']),
  );

  final String? status;
  final int? page;
  final int? limit;

  Json toJson() => {
    if (status != null) 'status': status,
    if (page != null) 'page': page,
    if (limit != null) 'limit': limit,
  };
}

class GiftPayoutTotalsDto {
  const GiftPayoutTotalsDto({
    required this.giftsBs,
    required this.platformBs,
    required this.sellersBs,
  });

  factory GiftPayoutTotalsDto.fromJson(Json json) => GiftPayoutTotalsDto(
    giftsBs: asDouble(json['giftsBs']),
    platformBs: asDouble(json['platformBs']),
    sellersBs: asDouble(json['sellersBs']),
  );

  final double giftsBs;
  final double platformBs;
  final double sellersBs;

  Json toJson() => {
    'giftsBs': giftsBs,
    'platformBs': platformBs,
    'sellersBs': sellersBs,
  };
}

class GiftPayoutsDto {
  const GiftPayoutsDto({
    required this.data,
    required this.totals,
    required this.meta,
  });

  factory GiftPayoutsDto.fromJson(Json json) => GiftPayoutsDto(
    data: asJsonList(json['data']).map(GiftPayoutDto.fromJson).toList(),
    totals: GiftPayoutTotalsDto.fromJson(asJson(json['totals'])),
    meta: LivePageMetaDto.fromJson(asJson(json['meta'])),
  );

  final List<GiftPayoutDto> data;
  final GiftPayoutTotalsDto totals;
  final LivePageMetaDto meta;

  Json toJson() => {
    'data': data.map((item) => item.toJson()).toList(),
    'totals': totals.toJson(),
    'meta': meta.toJson(),
  };
}

class RetryGiftPayoutDto {
  const RetryGiftPayoutDto({required this.status});

  factory RetryGiftPayoutDto.fromJson(Json json) =>
      RetryGiftPayoutDto(status: asString(json['status']));

  final String status;

  Json toJson() => {'status': status};
}

class MediaTokenDto {
  const MediaTokenDto({this.url, required this.token, this.expiresAt});

  factory MediaTokenDto.fromJson(Json json) => MediaTokenDto(
    url: asStringOrNull(json['url']),
    token: asString(json['token']),
    expiresAt: asDate(json['expiresAt']),
  );

  final String? url;
  final String token;
  final DateTime? expiresAt;

  Json toJson() => {
    'url': url,
    'token': token,
    'expiresAt': expiresAt?.toUtc().toIso8601String(),
  };
}

class LiveOperationDto {
  const LiveOperationDto({required this.ok});

  factory LiveOperationDto.fromJson(Json json) =>
      LiveOperationDto(ok: asBool(json['ok']));

  final bool ok;

  Json toJson() => {'ok': ok};
}

class LiveMessageDto {
  const LiveMessageDto({required this.message});

  factory LiveMessageDto.fromJson(Json json) =>
      LiveMessageDto(message: asString(json['message']));

  final String message;

  Json toJson() => {'message': message};
}
