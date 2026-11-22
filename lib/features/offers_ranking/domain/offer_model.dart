import '../../../core/constants/app_enums.dart';

/// Oferta de un producto (POST /offers en el backend).
class Offer {
  final String id;
  final String productId;
  final OfferDiscountType discountType;
  final double value;
  final DateTime endDate;
  final int? unitLimit;
  final int soldUnits;
  final OfferStatus status;

  const Offer({
    required this.id,
    required this.productId,
    required this.discountType,
    required this.value,
    required this.endDate,
    this.unitLimit,
    this.soldUnits = 0,
    this.status = OfferStatus.active,
  });

  /// Precio final aplicando el descuento sobre [price].
  double applyTo(double price) {
    final result = discountType == OfferDiscountType.percentage
        ? price * (1 - value / 100)
        : price - value;
    return (result * 100).roundToDouble() / 100;
  }

  String get discountLabel => discountType == OfferDiscountType.percentage
      ? '-${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1)}%'
      : '-Bs ${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 2)}';

  Offer copyWith({OfferStatus? status, int? soldUnits}) => Offer(
        id: id,
        productId: productId,
        discountType: discountType,
        value: value,
        endDate: endDate,
        unitLimit: unitLimit,
        soldUnits: soldUnits ?? this.soldUnits,
        status: status ?? this.status,
      );
}
