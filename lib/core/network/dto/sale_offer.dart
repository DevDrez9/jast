import '../json_utils.dart';

enum SaleOfferStatus { pending, paying, paid, cancelled, expired }

class CreateSaleOfferRequest {
  const CreateSaleOfferRequest({required this.quantity, this.variantId, this.size});

  final int quantity;
  final String? variantId, size;

  Json toJson() => {
    'quantity': quantity,
    if (variantId != null) 'variantId': variantId,
    if (size != null) 'size': size,
  };
}

class SaleOfferDto {
  const SaleOfferDto({
    required this.id,
    required this.chatSessionId,
    required this.productId,
    required this.productTitle,
    this.imageUrl,
    this.variantId,
    this.variantLabel,
    this.size,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    required this.serviceFeeAmount,
    required this.totalAmount,
    required this.status,
    required this.expiresAt,
    this.orderId,
    required this.createdAt,
  });

  factory SaleOfferDto.fromJson(Json json) {
    final product = asJson(json['product']);
    final variant = asJson(json['variant']);
    return SaleOfferDto(
      id: asString(json['id']),
      chatSessionId: asString(json['chatSessionId']),
      productId: asString(json['productId']),
      productTitle: asString(product['title']),
      imageUrl: asStringOrNull(product['imageUrl']),
      variantId: asStringOrNull(json['variantId']),
      variantLabel: asStringOrNull(variant['label']),
      size: asStringOrNull(json['size']),
      quantity: asInt(json['quantity']),
      unitPrice: asDouble(json['unitPrice']),
      subtotal: asDouble(json['subtotal']),
      serviceFeeAmount: asDouble(json['serviceFeeAmount']),
      totalAmount: asDouble(json['totalAmount']),
      status: SaleOfferStatus.values.byName(asString(json['status']).toLowerCase()),
      expiresAt: DateTime.parse(asString(json['expiresAt'])),
      orderId: asStringOrNull(json['orderId']),
      createdAt: DateTime.parse(asString(json['createdAt'])),
    );
  }

  final String id, chatSessionId, productId, productTitle;
  final String? imageUrl, variantId, variantLabel, size, orderId;
  final int quantity;
  final double unitPrice, subtotal, serviceFeeAmount, totalAmount;
  final SaleOfferStatus status;
  final DateTime expiresAt, createdAt;

  Json toJson() => {
    'id': id, 'chatSessionId': chatSessionId, 'productId': productId,
    'product': {'id': productId, 'title': productTitle, 'imageUrl': imageUrl},
    'variantId': variantId,
    if (size != null) 'size': size,
    'variant': variantId == null ? null : {'id': variantId, 'label': variantLabel},
    'quantity': quantity, 'unitPrice': unitPrice.toStringAsFixed(2),
    'subtotal': subtotal.toStringAsFixed(2),
    'serviceFeeAmount': serviceFeeAmount.toStringAsFixed(2),
    'totalAmount': totalAmount.toStringAsFixed(2),
    'status': status.name.toUpperCase(),
    'expiresAt': expiresAt.toUtc().toIso8601String(), 'orderId': orderId,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };
}
