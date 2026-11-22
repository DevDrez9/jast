// Requests y queries de delivery prioritario y ganancias (2026-10-06).
//
// Modelos de la app → body o query string del backend. Los usan los
// repositorios (`features/*/data`): la implementación API los manda tal cual
// y la mock los interpreta con las mismas reglas. Así, conectar el backend
// es cambiar el repositorio, no las pantallas.

import '../constants/app_enums.dart';
import '../constants/enum_codec.dart';
import '../network/dto/dto.dart';
import 'commerce_models.dart';
import 'paged.dart';

/// Cotización o checkout: `POST /cart/quote|checkout { addressId,
/// deliveryType?, receptionFrom?, receptionTo? }` o `POST /orders/quote|orders
/// { productId, quantity, addressId, size?, deliveryType?, receptionFrom?,
/// receptionTo? }` («Comprar ahora»).
class CheckoutRequest {
  const CheckoutRequest({this.addressId, this.deliveryType = DeliveryType.standard, this.buyNow, this.reception, this.liveId});

  final String? addressId;
  final DeliveryType deliveryType;

  /// «Comprar ahora» (un producto); null = todo el carrito.
  final PurchaseLine? buyNow;
  final String? liveId;

  /// v4: horario de recepción solo para esta compra (reemplaza al de la
  /// dirección). null = el de la dirección.
  final ReceptionWindow? reception;

  bool get fromCart => buyNow == null;

  /// STANDARD es el valor por defecto del backend: solo se manda PRIORITY
  /// (retrocompatible con un backend sin el campo).
  DeliveryType? get bodyDeliveryType => addressId != null && deliveryType.isPriority ? deliveryType : null;

  CheckoutRequest withDeliveryType(DeliveryType type) =>
      CheckoutRequest(addressId: addressId, deliveryType: type, buyNow: buyNow, reception: reception, liveId: liveId);

  CheckoutRequest withReception(ReceptionWindow? window) =>
      CheckoutRequest(addressId: addressId, deliveryType: deliveryType, buyNow: buyNow, reception: window, liveId: liveId);

  CheckoutCartDto toCartDto() => CheckoutCartDto(
        addressId: addressId,
        deliveryType: bodyDeliveryType,
        receptionFrom: addressId == null ? null : reception?.from,
        receptionTo: addressId == null ? null : reception?.to,
      );

  QuoteOrderDto toQuoteOrderDto() {
    final l = buyNow!;
    return QuoteOrderDto(
      productId: l.product.id,
      quantity: l.quantity,
      size: l.size,
      addressId: addressId,
      deliveryType: bodyDeliveryType,
      receptionFrom: addressId == null ? null : reception?.from,
      receptionTo: addressId == null ? null : reception?.to,
    );
  }

  CreateOrderDto toCreateOrderDto() {
    final l = buyNow!;
    return CreateOrderDto(
      liveId: liveId,
      productId: l.product.id,
      quantity: l.quantity,
      size: l.size,
      addressId: addressId,
      deliveryType: bodyDeliveryType,
      receptionFrom: addressId == null ? null : reception?.from,
      receptionTo: addressId == null ? null : reception?.to,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CheckoutRequest &&
      other.addressId == addressId &&
      other.deliveryType == deliveryType &&
      other.reception == reception &&
      other.liveId == liveId &&
      (liveId == null || other.buyNow?.product.finalPrice == buyNow?.product.finalPrice) &&
      other.buyNow?.product.id == buyNow?.product.id &&
      other.buyNow?.quantity == buyNow?.quantity &&
      other.buyNow?.size == buyNow?.size;

  @override
  int get hashCode => Object.hash(addressId, deliveryType, reception, buyNow?.product.id, buyNow?.quantity, buyNow?.size, liveId, liveId == null ? null : buyNow?.product.finalPrice);
}

/// `GET /orders/my-sales?page=&limit=&deliveryType=`.
class SalesQuery {
  const SalesQuery({this.page = 1, this.limit = PageSizes.orders, this.deliveryType});

  final int page;
  final int limit;

  /// `PRIORITY` = pestaña «Prioritarios»; null = todas.
  final DeliveryType? deliveryType;

  SalesQuery nextPage() => SalesQuery(page: page + 1, limit: limit, deliveryType: deliveryType);

  Map<String, dynamic> toQuery() => {'page': page, 'limit': limit, if (deliveryType != null) 'deliveryType': deliveryType!.api};

  @override
  bool operator ==(Object other) =>
      other is SalesQuery && other.page == page && other.limit == limit && other.deliveryType == deliveryType;

  @override
  int get hashCode => Object.hash(page, limit, deliveryType);
}

/// `GET /admin/delivery/shipments?status=&city=&deliveryType=&page=&limit=`.
class AdminShipmentsQuery {
  const AdminShipmentsQuery({this.status, this.city, this.deliveryType, this.page = 1, this.limit = PageSizes.orders});

  final DeliveryStatus? status;
  final String? city;
  final DeliveryType? deliveryType;
  final int page;
  final int limit;

  Map<String, dynamic> toQuery() => {
        if (status != null) 'status': status!.api,
        if (city != null && city!.isNotEmpty) 'city': city,
        if (deliveryType != null) 'deliveryType': deliveryType!.api,
        'page': page,
        'limit': limit,
      };

  bool matches(Shipment s) =>
      (status == null || s.status == status) &&
      (deliveryType == null || s.deliveryType == deliveryType) &&
      (city == null || city!.isEmpty || s.originCity == city || s.destCity == city);

  @override
  bool operator ==(Object other) =>
      other is AdminShipmentsQuery &&
      other.status == status &&
      other.city == city &&
      other.deliveryType == deliveryType &&
      other.page == page &&
      other.limit == limit;

  @override
  int get hashCode => Object.hash(status, city, deliveryType, page, limit);
}

/// `GET /admin/delivery/report?from=YYYY-MM-DD&to=YYYY-MM-DD`.
class DeliveryReportQuery {
  const DeliveryReportQuery({required this.from, required this.to});

  factory DeliveryReportQuery.lastDays(int days) {
    final now = DateTime.now();
    return DeliveryReportQuery(from: DateTime(now.year, now.month, now.day).subtract(Duration(days: days - 1)), to: now);
  }

  final DateTime from;
  final DateTime to;

  static String _day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toQuery() => {'from': _day(from), 'to': _day(to)};

  @override
  bool operator ==(Object other) => other is DeliveryReportQuery && _day(other.from) == _day(from) && _day(other.to) == _day(to);

  @override
  int get hashCode => Object.hash(_day(from), _day(to));
}

/// Alta o edición de una tarifa local: `POST /admin/delivery/rates`
/// `{ department?, city?, fee, priorityFee?, isActive }`.
///
/// `priorityFee`: con valor activa el prioritario; `null` lo **quita** (se
/// manda explícito); con [keepPriorityFee] se omite y el backend conserva el
/// valor actual.
class DeliveryRateInput {
  const DeliveryRateInput({
    required this.fee,
    this.department,
    this.city,
    this.priorityFee,
    this.keepPriorityFee = false,
    this.isActive = true,
  });

  factory DeliveryRateInput.fromRate(DeliveryRate r) => DeliveryRateInput(
        department: r.department,
        city: r.city,
        fee: r.fee,
        priorityFee: r.priorityFee,
        isActive: r.isActive,
      );

  final BolivianDepartment? department;
  final String? city;
  final double fee;
  final double? priorityFee;
  final bool keepPriorityFee;
  final bool isActive;

  /// Mismas reglas que el backend (400): null si es válida.
  String? validate() {
    if (fee < 0) return 'La tarifa no puede ser negativa';
    final p = priorityFee;
    if (!keepPriorityFee && p != null) {
      if (p < 0) return 'La tarifa prioritaria no puede ser negativa';
      if (p < fee) return PriorityDeliveryErrors.lowerThanFee;
    }
    return null;
  }

  /// Body JSON (`toJson` de los DTO omite los nulos; aquí `priorityFee: null`
  /// se manda a propósito).
  Json toJson() {
    final body = UpsertDeliveryRateDto(department: department, city: city, fee: fee, isActive: isActive).toJson();
    if (!keepPriorityFee) body['priorityFee'] = priorityFee;
    return body;
  }
}
