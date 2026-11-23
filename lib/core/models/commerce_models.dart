import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../../features/catalog/presentation/models/catalog_models.dart';
import '../constants/app_enums.dart';
import '../constants/delivery_zones.dart';
import 'zone_models.dart';
import '../utils/status_labels.dart';
import '../utils/formatters.dart';

export 'zone_models.dart';

// Modelos del flujo de compra v2: dirección → checkout con un QR
// (PaymentIntent) → envíos por zona (Shipment) → órdenes (una por producto).
// TODO(modelado): fromJson/toJson con los DTOs del backend v2.

/// Dirección de entrega del comprador (`/users/me/addresses`, máx. 10).
///
/// v4: **sin dirección escrita**. Es zona de reparto ([zone], con color) +
/// pin ([lat]/[lng], obligatorio) + referencia corta. `department`/`city`
/// los copia el backend de la zona. Las direcciones viejas llegan con
/// [needsUpdate]: hasta completarlas el checkout falla.
class Address {
  const Address({
    required this.id,
    required this.department,
    required this.city,
    required this.phone,
    this.label,
    this.zone,
    this.reference,
    this.lat,
    this.lng,
    this.receptionFrom,
    this.receptionTo,
    this.needsUpdate = false,
    this.isDefault = false,
  });

  final String id;
  final String? label;
  final BolivianDepartment department;
  final String city;

  /// Zona de reparto (null en direcciones viejas → [needsUpdate]).
  final DeliveryZone? zone;
  String? get zoneId => zone?.id;

  /// Referencia corta (máx. 150): «Portón negro, frente a la farmacia».
  final String? reference;
  final String phone;
  final double? lat;
  final double? lng;

  /// Horario de recepción (`HH:mm`), ambos o ninguno.
  final String? receptionFrom;
  final String? receptionTo;

  /// Dirección vieja sin zona o sin pin: hay que editarla antes de comprar.
  final bool needsUpdate;
  final bool isDefault;

  GeoPoint? get pin => lat == null || lng == null ? null : GeoPoint(lat!, lng!);

  ReceptionWindow? get reception => ReceptionWindow.of(receptionFrom, receptionTo);

  String get title => (label == null || label!.trim().isEmpty) ? (zone?.name ?? city) : label!;

  /// «Sopocachi · Ref: portón negro · La Paz».
  String get oneLine => [
        zone?.name ?? 'Sin zona',
        if (reference != null && reference!.trim().isNotEmpty) 'Ref: $reference',
        city,
      ].join(' · ');

  Address copyWith({
    String? label,
    BolivianDepartment? department,
    String? city,
    DeliveryZone? zone,
    String? reference,
    String? phone,
    double? lat,
    double? lng,
    String? receptionFrom,
    String? receptionTo,
    bool clearReception = false,
    bool? needsUpdate,
    bool? isDefault,
  }) =>
      Address(
        id: id,
        label: label ?? this.label,
        department: department ?? this.department,
        city: city ?? this.city,
        zone: zone ?? this.zone,
        reference: reference ?? this.reference,
        phone: phone ?? this.phone,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        receptionFrom: clearReception ? null : (receptionFrom ?? this.receptionFrom),
        receptionTo: clearReception ? null : (receptionTo ?? this.receptionTo),
        needsUpdate: needsUpdate ?? this.needsUpdate,
        isDefault: isDefault ?? this.isDefault,
      );
}

/// Recojo de la tienda (`PATCH /stores/profile`: `pickupZoneId`,
/// `pickupLat`, `pickupLng`, `pickupReference`, `pickupPhone`,
/// `pickupHours`). v4: zona + pin; hasta configurarlos nadie puede comprarle
/// (`La tienda X aún no configuró su ubicación de recojo…`).
class StorePickup {
  const StorePickup({
    required this.department,
    required this.city,
    this.pickupZone,
    this.lat,
    this.lng,
    this.reference,
    this.phone,
    this.hours,
  });

  final BolivianDepartment department;
  final String city;

  /// Zona de reparto del recojo (con color).
  final DeliveryZone? pickupZone;
  final double? lat;
  final double? lng;
  final String? reference;
  final String? phone;
  final String? hours;

  /// Área de reparto (metropolitana): define si el envío es local o interciudad.
  String get zone => DeliveryZones.zoneOf(city);

  /// `sellerProfile.hasPickupLocation`: zona y pin configurados.
  bool get hasLocation => pickupZone != null && lat != null && lng != null;

  GeoPoint? get pin => lat == null || lng == null ? null : GeoPoint(lat!, lng!);

  String get oneLine => [
        pickupZone?.name ?? 'Sin zona',
        if (reference != null && reference!.trim().isNotEmpty) 'Ref: $reference',
        city,
      ].join(' · ');
}

/// QR de cobro (`PaymentIntent`): un checkout entero o un destacado.
class PaymentIntent {
  const PaymentIntent({
    required this.id,
    required this.purpose,
    required this.ownerId,
    required this.itemsAmount,
    required this.deliveryAmount,
    required this.status,
    required this.createdAt,
    required this.qrExpiresAt,
    this.qrImage,
    this.paidAt,
    this.refundedAmount = 0,
    this.reportTicketId,
    this.featuredPlacementId,
    this.serviceFeeAmount = 0,
    this.subscriptionId,
    this.checkoutTotalAmount,
  });

  /// v4: tarifa de servicio (1 Bs por producto distinto). No se devuelve en
  /// disputas.
  final double serviceFeeAmount;

  /// v4: QR de una suscripción de plan (`purpose: SUBSCRIPTION`).
  final String? subscriptionId;

  final String id;
  final PaymentPurpose purpose;

  /// Comprador (checkout) o tienda (destacado) que paga.
  final String ownerId;
  final double itemsAmount;
  final double deliveryAmount;
  final IntentStatus status;
  final DateTime createdAt;
  final DateTime qrExpiresAt;

  /// `qrData.qrImageBase64` o `qrCodeUrl` (null en mock: se dibuja un QR genérico).
  final String? qrImage;
  final DateTime? paidAt;
  final double refundedAmount;

  /// Ticket PAYMENT abierto con «ya pagué».
  final String? reportTicketId;
  final String? featuredPlacementId;

  /// Total informado por la API, incluso cuando omite el desglose completo.
  final double? checkoutTotalAmount;

  double get totalAmount => checkoutTotalAmount ?? itemsAmount + deliveryAmount + serviceFeeAmount;

  bool get isAwaiting => status == IntentStatus.awaitingPayment;

  /// Venció por reloj aunque el cron todavía no lo haya marcado.
  bool get isClockExpired => isAwaiting && !DateTime.now().isBefore(qrExpiresAt);

  PaymentIntent copyWith({
    IntentStatus? status,
    DateTime? paidAt,
    double? refundedAmount,
    String? reportTicketId,
    bool clearReport = false,
    String? qrImage,
  }) =>
      PaymentIntent(
        id: id,
        purpose: purpose,
        ownerId: ownerId,
        itemsAmount: itemsAmount,
        deliveryAmount: deliveryAmount,
        status: status ?? this.status,
        createdAt: createdAt,
        qrExpiresAt: qrExpiresAt,
        qrImage: qrImage ?? this.qrImage,
        paidAt: paidAt ?? this.paidAt,
        refundedAmount: refundedAmount ?? this.refundedAmount,
        reportTicketId: clearReport ? null : (reportTicketId ?? this.reportTicketId),
        featuredPlacementId: featuredPlacementId,
        serviceFeeAmount: serviceFeeAmount,
        subscriptionId: subscriptionId,
        checkoutTotalAmount: checkoutTotalAmount,
      );
}

/// Envío de la plataforma (uno por zona de origen dentro de un checkout).
class Shipment {
  const Shipment({
    required this.id,
    required this.paymentIntentId,
    required this.status,
    required this.isIntercity,
    required this.originDepartment,
    required this.originCity,
    required this.destDepartment,
    required this.destCity,
    required this.buyerId,
    required this.buyerName,
    required this.dropoffPhone,
    required this.deliveryFee,
    required this.createdAt,
    this.dropoffReference,
    this.intercityFee = 0,
    this.estimatedDays,
    this.pickupRiderId,
    this.pickupRiderName,
    this.dropoffRiderId,
    this.dropoffRiderName,
    this.carrierName,
    this.carrierTrackingCode,
    this.codeAttempts = 0,
    this.deliveryCode,
    this.assignedAt,
    this.pickedUpAt,
    this.dispatchedAt,
    this.arrivedAt,
    this.deliveredAt,
    this.failedReason,
    this.proofPhotoUrl,
    this.deliveryFeeRefunded = false,
    this.pickupRider,
    this.dropoffRider,
    this.updatedAt,
    this.deliveryType = DeliveryType.standard,
    this.dropoffZone,
    this.dropoffLat,
    this.dropoffLng,
    this.receptionFrom,
    this.receptionTo,
    this.originWarehouseId,
    this.destWarehouseId,
    this.estimatedDispatchDate,
    this.estimatedDispatchLabel,
  });

  /// v4: zona + pin del comprador (sin dirección escrita).
  final DeliveryZone? dropoffZone;
  final double? dropoffLat;
  final double? dropoffLng;

  /// v4: horario de recepción de esta compra.
  final String? receptionFrom;
  final String? receptionTo;

  /// v4 (estándar): depósito de origen y de destino (interciudad).
  final String? originWarehouseId;
  final String? destWarehouseId;

  /// v4 (estándar): día en que se recoge en la tienda y sale a reparto.
  final DateTime? estimatedDispatchDate;

  /// 19-11: texto del back para esa fecha («hoy», «mañana», «el vie 20 nov»).
  final String? estimatedDispatchLabel;

  /// «mañana» / «el vie 20 nov»: el texto del back o, si no viene, «el 20 nov».
  String? get dispatchDayText => estimatedDispatchLabel?.trim().isNotEmpty == true
      ? estimatedDispatchLabel!.trim()
      : estimatedDispatchDate == null
          ? null
          : 'el ${formatDate(estimatedDispatchDate!)}';

  GeoPoint? get dropoffPin => dropoffLat == null || dropoffLng == null ? null : GeoPoint(dropoffLat!, dropoffLng!);
  ReceptionWindow? get reception => ReceptionWindow.of(receptionFrom, receptionTo);

  /// Pasa por el depósito (estándar v4). Los estándar viejos no tienen depósito.
  bool get viaWarehouse => !isPriority && originWarehouseId != null;

  /// «Sopocachi · Ref: portón negro».
  String get dropoffLabel => [
        dropoffZone?.name ?? destCity,
        if (dropoffReference != null && dropoffReference!.trim().isNotEmpty) 'Ref: $dropoffReference',
      ].join(' · ');

  /// STANDARD | PRIORITY. [deliveryFee] ya es la tarifa de ese tipo. Los
  /// prioritarios salen primero en el pool del repartidor.
  final DeliveryType deliveryType;

  bool get isPriority => deliveryType.isPriority;

  /// v3: datos del repartidor de origen y de destino (`RiderContactDto`).
  final RiderContact? pickupRider;
  final RiderContact? dropoffRider;
  final DateTime? updatedAt;

  final String id;
  final String paymentIntentId;
  final DeliveryStatus status;
  final bool isIntercity;
  final BolivianDepartment originDepartment;
  final String originCity;
  final BolivianDepartment destDepartment;
  final String destCity;
  final String buyerId;
  final String buyerName;
  final String? dropoffReference;
  final String dropoffPhone;
  final double deliveryFee;
  final double intercityFee;
  final int? estimatedDays;
  final DateTime createdAt;

  /// Repartidor de origen (recoge en las tiendas). En local también entrega.
  final String? pickupRiderId;
  final String? pickupRiderName;

  /// Repartidor de destino (interciudad).
  final String? dropoffRiderId;
  final String? dropoffRiderName;
  final String? carrierName;
  final String? carrierTrackingCode;
  final int codeAttempts;

  /// PIN de 6 dígitos (solo mock; en la API lo da `GET /orders/:id/delivery-code`).
  final String? deliveryCode;
  final DateTime? assignedAt;
  final DateTime? pickedUpAt;
  final DateTime? dispatchedAt;
  final DateTime? arrivedAt;
  final DateTime? deliveredAt;
  final String? failedReason;
  final String? proofPhotoUrl;
  final bool deliveryFeeRefunded;

  String get originZone => DeliveryZones.zoneOf(originCity);
  String get destZone => DeliveryZones.zoneOf(destCity);
  double get totalFee => deliveryFee + intercityFee;

  /// Repartidor que tiene el envío ahora.
  String? get currentRiderId => isIntercity &&
          (status == DeliveryStatus.inTransit ||
              status == DeliveryStatus.delivered ||
              status == DeliveryStatus.failedDelivery) &&
          dropoffRiderId != null
      ? dropoffRiderId
      : pickupRiderId;

  String? get currentRiderName => currentRiderId == dropoffRiderId && dropoffRiderId != null ? dropoffRiderName : pickupRiderName;

  static const int maxCodeAttempts = 5;

  bool get codeLocked => codeAttempts >= maxCodeAttempts;

  Shipment copyWith({
    DeliveryStatus? status,
    String? pickupRiderId,
    String? pickupRiderName,
    String? dropoffRiderId,
    String? dropoffRiderName,
    String? carrierName,
    String? carrierTrackingCode,
    int? codeAttempts,
    String? deliveryCode,
    DateTime? assignedAt,
    DateTime? pickedUpAt,
    DateTime? dispatchedAt,
    DateTime? arrivedAt,
    DateTime? deliveredAt,
    String? failedReason,
    String? proofPhotoUrl,
    bool? deliveryFeeRefunded,
    RiderContact? pickupRider,
    RiderContact? dropoffRider,
    String? originWarehouseId,
    String? destWarehouseId,
  }) =>
      Shipment(
        dropoffZone: dropoffZone,
        dropoffLat: dropoffLat,
        dropoffLng: dropoffLng,
        receptionFrom: receptionFrom,
        receptionTo: receptionTo,
        originWarehouseId: originWarehouseId ?? this.originWarehouseId,
        destWarehouseId: destWarehouseId ?? this.destWarehouseId,
        estimatedDispatchDate: estimatedDispatchDate,
        estimatedDispatchLabel: estimatedDispatchLabel,
        pickupRider: pickupRider ?? this.pickupRider,
        dropoffRider: dropoffRider ?? this.dropoffRider,
        updatedAt: DateTime.now(),
        deliveryType: deliveryType,
        id: id,
        paymentIntentId: paymentIntentId,
        status: status ?? this.status,
        isIntercity: isIntercity,
        originDepartment: originDepartment,
        originCity: originCity,
        destDepartment: destDepartment,
        destCity: destCity,
        buyerId: buyerId,
        buyerName: buyerName,
        dropoffReference: dropoffReference,
        dropoffPhone: dropoffPhone,
        deliveryFee: deliveryFee,
        intercityFee: intercityFee,
        estimatedDays: estimatedDays,
        createdAt: createdAt,
        pickupRiderId: pickupRiderId ?? this.pickupRiderId,
        pickupRiderName: pickupRiderName ?? this.pickupRiderName,
        dropoffRiderId: dropoffRiderId ?? this.dropoffRiderId,
        dropoffRiderName: dropoffRiderName ?? this.dropoffRiderName,
        carrierName: carrierName ?? this.carrierName,
        carrierTrackingCode: carrierTrackingCode ?? this.carrierTrackingCode,
        codeAttempts: codeAttempts ?? this.codeAttempts,
        deliveryCode: deliveryCode ?? this.deliveryCode,
        assignedAt: assignedAt ?? this.assignedAt,
        pickedUpAt: pickedUpAt ?? this.pickedUpAt,
        dispatchedAt: dispatchedAt ?? this.dispatchedAt,
        arrivedAt: arrivedAt ?? this.arrivedAt,
        deliveredAt: deliveredAt ?? this.deliveredAt,
        failedReason: failedReason ?? this.failedReason,
        proofPhotoUrl: proofPhotoUrl ?? this.proofPhotoUrl,
        deliveryFeeRefunded: deliveryFeeRefunded ?? this.deliveryFeeRefunded,
      );
}

class OrderItem {
  OrderItem({
    required this.product,
    required this.quantity,
    required this.priceAtPurchase,
    this.size,
  });

  final Product product;
  final int quantity;
  final double priceAtPurchase;
  final String? size;

  double get subtotal => priceAtPurchase * quantity;
}

/// Orden (`OrderTicket`): **un producto**. `totalAmount` es solo el
/// producto; el envío está en el [Shipment].
class Order {
  Order({
    required this.id,
    this.fulfillmentMode = 'PLATFORM_DELIVERY',
    this.sellerDeliveredAt,
    this.buyerConfirmedAt,
    this.sellerNotDeliveredAt,
    this.reviewRequestedAt,
    this.canRequestReview,
    required this.buyerId,
    required this.sellerId,
    required this.items,
    required this.totalAmount,
    required this.createdAt,
    required this.paymentIntentId,
    required this.shipmentId,
    this.buyerName = '',
    this.deliveryStatus = DeliveryStatus.awaitingStore,
    this.paymentStatus = PaymentStatus.awaitingQr,
    this.disputeReason,
    this.confirmationDeadline,
    this.readyAt,
    this.readyBy,
    this.pickedUpAt,
    this.commissionPercentage = 5,
    this.wasPaid = false,
    this.storeName,
    this.readyById,
    this.pickupRider,
    this.deliveryType = DeliveryType.standard,
    this.unitCost,
    this.showProfit = false,
    this.serviceFeeAmount = 0,
    this.warehouseId,
    this.shelfCode,
    this.receivedAtWarehouseAt,
    this.labelVersion = 0,
    this.pickupStopId,
    this.payoutFailedAt,
    this.payoutFailureCode,
    this.payoutFailureReason,
  });

  /// El pago a la tienda falló (`payoutFailedAt`): la orden sigue
  /// HELD_IN_ESCROW hasta que la tienda corrija su cuenta o el admin lo
  /// reintente (`POST /admin/orders/:id/payout/retry`).
  final DateTime? payoutFailedAt;
  final PayoutFailureCode? payoutFailureCode;
  final String? payoutFailureReason;
  bool get payoutFailed => payoutFailedAt != null;

  /// v4: parte de la tarifa de servicio de esta orden (1 Bs por producto
  /// distinto; si el mismo producto va en dos tallas, solo una la lleva).
  final double serviceFeeAmount;

  /// v4 (custodia): depósito y estante (`LPZ-SOP-1A2B3C`) donde está.
  final String? warehouseId;
  final String? shelfCode;
  final DateTime? receivedAtWarehouseAt;

  /// Versión de la etiqueta QR (0 = todavía no se imprimió). Al reimprimir
  /// sube y la anterior deja de valer.
  final int labelVersion;

  /// Parada de la ruta de recojo que lo levanta.
  final String? pickupStopId;

  /// `shipment.deliveryType` (en Mis compras, Mis ventas y el detalle).
  final DeliveryType deliveryType;

  bool get isPriority => deliveryType.isPriority;

  /// Valor de compra por unidad copiado del producto al vender (`unitCost`).
  /// Solo lo recibe el dueño; cambiar el costo del producto no lo altera.
  final double? unitCost;

  /// La respuesta trajo `unitCost` / `costAmount` / `profit` (`'profit' in
  /// venta`): el dueño los recibe, el encargado no.
  final bool showProfit;

  /// `unitCost × quantity`; null sin costo.
  double? get costAmount => unitCost == null ? null : unitCost! * unitCount;

  /// Ganancia real: `netAmount − costAmount`; null sin costo.
  double? get profit => costAmount == null ? null : netForSeller - costAmount!;

  /// Tienda (`product.seller.storeName` en my-purchases v3). Si falta, se
  /// busca en el directorio de tiendas.
  final String? storeName;

  /// `readyById`: User.id de quien la marcó lista.
  final String? readyById;

  /// Repartidor que la recogió (`shipment.pickupRider` en ventas v3).
  final RiderContact? pickupRider;

  /// Se cobró alguna vez (para distinguir «cancelado sin cobro» de
  /// «reembolsado» y para mostrar el seguimiento).
  final bool wasPaid;

  final String fulfillmentMode;
  final DateTime? sellerDeliveredAt;
  final DateTime? buyerConfirmedAt;
  final DateTime? sellerNotDeliveredAt;
  final DateTime? reviewRequestedAt;
  final bool? canRequestReview;
  bool get isCoordinated => fulfillmentMode == 'COORDINATED';

  final String id;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final List<OrderItem> items;
  final double totalAmount;
  final DeliveryStatus deliveryStatus;
  final PaymentStatus paymentStatus;
  final DateTime createdAt;
  final String paymentIntentId;
  final String shipmentId;
  final String? disputeReason;

  /// Entrega + 24 h: si el comprador no confirma ni disputa, se paga al vendedor.
  final DateTime? confirmationDeadline;

  /// La tienda marcó su parte como lista.
  final DateTime? readyAt;

  /// Quién la marcó (dueño o encargado).
  final String? readyBy;

  /// El repartidor la recogió en la tienda.
  final DateTime? pickedUpAt;

  /// Comisión del plan del vendedor al momento de la venta.
  final double commissionPercentage;

  String get title => items.isEmpty
      ? 'Pedido'
      : items.length == 1
          ? items.first.product.title
          : '${items.first.product.title} y ${items.length - 1} más';

  String? get coverImage => items.isEmpty ? null : items.first.product.coverImage;

  int get unitCount => items.fold(0, (sum, i) => sum + i.quantity);

  /// Talla del pedido (v3: una orden por producto y talla).
  String? get size => items.isEmpty ? null : items.first.size;

  String get sellerName => storeName ?? CatalogMockData.sellerOf(sellerId)?.storeName ?? 'Tienda';

  bool get isAwaitingPayment => paymentStatus == PaymentStatus.awaitingQr;


  double get commission => totalAmount * commissionPercentage / 100;

  /// Lo que recibe el vendedor: `total − comisión del plan`.
  double get netForSeller => totalAmount - commission;

  Order copyWith({
    DateTime? sellerDeliveredAt,
    DateTime? buyerConfirmedAt,
    DateTime? sellerNotDeliveredAt,
    DateTime? reviewRequestedAt,
    DeliveryStatus? deliveryStatus,
    PaymentStatus? paymentStatus,
    String? disputeReason,
    DateTime? confirmationDeadline,
    DateTime? readyAt,
    String? readyBy,
    DateTime? pickedUpAt,
    bool? wasPaid,
    bool clearDeadline = false,
    String? warehouseId,
    String? shelfCode,
    DateTime? receivedAtWarehouseAt,
    int? labelVersion,
    String? pickupStopId,
    bool clearPayoutFailure = false,
  }) =>
      Order(
        payoutFailedAt: clearPayoutFailure ? null : payoutFailedAt,
        payoutFailureCode: clearPayoutFailure ? null : payoutFailureCode,
        payoutFailureReason: clearPayoutFailure ? null : payoutFailureReason,
        fulfillmentMode: fulfillmentMode,
        sellerDeliveredAt: sellerDeliveredAt ?? this.sellerDeliveredAt,
        buyerConfirmedAt: buyerConfirmedAt ?? this.buyerConfirmedAt,
        sellerNotDeliveredAt: sellerNotDeliveredAt ?? this.sellerNotDeliveredAt,
        reviewRequestedAt: reviewRequestedAt ?? this.reviewRequestedAt,
        canRequestReview: canRequestReview,
        serviceFeeAmount: serviceFeeAmount,
        warehouseId: warehouseId ?? this.warehouseId,
        shelfCode: shelfCode ?? this.shelfCode,
        receivedAtWarehouseAt: receivedAtWarehouseAt ?? this.receivedAtWarehouseAt,
        labelVersion: labelVersion ?? this.labelVersion,
        pickupStopId: pickupStopId ?? this.pickupStopId,
        id: id,
        buyerId: buyerId,
        buyerName: buyerName,
        sellerId: sellerId,
        items: items,
        totalAmount: totalAmount,
        createdAt: createdAt,
        paymentIntentId: paymentIntentId,
        shipmentId: shipmentId,
        deliveryStatus: deliveryStatus ?? this.deliveryStatus,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        disputeReason: disputeReason ?? this.disputeReason,
        confirmationDeadline: clearDeadline ? null : (confirmationDeadline ?? this.confirmationDeadline),
        readyAt: readyAt ?? this.readyAt,
        readyBy: readyBy ?? this.readyBy,
        pickedUpAt: pickedUpAt ?? this.pickedUpAt,
        commissionPercentage: commissionPercentage,
        wasPaid: wasPaid ?? this.wasPaid,
        storeName: storeName,
        readyById: readyById,
        pickupRider: pickupRider,
        deliveryType: deliveryType,
        unitCost: unitCost,
        showProfit: showProfit,
      );
}

/// Repartidor visible para el comprador y la tienda (`RiderContactDto`, v3):
/// `shipment.pickupRider` / `dropoffRider`.
class RiderContact {
  const RiderContact({required this.id, required this.displayName, required this.phone, this.vehicleType, this.licensePlate});

  /// `DeliveryProfile.id`.
  final String id;
  final String displayName;
  final String phone;
  final String? vehicleType;
  final String? licensePlate;

  /// «Moto Honda XR150 · 4521-KTD».
  String get vehicle => [if (vehicleType != null) vehicleType!, if (licensePlate != null) licensePlate!].join(' · ');
}

/// Tarifa local de delivery (`/admin/delivery/rates`): por ciudad →
/// por departamento → general (sin departamento ni ciudad).
class DeliveryRate {
  const DeliveryRate({required this.id, required this.fee, this.department, this.city, this.isActive = true, this.priorityFee});
  final String id;
  final BolivianDepartment? department;
  final String? city;
  final double fee;
  final bool isActive;

  /// Tarifa del delivery prioritario (se cobra en lugar de [fee]). null = la
  /// zona no tiene prioritario. No puede ser menor que [fee].
  final double? priorityFee;

  bool get hasPriority => priorityFee != null;

  String get scope => city != null && city!.isNotEmpty
      ? city!
      : department != null
          ? 'Todo ${department!.label}'
          : 'General (todo el país)';
}

/// Tarifa interciudad (`/admin/delivery/intercity-rates`) por par de
/// departamentos: transporte (`shippingFee`) + delivery extra en destino.
class IntercityRate {
  const IntercityRate({
    required this.id,
    required this.originDepartment,
    required this.destDepartment,
    required this.shippingFee,
    required this.extraDeliveryFee,
    required this.estimatedDays,
    this.isActive = true,
  });

  final String id;
  final BolivianDepartment originDepartment;
  final BolivianDepartment destDepartment;
  final double shippingFee;
  final double extraDeliveryFee;
  final int estimatedDays;
  final bool isActive;
}

/// Repartidor de la plataforma (`DeliveryProfile`). Lo crea el admin.
class Rider {
  const Rider({
    required this.id,
    required this.userId,
    required this.name,
    required this.phone,
    required this.department,
    required this.city,
    this.email,
    this.vehicleType,
    this.licensePlate,
    this.isActive = true,
    this.isVerified = true,
    this.riderType = RiderType.priority,
    this.employmentType = EmploymentType.staff,
  });

  /// v4: PRIORITY (moto) recibe envíos prioritarios asignados; STANDARD
  /// trabaja por rutas.
  final RiderType riderType;
  bool get isStandard => riderType == RiderType.standard;

  /// 05-11-2026: personal propio o asociado.
  final EmploymentType employmentType;

  final String id;
  final String userId;
  final String name;
  final String phone;
  final String? email;
  final BolivianDepartment department;
  final String city;
  final String? vehicleType;
  final String? licensePlate;
  final bool isActive;
  final bool isVerified;

  String get zone => DeliveryZones.zoneOf(city);

  /// Lo que ven el comprador y la tienda (`RiderContactDto`).
  RiderContact get contact =>
      RiderContact(id: id, displayName: name, phone: phone, vehicleType: vehicleType, licensePlate: licensePlate);

  Rider copyWith({
    String? name,
    String? phone,
    BolivianDepartment? department,
    String? city,
    String? vehicleType,
    String? licensePlate,
    bool? isActive,
    RiderType? riderType,
    EmploymentType? employmentType,
  }) =>
      Rider(
        riderType: riderType ?? this.riderType,
        employmentType: employmentType ?? this.employmentType,
        id: id,
        userId: userId,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        email: email,
        department: department ?? this.department,
        city: city ?? this.city,
        vehicleType: vehicleType ?? this.vehicleType,
        licensePlate: licensePlate ?? this.licensePlate,
        isActive: isActive ?? this.isActive,
        isVerified: isVerified,
      );
}

// ── Cotización y checkout (v3) ────────────────────────────────────────

/// Un producto que se quiere comprar.
class PurchaseLine {
  const PurchaseLine({required this.product, required this.quantity, this.size});
  final Product product;
  final int quantity;
  final String? size;
  double get total => product.finalPrice * quantity;
}

/// Envío cotizado: los productos de las tiendas de una misma zona viajan
/// juntos y pagan un solo delivery.
class ShipmentQuote {
  const ShipmentQuote({
    required this.originZone,
    required this.originDepartment,
    required this.originCity,
    required this.sellerIds,
    required this.lines,
    required this.isIntercity,
    required this.deliveryFee,
    this.intercityFee = 0,
    this.estimatedDays,
    this.deliveryType = DeliveryType.standard,
    this.estimatedDispatchDate,
    this.estimatedDeliveryDate,
    this.deliveryWindow,
    this.estimatedTravelMinutes,
    this.warehouseId,
  });

  /// v4 (estándar): día en que sale del depósito y día de entrega (`YYYY-MM-DD`).
  final String? estimatedDispatchDate;
  final String? estimatedDeliveryDate;

  /// Franja de entrega: reparto de la tarde ∩ horario del comprador.
  final ReceptionWindow? deliveryWindow;
  final int? estimatedTravelMinutes;
  final String? warehouseId;

  ShipmentQuote withType(DeliveryType type, double fee) => ShipmentQuote(
        originZone: originZone,
        originDepartment: originDepartment,
        originCity: originCity,
        sellerIds: sellerIds,
        lines: lines,
        isIntercity: isIntercity,
        deliveryFee: fee,
        intercityFee: intercityFee,
        estimatedDays: estimatedDays,
        deliveryType: type,
        estimatedDispatchDate: type.isPriority ? null : estimatedDispatchDate,
        estimatedDeliveryDate: type.isPriority ? null : estimatedDeliveryDate,
        deliveryWindow: type.isPriority ? null : deliveryWindow,
        estimatedTravelMinutes: estimatedTravelMinutes,
        warehouseId: type.isPriority ? null : warehouseId,
      );

  /// Tipo del envío; [deliveryFee] ya trae la tarifa de ese tipo.
  final DeliveryType deliveryType;

  final String originZone;
  final BolivianDepartment originDepartment;
  final String originCity;
  final List<String> sellerIds;
  final List<PurchaseLine> lines;
  final bool isIntercity;
  final double deliveryFee;
  final double intercityFee;
  final int? estimatedDays;

  double get totalFee => deliveryFee + intercityFee;
}

/// Producto que hoy no se puede comprar (`QuoteErrorDto`).
class QuoteError {
  const QuoteError({required this.productId, required this.message, this.size});
  final String productId;
  final String? size;
  final String message;

  bool matches(PurchaseLine l) => l.product.id == productId && l.size == size;
}

/// Resumen antes de pagar: `POST /cart/quote { addressId }` o
/// `POST /orders/quote { productId, quantity, size?, addressId }`
/// (`CheckoutQuoteResponseDto`). Mismo cálculo que el checkout, pero **no
/// reserva stock ni genera QR y no corta en el primer error**: cada producto
/// que no se puede comprar va en [errors]. «Pagar» solo con [canCheckout].
class CheckoutQuote {
  const CheckoutQuote({
    this.items = const [],
    this.stores = const [],
    this.coordinated = false,
    this.checkoutAllowed,
    this.shipments = const [],
    this.errors = const [],
    this.itemsAmount = 0,
    this.deliveryAmount = 0,
    this.deliveryType = DeliveryType.standard,
    this.deliveryError,
    this.deliveryOptions = const [],
    this.serviceFeeAmount = 0,
    this.serviceFeePerProduct = 1,
    this.dropoffZone,
    this.reception,
  });

  /// v4: tarifa de servicio (línea aparte en el resumen). [totalAmount] ya
  /// la incluye.
  final List<CheckoutStoreSummary> stores;
  final bool coordinated;
  final bool? checkoutAllowed;
  final double serviceFeeAmount;
  final double serviceFeePerProduct;

  /// Zona de la dirección de entrega.
  final DeliveryZone? dropoffZone;

  /// Horario de recepción usado (el del checkout o el de la dirección).
  final ReceptionWindow? reception;

  /// Tipo con el que salen los montos. Si se pidió PRIORITY y no aplica,
  /// vuelve STANDARD y [deliveryError] trae el motivo.
  final DeliveryType deliveryType;

  /// Motivo cuando se pidió PRIORITY y no aplica: bloquea el pago.
  final String? deliveryError;

  /// Siempre `[STANDARD, PRIORITY]`, con su precio, para pintar el selector.
  final List<DeliveryOption> deliveryOptions;

  DeliveryOption? optionOf(DeliveryType type) {
    for (final o in deliveryOptions) {
      if (o.type == type) return o;
    }
    return null;
  }

  /// El prioritario se puede elegir en este checkout.
  bool get priorityAvailable => optionOf(DeliveryType.priority)?.available ?? false;

  /// El estándar se puede elegir (v4: puede faltar depósito o no coincidir el horario).
  bool get standardAvailable => optionOf(DeliveryType.standard)?.available ?? true;

  /// Primer envío estándar con fecha estimada (para «Entrega estimada…»).
  ShipmentQuote? get firstEstimate {
    for (final s in shipments) {
      if (s.estimatedDeliveryDate != null) return s;
    }
    return null;
  }

  /// Productos que sí se pueden comprar (`items[]`).
  final List<PurchaseLine> items;
  final List<ShipmentQuote> shipments;
  final List<QuoteError> errors;
  final double itemsAmount;
  final double deliveryAmount;

  String get currency => 'BOB';
  double get totalAmount => itemsAmount + deliveryAmount + serviceFeeAmount;
  bool get canCheckout => checkoutAllowed ?? (errors.isEmpty && items.isNotEmpty && deliveryError == null);

  String? errorFor(PurchaseLine l) {
    for (final e in errors) {
      if (e.matches(l)) return e.message;
    }
    return null;
  }
}

/// Opción del selector de delivery (`DeliveryOptionDto`). Montos null si
/// no está disponible.
class DeliveryOption {
  const DeliveryOption({required this.type, required this.available, this.reason, this.deliveryAmount, this.totalAmount});
  final DeliveryType type;
  final bool available;
  final String? reason;
  final double? deliveryAmount;
  final double? totalAmount;
}

/// Errores del prioritario (mismos textos que el backend).
abstract final class PriorityDeliveryErrors {
  static const sameCityOnly = 'El delivery prioritario solo está disponible para envíos dentro de la misma ciudad';
  static const notInCity = 'El delivery prioritario no está disponible en esta ciudad';
  static const lowerThanFee = 'La tarifa prioritaria no puede ser menor que la tarifa normal';

  /// 05-11-2026: no hay motos de un turno prioritario en curso para la zona
  /// de la tienda.
  static const noRidersOnShift = 'Ahora no hay motos de delivery prioritario en turno en esta zona';

  /// 05-11 noche (BT2): hay motos en turno pero todas están ocupadas.
  static const allRidersBusy = 'Todas las motos de delivery prioritario están ocupadas en este momento. Prueba en unos minutos o elige el envío estándar';

  /// v4: el prioritario lleva un solo paquete de una sola tienda.
  static const singleStore = 'El delivery prioritario lleva un solo paquete de una sola tienda: tu compra tiene productos de varias tiendas';
}

/// Mensajes v4 del checkout (zona, pin, depósito y horario).
abstract final class CheckoutV4Errors {
  static const addressNeedsUpdate = 'Actualiza esta dirección: elige tu zona y marca tu ubicación en el mapa';
  static const zoneInactive = 'La zona de tu dirección ya no está disponible: elige otra zona';
  static String storeWithoutLocation(String store) =>
      'La tienda $store aún no configuró su ubicación de recojo (zona y pin en el mapa)';
  static String receptionMismatch(String window) =>
      'Tu horario de recepción ($window) no coincide con el reparto de la tarde (14:00–19:00). Cámbialo o elige delivery prioritario';
  static String noWarehouse(String area) => 'El delivery estándar no está disponible: todavía no hay depósito en $area';
}

/// `GET /payment-intents/:id` (`PaymentIntentDetailDto`): lo mismo que
/// devolvió el checkout (pago, envíos y órdenes) para reabrir la pantalla de
/// pago, hacer polling o agrupar «Mis compras». `qrData` es null cuando el
/// QR ya no se puede pagar.
class PaymentIntentDetail {
  const PaymentIntentDetail({required this.intent, required this.orders, required this.shipments});
  final PaymentIntent intent;
  final List<Order> orders;
  final List<Shipment> shipments;

  /// `qrData != null`: el QR todavía se puede pagar.
  bool get hasQr => intent.isAwaiting && !intent.isClockExpired;
  String? get featuredPlacementId => intent.featuredPlacementId;
}

/// Fila de `GET /admin/delivery/report` (`DeliveryReportItemDto`, v3).
class DeliveryReportItem {
  const DeliveryReportItem({
    required this.rider,
    required this.deliveries,
    required this.pickups,
    required this.dropoffs,
    required this.collectedFees,
    this.priorityDeliveries = 0,
    this.priorityFees = 0,
  });
  final Rider rider;

  /// Envíos prioritarios en los que participó y sus tarifas.
  final int priorityDeliveries;
  final double priorityFees;

  /// Entregas al comprador (local, o tramo final de un interciudad).
  final int deliveries;

  /// Envíos que recogió en las tiendas.
  final int pickups;

  /// Tramos finales de interciudad.
  final int dropoffs;

  /// Costo de envío de lo que entregó (se le paga fuera de la app).
  final double collectedFees;
}

/// `GET /admin/delivery/report?from=&to=` → `{ items[], totalFees }`.
class DeliveryReport {
  const DeliveryReport({
    required this.from,
    required this.to,
    required this.items,
    required this.totalShipments,
    required this.totalFees,
    this.standard = const DeliveryTypeTotals(),
    this.priority = const DeliveryTypeTotals(),
  });
  final DateTime from;
  final DateTime to;
  final List<DeliveryReportItem> items;
  final int totalShipments;

  /// Cuenta cada envío una vez (antes se sumaban dos veces los interciudad
  /// con repartidor de origen y de destino).
  final double totalFees;

  /// `byDeliveryType.STANDARD` / `byDeliveryType.PRIORITY`.
  final DeliveryTypeTotals standard;
  final DeliveryTypeTotals priority;

  DeliveryTypeTotals of(DeliveryType t) => t.isPriority ? priority : standard;
}

/// `{ shipments, fees }` de un tipo de delivery en el reporte.
class DeliveryTypeTotals {
  const DeliveryTypeTotals({this.shipments = 0, this.fees = 0});
  final int shipments;
  final double fees;
}

typedef CheckoutStoreSummary = ({String sellerId, String storeName, double itemsAmount, double serviceFeeAmount});
