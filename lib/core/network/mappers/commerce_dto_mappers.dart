import '../../../features/catalog/presentation/models/catalog_models.dart';
import '../../constants/app_enums.dart';
import '../../constants/delivery_zones.dart';
import '../../models/commerce_models.dart';
import '../../models/delivery_profit_requests.dart';
import '../../models/paged.dart';
import '../dto/dto.dart';
import 'catalog_dto_mappers.dart';
import 'people.dart';

// DTOs de compras y reparto (backend v3) → modelos de la app.

/// Vida de un QR de cobro (15 min).
const Duration kQrLifetime = Duration(minutes: 15);

/// Busca el producto completo en el catálogo cargado (si lo hay).
typedef ProductOf = Product? Function(String productId);

// ── Zonas (v4) ─────────────────────────────────────────────────────────

extension DeliveryZoneViewEntityMapper on DeliveryZoneViewEntity {
  DeliveryZone toDomain() =>
      DeliveryZone(id: id, name: name, code: code, color: color, textColor: textColor, city: city, department: department);
}

extension DeliveryZoneDtoMapper on DeliveryZoneDto {
  DeliveryZone toDomain() => DeliveryZone(
        id: id,
        name: name,
        code: code,
        color: color,
        textColor: textColor,
        city: city,
        department: department,
        area: area,
        sortOrder: sortOrder,
      );
}

extension AdminDeliveryZoneDtoMapper on AdminDeliveryZoneDto {
  DeliveryZone toDomain() => DeliveryZone(
        id: id,
        name: name,
        code: code,
        color: color,
        textColor: textColor,
        city: city,
        department: department,
        area: area,
        sortOrder: sortOrder,
        isActive: isActive,
      );
}

// ── Direcciones ────────────────────────────────────────────────────────

extension BuyerAddressEntityMapper on BuyerAddressEntity {
  Address toDomain() => Address(
        id: id,
        label: label,
        department: department,
        city: city,
        zone: zone?.toDomain(),
        reference: reference,
        phone: phone,
        lat: lat,
        lng: lng,
        receptionFrom: receptionFrom,
        receptionTo: receptionTo,
        needsUpdate: needsUpdate,
        isDefault: isDefault,
      );
}

/// v4: `{ zoneId, lat, lng, phone, reference?, label?, isDefault?,
/// receptionFrom?, receptionTo? }`. `department`/`city` los copia el backend
/// de la zona; `address` ya no se acepta.
CreateAddressDto createAddressDtoFrom(Address a) => CreateAddressDto(
      label: a.label,
      zoneId: a.zoneId ?? '',
      lat: a.lat ?? 0,
      lng: a.lng ?? 0,
      reference: a.reference,
      phone: a.phone,
      receptionFrom: a.receptionFrom,
      receptionTo: a.receptionTo,
      isDefault: a.isDefault,
    );

/// Edición: sin horario se manda `null` explícito para borrarlo.
UpdateAddressDto updateAddressDtoFrom(Address a) => UpdateAddressDto(
      label: a.label,
      zoneId: a.zoneId,
      lat: a.lat,
      lng: a.lng,
      reference: a.reference,
      phone: a.phone,
      receptionFrom: a.receptionFrom,
      receptionTo: a.receptionTo,
      isDefault: a.isDefault,
      nullFields: a.reception == null ? const {'receptionFrom', 'receptionTo'} : const {},
    );

// ── QR de cobro ────────────────────────────────────────────────────────

bool _intentWasPaid(IntentStatus s) => s == IntentStatus.paid || s == IntentStatus.partiallyRefunded || s == IntentStatus.refunded;

extension PaymentIntentEntityMapper on PaymentIntentEntity {
  /// v3 trae `buyerId`/`sellerId`, `createdAt`, `paidAt` y `refundedAmount`.
  /// [ownerId] solo hace falta si se quiere otro dueño (por defecto, el
  /// comprador del checkout o la tienda del destacado). [qrImage]:
  /// `qrData.qrImageBase64` del checkout o del detalle.
  PaymentIntent toDomain({
    String? ownerId,
    String? qrImage,
    String? reportTicketId,
    String? featuredPlacementId,
  }) =>
      PaymentIntent(
        id: id,
        purpose: purpose,
        ownerId: ownerId ?? (purpose == PaymentPurpose.featured ? sellerId : buyerId) ?? buyerId ?? sellerId ?? '',
        itemsAmount: itemsAmount,
        deliveryAmount: deliveryAmount,
        status: status,
        createdAt: createdAt,
        qrExpiresAt: qrExpiresAt,
        qrImage: qrImage ?? qrCodeUrl,
        paidAt: paidAt ?? (_intentWasPaid(status) ? updatedAt : null),
        refundedAmount: refundedAmount,
        reportTicketId: reportTicketId,
        featuredPlacementId: featuredPlacementId,
        serviceFeeAmount: serviceFeeAmount,
        subscriptionId: subscriptionId,
        checkoutTotalAmount: totalAmount > 0 ? totalAmount : null,
      );
}

/// Resumen del QR que viene en cada compra de `my-purchases`.
extension IntentSummaryDtoMapper on IntentSummaryDto {
  PaymentIntent toDomain({required String ownerId}) => PaymentIntent(
        id: id,
        purpose: PaymentPurpose.checkout,
        ownerId: ownerId,
        itemsAmount: itemsAmount,
        deliveryAmount: deliveryAmount,
        status: status,
        createdAt: createdAt,
        qrExpiresAt: qrExpiresAt,
        paidAt: paidAt,
        // El resumen no trae la tarifa aparte: es lo que sobra del total.
        serviceFeeAmount: (totalAmount - itemsAmount - deliveryAmount) > 0 ? totalAmount - itemsAmount - deliveryAmount : 0,
      );
}

// ── Envíos ─────────────────────────────────────────────────────────────

/// Nombre de un repartidor por su `DeliveryProfile.id` (respaldo cuando la
/// respuesta no trae `pickupRider` / `dropoffRider`).
typedef RiderNameOf = String? Function(String deliveryProfileId);

extension RiderContactDtoMapper on RiderContactDto {
  RiderContact toDomain() =>
      RiderContact(id: id, displayName: displayName, phone: phone, vehicleType: vehicleType, licensePlate: licensePlate);
}

Shipment _shipment({
  required String id,
  required String paymentIntentId,
  required DeliveryStatus status,
  required bool isIntercity,
  required BolivianDepartment originDepartment,
  required String originCity,
  required BolivianDepartment destDepartment,
  required String destCity,
  required String buyerId,
  required String buyerName,
  required DeliveryZoneViewEntity? dropoffZone,
  required double? dropoffLat,
  required double? dropoffLng,
  required String? receptionFrom,
  required String? receptionTo,
  required String? originWarehouseId,
  required String? destWarehouseId,
  required DateTime? estimatedDispatchDate,
  String? estimatedDispatchLabel,
  required String? dropoffReference,
  required String dropoffPhone,
  required String? pickupDeliveryId,
  required String? dropoffDeliveryId,
  required RiderContactDto? pickupRider,
  required RiderContactDto? dropoffRider,
  required String? carrierName,
  required String? carrierTrackingCode,
  required double deliveryFee,
  required double intercityFee,
  required int estimatedDays,
  required int codeAttempts,
  required DateTime createdAt,
  required DateTime updatedAt,
  required DateTime? assignedAt,
  required DateTime? pickedUpAt,
  required DateTime? dispatchedAt,
  required DateTime? arrivedAt,
  required DateTime? deliveredAt,
  required String? failedReason,
  required String? proofPhotoUrl,
  required bool deliveryFeeRefunded,
  required RiderNameOf? riderName,
  required String? deliveryCode,
  DeliveryType deliveryType = DeliveryType.standard,
}) =>
    Shipment(
      dropoffZone: dropoffZone?.toDomain(),
      dropoffLat: dropoffLat,
      dropoffLng: dropoffLng,
      receptionFrom: receptionFrom,
      receptionTo: receptionTo,
      originWarehouseId: originWarehouseId,
      destWarehouseId: destWarehouseId,
      estimatedDispatchDate: estimatedDispatchDate,
      estimatedDispatchLabel: estimatedDispatchLabel,
      deliveryType: deliveryType,
      id: id,
      paymentIntentId: paymentIntentId,
      status: status,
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
      estimatedDays: estimatedDays > 0 ? estimatedDays : null,
      createdAt: createdAt,
      updatedAt: updatedAt,
      pickupRiderId: pickupDeliveryId,
      pickupRiderName: pickupRider?.displayName ?? (pickupDeliveryId == null ? null : riderName?.call(pickupDeliveryId)),
      pickupRider: pickupRider?.toDomain(),
      dropoffRiderId: dropoffDeliveryId,
      dropoffRiderName: dropoffRider?.displayName ?? (dropoffDeliveryId == null ? null : riderName?.call(dropoffDeliveryId)),
      dropoffRider: dropoffRider?.toDomain(),
      carrierName: carrierName,
      carrierTrackingCode: carrierTrackingCode,
      codeAttempts: codeAttempts,
      deliveryCode: deliveryCode,
      assignedAt: assignedAt,
      pickedUpAt: pickedUpAt,
      dispatchedAt: dispatchedAt,
      arrivedAt: arrivedAt,
      deliveredAt: deliveredAt,
      failedReason: failedReason,
      proofPhotoUrl: proofPhotoUrl,
      deliveryFeeRefunded: deliveryFeeRefunded,
    );

extension ShipmentEntityMapper on ShipmentEntity {
  /// [buyerName]: la entidad no lo trae (sale de la orden o del perfil).
  /// [deliveryCode]: solo lo ve el comprador (`GET /orders/:id/delivery-code`).
  Shipment toDomain({required String buyerName, RiderNameOf? riderName, String? deliveryCode}) => _shipment(
        id: id, paymentIntentId: paymentIntentId, status: status, isIntercity: isIntercity,
        originDepartment: originDepartment, originCity: originCity, destDepartment: destDepartment, destCity: destCity,
        buyerId: buyerId, buyerName: buyerName, dropoffReference: dropoffReference,
        dropoffZone: dropoffZone, dropoffLat: dropoffLat, dropoffLng: dropoffLng,
        receptionFrom: receptionFrom, receptionTo: receptionTo, originWarehouseId: originWarehouseId,
        destWarehouseId: destWarehouseId, estimatedDispatchDate: estimatedDispatchDate, estimatedDispatchLabel: estimatedDispatchLabel,
        dropoffPhone: dropoffPhone, pickupDeliveryId: pickupDeliveryId, dropoffDeliveryId: dropoffDeliveryId,
        pickupRider: pickupRider, dropoffRider: dropoffRider,
        carrierName: carrierName, carrierTrackingCode: carrierTrackingCode, deliveryFee: deliveryFee, intercityFee: intercityFee,
        estimatedDays: estimatedDays, codeAttempts: codeAttempts, createdAt: createdAt, updatedAt: updatedAt,
        assignedAt: assignedAt, pickedUpAt: pickedUpAt, dispatchedAt: dispatchedAt, arrivedAt: arrivedAt,
        deliveredAt: deliveredAt, failedReason: failedReason, proofPhotoUrl: proofPhotoUrl,
        deliveryFeeRefunded: deliveryFeeRefunded, riderName: riderName, deliveryCode: deliveryCode,
        deliveryType: deliveryType,
      );
}

extension RiderShipmentDtoMapper on RiderShipmentDto {
  /// Envío del pool o del repartidor. En el pool `dropoff*` y `buyerName`
  /// llegan vacíos hasta que el repartidor lo toma.
  Shipment toDomain({RiderNameOf? riderName}) => _shipment(
        id: id, paymentIntentId: paymentIntentId, status: status, isIntercity: isIntercity,
        originDepartment: originDepartment, originCity: originCity, destDepartment: destDepartment, destCity: destCity,
        buyerId: buyerId, buyerName: buyerName ?? '', dropoffReference: dropoffReference,
        dropoffZone: dropoffZone, dropoffLat: dropoffLat, dropoffLng: dropoffLng,
        receptionFrom: receptionFrom, receptionTo: receptionTo, originWarehouseId: originWarehouseId,
        destWarehouseId: destWarehouseId, estimatedDispatchDate: estimatedDispatchDate,
        dropoffPhone: dropoffPhone, pickupDeliveryId: pickupDeliveryId, dropoffDeliveryId: dropoffDeliveryId,
        pickupRider: pickupRider, dropoffRider: dropoffRider,
        carrierName: carrierName, carrierTrackingCode: carrierTrackingCode, deliveryFee: deliveryFee, intercityFee: intercityFee,
        estimatedDays: estimatedDays, codeAttempts: codeAttempts, createdAt: createdAt, updatedAt: updatedAt,
        assignedAt: assignedAt, pickedUpAt: pickedUpAt, dispatchedAt: dispatchedAt, arrivedAt: arrivedAt,
        deliveredAt: deliveredAt, failedReason: failedReason, proofPhotoUrl: proofPhotoUrl,
        deliveryFeeRefunded: deliveryFeeRefunded, riderName: riderName, deliveryCode: null,
        deliveryType: deliveryType,
      );

  /// Órdenes del envío (una por tienda, producto y talla) para el
  /// repartidor: la parada de recojo sale de `product.seller`.
  List<({String orderId, int quantity, String? size, String title, String storeName, StorePickup? pickup, DateTime? pickedUpAt})>
      get stops => [
            for (final o in orders)
              (
                orderId: o.id,
                quantity: o.quantity,
                size: o.size,
                title: o.product.title,
                storeName: o.product.seller.storeName,
                pickup: o.product.seller.toPickup(),
                pickedUpAt: o.pickedUpAt,
              ),
          ];
}

// ── Órdenes ────────────────────────────────────────────────────────────

/// ¿Se cobró alguna vez? (para distinguir «cancelado sin cobro» de
/// «reembolsado»).
bool orderWasPaid(PaymentStatus payment, IntentStatus? intent) {
  if (payment == PaymentStatus.awaitingQr) return false;
  if (intent == null) return payment != PaymentStatus.refunded;
  return _intentWasPaid(intent);
}

Order _order({
  required String id,
  required String buyerId,
  required String buyerName,
  required Product product,
  required int quantity,
  required String? size,
  required double totalAmount,
  required double? commissionPercentage,
  required DeliveryStatus deliveryStatus,
  required PaymentStatus paymentStatus,
  required DateTime? confirmationDeadline,
  required DateTime? readyAt,
  required String? readyById,
  required DateTime? pickedUpAt,
  required String paymentIntentId,
  required String shipmentId,
  required DateTime createdAt,
  IntentStatus? intentStatus,
  String? disputeReason,
  String? readyBy,
  String? storeName,
  RiderContact? pickupRider,
  DeliveryType deliveryType = DeliveryType.standard,
  double? unitCost,
  bool showProfit = false,
  String fulfillmentMode = 'PLATFORM_DELIVERY',
  DateTime? sellerDeliveredAt,
  DateTime? buyerConfirmedAt,
  DateTime? sellerNotDeliveredAt,
  DateTime? reviewRequestedAt,
  bool? canRequestReview,
  double serviceFeeAmount = 0,
  String? warehouseId,
  String? shelfCode,
  DateTime? receivedAtWarehouseAt,
  int labelVersion = 0,
  String? pickupStopId,
  DateTime? payoutFailedAt,
  PayoutFailureCode? payoutFailureCode,
  String? payoutFailureReason,
}) =>
    Order(
      payoutFailedAt: payoutFailedAt,
      payoutFailureCode: payoutFailureCode,
      payoutFailureReason: payoutFailureReason,
      fulfillmentMode: fulfillmentMode,
      sellerDeliveredAt: sellerDeliveredAt,
      buyerConfirmedAt: buyerConfirmedAt,
      sellerNotDeliveredAt: sellerNotDeliveredAt,
      reviewRequestedAt: reviewRequestedAt,
      canRequestReview: canRequestReview,
      serviceFeeAmount: serviceFeeAmount,
      warehouseId: warehouseId,
      shelfCode: shelfCode,
      receivedAtWarehouseAt: receivedAtWarehouseAt,
      labelVersion: labelVersion,
      pickupStopId: pickupStopId,
      deliveryType: deliveryType,
      unitCost: unitCost,
      showProfit: showProfit,
      id: id,
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: product.sellerId,
      items: [
        OrderItem(
          product: product,
          quantity: quantity,
          priceAtPurchase: quantity == 0 ? totalAmount : totalAmount / quantity,
          size: size,
        ),
      ],
      totalAmount: totalAmount,
      createdAt: createdAt,
      paymentIntentId: paymentIntentId,
      shipmentId: shipmentId,
      deliveryStatus: deliveryStatus,
      paymentStatus: paymentStatus,
      disputeReason: disputeReason,
      confirmationDeadline: confirmationDeadline,
      readyAt: readyAt,
      readyBy: readyBy,
      readyById: readyById,
      pickedUpAt: pickedUpAt,
      // Congelada al comprar; el payout la usa aunque la tienda cambie de plan.
      commissionPercentage: commissionPercentage ?? 5,
      wasPaid: orderWasPaid(paymentStatus, intentStatus),
      storeName: storeName,
      pickupRider: pickupRider,
    );

extension OrderTicketEntityMapper on OrderTicketEntity {
  /// [product]: el producto de la orden (la entidad solo trae `productId`).
  /// [buyerName]: `displayName` del comprador. [readyBy]: nombre de quien
  /// la marcó lista (`readyById`). [disputeReason]: motivo del ticket ORDER.
  Order toDomain({
    required Product product,
    required String buyerName,
    IntentStatus? intentStatus,
    String? disputeReason,
    String? readyBy,
    String? storeName,
    double? unitCost,
    bool showProfit = false,
    DeliveryType deliveryType = DeliveryType.standard,
  }) =>
      _order(
        id: id, buyerId: buyerId, buyerName: buyerName, product: product, quantity: quantity, size: size,
        totalAmount: totalAmount, commissionPercentage: commissionPercentage, deliveryStatus: deliveryStatus,
        paymentStatus: paymentStatus, confirmationDeadline: confirmationDeadline, readyAt: readyAt, readyById: readyById,
        pickedUpAt: pickedUpAt, paymentIntentId: paymentIntentId, shipmentId: shipmentId ?? '', createdAt: createdAt,
        intentStatus: intentStatus, disputeReason: disputeReason, readyBy: readyBy, storeName: storeName,
        unitCost: unitCost, showProfit: showProfit, deliveryType: deliveryType,
        fulfillmentMode: fulfillmentMode,
        sellerDeliveredAt: sellerDeliveredAt,
        buyerConfirmedAt: buyerConfirmedAt,
        sellerNotDeliveredAt: sellerNotDeliveredAt,
        reviewRequestedAt: reviewRequestedAt,
        canRequestReview: canRequestReview,
        serviceFeeAmount: serviceFeeAmount, warehouseId: warehouseId, shelfCode: shelfCode,
        receivedAtWarehouseAt: receivedAtWarehouseAt, labelVersion: labelVersion, pickupStopId: pickupStopId,
        payoutFailedAt: payoutFailedAt, payoutFailureCode: payoutFailureCode, payoutFailureReason: payoutFailureReason,
      );
}

/// `GET /orders/:id`: orden + producto + comprador + envío + QR.
extension OrderDetailDtoMapper on OrderDetailDto {
  Order toDomain({ProductOf? productOf, String? disputeReason}) => _order(
        id: id, buyerId: buyerId, buyerName: buyer.user.displayName, product: productOf?.call(productId) ?? product.toDomain(),
        quantity: quantity, size: size, totalAmount: totalAmount, commissionPercentage: commissionPercentage,
        deliveryStatus: deliveryStatus, paymentStatus: paymentStatus, confirmationDeadline: confirmationDeadline,
        readyAt: readyAt, readyById: readyById, pickedUpAt: pickedUpAt, paymentIntentId: paymentIntentId,
        shipmentId: shipmentId ?? '', createdAt: createdAt, intentStatus: paymentIntent.status, disputeReason: disputeReason,
        readyBy: readyBy?.displayName, storeName: product.seller.storeName, pickupRider: shipment?.pickupRider?.toDomain(),
        deliveryType: shipment?.deliveryType ?? DeliveryType.standard,
        fulfillmentMode: fulfillmentMode,
        sellerDeliveredAt: sellerDeliveredAt,
        buyerConfirmedAt: buyerConfirmedAt,
        sellerNotDeliveredAt: sellerNotDeliveredAt,
        reviewRequestedAt: reviewRequestedAt,
        canRequestReview: canRequestReview,
        serviceFeeAmount: serviceFeeAmount, warehouseId: warehouseId, shelfCode: shelfCode,
        receivedAtWarehouseAt: receivedAtWarehouseAt, labelVersion: labelVersion, pickupStopId: pickupStopId,
        payoutFailedAt: payoutFailedAt, payoutFailureCode: payoutFailureCode, payoutFailureReason: payoutFailureReason,
      );
}

/// Ítem de `GET /orders/my-purchases` (v3: con tienda, envío, QR y reseña).
extension PurchaseListItemDtoMapper on PurchaseListItemDto {
  Order toDomain({required String buyerName, ProductOf? productOf}) => _order(
        id: id, buyerId: buyerId, buyerName: buyerName,
        product: productOf?.call(productId) ??
            productStub(
              id: product.id, title: product.title, price: product.price, imageUrls: product.imageUrls,
              sellerId: product.seller.id,
            ),
        quantity: quantity, size: size, totalAmount: totalAmount, commissionPercentage: commissionPercentage,
        deliveryStatus: deliveryStatus, paymentStatus: paymentStatus, confirmationDeadline: confirmationDeadline,
        readyAt: readyAt, readyById: readyById, pickedUpAt: pickedUpAt, paymentIntentId: paymentIntentId,
        shipmentId: shipmentId ?? '', createdAt: createdAt, intentStatus: paymentIntent.status,
        storeName: product.seller.storeName, pickupRider: shipment?.pickupRider?.toDomain(),
        deliveryType: shipment?.deliveryType ?? DeliveryType.standard,
        fulfillmentMode: fulfillmentMode,
        sellerDeliveredAt: sellerDeliveredAt,
        buyerConfirmedAt: buyerConfirmedAt,
        sellerNotDeliveredAt: sellerNotDeliveredAt,
        reviewRequestedAt: reviewRequestedAt,
        canRequestReview: canRequestReview,
        serviceFeeAmount: serviceFeeAmount, warehouseId: warehouseId, shelfCode: shelfCode,
        receivedAtWarehouseAt: receivedAtWarehouseAt, labelVersion: labelVersion, pickupStopId: pickupStopId,
        payoutFailedAt: payoutFailedAt, payoutFailureCode: payoutFailureCode, payoutFailureReason: payoutFailureReason,
      );
}

/// Ítem de `GET /orders/my-sales` (v3: comprador, talla, `netAmount`,
/// `readyBy` y repartidor que la recogió).
extension SaleListItemDtoMapper on SaleListItemDto {
  /// [showProfit]: la respuesta trajo `unitCost` / `costAmount` / `profit`
  /// (solo el dueño). El DTO no distingue «clave ausente» de `null`, así que
  /// quien parsea el JSON lo indica con [saleHasProfit] (`'profit' in venta`).
  /// [sellerId]: la tienda propia (la venta no la trae).
  Order toDomain({ProductOf? productOf, String? storeName, bool showProfit = false, String sellerId = ''}) => _order(
        id: id, buyerId: buyerId, buyerName: buyer.displayName,
        product: productOf?.call(productId) ?? productStub(id: product.id, title: product.title, imageUrls: product.imageUrls, sellerId: sellerId),
        quantity: quantity, size: size, totalAmount: totalAmount, commissionPercentage: commissionPercentage,
        deliveryStatus: deliveryStatus, paymentStatus: paymentStatus, confirmationDeadline: confirmationDeadline,
        readyAt: readyAt, readyById: readyById, pickedUpAt: pickedUpAt, paymentIntentId: paymentIntentId,
        shipmentId: shipmentId ?? '', createdAt: createdAt,
        // `my-sales` también trae compras cuyo QR venció sin pagarse
        // (REFUNDED, sin preparar): esas no se cobraron.
        intentStatus: paymentStatus == PaymentStatus.awaitingQr ||
                (paymentStatus == PaymentStatus.refunded && readyAt == null && pickedUpAt == null &&
                    deliveryStatus == DeliveryStatus.awaitingStore)
            ? IntentStatus.expired
            : IntentStatus.paid,
        readyBy: readyBy?.displayName, storeName: storeName, pickupRider: shipment?.pickupRider?.toDomain(),
        deliveryType: shipment?.deliveryType ?? DeliveryType.standard, unitCost: unitCost, showProfit: showProfit,
        fulfillmentMode: fulfillmentMode,
        sellerDeliveredAt: sellerDeliveredAt,
        buyerConfirmedAt: buyerConfirmedAt,
        sellerNotDeliveredAt: sellerNotDeliveredAt,
        reviewRequestedAt: reviewRequestedAt,
        canRequestReview: canRequestReview,
        serviceFeeAmount: serviceFeeAmount, warehouseId: warehouseId, shelfCode: shelfCode,
        receivedAtWarehouseAt: receivedAtWarehouseAt, labelVersion: labelVersion, pickupStopId: pickupStopId,
        payoutFailedAt: payoutFailedAt, payoutFailureCode: payoutFailureCode, payoutFailureReason: payoutFailureReason,
      );
}

/// `'profit' in venta`: el dueño recibe la ganancia, el encargado no.
bool saleHasProfit(Json sale) => sale.containsKey('profit');

extension PurchaseListResponseDtoMapper on PurchaseListResponseDto {
  Paged<Order> toDomain({required String buyerName, ProductOf? productOf}) => Paged(
        data: [for (final o in data) o.toDomain(buyerName: buyerName, productOf: productOf)],
        total: total,
        page: page,
        limit: limit,
      );

  /// Los QR de las compras de esta página (para agrupar por compra).
  List<PaymentIntent> intents({required String ownerId}) {
    final seen = <String>{};
    return [
      for (final o in data)
        if (seen.add(o.paymentIntent.id)) o.paymentIntent.toDomain(ownerId: ownerId),
    ];
  }
}

extension SalesListResponseDtoMapper on SalesListResponseDto {
  /// [showProfit]: `saleHasProfit` del primer ítem del JSON crudo.
  Paged<Order> toDomain({ProductOf? productOf, String? storeName, bool showProfit = false, String sellerId = ''}) => Paged(
        data: [for (final o in data) o.toDomain(productOf: productOf, storeName: storeName, showProfit: showProfit, sellerId: sellerId)],
        total: total,
        page: page,
        limit: limit,
      );
}

extension IntentOrderDtoMapper on IntentOrderDto {
  Order toDomain({required String buyerName, IntentStatus? intentStatus, ProductOf? productOf}) => _order(
        id: id, buyerId: buyerId, buyerName: buyerName,
        product: productOf?.call(productId) ??
            productStub(
              id: product.id, title: product.title, price: product.price, imageUrls: product.imageUrls,
              sellerId: product.seller.id,
            ),
        quantity: quantity, size: size, totalAmount: totalAmount, commissionPercentage: commissionPercentage,
        deliveryStatus: deliveryStatus, paymentStatus: paymentStatus, confirmationDeadline: confirmationDeadline,
        readyAt: readyAt, readyById: readyById, pickedUpAt: pickedUpAt, paymentIntentId: paymentIntentId,
        shipmentId: shipmentId ?? '', createdAt: createdAt, intentStatus: intentStatus, storeName: product.seller.storeName,
        fulfillmentMode: fulfillmentMode,
        sellerDeliveredAt: sellerDeliveredAt,
        buyerConfirmedAt: buyerConfirmedAt,
        sellerNotDeliveredAt: sellerNotDeliveredAt,
        reviewRequestedAt: reviewRequestedAt,
        canRequestReview: canRequestReview,
        serviceFeeAmount: serviceFeeAmount, warehouseId: warehouseId, shelfCode: shelfCode,
        receivedAtWarehouseAt: receivedAtWarehouseAt, labelVersion: labelVersion, pickupStopId: pickupStopId,
        payoutFailedAt: payoutFailedAt, payoutFailureCode: payoutFailureCode, payoutFailureReason: payoutFailureReason,
      );
}

/// `GET /payment-intents/:id` y la respuesta del checkout.
extension PaymentIntentDetailDtoMapper on PaymentIntentDetailDto {
  PaymentIntentDetail toDomain({required String buyerName, ProductOf? productOf}) {
    final intent = paymentIntent.toDomain(qrImage: qrData?.qrImageBase64, featuredPlacementId: featuredPlacement?.id);
    return PaymentIntentDetail(
      intent: intent,
      orders: [for (final o in orders) o.toDomain(buyerName: buyerName, intentStatus: intent.status, productOf: productOf)],
      shipments: [for (final s in shipments) s.toDomain(buyerName: buyerName)],
    );
  }
}

// ── Checkout ───────────────────────────────────────────────────────────

PaymentIntentDetail _checkoutDetail({
  required PaymentIntentEntity paymentIntent,
  required QrDataDto qrData,
  required List<ShipmentEntity> shipments,
  required List<OrderTicketEntity> orders,
  required String buyerName,
  ProductOf? productOf,
}) {
  final intent = paymentIntent.toDomain(qrImage: qrData.qrImageBase64.isEmpty ? null : qrData.qrImageBase64);
  final types = {for (final s in shipments) s.id: s.deliveryType};
  return PaymentIntentDetail(
    intent: intent,
    shipments: [for (final s in shipments) s.toDomain(buyerName: buyerName)],
    orders: [
      for (final o in orders)
        o.toDomain(
          product: productOf?.call(o.productId) ?? productStub(id: o.productId, title: 'Producto'),
          buyerName: buyerName,
          intentStatus: intent.status,
          // `shipments[].deliveryType`: todas las órdenes del envío lo comparten.
          deliveryType: types[o.shipmentId] ?? DeliveryType.standard,
        ),
    ],
  );
}

/// Respuesta de `POST /cart/checkout { addressId, deliveryType? }`: un QR,
/// sus envíos (con `deliveryType` y la tarifa cobrada) y sus órdenes.
extension CheckoutResponseDtoMapper on CheckoutResponseDto {
  PaymentIntentDetail toDomain({required String buyerName, ProductOf? productOf}) => _checkoutDetail(
        paymentIntent: paymentIntent,
        qrData: qrData,
        shipments: shipments,
        orders: orders,
        buyerName: buyerName,
        productOf: productOf,
      );
}

/// Respuesta de `POST /orders` («Comprar ahora»), misma forma que el checkout.
extension OrderWithQrDtoMapper on OrderWithQrDto {
  PaymentIntentDetail toDomain({required String buyerName, ProductOf? productOf}) => _checkoutDetail(
        paymentIntent: paymentIntent,
        qrData: qrData,
        shipments: shipments,
        orders: orders,
        buyerName: buyerName,
        productOf: productOf,
      );
}

// ── Cotización ─────────────────────────────────────────────────────────

/// `POST /cart/quote` y `POST /orders/quote` → [CheckoutQuote].
extension CheckoutQuoteResponseDtoMapper on CheckoutQuoteResponseDto {
  CheckoutQuote toDomain({ProductOf? productOf}) {
    final lines = <PurchaseLine>[
      for (final i in items)
        PurchaseLine(
          product: productOf?.call(i.productId) ??
              productStub(
                id: i.productId,
                title: i.title,
                price: i.unitPrice,
                imageUrls: [if (i.imageUrl != null) i.imageUrl!],
                sellerId: i.sellerId,
              ),
          quantity: i.quantity,
          size: i.size,
        ),
    ];
    final coordinatedQuoteAllowed = fulfillmentMode == 'COORDINATED' ? canCheckout : null;
    return CheckoutQuote(
      items: lines,
      shipments: [
        for (final s in shipments)
          ShipmentQuote(
            originZone: s.originZone,
            originDepartment: s.originDepartment,
            originCity: s.originCity,
            sellerIds: s.sellerIds,
            lines: lines.where((l) => s.productIds.contains(l.product.id)).toList(),
            isIntercity: s.isIntercity,
            deliveryFee: s.deliveryFee,
            intercityFee: s.intercityFee,
            estimatedDays: s.estimatedDays > 0 ? s.estimatedDays : null,
            deliveryType: s.deliveryType,
            estimatedDispatchDate: s.estimatedDispatchDate,
            estimatedDeliveryDate: s.estimatedDeliveryDate,
            deliveryWindow: s.deliveryWindow == null ? null : ReceptionWindow(s.deliveryWindow!.from, s.deliveryWindow!.to),
            estimatedTravelMinutes: s.estimatedTravelMinutes,
            warehouseId: s.warehouseId,
          ),
      ],
      serviceFeeAmount: serviceFeeAmount,
      serviceFeePerProduct: serviceFeePerProduct,
      coordinated: fulfillmentMode == 'COORDINATED',
      checkoutAllowed: coordinatedQuoteAllowed,
      stores: [for (final s in stores) (sellerId: s.sellerId, storeName: s.storeName, itemsAmount: s.itemsAmount, serviceFeeAmount: s.serviceFeeAmount)],
      dropoffZone: dropoffZone?.toDomain(),
      reception: reception == null ? null : ReceptionWindow(reception!.from, reception!.to),
      errors: [for (final e in errors) QuoteError(productId: e.productId, size: e.size, message: e.message)],
      itemsAmount: itemsAmount,
      deliveryAmount: deliveryAmount,
      deliveryType: deliveryType ?? DeliveryType.standard,
      deliveryError: deliveryError,
      deliveryOptions: [
        for (final o in deliveryOptions)
          DeliveryOption(
            type: o.type,
            available: o.available,
            reason: o.reason,
            deliveryAmount: o.deliveryAmount,
            totalAmount: o.totalAmount,
          ),
      ],
    );
  }
}

/// Línea de compra → body de `POST /orders/quote` y `POST /orders`.
/// [reception]: horario de recepción solo para esta compra (reemplaza al
/// de la dirección).
QuoteOrderDto quoteOrderDtoFrom(PurchaseLine l, String addressId, {DeliveryType? deliveryType, ReceptionWindow? reception}) =>
    QuoteOrderDto(
      productId: l.product.id,
      quantity: l.quantity,
      size: l.size,
      addressId: addressId,
      deliveryType: deliveryType,
      receptionFrom: reception?.from,
      receptionTo: reception?.to,
    );

CreateOrderDto createOrderDtoFrom(PurchaseLine l, String addressId, {DeliveryType? deliveryType, ReceptionWindow? reception}) =>
    CreateOrderDto(
      productId: l.product.id,
      quantity: l.quantity,
      size: l.size,
      addressId: addressId,
      deliveryType: deliveryType,
      receptionFrom: reception?.from,
      receptionTo: reception?.to,
    );

/// Body de `POST /cart/quote` y `POST /cart/checkout`.
CheckoutCartDto checkoutCartDtoFrom(String addressId, {DeliveryType? deliveryType, ReceptionWindow? reception}) =>
    CheckoutCartDto(addressId: addressId, deliveryType: deliveryType, receptionFrom: reception?.from, receptionTo: reception?.to);

// ── Tarifas y repartidores ─────────────────────────────────────────────

extension DeliveryRateEntityMapper on DeliveryRateEntity {
  DeliveryRate toDomain() =>
      DeliveryRate(id: id, department: department, city: city, fee: fee, isActive: isActive, priorityFee: priorityFee);
}

/// Body de `POST /admin/delivery/rates`. `priorityFee: null` **quita** el
/// prioritario (se manda explícito); omitirlo al actualizar conserva el
/// valor actual ([keepPriorityFee]).
Json upsertDeliveryRateBodyFrom(DeliveryRate r, {bool keepPriorityFee = false}) => DeliveryRateInput(
      department: r.department,
      city: r.city,
      fee: r.fee,
      priorityFee: r.priorityFee,
      keepPriorityFee: keepPriorityFee,
      isActive: r.isActive,
    ).toJson();

UpsertDeliveryRateDto upsertDeliveryRateDtoFrom(DeliveryRate r) => UpsertDeliveryRateDto(
    department: r.department, city: r.city, fee: r.fee, isActive: r.isActive, priorityFee: r.priorityFee);

extension IntercityRateEntityMapper on IntercityRateEntity {
  IntercityRate toDomain() => IntercityRate(
        id: id,
        originDepartment: originDepartment,
        destDepartment: destDepartment,
        shippingFee: shippingFee,
        extraDeliveryFee: extraDeliveryFee,
        estimatedDays: estimatedDays,
        isActive: isActive,
      );
}

UpsertIntercityRateDto upsertIntercityRateDtoFrom(IntercityRate r) => UpsertIntercityRateDto(
      originDepartment: r.originDepartment,
      destDepartment: r.destDepartment,
      shippingFee: r.shippingFee,
      extraDeliveryFee: r.extraDeliveryFee,
      estimatedDays: r.estimatedDays,
      isActive: r.isActive,
    );

extension AdminRiderDtoMapper on AdminRiderDto {
  Rider toDomain() => Rider(
        id: id,
        userId: userId,
        // v3: `user.displayName` (nunca vacío: si falta, el backend lo deriva del correo).
        name: user.displayName.isNotEmpty ? user.displayName : displayNameFromEmail(user.email, phone: user.phone, fallback: 'Repartidor'),
        phone: user.phone,
        email: user.email,
        department: department ?? BolivianDepartment.laPaz,
        city: DeliveryZones.normalizeCity(city ?? ''),
        vehicleType: vehicleType,
        licensePlate: licensePlate,
        isActive: isActive,
        isVerified: isVerified,
        riderType: riderType,
        employmentType: employmentType,
      );
}

CreateRiderDto createRiderDtoFrom({
  required String email,
  required String phone,
  required String password,
  required BolivianDepartment department,
  required String city,
  String? displayName,
  String? vehicleType,
  String? licensePlate,
  RiderType? riderType,
  EmploymentType? employmentType,
}) =>
    CreateRiderDto(
      riderType: riderType,
      employmentType: employmentType,
      email: email,
      phone: phone,
      password: password,
      department: department,
      city: city,
      displayName: displayName,
      vehicleType: vehicleType,
      licensePlate: licensePlate,
    );

UpdateRiderDto updateRiderDtoFrom(Rider r) => UpdateRiderDto(
      isVerified: r.isVerified,
      isActive: r.isActive,
      department: r.department,
      city: r.city,
      vehicleType: r.vehicleType,
      licensePlate: r.licensePlate,
      displayName: r.name,
      riderType: r.riderType,
      employmentType: r.employmentType,
    );

/// `GET /admin/delivery/report` (v3: `items[]` + `totalFees` +
/// `byDeliveryType`).
extension DeliveryReportDtoMapper on DeliveryReportDto {
  DeliveryReport toDomain() => DeliveryReport(
        from: from,
        to: to,
        totalShipments: totalShipments,
        totalFees: totalFees,
        standard: DeliveryTypeTotals(shipments: byDeliveryType.standard.shipments, fees: byDeliveryType.standard.fees),
        priority: DeliveryTypeTotals(shipments: byDeliveryType.priority.shipments, fees: byDeliveryType.priority.fees),
        items: [
          for (final i in items)
            if (i.rider != null)
              DeliveryReportItem(
                rider: i.rider!.toDomain(),
                deliveries: i.deliveries,
                pickups: i.pickups,
                dropoffs: i.dropoffs,
                collectedFees: i.collectedFees,
                priorityDeliveries: i.priorityDeliveries,
                priorityFees: i.priorityFees,
              ),
        ],
      );
}

// ── Órdenes vistas por el repartidor y el admin ────────────────────────

/// Orden de un envío del repartidor o del panel (`RiderOrderDto`): sin
/// montos; la tienda (parada de recojo) sale de `product.seller`.
Order riderOrderToDomain(
  RiderOrderDto o, {
  required String shipmentId,
  required String paymentIntentId,
  required String buyerId,
  required DateTime createdAt,
  String? buyerName,
  DeliveryType deliveryType = DeliveryType.standard,
}) =>
    Order(
      id: o.id,
      buyerId: buyerId,
      buyerName: buyerName ?? '',
      sellerId: o.product.seller.id,
      items: [
        OrderItem(
          product: productStub(id: o.product.id, title: o.product.title, imageUrls: o.product.imageUrls, sellerId: o.product.seller.id),
          quantity: o.quantity,
          priceAtPurchase: 0,
          size: o.size,
        ),
      ],
      totalAmount: 0,
      createdAt: createdAt,
      paymentIntentId: paymentIntentId,
      shipmentId: shipmentId,
      deliveryStatus: o.deliveryStatus,
      paymentStatus: o.paymentStatus,
      readyAt: o.readyAt,
      pickedUpAt: o.pickedUpAt,
      wasPaid: o.paymentStatus != PaymentStatus.awaitingQr,
      storeName: o.product.seller.storeName,
      deliveryType: deliveryType,
    );

extension RiderShipmentOrdersX on RiderShipmentDto {
  /// Las órdenes del envío como [Order] (para las paradas por tienda).
  List<Order> ordersToDomain() => [
        for (final o in orders)
          riderOrderToDomain(
            o,
            shipmentId: id,
            paymentIntentId: paymentIntentId,
            buyerId: buyerId,
            buyerName: buyerName,
            createdAt: createdAt,
            deliveryType: deliveryType,
          ),
      ];
}
