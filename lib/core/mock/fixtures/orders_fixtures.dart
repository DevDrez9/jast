import '../../constants/delivery_zones.dart';
import '../../network/json_utils.dart';
import '../mock_clock.dart';
import 'delivery_fixtures.dart';
import 'v4_fixtures.dart';

/// Compras con la forma del backend v3: `PaymentIntentEntity` (un QR por
/// checkout, con `createdAt`, `paidAt`, `buyerId` y `refundedAmount`),
/// `ShipmentEntity` (un envío por zona de origen, con `pickupRider` /
/// `dropoffRider`), `OrderTicketEntity` (una orden por producto **y talla**,
/// con la comisión congelada) y `DeliveryCodeDto`.
abstract final class OrdersFixtures {
  static Json _intent(String id, String items, String delivery, String status, String qrExpiresAt,
      {String purpose = 'CHECKOUT', String? buyerId, String? sellerId, String refunded = '0', String serviceFee = '0'}) {
    final expires = DateTime.parse(qrExpiresAt);
    final created = expires.subtract(const Duration(minutes: 15));
    final paid = status == 'PAID' || status == 'PARTIALLY_REFUNDED' || status == 'REFUNDED';
    return {
      'id': id,
      'purpose': purpose,
      'buyerId': buyerId,
      'sellerId': sellerId,
      'itemsAmount': items,
      'deliveryAmount': delivery,
      // v4: 1 Bs por producto distinto (las compras viejas no la tienen).
      'serviceFeeAmount': serviceFee,
      'totalAmount': _sum(_sum(items, delivery), serviceFee),
      'subscriptionId': null,
      'refundedAmount': refunded,
      'status': status,
      // v3: `qrCodeUrl` solo mientras el QR se puede pagar.
      'qrCodeUrl': status == 'AWAITING_PAYMENT' ? 'https://api.qrserver.com/v1/create-qr-code/?size=320x320&data=$id' : null,
      'qrExpiresAt': qrExpiresAt,
      'paidAt': paid ? created.add(const Duration(minutes: 3)).toIso8601String() : null,
      'createdAt': created.toIso8601String(),
      'updatedAt': (paid ? created.add(const Duration(minutes: 3)) : expires).toIso8601String(),
    };
  }

  static String _createdAtOf(String intentId) {
    for (final i in paymentIntents) {
      if (i['id'] == intentId) return i['createdAt'] as String;
    }
    return ago();
  }

  static String _sum(String a, String b) {
    final v = double.parse(a) + double.parse(b);
    return v == v.truncateToDouble() ? v.toInt().toString() : v.toString();
  }

  /// QR de cobro (vida de 15 min: `qrExpiresAt = createdAt + 15 min`).
  static final List<Json> paymentIntents = [
    _intent('PI-1001', '11490', '18', 'PAID', ago(days: 6, hours: 2, minutes: 45), buyerId: 'user_1'),
    _intent('PI-1002', '8864.5', '15', 'PAID', ago(days: 1, hours: 4, minutes: 45), buyerId: 'user_1'),
    _intent('PI-1003', '4298', '28', 'PAID', ago(hours: 3, minutes: 45), buyerId: 'user_7'),
    _intent('PI-1004', '987.5', '68', 'PAID', ago(hours: 1, minutes: 45), buyerId: 'user_9'),
    _intent('PI-1005', '520', '20', 'PAID', ago(hours: 1, minutes: 5), buyerId: 'user_15'),
    _intent('PI-1006', '8475', '15', 'PAID', ago(days: 2, hours: 23, minutes: 45), buyerId: 'user_15'),
    _intent('PI-1007', '185', '52', 'EXPIRED', ago(hours: 2, minutes: 5), buyerId: 'user_1'),
    _intent('PI-1008', '370', '52', 'PAID', ago(days: 1, hours: 23, minutes: 45), buyerId: 'user_22'),
    // v4: estándar por el depósito LPZ y uno de TechZone por el depósito SCZ.
    _intent('PI-1009', '8864.5', '15', 'PAID', ago(hours: 20), buyerId: 'user_1', serviceFee: '2'),
    _intent('PI-1010', '520', '12', 'PAID', ago(days: 1, hours: 2), buyerId: 'user_22', serviceFee: '1'),
    _intent('PI-1011', '389.5', '15', 'PAID', ago(days: 1, hours: 1), buyerId: 'user_1', serviceFee: '1'),
    _intent('PI-1012', '1149', '18', 'PAID', ago(hours: 2), buyerId: 'user_7', serviceFee: '1'),
    for (final h in _history)
      _intent('PI-2${h.n}', h.total, h.fee, h.refunded ? 'REFUNDED' : 'PAID', ago(days: h.days, hours: 2),
          buyerId: h.buyer, refunded: h.refunded ? _sum(h.total, h.fee) : '0'),
  ];

  // ── Historial de ventas de TechZone (seller_1), para «Ingresos» ──
  // Compras locales en Santa Cruz de los últimos 2 meses: liberadas, alguna
  // retenida (recién entregada), una reembolsada (no cuenta) y varias con
  // delivery prioritario. p5 (JBL) no tenía valor de compra al venderse.
  static final List<({int n, int days, String product, int qty, String total, String fee, String? unitCost, bool priority, bool refunded, String buyer})>
      _history = [
    for (final (i, h) in const [
      (58, 'p1', 1, '12490', '10200', false, false),
      (55, 'p3', 2, '4778', '1650', false, false),
      (51, 'p5', 1, '1149', null, false, false),
      (47, 'p3', 1, '2389', '1650', true, false),
      (43, 'p1', 1, '12490', '10200', false, false),
      (40, 'p5', 2, '2298', null, false, false),
      (36, 'p3', 1, '2389', '1650', false, true),
      (31, 'p1', 1, '12490', '10200', true, false),
      (27, 'p3', 3, '7167', '1650', false, false),
      (22, 'p5', 1, '1149', null, true, false),
      (18, 'p1', 1, '12490', '10200', false, false),
      (14, 'p3', 1, '2389', '1650', false, false),
      (10, 'p1', 2, '24980', '10200', true, false),
      (7, 'p3', 2, '4778', '1650', false, false),
      (5, 'p5', 1, '1149', null, false, false),
      (2, 'p3', 1, '2389', '1650', true, false),
    ].indexed)
      (
        n: 100 + i,
        days: h.$1,
        product: h.$2,
        qty: h.$3,
        total: h.$4,
        fee: h.$6 ? '28' : '18',
        unitCost: h.$5,
        priority: h.$6,
        refunded: h.$7,
        buyer: const ['user_7', 'user_9', 'user_15', 'user_22'][i % 4],
      ),
  ];

  static Json _shipment(
    String id,
    String intentId,
    String status, {
    required String buyerId,
    required String originDept,
    required String originCity,
    required String destDept,
    required String destCity,
    required String? zoneId,
    required String phone,
    required String deliveryFee,
    String intercityFee = '0',
    int estimatedDays = 0,
    String? reference,
    String? pickupRider,
    String? dropoffRider,
    String? carrierName,
    String? carrierTrackingCode,
    int codeAttempts = 0,
    String? assignedAt,
    String? pickedUpAt,
    String? dispatchedAt,
    String? arrivedAt,
    String? deliveredAt,
    String? failedReason,
    String deliveryType = 'STANDARD',
    String? originWarehouseId,
    String? destWarehouseId,
    String? receptionFrom,
    String? receptionTo,
    String? estimatedDispatchDate,
    double dLat = 0,
    double dLng = 0,
  }) =>
      {
        'id': id,
        'deliveryType': deliveryType,
        'createdAt': _createdAtOf(intentId),
        'updatedAt': deliveredAt ?? arrivedAt ?? dispatchedAt ?? pickedUpAt ?? assignedAt ?? _createdAtOf(intentId),
        'paymentIntentId': intentId,
        'status': status,
        'isIntercity': !DeliveryZones.sameZone(originCity, destCity),
        'originDepartment': originDept,
        'originCity': originCity,
        'destDepartment': destDept,
        'destCity': destCity,
        'originZone': DeliveryZones.zoneOf(originCity),
        'destZone': DeliveryZones.zoneOf(destCity),
        'buyerId': buyerId,
        'dropoffZoneId': zoneId,
        'dropoffZone': V4Fixtures.zoneView(zoneId),
        'receptionFrom': receptionFrom,
        'receptionTo': receptionTo,
        'dropoffReference': reference,
        'dropoffLat': zoneId == null ? null : V4Fixtures.pinIn(zoneId, dLat: dLat, dLng: dLng).lat.toStringAsFixed(6),
        'dropoffLng': zoneId == null ? null : V4Fixtures.pinIn(zoneId, dLat: dLat, dLng: dLng).lng.toStringAsFixed(6),
        'originWarehouseId': originWarehouseId,
        'destWarehouseId': destWarehouseId,
        'estimatedDispatchDate': estimatedDispatchDate,
        'dropoffPhone': phone,
        'pickupDeliveryId': pickupRider,
        'dropoffDeliveryId': dropoffRider,
        'pickupRider': DeliveryFixtures.riderContact(pickupRider),
        'dropoffRider': DeliveryFixtures.riderContact(dropoffRider),
        'carrierName': carrierName,
        'carrierTrackingCode': carrierTrackingCode,
        'carrierReceiptUrl': null,
        'deliveryFee': deliveryFee,
        'intercityFee': intercityFee,
        'estimatedDays': estimatedDays,
        'codeAttempts': codeAttempts,
        'assignedAt': assignedAt,
        'pickedUpAt': pickedUpAt,
        'dispatchedAt': dispatchedAt,
        'arrivedAt': arrivedAt,
        'deliveredAt': deliveredAt,
        'failedReason': failedReason,
        'proofPhotoUrl': null,
        'deliveryFeeRefunded': false,
      };

  static final List<Json> shipments = [
    _shipment('SH-501', 'PI-1001', 'DELIVERED',
        buyerId: 'user_1', originDept: 'SANTA_CRUZ', originCity: 'Santa Cruz', destDept: 'SANTA_CRUZ', destCity: 'Santa Cruz',
        zoneId: 'zone_scz_eqp', reference: 'Calle Los Pinos #45', phone: '+591 76543210', deliveryFee: '18',
        pickupRider: 'rider_3', assignedAt: ago(days: 5, hours: 20), pickedUpAt: ago(days: 5, hours: 19), deliveredAt: ago(days: 5, hours: 17)),
    _shipment('SH-502', 'PI-1002', 'IN_TRANSIT',
        buyerId: 'user_1', originDept: 'LA_PAZ', originCity: 'La Paz', destDept: 'LA_PAZ', destCity: 'La Paz',
        zoneId: 'zone_lpz_sop', reference: 'Edificio Illimani, piso 3', phone: '+591 71234567', deliveryFee: '15',
        pickupRider: 'rider_4', dLat: 0.0012, dLng: -0.0008, assignedAt: ago(hours: 3), pickedUpAt: ago(hours: 1)),
    _shipment('SH-503', 'PI-1003', 'AWAITING_STORE',
        buyerId: 'user_7', originDept: 'SANTA_CRUZ', originCity: 'Santa Cruz', destDept: 'SANTA_CRUZ', destCity: 'Santa Cruz',
        zoneId: 'zone_scz_cen', reference: 'Av. Busch, 3er anillo', phone: '+591 76011223', deliveryFee: '28', deliveryType: 'PRIORITY'),
    _shipment('SH-504', 'PI-1004', 'READY_FOR_PICKUP',
        buyerId: 'user_9', originDept: 'SANTA_CRUZ', originCity: 'Santa Cruz', destDept: 'LA_PAZ', destCity: 'La Paz',
        zoneId: 'zone_lpz_cen', reference: 'Calle Jaén, Casco Viejo', phone: '+591 70012345', deliveryFee: '18', intercityFee: '50', estimatedDays: 2),
    _shipment('SH-505', 'PI-1005', 'READY_FOR_PICKUP',
        buyerId: 'user_15', originDept: 'LA_PAZ', originCity: 'El Alto', destDept: 'LA_PAZ', destCity: 'La Paz',
        zoneId: 'zone_lpz_sur', reference: 'Casa amarilla', phone: '+591 69900112', deliveryFee: '20',
        deliveryType: 'PRIORITY'),
    _shipment('SH-506', 'PI-1006', 'DELIVERED',
        buyerId: 'user_15', originDept: 'LA_PAZ', originCity: 'La Paz', destDept: 'LA_PAZ', destCity: 'La Paz',
        zoneId: 'zone_lpz_sur', phone: '+591 69900112', deliveryFee: '15',
        pickupRider: 'rider_4', assignedAt: ago(days: 1, hours: 2), pickedUpAt: ago(days: 1, hours: 1), deliveredAt: ago(hours: 20)),
    _shipment('SH-507', 'PI-1007', 'AWAITING_STORE',
        buyerId: 'user_1', originDept: 'COCHABAMBA', originCity: 'Cochabamba', destDept: 'LA_PAZ', destCity: 'La Paz',
        zoneId: 'zone_lpz_sop', phone: '+591 71234567', deliveryFee: '15', intercityFee: '37', estimatedDays: 1),
    _shipment('SH-508', 'PI-1008', 'AT_DEST_CITY',
        buyerId: 'user_22', originDept: 'COCHABAMBA', originCity: 'Cochabamba', destDept: 'LA_PAZ', destCity: 'El Alto',
        zoneId: 'zone_alt_sat', reference: 'Calle 3, zona 16 de Julio', phone: '+591 73344556', deliveryFee: '15', intercityFee: '37', estimatedDays: 1,
        pickupRider: 'rider_2', carrierName: 'Trans Copacabana', carrierTrackingCode: 'TC-55821',
        assignedAt: ago(days: 1, hours: 20), pickedUpAt: ago(days: 1, hours: 19), dispatchedAt: ago(days: 1, hours: 12), arrivedAt: ago(hours: 2)),
    // ── v4: estándar por el depósito (rutas de recojo y de entrega) ──
    _shipment('SH-509', 'PI-1009', 'READY_FOR_PICKUP',
        buyerId: 'user_1', originDept: 'LA_PAZ', originCity: 'La Paz', destDept: 'LA_PAZ', destCity: 'La Paz',
        zoneId: 'zone_lpz_sop', reference: 'Edificio Illimani, piso 3', phone: '+591 71234567', deliveryFee: '15',
        originWarehouseId: 'wh_lpz', receptionFrom: '15:00', receptionTo: '19:00', estimatedDispatchDate: ahead(hours: 2),
        dLat: 0.0012, dLng: -0.0008),
    _shipment('SH-510', 'PI-1010', 'AT_WAREHOUSE',
        buyerId: 'user_22', originDept: 'LA_PAZ', originCity: 'El Alto', destDept: 'LA_PAZ', destCity: 'El Alto',
        zoneId: 'zone_alt_sat', reference: 'Calle 3, zona 16 de Julio', phone: '+591 73344556', deliveryFee: '12',
        originWarehouseId: 'wh_lpz', pickedUpAt: ago(hours: 5), estimatedDispatchDate: ago(hours: 6), dLat: -0.002, dLng: 0.001),
    _shipment('SH-511', 'PI-1011', 'IN_TRANSIT',
        buyerId: 'user_1', originDept: 'LA_PAZ', originCity: 'El Alto', destDept: 'LA_PAZ', destCity: 'La Paz',
        zoneId: 'zone_lpz_sop', reference: 'Edificio Illimani, piso 3', phone: '+591 71234567', deliveryFee: '15',
        originWarehouseId: 'wh_lpz', pickupRider: 'rider_1', pickedUpAt: ago(hours: 7), receptionFrom: '15:00', receptionTo: '19:00',
        estimatedDispatchDate: ago(hours: 8), dLat: 0.0012, dLng: -0.0008),
    _shipment('SH-512', 'PI-1012', 'AWAITING_STORE',
        buyerId: 'user_7', originDept: 'SANTA_CRUZ', originCity: 'Santa Cruz', destDept: 'SANTA_CRUZ', destCity: 'Santa Cruz',
        zoneId: 'zone_scz_cen', reference: 'Av. Busch, 3er anillo', phone: '+591 76011223', deliveryFee: '18',
        originWarehouseId: 'wh_scz', estimatedDispatchDate: ahead(hours: 14)),
    for (final h in _history)
      _shipment('SH-6${h.n}', 'PI-2${h.n}', h.refunded ? 'FAILED_DELIVERY' : 'DELIVERED',
          buyerId: h.buyer, originDept: 'SANTA_CRUZ', originCity: 'Santa Cruz', destDept: 'SANTA_CRUZ', destCity: 'Santa Cruz',
          zoneId: 'zone_scz_cen', reference: 'Av. Banzer, 4to anillo', phone: '+591 7600${h.n}', deliveryFee: h.fee,
          deliveryType: h.priority ? 'PRIORITY' : 'STANDARD', pickupRider: 'rider_3',
          assignedAt: ago(days: h.days, hours: 1), pickedUpAt: ago(days: h.days, minutes: 40),
          deliveredAt: h.refunded ? null : ago(days: h.days),
          failedReason: h.refunded ? 'El comprador no estaba en la dirección' : null),
  ];

  static Json _order(
    String id,
    String intentId,
    String shipmentId, {
    required String buyerId,
    required String productId,
    required int quantity,
    required String total,
    required String deliveryStatus,
    required String paymentStatus,
    required String createdAt,
    String? offerId,
    String? readyAt,
    String? readyById,
    String? pickedUpAt,
    String? confirmationDeadline,
    String? size,
    String commission = '7',
    String? unitCost,
    String serviceFee = '0',
    String? warehouseId,
    String? shelfCode,
    String? receivedAtWarehouseAt,
    String? pickupStopId,
    int labelVersion = 0,
    String? payoutFailedAt,
    String? payoutFailureCode,
    String? payoutFailureReason,
  }) =>
      {
        'id': id,
        // Pago a la tienda fallido (back 2026-10-22).
        'payoutAttempt': 1,
        'payoutFailedAt': payoutFailedAt,
        'payoutFailureCode': payoutFailureCode,
        'payoutFailureReason': payoutFailureReason,
        'serviceFeeAmount': serviceFee,
        'warehouseId': warehouseId,
        'shelfCode': shelfCode,
        'receivedAtWarehouseAt': receivedAtWarehouseAt,
        'pickupStopId': pickupStopId,
        'labelVersion': labelVersion,
        // Valor de compra congelado al vender (solo lo ve el dueño en
        // my-sales; no es parte de OrderTicketEntity).
        'unitCost': unitCost,
        'totalAmount': total,
        'quantity': quantity,
        'size': size,
        'commissionPercentage': commission,
        'deliveryStatus': deliveryStatus,
        'paymentStatus': paymentStatus,
        'confirmationDeadline': confirmationDeadline,
        'readyAt': readyAt,
        'readyById': readyAt == null ? null : (readyById ?? 'user_60'),
        'pickedUpAt': pickedUpAt,
        'paymentIntentId': intentId,
        'shipmentId': shipmentId,
        'buyerId': buyerId,
        'productId': productId,
        'offerId': offerId,
        'createdAt': createdAt,
        'updatedAt': createdAt,
        'deletedAt': null,
      };

  /// Órdenes (`OrderTicketEntity`): `totalAmount` es solo el producto.
  /// `readyById`: User.id de quien la marcó lista (por defecto el encargado
  /// Rodrigo, user_60, de TechZone; las de otras tiendas, el dueño).
  static final List<Json> orders = [
    _order('ORD-98421', 'PI-1001', 'SH-501',
        buyerId: 'user_1', productId: 'p1', quantity: 1, total: '11490', offerId: 'of1', unitCost: '10200',
        deliveryStatus: 'DELIVERED', paymentStatus: 'RELEASED_TO_SELLER', createdAt: ago(days: 6, hours: 3),
        readyAt: ago(days: 5, hours: 22), pickedUpAt: ago(days: 5, hours: 19), confirmationDeadline: ago(days: 4, hours: 17)),
    _order('ORD-98427', 'PI-1002', 'SH-502',
        buyerId: 'user_1', productId: 'p2', quantity: 1, total: '8475', readyById: 'user_45', commission: '4.5',
        deliveryStatus: 'IN_TRANSIT', paymentStatus: 'HELD_IN_ESCROW', createdAt: ago(days: 1, hours: 5),
        readyAt: ago(hours: 6), pickedUpAt: ago(hours: 2)),
    _order('ORD-98428', 'PI-1002', 'SH-502',
        buyerId: 'user_1', productId: 'p6', quantity: 1, total: '389.5', size: 'M', readyById: 'user_47',
        deliveryStatus: 'IN_TRANSIT', paymentStatus: 'HELD_IN_ESCROW', createdAt: ago(days: 1, hours: 5),
        readyAt: ago(hours: 4), pickedUpAt: ago(hours: 1)),
    _order('ORD-98429', 'PI-1003', 'SH-503',
        buyerId: 'user_7', productId: 'p3', quantity: 2, total: '4298', offerId: 'of2', unitCost: '1650',
        deliveryStatus: 'AWAITING_STORE', paymentStatus: 'HELD_IN_ESCROW', createdAt: ago(hours: 4)),
    _order('ORD-98431', 'PI-1004', 'SH-504',
        buyerId: 'user_9', productId: 'p5', quantity: 1, total: '987.5', offerId: 'of3', readyById: 'user_1',
        deliveryStatus: 'READY_FOR_PICKUP', paymentStatus: 'HELD_IN_ESCROW', createdAt: ago(hours: 2), readyAt: ago(hours: 1)),
    _order('ORD-98433', 'PI-1005', 'SH-505',
        buyerId: 'user_15', productId: 'p7', quantity: 1, total: '520', size: 'L', readyById: 'user_47',
        deliveryStatus: 'READY_FOR_PICKUP', paymentStatus: 'HELD_IN_ESCROW', createdAt: ago(hours: 1, minutes: 20), readyAt: ago(minutes: 30)),
    _order('ORD-98410', 'PI-1006', 'SH-506',
        buyerId: 'user_15', productId: 'p2', quantity: 1, total: '8475', readyById: 'user_45', commission: '4.5',
        deliveryStatus: 'DELIVERED', paymentStatus: 'DISPUTED', createdAt: ago(days: 3),
        readyAt: ago(days: 1, hours: 4), pickedUpAt: ago(days: 1, hours: 1)),
    _order('ORD-98435', 'PI-1007', 'SH-507',
        buyerId: 'user_1', productId: 'p10', quantity: 1, total: '185',
        deliveryStatus: 'AWAITING_STORE', paymentStatus: 'REFUNDED', createdAt: ago(hours: 2, minutes: 20)),
    _order('ORD-98437', 'PI-1008', 'SH-508',
        buyerId: 'user_22', productId: 'p10', quantity: 2, total: '370', readyById: 'user_46',
        deliveryStatus: 'AT_DEST_CITY', paymentStatus: 'HELD_IN_ESCROW', createdAt: ago(days: 2),
        readyAt: ago(days: 1, hours: 22), pickedUpAt: ago(days: 1, hours: 19)),
    // ── v4 ──
    _order('ORD-98440', 'PI-1009', 'SH-509',
        buyerId: 'user_1', productId: 'p2', quantity: 1, total: '8475', readyById: 'user_45', commission: '4.5', serviceFee: '1',
        deliveryStatus: 'READY_FOR_PICKUP', paymentStatus: 'HELD_IN_ESCROW', createdAt: ago(hours: 20), readyAt: ago(hours: 3),
        labelVersion: 1),
    _order('ORD-98441', 'PI-1009', 'SH-509',
        buyerId: 'user_1', productId: 'p6', quantity: 1, total: '389.5', size: 'S', readyById: 'user_47', serviceFee: '1',
        // Recogido hace 7 h y todavía no llegó al depósito: aparece en «Faltantes».
        deliveryStatus: 'PICKED_UP', paymentStatus: 'HELD_IN_ESCROW', createdAt: ago(hours: 20), readyAt: ago(hours: 9),
        pickedUpAt: ago(hours: 7), labelVersion: 1, pickupStopId: 'stop_old_2'),
    _order('ORD-98442', 'PI-1010', 'SH-510',
        buyerId: 'user_22', productId: 'p7', quantity: 1, total: '520', size: 'M', readyById: 'user_47', serviceFee: '1',
        deliveryStatus: 'AT_WAREHOUSE', paymentStatus: 'HELD_IN_ESCROW', createdAt: ago(days: 1, hours: 2),
        readyAt: ago(hours: 9), pickedUpAt: ago(hours: 5), labelVersion: 1,
        warehouseId: 'wh_lpz', shelfCode: 'LPZ-SAT-510A1B', receivedAtWarehouseAt: ago(hours: 4)),
    _order('ORD-98443', 'PI-1011', 'SH-511',
        buyerId: 'user_1', productId: 'p6', quantity: 1, total: '389.5', size: 'L', readyById: 'user_47', serviceFee: '1',
        deliveryStatus: 'IN_TRANSIT', paymentStatus: 'HELD_IN_ESCROW', createdAt: ago(days: 1, hours: 1),
        readyAt: ago(hours: 10), pickedUpAt: ago(hours: 7), labelVersion: 1,
        warehouseId: 'wh_lpz', shelfCode: 'LPZ-SOP-511C2D', receivedAtWarehouseAt: ago(hours: 6)),
    _order('ORD-98444', 'PI-1012', 'SH-512',
        buyerId: 'user_7', productId: 'p5', quantity: 1, total: '1149', serviceFee: '1', commission: '2.5', unitCost: '820',
        deliveryStatus: 'AWAITING_STORE', paymentStatus: 'HELD_IN_ESCROW', createdAt: ago(hours: 2)),
    for (final h in _history)
      _order('ORD-97${h.n}', 'PI-2${h.n}', 'SH-6${h.n}',
          buyerId: h.buyer, productId: h.product, quantity: h.qty, total: h.total, unitCost: h.unitCost,
          deliveryStatus: h.refunded ? 'FAILED_DELIVERY' : 'DELIVERED',
          // La venta de hace 5 días: el banco rechazó el pago a la tienda
          // (sigue retenida hasta que el admin lo reintente).
          paymentStatus: h.refunded ? 'REFUNDED' : (h.days <= 2 || h.days == 5 ? 'HELD_IN_ESCROW' : 'RELEASED_TO_SELLER'),
          payoutFailedAt: h.days == 5 ? ago(days: 3, hours: 22) : null,
          payoutFailureCode: h.days == 5 ? 'REJECTED' : null,
          payoutFailureReason: h.days == 5 ? 'El banco rechazó la transferencia: cuenta inactiva o datos incorrectos' : null,
          createdAt: ago(days: h.days, hours: 2, minutes: 15), readyAt: ago(days: h.days, hours: 1, minutes: 30),
          readyById: 'user_1', pickedUpAt: ago(days: h.days, minutes: 40),
          confirmationDeadline: h.refunded ? null : (h.days <= 2 ? ahead(hours: 20) : ago(days: h.days - 1))),
  ];

  /// `GET /orders/:id/delivery-code` → `DeliveryCodeDto` (uno por envío).
  static const List<Json> deliveryCodes = [
    // `status`: estado del envío al pedir el PIN (el mock solo usa `code`).
    {'shipmentId': 'SH-501', 'code': '730215', 'status': 'IN_TRANSIT'},
    {'shipmentId': 'SH-502', 'code': '482915', 'status': 'IN_TRANSIT'},
    {'shipmentId': 'SH-503', 'code': '119304', 'status': 'IN_TRANSIT'},
    {'shipmentId': 'SH-504', 'code': '660417', 'status': 'IN_TRANSIT'},
    {'shipmentId': 'SH-505', 'code': '905562', 'status': 'IN_TRANSIT'},
    {'shipmentId': 'SH-506', 'code': '201488', 'status': 'IN_TRANSIT'},
    {'shipmentId': 'SH-508', 'code': '348821', 'status': 'IN_TRANSIT'},
    {'shipmentId': 'SH-509', 'code': '557120', 'status': 'IN_TRANSIT'},
    {'shipmentId': 'SH-510', 'code': '612048', 'status': 'IN_TRANSIT'},
    {'shipmentId': 'SH-511', 'code': '774310', 'status': 'IN_TRANSIT'},
    {'shipmentId': 'SH-512', 'code': '903377', 'status': 'IN_TRANSIT'},
  ];
}
