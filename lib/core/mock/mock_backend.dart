// Backend simulado para delivery prioritario y ganancias (2026-10-06).
//
// Arma, a partir del estado del mock, el JSON **con la forma exacta del
// backend** (montos `Decimal` como string, enums SCREAMING_SNAKE, fechas ISO
// UTC). Los repositorios mock lo pasan por `XDto.fromJson` → mappers, el
// mismo camino que seguirá la respuesta real:
//
//   estado mock → MockBackend.x() → XDto.fromJson → mapper → modelo
//   API         → ApiClient.send  → XDto.fromJson → mapper → modelo
//
// Las reglas de negocio (qué cuenta como ingreso, qué ve el encargado,
// orden del pool…) viven aquí, igual que en el servidor.

import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../constants/app_enums.dart';
import '../constants/delivery_zones.dart';
import '../constants/enum_codec.dart';
import '../models/commerce_models.dart';
import '../models/delivery_profit_requests.dart';
import '../models/earnings_models.dart';
import '../network/json_utils.dart';
import 'mock_clock.dart';

abstract final class MockBackend {
  // ── Formato ─────────────────────────────────────────────────────────

  /// `Decimal` como lo manda el backend: `200.0` → "200", `190.5` → "190.5".
  static String money(double v) {
    final r = (v * 100).roundToDouble() / 100;
    return r == r.truncateToDouble() ? r.toInt().toString() : r.toString();
  }

  static String? moneyOrNull(double? v) => v == null ? null : money(v);

  static String? date(DateTime? d) => d?.toUtc().toIso8601String();

  static Json? riderContact(RiderContact? r) => r == null
      ? null
      : {'id': r.id, 'displayName': r.displayName, 'phone': r.phone, 'vehicleType': r.vehicleType, 'licensePlate': r.licensePlate};

  /// `AdminRiderDto`.
  static Json rider(Rider r) => {
        'id': r.id,
        'userId': r.userId,
        'isVerified': r.isVerified,
        'isActive': r.isActive,
        'department': r.department.api,
        'city': r.city,
        'vehicleType': r.vehicleType,
        'licensePlate': r.licensePlate,
        'createdAt': seedCreatedAt,
        'user': {'id': r.userId, 'email': r.email ?? '', 'displayName': r.name, 'phone': r.phone, 'status': 'ACTIVE'},
      };

  /// `DeliveryZoneViewEntity` (v4).
  static Json? zoneView(DeliveryZone? z) => z == null
      ? null
      : {
          'id': z.id,
          'name': z.name,
          'code': z.code,
          'color': z.color,
          'textColor': z.textColor,
          'city': z.city,
          'department': z.department.api,
        };

  static String? coord(double? v) => v?.toStringAsFixed(6);

  /// `RiderPickupStoreDto` (`orders[].product.seller` en los envíos). v4:
  /// zona + pin de recojo.
  static Json pickupStore(String sellerId, StorePickup? p) => {
        'id': sellerId,
        'storeName': CatalogMockData.sellerOf(sellerId)?.storeName ?? '',
        'department': p?.department.api,
        'city': p?.city,
        'pickupZoneId': p?.pickupZone?.id,
        'pickupZone': zoneView(p?.pickupZone),
        'pickupReference': p?.reference,
        'pickupLat': coord(p?.lat),
        'pickupLng': coord(p?.lng),
        'pickupPhone': p?.phone,
        'pickupHours': p?.hours,
      };

  // ── POST /cart/quote y POST /orders/quote ───────────────────────────

  /// `CheckoutQuoteResponseDto`.
  static Json quote(CheckoutQuote q, {required Address address}) => {
        'currency': 'BOB',
        'deliveryType': q.deliveryType.api,
        'deliveryError': q.deliveryError,
        'deliveryOptions': [
          for (final o in q.deliveryOptions)
            {
              'type': o.type.api,
              'available': o.available,
              'reason': o.reason,
              'deliveryAmount': moneyOrNull(o.deliveryAmount),
              'totalAmount': moneyOrNull(o.totalAmount),
            },
        ],
        'itemsAmount': money(q.itemsAmount),
        'deliveryAmount': money(q.deliveryAmount),
        'serviceFeeAmount': money(q.serviceFeeAmount),
        'serviceFeePerProduct': q.serviceFeePerProduct,
        'totalAmount': money(q.totalAmount),
        'dropoffZone': zoneView(q.dropoffZone),
        'reception': q.reception == null ? null : {'from': q.reception!.from, 'to': q.reception!.to},
        'shipments': [
          for (final s in q.shipments)
            {
              'deliveryType': s.deliveryType.api,
              'originDepartment': s.originDepartment.api,
              'originCity': s.originCity,
              'originZone': s.originZone,
              'destDepartment': address.department.api,
              'destCity': address.city,
              'isIntercity': s.isIntercity,
              'deliveryFee': money(s.deliveryFee),
              'intercityFee': money(s.intercityFee),
              'totalFee': money(s.totalFee),
              'estimatedDays': s.estimatedDays ?? 0,
              'estimatedDispatchDate': s.estimatedDispatchDate,
              'estimatedDeliveryDate': s.estimatedDeliveryDate,
              'deliveryWindow': s.deliveryWindow == null ? null : {'from': s.deliveryWindow!.from, 'to': s.deliveryWindow!.to},
              'estimatedTravelMinutes': s.estimatedTravelMinutes,
              'warehouseId': s.warehouseId,
              'sellerIds': s.sellerIds,
              'productIds': [for (final l in s.lines) l.product.id],
            },
        ],
        'items': [
          for (final (i, l) in q.items.indexed)
            {
              'productId': l.product.id,
              'sellerId': l.product.sellerId,
              'storeName': CatalogMockData.sellerOf(l.product.sellerId)?.storeName ?? '',
              'title': l.product.title,
              'imageUrl': l.product.coverImage,
              'size': l.size,
              'quantity': l.quantity,
              'unitPrice': money(l.product.finalPrice),
              'lineTotal': money(l.total),
              // 1 Bs por producto distinto: otra talla del mismo producto no suma.
              'serviceFee': money(q.items.indexWhere((x) => x.product.id == l.product.id) == i ? q.serviceFeePerProduct : 0),
              'offerId': null,
            },
        ],
        'errors': [
          for (final e in q.errors) {'productId': e.productId, 'size': e.size, 'message': e.message},
        ],
        'canCheckout': q.canCheckout,
      };

  // ── GET /orders/my-sales ────────────────────────────────────────────

  /// `SalesListResponseDto`. [isOwner]: el dueño (rol SELLER) recibe
  /// `unitCost`, `costAmount` y `profit`; para el encargado las claves **no
  /// vienen** (`'profit' in venta` es false).
  static Json salesPage({
    required List<Order> sales,
    required Shipment? Function(String shipmentId) shipmentOf,
    required SalesQuery query,
    required bool isOwner,
  }) {
    final filtered = [
      for (final o in sales)
        if (query.deliveryType == null || o.deliveryType == query.deliveryType) o,
    ];
    final start = ((query.page - 1) * query.limit).clamp(0, filtered.length);
    final end = (start + query.limit).clamp(0, filtered.length);
    return {
      'data': [for (final o in filtered.sublist(start, end)) sale(o, shipmentOf(o.shipmentId), isOwner: isOwner)],
      'total': filtered.length,
      'page': query.page,
      'limit': query.limit,
    };
  }

  /// `SaleListItemDto`.
  static Json sale(Order o, Shipment? s, {required bool isOwner}) {
    final product = o.items.first.product;
    return {
      'id': o.id,
      'totalAmount': money(o.totalAmount),
      'quantity': o.unitCount,
      'size': o.size,
      'commissionPercentage': money(o.commissionPercentage),
      'deliveryStatus': o.deliveryStatus.api,
      'paymentStatus': o.paymentStatus.api,
      'confirmationDeadline': date(o.confirmationDeadline),
      'readyAt': date(o.readyAt),
      'readyById': o.readyById,
      'pickedUpAt': date(o.pickedUpAt),
      'paymentIntentId': o.paymentIntentId,
      'shipmentId': o.isCoordinated ? null : o.shipmentId,
      'fulfillmentMode': o.fulfillmentMode,
      'sellerDeliveredAt': date(o.sellerDeliveredAt),
      'buyerConfirmedAt': date(o.buyerConfirmedAt),
      'sellerNotDeliveredAt': date(o.sellerNotDeliveredAt),
      'reviewRequestedAt': date(o.reviewRequestedAt),
      'serviceFeeAmount': money(o.serviceFeeAmount),
      'buyerId': o.buyerId,
      'productId': product.id,
      'offerId': null,
      'createdAt': date(o.createdAt),
      'updatedAt': date(o.createdAt),
      'deletedAt': null,
      'product': {'id': product.id, 'title': product.title, 'imageUrls': product.imageUrls},
      'buyer': {'id': o.buyerId, 'displayName': o.buyerName, 'profilePictureUrl': null},
      'readyBy': o.readyBy == null ? null : {'id': o.readyById ?? '', 'displayName': o.readyBy},
      'netAmount': money(o.netForSeller),
      'shipment': o.isCoordinated ? null : {
        'id': o.shipmentId,
        'status': (s?.status ?? o.deliveryStatus).api,
        'isIntercity': s?.isIntercity ?? false,
        'destCity': s?.destCity ?? '',
        'destDepartment': (s?.destDepartment ?? BolivianDepartment.laPaz).api,
        'pickupDeliveryId': s?.pickupRiderId,
        'pickupRider': riderContact(s?.pickupRider ?? o.pickupRider),
        'createdAt': date(s?.createdAt ?? o.createdAt),
        'deliveryType': (s?.deliveryType ?? o.deliveryType).api,
      },
      if (isOwner) ...{
        'unitCost': moneyOrNull(o.unitCost),
        'costAmount': moneyOrNull(o.costAmount),
        'profit': moneyOrNull(o.profit),
      },
    };
  }

  // ── GET /stores/me/earnings ─────────────────────────────────────────

  /// Ventas que cuentan como ingreso: retenidas, en pago, liberadas o en
  /// disputa. Las reembolsadas no cuentan.
  static bool countsAsIncome(PaymentStatus s) =>
      s == PaymentStatus.heldInEscrow ||
      s == PaymentStatus.processingPayout ||
      s == PaymentStatus.releasedToSeller ||
      s == PaymentStatus.disputed;

  /// `StoreEarningsDto`. [sales]: ventas de la tienda con su fecha de pago
  /// (`paymentIntent.paidAt`). Filtra el rango, agrupa por día o mes (hora
  /// local = Bolivia) y arma el top 10 por ganancia (sin costo al final).
  static Json earnings({
    required List<({Order order, DateTime paidAt})> sales,
    required EarningsQuery query,
  }) {
    final from = DateTime(query.from.year, query.from.month, query.from.day);
    final to = DateTime(query.to.year, query.to.month, query.to.day, 23, 59, 59, 999);
    final total = _EarningsAcc();
    final released = _EarningsAcc();
    final held = _EarningsAcc();
    final disputed = _EarningsAcc();
    final byPeriod = <String, _EarningsAcc>{};
    final byProduct = <String, ({_EarningsAcc acc, String title, String? imageUrl})>{};
    for (final s in sales) {
      final o = s.order;
      if (!countsAsIncome(o.paymentStatus) || s.paidAt.isBefore(from) || s.paidAt.isAfter(to)) continue;
      total.add(o);
      switch (o.paymentStatus) {
        case PaymentStatus.releasedToSeller:
          released.add(o);
        case PaymentStatus.disputed:
          disputed.add(o);
        default:
          held.add(o);
      }
      byPeriod.putIfAbsent(earningsPeriodKey(s.paidAt, query.groupBy), _EarningsAcc.new).add(o);
      if (o.items.isNotEmpty) {
        final p = o.items.first.product;
        byProduct.putIfAbsent(p.id, () => (acc: _EarningsAcc(), title: p.title, imageUrl: p.coverImage)).acc.add(o);
      }
    }
    final periods = byPeriod.keys.toList()..sort();
    final top = byProduct.entries.toList()
      ..sort((a, b) {
        final pa = a.value.acc.profit, pb = b.value.acc.profit;
        if (pa == null && pb == null) return b.value.acc.net.compareTo(a.value.acc.net);
        if (pa == null) return 1;
        if (pb == null) return -1;
        return pb.compareTo(pa);
      });
    return {
      'from': date(from),
      'to': date(to),
      'groupBy': query.groupBy.api,
      'timezone': 'America/La_Paz',
      'currency': 'BOB',
      'totals': total.toJson(),
      'byStatus': {'released': released.toJson(), 'held': held.toJson(), 'disputed': disputed.toJson()},
      'series': [
        for (final p in periods) {'period': p, ...byPeriod[p]!.toJson()},
      ],
      'topProducts': [
        for (final e in top.take(10)) {'id': e.key, 'title': e.value.title, 'imageUrl': e.value.imageUrl, ...e.value.acc.toJson()},
      ],
    };
  }

  // ── Reparto: tarifas, envíos y liquidación ─────────────────────────

  /// `DeliveryRateEntity`.
  static Json rate(DeliveryRate r) => {
        'id': r.id,
        'department': r.department?.api,
        'city': r.city,
        'fee': money(r.fee),
        'priorityFee': moneyOrNull(r.priorityFee),
        'isActive': r.isActive,
        'createdAt': seedCreatedAt,
        'updatedAt': seedCreatedAt,
      };

  /// `RiderShipmentDto` (pool, mis envíos y `/admin/delivery/shipments`).
  /// En el pool (`leg != null`) no van la dirección ni el nombre del comprador.
  static Json riderShipment(Shipment s, List<Order> orders, Map<String, StorePickup> pickups, {ShipmentLeg? leg}) {
    final inPool = leg != null;
    return {
      'id': s.id,
      'paymentIntentId': s.paymentIntentId,
      'deliveryType': s.deliveryType.api,
      'status': s.status.api,
      'isIntercity': s.isIntercity,
      'originDepartment': s.originDepartment.api,
      'originCity': s.originCity,
      'destDepartment': s.destDepartment.api,
      'destCity': s.destCity,
      'originZone': DeliveryZones.zoneOf(s.originCity),
      'destZone': DeliveryZones.zoneOf(s.destCity),
      'buyerId': s.buyerId,
      // v4: zona + pin (en el pool no van el pin ni el comprador).
      'dropoffZoneId': s.dropoffZone?.id,
      'dropoffZone': zoneView(s.dropoffZone),
      'receptionFrom': s.receptionFrom,
      'receptionTo': s.receptionTo,
      'dropoffReference': inPool ? null : s.dropoffReference,
      'dropoffLat': inPool ? null : coord(s.dropoffLat),
      'dropoffLng': inPool ? null : coord(s.dropoffLng),
      'originWarehouseId': s.originWarehouseId,
      'destWarehouseId': s.destWarehouseId,
      'estimatedDispatchDate': date(s.estimatedDispatchDate),
      'dropoffPhone': inPool ? '' : s.dropoffPhone,
      'pickupDeliveryId': s.pickupRiderId,
      'dropoffDeliveryId': s.dropoffRiderId,
      'pickupRider': riderContact(s.pickupRider),
      'dropoffRider': riderContact(s.dropoffRider),
      'carrierName': s.carrierName,
      'carrierTrackingCode': s.carrierTrackingCode,
      'carrierReceiptUrl': null,
      'deliveryFee': money(s.deliveryFee),
      'intercityFee': money(s.intercityFee),
      'estimatedDays': s.estimatedDays ?? 0,
      'codeAttempts': s.codeAttempts,
      'assignedAt': date(s.assignedAt),
      'pickedUpAt': date(s.pickedUpAt),
      'dispatchedAt': date(s.dispatchedAt),
      'arrivedAt': date(s.arrivedAt),
      'deliveredAt': date(s.deliveredAt),
      'failedReason': s.failedReason,
      'proofPhotoUrl': s.proofPhotoUrl,
      'deliveryFeeRefunded': s.deliveryFeeRefunded,
      'createdAt': date(s.createdAt),
      'updatedAt': date(s.updatedAt ?? s.createdAt),
      'leg': leg?.api,
      'buyerName': inPool ? null : s.buyerName,
      'orders': [
        for (final o in orders)
          if (o.wasPaid)
            {
              'id': o.id,
              'quantity': o.unitCount,
              'size': o.size,
              'deliveryStatus': o.deliveryStatus.api,
              'paymentStatus': o.paymentStatus.api,
              'readyAt': date(o.readyAt),
              'pickedUpAt': date(o.pickedUpAt),
              'product': {
                'id': o.items.first.product.id,
                'title': o.items.first.product.title,
                'imageUrls': o.items.first.product.imageUrls,
                'seller': pickupStore(o.sellerId, pickups[o.sellerId]),
              },
            },
      ],
    };
  }

  /// `GET /delivery/available`: listos en la zona del repartidor y tramos
  /// finales que llegaron a su zona. **Prioritarios primero**; dentro de
  /// cada tipo, el que espera hace más tiempo.
  static List<Json> pool({
    required Rider rider,
    required List<Shipment> shipments,
    required List<Order> Function(String shipmentId) ordersOf,
    required Map<String, StorePickup> pickups,
  }) {
    final ready = [
      for (final s in shipments)
        if (rider.isActive && inPool(s, rider)) s,
    ]..sort(comparePool);
    return [
      for (final s in ready)
        riderShipment(s, ordersOf(s.id), pickups, leg: s.status == DeliveryStatus.atDestCity ? ShipmentLeg.dropoff : ShipmentLeg.pickup),
    ];
  }

  /// v4: el pool es del repartidor PRIORITARIO. Los estándar que pasan por
  /// el depósito no entran (van por rutas); los estándar viejos (sin
  /// depósito) siguen el recorrido de antes.
  static bool inPool(Shipment s, Rider rider) {
    if (s.viaWarehouse) return false;
    return (s.status == DeliveryStatus.readyForPickup && s.originZone == rider.zone) ||
        (s.status == DeliveryStatus.atDestCity && s.destZone == rider.zone);
  }

  /// Orden del pool: prioritarios primero; luego el más antiguo.
  static int comparePool(Shipment a, Shipment b) {
    if (a.isPriority != b.isPriority) return a.isPriority ? -1 : 1;
    return a.createdAt.compareTo(b.createdAt);
  }

  /// `AdminShipmentListDto` (excluye checkouts sin pagar).
  static Json adminShipments({
    required List<Shipment> shipments,
    required List<Order> Function(String shipmentId) ordersOf,
    required Map<String, StorePickup> pickups,
    required AdminShipmentsQuery query,
  }) {
    final list = [
      for (final s in shipments)
        if (ordersOf(s.id).any((o) => o.wasPaid) && query.matches(s)) s,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final start = ((query.page - 1) * query.limit).clamp(0, list.length);
    final end = (start + query.limit).clamp(0, list.length);
    return {
      'data': [for (final s in list.sublist(start, end)) riderShipment(s, ordersOf(s.id), pickups)],
      'total': list.length,
      'page': query.page,
      'limit': query.limit,
    };
  }

  /// `DeliveryReportDto`: envíos entregados en el rango. `totalFees` cuenta
  /// cada envío **una vez**; `byDeliveryType` separa normal y prioritario.
  static Json deliveryReport({
    required List<Shipment> shipments,
    required List<Rider> riders,
    required DateTime from,
    required DateTime to,
  }) {
    final delivered = [
      for (final s in shipments)
        if (s.status == DeliveryStatus.delivered &&
            !(s.deliveredAt ?? s.createdAt).isBefore(from) &&
            !(s.deliveredAt ?? s.createdAt).isAfter(to))
          s,
    ];
    double fees(Iterable<Shipment> list) => list.fold<double>(0, (sum, s) => sum + s.totalFee);
    Json byType(DeliveryType t) {
      final list = delivered.where((s) => s.deliveryType == t);
      return {'shipments': list.length, 'fees': money(fees(list))};
    }

    final items = <Json>[];
    for (final r in riders) {
      final finals = delivered.where((s) => (!s.isIntercity && s.pickupRiderId == r.id) || s.dropoffRiderId == r.id).toList();
      final pickups = delivered.where((s) => s.pickupRiderId == r.id).length;
      final dropoffs = delivered.where((s) => s.dropoffRiderId == r.id).length;
      if (finals.isEmpty && pickups == 0) continue;
      final involved = delivered.where((s) => s.pickupRiderId == r.id || s.dropoffRiderId == r.id).toList();
      final priority = finals.where((s) => s.isPriority);
      items.add({
        'deliveryProfileId': r.id,
        'rider': rider(r),
        'deliveries': finals.length,
        'pickups': pickups,
        'dropoffs': dropoffs,
        'shipments': [for (final s in involved) s.id],
        'collectedFees': money(fees(finals)),
        'priorityDeliveries': priority.length,
        'priorityFees': money(fees(priority)),
      });
    }
    items.sort((a, b) => asDouble(b['collectedFees']).compareTo(asDouble(a['collectedFees'])));
    return {
      'from': date(from),
      'to': date(to),
      'totalShipments': delivered.length,
      'totalFees': money(fees(delivered)),
      'byDeliveryType': {'STANDARD': byType(DeliveryType.standard), 'PRIORITY': byType(DeliveryType.priority)},
      'items': items,
    };
  }
}

/// Acumulador de un bloque de totales de ingresos (mismas cuentas que el
/// backend): `profit` y `marginPercent` solo con las ventas que tienen costo.
class _EarningsAcc {
  int orders = 0;
  int units = 0;
  double gross = 0;
  double commission = 0;
  double net = 0;
  double cost = 0;
  double netWithCost = 0;
  int withoutCost = 0;
  double netWithoutCost = 0;

  void add(Order o) {
    orders++;
    units += o.unitCount;
    gross += o.totalAmount;
    commission += o.commission;
    net += o.netForSeller;
    final c = o.costAmount;
    if (c == null) {
      withoutCost++;
      netWithoutCost += o.netForSeller;
    } else {
      cost += c;
      netWithCost += o.netForSeller;
    }
  }

  double? get profit => orders - withoutCost == 0 ? null : netWithCost - cost;

  Json toJson() {
    final p = profit;
    return {
      'orders': orders,
      'units': units,
      'grossSales': MockBackend.money(gross),
      'commission': MockBackend.money(commission),
      'netAmount': MockBackend.money(net),
      'costAmount': MockBackend.money(cost),
      'profit': MockBackend.moneyOrNull(p),
      'marginPercent': p == null || netWithCost == 0 ? null : MockBackend.money(p / netWithCost * 100),
      'ordersWithoutCost': withoutCost,
      'netWithoutCost': MockBackend.money(netWithoutCost),
    };
  }
}
