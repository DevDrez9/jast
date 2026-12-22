/// Reseña de un pedido entregado (una por pedido).
class Review {
  final String id;
  final String orderId;
  final String productId;
  final String productTitle;
  final String sellerId;
  final String authorId;
  final String authorName;
  final String? authorAvatarUrl;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final String? sellerReply;

  const Review({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.productTitle,
    required this.sellerId,
    required this.authorId,
    required this.authorName,
    this.authorAvatarUrl,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.sellerReply,
  });

  Review copyWith({int? rating, String? comment, String? sellerReply}) {
    return Review(
      id: id,
      orderId: orderId,
      productId: productId,
      productTitle: productTitle,
      sellerId: sellerId,
      authorId: authorId,
      authorName: authorName,
      authorAvatarUrl: authorAvatarUrl,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      createdAt: createdAt,
      sellerReply: sellerReply ?? this.sellerReply,
    );
  }
}
