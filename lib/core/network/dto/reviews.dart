// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Reseñas.

class MyReviewDto {
  const MyReviewDto({
    required this.id,
    required this.rating,
    this.comment,
    this.sellerReply,
    this.sellerRepliedAt,
    required this.orderId,
    required this.buyerId,
    required this.sellerId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.product,
    this.size,
    required this.seller,
  });

  factory MyReviewDto.fromJson(Json json) => MyReviewDto(
        id: asString(json['id']),
        rating: asInt(json['rating']),
        comment: asStringOrNull(json['comment']),
        sellerReply: asStringOrNull(json['sellerReply']),
        sellerRepliedAt: asDate(json['sellerRepliedAt']),
        orderId: asString(json['orderId']),
        buyerId: asString(json['buyerId']),
        sellerId: asString(json['sellerId']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        product: ReviewProductDto.fromJson(asJson(json['product'])),
        size: asStringOrNull(json['size']),
        seller: StoreMiniDto.fromJson(asJson(json['seller'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `5`.
  final int rating;
  /// Ej.: `Excelente producto y atención`.
  final String? comment;
  final String? sellerReply;
  final DateTime? sellerRepliedAt;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String orderId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String buyerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  /// No null = reseña eliminada/oculta
  final DateTime? deletedAt;
  /// Producto reseñado
  final ReviewProductDto product;
  /// Talla comprada. Ej.: `M`.
  final String? size;
  final StoreMiniDto seller;

  Json toJson() => {
        'id': id,
        'rating': rating,
        'comment': comment,
        'sellerReply': sellerReply,
        'sellerRepliedAt': _dateOut(sellerRepliedAt),
        'orderId': orderId,
        'buyerId': buyerId,
        'sellerId': sellerId,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'product': product.toJson(),
        'size': size,
        'seller': seller.toJson(),
      };
}

class PublicReviewDto {
  const PublicReviewDto({
    required this.id,
    required this.rating,
    this.comment,
    required this.createdAt,
    this.sellerReply,
    this.sellerRepliedAt,
    required this.buyer,
  });

  factory PublicReviewDto.fromJson(Json json) => PublicReviewDto(
        id: asString(json['id']),
        rating: asInt(json['rating']),
        comment: asStringOrNull(json['comment']),
        createdAt: _date(json['createdAt']),
        sellerReply: asStringOrNull(json['sellerReply']),
        sellerRepliedAt: asDate(json['sellerRepliedAt']),
        buyer: ChatBuyerDto.fromJson(asJson(json['buyer'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `5`.
  final int rating;
  /// Ej.: `Excelente`.
  final String? comment;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  final String? sellerReply;
  final DateTime? sellerRepliedAt;
  /// Datos públicos del autor (nombre visible y foto)
  final ChatBuyerDto buyer;

  Json toJson() => {
        'id': id,
        'rating': rating,
        'comment': comment,
        'createdAt': _dateOut(createdAt),
        'sellerReply': sellerReply,
        'sellerRepliedAt': _dateOut(sellerRepliedAt),
        'buyer': buyer.toJson(),
      };
}

class ReviewEntity {
  const ReviewEntity({
    required this.id,
    required this.rating,
    this.comment,
    this.sellerReply,
    this.sellerRepliedAt,
    required this.orderId,
    required this.buyerId,
    required this.sellerId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  factory ReviewEntity.fromJson(Json json) => ReviewEntity(
        id: asString(json['id']),
        rating: asInt(json['rating']),
        comment: asStringOrNull(json['comment']),
        sellerReply: asStringOrNull(json['sellerReply']),
        sellerRepliedAt: asDate(json['sellerRepliedAt']),
        orderId: asString(json['orderId']),
        buyerId: asString(json['buyerId']),
        sellerId: asString(json['sellerId']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `5`.
  final int rating;
  /// Ej.: `Excelente producto y atención`.
  final String? comment;
  final String? sellerReply;
  final DateTime? sellerRepliedAt;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String orderId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String buyerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  /// No null = reseña eliminada/oculta
  final DateTime? deletedAt;

  Json toJson() => {
        'id': id,
        'rating': rating,
        'comment': comment,
        'sellerReply': sellerReply,
        'sellerRepliedAt': _dateOut(sellerRepliedAt),
        'orderId': orderId,
        'buyerId': buyerId,
        'sellerId': sellerId,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
      };
}

class ReviewListResponseDto {
  const ReviewListResponseDto({
    required this.items,
    required this.page,
    required this.limit,
    required this.averageRating,
    required this.totalReviews,
  });

  factory ReviewListResponseDto.fromJson(Json json) => ReviewListResponseDto(
        items: [for (final e in asJsonList(json['items'])) PublicReviewDto.fromJson(e)],
        page: asInt(json['page']),
        limit: asInt(json['limit']),
        averageRating: asDouble(json['averageRating']),
        totalReviews: asInt(json['totalReviews']),
      );

  final List<PublicReviewDto> items;
  /// Ej.: `1`.
  final int page;
  /// Límite efectivo aplicado (1–50) Ej.: `20`.
  final int limit;
  /// Promedio (number); 0 si no hay reseñas. Ej.: `4.5`.
  final double averageRating;
  /// Ej.: `10`.
  final int totalReviews;

  Json toJson() => {
        'items': [for (final e in items) e.toJson()],
        'page': page,
        'limit': limit,
        'averageRating': averageRating,
        'totalReviews': totalReviews,
      };
}

class ReviewProductDto {
  const ReviewProductDto({
    required this.id,
    required this.title,
    required this.imageUrls,
  });

  factory ReviewProductDto.fromJson(Json json) => ReviewProductDto(
        id: asString(json['id']),
        title: asString(json['title']),
        imageUrls: asStringList(json['imageUrls']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Polera oversize`.
  final String title;
  final List<String> imageUrls;

  Json toJson() => {
        'id': id,
        'title': title,
        'imageUrls': imageUrls,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateReviewDto {
  const CreateReviewDto({
    required this.rating,
    this.comment,
  });

  /// Calificación de 1 a 5 estrellas. Ej.: `5`.
  final int rating;
  /// Ej.: `Excelente producto y atención`.
  final String? comment;

  Json toJson() => {
        'rating': rating,
        if (comment != null) 'comment': comment,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class SellerReplyDto {
  const SellerReplyDto({
    required this.reply,
  });

  /// Ej.: `Gracias por tu compra, lamentamos el inconveniente...`.
  final String reply;

  Json toJson() => {
        'reply': reply,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateReviewDto {
  const UpdateReviewDto({
    this.rating,
    this.comment,
  });

  /// Calificación de 1 a 5 estrellas. Ej.: `5`.
  final int? rating;
  /// Ej.: `Excelente producto y atención`.
  final String? comment;

  Json toJson() => {
        if (rating != null) 'rating': rating,
        if (comment != null) 'comment': comment,
      };
}
