part of 'mock_v4.dart';

// Logística v4: rutas del repartidor estándar, custodia QR (etiqueta y QR
// de entrega), rastreo, depósito y panel de rutas del admin.
// `/delivery/runs*`, `/delivery/location`, `/handoffs/scan`,
// `/orders/:id/label`, `/orders/:id/delivery-qr`, `/shipments/:id/tracking`,
// `/shipments/:id/custody`, `/warehouse/*`, `/admin/delivery/runs*` y
// `/admin/delivery/map`.
//
// Simulación: el repartidor de una ruta EN CURSO avanza hacia la siguiente
// parada (~1 min por tramo, más rápido que en la calle para poder verlo) y
// el mock emite los mismos eventos que el socket (`riderLocationUpdated`,
// `deliveryProgress`, `riderNear`, `riderArrived`).

/// Velocidad promedio del proveedor LOCAL (línea recta).
const double _kSpeedKmh = 25;

/// En el demo cada tramo dura entre 40 s y 2 min.
const int _kMinLegSeconds = 40;
const int _kMaxLegSeconds = 120;

extension MockV4Logistics on MockV4 {
  List<Json> get _runs => _logistics.runs;
  List<Json> get _custody => _logistics.custody;
  Map<String, Json> get _deliveryQrs => _logistics.deliveryQrs;

  // ── Utilidades ─────────────────────────────────────────────────────

  Rider? get _rider => _ref.read(currentRiderProvider);

  Rider _requireRider() {
    final r = _rider;
    if (r == null || !r.isActive) _forbidden('Tu cuenta de repartidor no está activa');
    return r;
  }

  Json? _run(String id) => _runs.where((r) => r['id'] == id).firstOrNull;

  Json _runOr404(String id) => _run(id) ?? _notFound('Ruta no encontrada');

  List<Json> _stops(Json run) => [for (final s in run['stops'] as List) s as Json];

  bool _open(Json run) => run['status'] == 'PLANNED' || run['status'] == 'ASSIGNED' || run['status'] == 'IN_PROGRESS';

  GeoPoint _stopPin(Json stop) => GeoPoint(asDouble(stop['lat']), asDouble(stop['lng']));

  Shipment? _shipmentOf(String? id) => id == null ? null : _orders.shipmentById(id);
  Order? _orderOf(String id) => _orders.orderById(id);

  String _sellerName(String? sellerId) => sellerId == null ? '' : CatalogMockData.sellerOf(sellerId)?.storeName ?? 'Tienda';

  /// Parada de recojo / entrega en la que está una orden (en una ruta abierta).
  (Json, Json)? _openStopOfOrder(String orderId, {String? type}) {
    for (final run in _runs) {
      if (!_open(run)) continue;
      if (type != null && run['type'] != type) continue;
      for (final s in _stops(run)) {
        if ((s['orderIds'] as List).contains(orderId) && s['status'] != 'FAILED' && s['status'] != 'SKIPPED') return (run, s);
      }
    }
    return null;
  }

  (Json, Json)? _openStopOfShipment(String shipmentId) {
    for (final run in _runs) {
      if (!_open(run)) continue;
      for (final s in _stops(run)) {
        if (s['type'] == 'BUYER_DROPOFF' && s['shipmentId'] == shipmentId && s['status'] != 'SKIPPED') return (run, s);
      }
    }
    return null;
  }

  void _addCustody(CustodyEventType type, {required String orderId, required String shipmentId, HandoffMethod method = HandoffMethod.qr, String? runId, String? warehouseId, DateTime? at}) {
    _custody.add({
      'id': _newId('cus'),
      'type': type.api,
      'orderId': orderId,
      'shipmentId': shipmentId,
      'method': method.api,
      'runId': runId,
      'warehouseId': warehouseId,
      'createdAt': _iso(at ?? DateTime.now()),
    });
  }

  Json? _warehouseRef(String? id) {
    final w = _warehouse(id);
    return w == null ? null : {'id': w['id'], 'code': w['code'], 'name': w['name']};
  }

  /// Segundos de un tramo en la calle (25 km/h + 3 min de parada).
  int _legSeconds(GeoPoint a, GeoPoint b) => (a.distanceTo(b) / 1000 / _kSpeedKmh * 3600).round() + 180;

  /// Duración del tramo en el demo (acelerado).
  int _demoLegSeconds(GeoPoint a, GeoPoint b) =>
      ((a.distanceTo(b) / 1000 / _kSpeedKmh * 3600) / 10).round().clamp(_kMinLegSeconds, _kMaxLegSeconds).toInt();

  GeoPoint _runOrigin(Json run) {
    final w = _warehouse(asStringOrNull(run['warehouseId']));
    if (w != null) return _warehousePin(w);
    final first = _stops(run).firstOrNull;
    return first == null ? const GeoPoint(-16.5, -68.13) : _stopPin(first);
  }

  /// Punto desde el que sale el tramo actual y cuándo empezó.
  (GeoPoint, DateTime) _legStart(Json run) {
    var from = _runOrigin(run);
    var at = asDate(run['startedAt']) ?? DateTime.now();
    for (final s in _stops(run)) {
      if (s['status'] == 'DONE' || s['status'] == 'FAILED') {
        from = _stopPin(s);
        final done = asDate(s['completedAt']);
        if (done != null && done.isAfter(at)) at = done;
      } else if (s['status'] == 'SKIPPED') {
        continue;
      } else {
        break;
      }
    }
    return (from, at);
  }

  Json? _nextStop(Json run) =>
      _stops(run).where((s) => s['status'] == 'PENDING' || s['status'] == 'ARRIVED').firstOrNull;

  /// Posición simulada del repartidor de una ruta en curso.
  ({GeoPoint pos, double heading, double t, Json? next})? _livePosition(Json run) {
    if (run['status'] != 'IN_PROGRESS') return null;
    final next = _nextStop(run);
    final (from, at) = _legStart(run);
    if (next == null) return (pos: from, heading: 0, t: 1, next: null);
    final to = _stopPin(next);
    if (next['status'] == 'ARRIVED') return (pos: to, heading: 0, t: 1, next: next);
    final total = _demoLegSeconds(from, to);
    final t = (DateTime.now().difference(at).inMilliseconds / 1000 / total).clamp(0.0, 1.0);
    final heading = (atan2(to.lng - from.lng, to.lat - from.lat) * 180 / pi + 360) % 360;
    return (pos: from.lerp(to, t), heading: heading, t: t, next: next);
  }

  /// ETA de cada parada pendiente (hora real, 25 km/h).
  Map<String, DateTime> _etas(Json run) {
    final out = <String, DateTime>{};
    var clock = run['status'] == 'IN_PROGRESS' ? DateTime.now() : (asDate(run['plannedStartAt']) ?? DateTime.now());
    var point = _runOrigin(run);
    if (run['status'] == 'IN_PROGRESS') {
      final live = _livePosition(run);
      if (live != null) point = live.pos;
    }
    for (final s in _stops(run)) {
      if (s['status'] == 'DONE' || s['status'] == 'FAILED' || s['status'] == 'SKIPPED') continue;
      final pin = _stopPin(s);
      clock = clock.add(Duration(seconds: _legSeconds(point, pin)));
      out[asString(s['id'])] = clock;
      point = pin;
    }
    return out;
  }

  // ── JSON con la forma del backend ──────────────────────────────────

  Json? _runRider(String? riderId) {
    if (riderId == null) return null;
    final r = _ref.read(riderByIdProvider(riderId));
    if (r == null) return null;
    return {
      'id': r.id,
      'riderType': r.riderType.api,
      'vehicleType': r.vehicleType ?? 'Moto',
      'licensePlate': r.licensePlate,
      'displayName': r.name,
      'phone': r.phone,
    };
  }

  Json _product(Order o) {
    final p = o.items.first.product;
    return {'id': p.id, 'title': p.title, 'imageUrls': p.imageUrls};
  }

  /// `RunStopDto`. [hideBuyer]: en las rutas disponibles no van los datos
  /// del comprador.
  Json _stopJson(Json run, Json s, Map<String, DateTime> etas, {bool hideBuyer = false}) {
    final type = asString(s['type']);
    final orders = [for (final id in s['orderIds'] as List) _orderOf(asString(id))].whereType<Order>().toList();
    Json? seller;
    if (type == 'STORE_PICKUP') {
      final p = _ref.read(storePickupProvider(asString(s['sellerId'])));
      seller = {
        'id': s['sellerId'],
        'storeName': _sellerName(asStringOrNull(s['sellerId'])),
        'pickupReference': p?.reference,
        'pickupPhone': p?.phone,
        'pickupHours': p?.hours,
      };
    }
    Json? shipment;
    if (type == 'BUYER_DROPOFF') {
      final sh = _shipmentOf(asStringOrNull(s['shipmentId']));
      if (sh != null) {
        shipment = {
          'id': sh.id,
          'status': sh.status.api,
          'deliveryType': sh.deliveryType.api,
          'dropoffReference': hideBuyer ? null : sh.dropoffReference,
          'dropoffPhone': hideBuyer ? null : sh.dropoffPhone,
          'receptionFrom': sh.receptionFrom,
          'receptionTo': sh.receptionTo,
          'buyerName': hideBuyer ? null : sh.buyerName,
          'orders': [
            for (final o in _orders.ordersOfShipment(sh.id))
              if (o.wasPaid)
                {
                  'id': o.id,
                  'quantity': o.unitCount,
                  'size': o.size,
                  'deliveryStatus': o.deliveryStatus.api,
                  'shelfCode': o.shelfCode,
                  'product': _product(o),
                },
          ],
        };
      }
    }
    final eta = etas[s['id']];
    return {
      'id': s['id'],
      'runId': run['id'],
      'sequence': s['sequence'],
      'type': type,
      'status': s['status'],
      'sellerId': s['sellerId'],
      'shipmentId': s['shipmentId'],
      'warehouseId': s['warehouseId'],
      'lat': asDouble(s['lat']).toStringAsFixed(6),
      'lng': asDouble(s['lng']).toStringAsFixed(6),
      'zoneId': s['zoneId'],
      'zone': zoneView(asStringOrNull(s['zoneId'])),
      'etaAt': _iso(eta ?? asDate(s['completedAt'])),
      'legDurationS': s['legDurationS'],
      'legDistanceM': s['legDistanceM'],
      'arrivedAt': s['arrivedAt'],
      'completedAt': s['completedAt'],
      'failReason': s['failReason'],
      'nearNotifiedAt': s['nearNotifiedAt'],
      'arrivedNotifiedAt': s['arrivedNotifiedAt'],
      'createdAt': run['createdAt'],
      'updatedAt': s['updatedAt'] ?? run['updatedAt'],
      'seller': seller,
      'orders': [
        if (type == 'STORE_PICKUP')
          for (final o in orders)
            {'id': o.id, 'quantity': o.unitCount, 'size': o.size, 'deliveryStatus': o.deliveryStatus.api, 'paymentStatus': o.paymentStatus.api, 'product': _product(o)},
      ],
      'shipment': shipment,
    };
  }

  /// Recalcula distancia y duración de cada tramo.
  void _measure(Json run) {
    var point = _runOrigin(run);
    var distance = 0.0;
    var seconds = 0;
    for (final s in _stops(run)) {
      final pin = _stopPin(s);
      final d = point.distanceTo(pin);
      s['legDistanceM'] = d.round();
      s['legDurationS'] = _legSeconds(point, pin);
      distance += d;
      seconds += _legSeconds(point, pin);
      point = pin;
    }
    run['distanceM'] = distance.round();
    run['durationS'] = seconds;
  }

  int _packages(Json run) => _stops(run).fold<int>(0, (n, s) {
        if (s['type'] == 'BUYER_DROPOFF') return n + _orders.ordersOfShipment(asString(s['shipmentId'])).where((o) => o.wasPaid).length;
        return n + (s['orderIds'] as List).length;
      });

  /// `DeliveryRunDto`.
  Json _runJson(Json run, {bool hideBuyer = false}) {
    _measure(run);
    final etas = _etas(run);
    final coords = [
      [_runOrigin(run).lng, _runOrigin(run).lat],
      for (final s in _stops(run)) [asDouble(s['lng']), asDouble(s['lat'])],
    ];
    final start = asDate(run['startedAt']) ?? asDate(run['plannedStartAt']);
    final seconds = asInt(run['durationS']);
    final w = _warehouse(asStringOrNull(run['warehouseId']));
    return {
      'id': run['id'],
      'type': run['type'],
      'status': run['status'],
      'warehouseId': run['warehouseId'],
      'riderId': run['riderId'],
      'zoneId': run['zoneId'],
      'shiftId': run['shiftId'],
      'serviceDate': run['serviceDate'],
      'provider': 'LOCAL',
      'optimizationRef': null,
      'geometry': {'type': 'LineString', 'coordinates': coords},
      'distanceM': run['distanceM'],
      'durationS': seconds,
      'plannedStartAt': run['plannedStartAt'],
      'estimatedEndAt': _iso(start?.add(Duration(seconds: seconds))),
      'estimatedMinutes': (seconds / 60).round(),
      'createdById': null,
      'assignedAt': run['assignedAt'],
      'startedAt': run['startedAt'],
      'completedAt': run['completedAt'],
      'cancelledAt': run['cancelledAt'],
      'createdAt': run['createdAt'],
      'updatedAt': run['updatedAt'],
      'warehouse': w == null
          ? null
          : {'id': w['id'], 'code': w['code'], 'name': w['name'], 'address': w['address'], 'lat': w['lat'], 'lng': w['lng'], 'phone': w['phone']},
      'zone': zoneView(asStringOrNull(run['zoneId'])),
      'rider': _runRider(asStringOrNull(run['riderId'])),
      'packages': _packages(run),
      'stopsCount': _stops(run).length,
      'stops': [for (final s in _stops(run)) _stopJson(run, s, etas, hideBuyer: hideBuyer)],
    };
  }

  Json _action(Json run, String message, {int? skipped}) => {..._runJson(run), 'message': message, 'skipped': skipped};

  Json _newRun(String type, {required String warehouseId, String? zoneId, String status = 'PLANNED', String? riderId, DateTime? plannedStartAt}) {
    final now = DateTime.now();
    final w = _warehouse(warehouseId);
    final startHour = type == 'PICKUP' ? asString(w?['routeWindowStart'], '08:00') : asString(w?['deliveryWindowStart'], '14:00');
    final minutes = ReceptionWindow.minutesOf(startHour);
    var planned = plannedStartAt ?? DateTime(now.year, now.month, now.day, minutes ~/ 60, minutes % 60);
    if (planned.isBefore(now)) planned = now.add(const Duration(minutes: 10));
    final run = <String, dynamic>{
      'id': _newId('run'),
      'type': type,
      'status': status,
      'warehouseId': warehouseId,
      'riderId': riderId,
      'zoneId': zoneId,
      'shiftId': null,
      'serviceDate': isoDay(now),
      'plannedStartAt': _iso(planned),
      'assignedAt': riderId == null ? null : _now(),
      'startedAt': null,
      'completedAt': null,
      'cancelledAt': null,
      'createdAt': _now(),
      'updatedAt': _now(),
      'stops': <Json>[],
    };
    _runs.add(run);
    return run;
  }

  Json _newStop(Json run, String type, {String? sellerId, String? shipmentId, String? warehouseId, required GeoPoint pin, String? zoneId, List<String> orderIds = const []}) {
    final stops = run['stops'] as List;
    final stop = <String, dynamic>{
      'id': _newId('stop'),
      'sequence': stops.length + 1,
      'type': type,
      'status': 'PENDING',
      'sellerId': sellerId,
      'shipmentId': shipmentId,
      'warehouseId': warehouseId,
      'lat': pin.lat,
      'lng': pin.lng,
      'zoneId': zoneId,
      'orderIds': [...orderIds],
      'arrivedAt': null,
      'completedAt': null,
      'failReason': null,
      'nearNotifiedAt': null,
      'arrivedNotifiedAt': null,
      'updatedAt': _now(),
    };
    stops.add(stop);
    return stop;
  }

  /// Reordena las paradas: tiendas (o compradores por horario y cercanía)
  /// y el depósito al final en las de recojo.
  void _resequence(Json run) {
    final stops = _stops(run);
    final warehouse = stops.where((s) => s['type'] == 'WAREHOUSE').toList();
    final rest = stops.where((s) => s['type'] != 'WAREHOUSE').toList();
    if (run['type'] == 'DELIVERY') {
      int from(Json s) => ReceptionWindow.minutesOf(_shipmentOf(asStringOrNull(s['shipmentId']))?.receptionFrom ?? '14:00');
      rest.sort((a, b) => from(a).compareTo(from(b)));
    }
    final ordered = [...rest, ...warehouse];
    for (final (i, s) in ordered.indexed) {
      s['sequence'] = i + 1;
    }
    run['stops'] = ordered;
  }

  // ── Repartidor estándar: rutas ─────────────────────────────────────

  /// `GET /delivery/runs?all=`: sus rutas (activas; con `all`, también las terminadas).
  List<Json> myRuns({bool all = false}) {
    final rider = _requireRider();
    _runShiftCron();
    return [
      for (final run in _runs.reversed)
        if (run['riderId'] == rider.id && (all || _open(run))) _runJson(run),
    ];
  }

  /// `GET /delivery/runs/:id`.
  Json runDetail(String id) {
    final run = _runOr404(id);
    final rider = _rider;
    if (_role == AppRole.delivery && run['riderId'] != rider?.id) _forbidden('Esta ruta no es tuya');
    return _runJson(run);
  }

  /// `POST /delivery/runs/:id/start`. En entrega exige al menos un paquete
  /// cargado; los no cargados salen de la ruta (`skipped`).
  Json startRun(String id) {
    final rider = _requireRider();
    final run = _runOr404(id);
    if (run['riderId'] != rider.id) _forbidden('Esta ruta no es tuya');
    if (run['status'] != 'ASSIGNED') _bad('La ruta ya empezó o terminó');
    // 05-11-2026: las rutas se hacen de a una.
    if (_runs.any((r) => r['riderId'] == rider.id && r['status'] == 'IN_PROGRESS' && r['id'] != run['id'])) {
      _bad('Termina tu ruta en curso antes de iniciar la siguiente');
    }
    var skipped = 0;
    if (run['type'] == 'DELIVERY') {
      final loaded = _logistics.loaded[run['id']] ?? const <String>{};
      final buyerStops = _stops(run).where((s) => s['type'] == 'BUYER_DROPOFF').toList();
      final withPackages = buyerStops.where((s) {
        final orders = _orders.ordersOfShipment(asString(s['shipmentId'])).where((o) => o.wasPaid);
        return orders.isNotEmpty && orders.every((o) => loaded.contains(o.id));
      }).toList();
      if (withPackages.isEmpty) _bad('Carga al menos un paquete (escanea su etiqueta) antes de iniciar la ruta');
      for (final s in buyerStops) {
        if (!withPackages.contains(s)) {
          s['status'] = 'SKIPPED';
          skipped++;
        }
      }
      for (final s in withPackages) {
        final sh = _shipmentOf(asStringOrNull(s['shipmentId']));
        if (sh != null && sh.buyerId == currentBuyerKey) {
          _notify('Tu pedido va en camino', '${rider.name} salió del depósito con tu pedido. Ten a mano tu QR de entrega.',
              link: _orders.firstOrderLink(sh.id));
        }
      }
    } else if (run['type'] == 'PICKUP') {
      for (final s in _stops(run)) {
        if (s['sellerId'] == _sellerId) {
          _notify('Repartidor en camino', '${rider.name} viene a recoger tus paquetes. Ten las etiquetas pegadas.', link: '/sales');
        }
      }
    }
    run
      ..['status'] = 'IN_PROGRESS'
      ..['startedAt'] = _now()
      ..['updatedAt'] = _now();
    _ensureTicker();
    final message = skipped > 0 ? 'Ruta iniciada. $skipped ${skipped == 1 ? 'entrega quedó' : 'entregas quedaron'} para la próxima ruta (sin cargar).' : 'Ruta iniciada';
    return _action(run, message, skipped: skipped);
  }

  /// `POST /delivery/runs/:id/stops/:stopId/arrived` (si el GPS falla).
  Json markStopArrived(String id, String stopId) {
    final rider = _requireRider();
    final run = _runOr404(id);
    if (run['riderId'] != rider.id) _forbidden('Esta ruta no es tuya');
    if (run['status'] != 'IN_PROGRESS') _bad('Inicia la ruta primero');
    final stop = _stops(run).where((s) => s['id'] == stopId).firstOrNull ?? _notFound('Parada no encontrada');
    if (stop['status'] != 'PENDING' && stop['status'] != 'ARRIVED') _bad('Esta parada ya se cerró');
    stop['arrivedAt'] = _now();
    if (stop['type'] == 'WAREHOUSE') {
      stop['status'] = 'DONE';
      stop['completedAt'] = _now();
      _maybeComplete(run);
    } else {
      stop['status'] = 'ARRIVED';
      _emitArrived(run, stop);
    }
    stop['updatedAt'] = _now();
    return _action(run, stop['type'] == 'WAREHOUSE' ? 'Llegaste al depósito: entrega los paquetes al operador' : 'Marcamos que llegaste');
  }

  /// `POST /delivery/runs/:id/stops/:stopId/fail { reason }`: los pedidos
  /// vuelven a la próxima ruta.
  Json failStop(String id, String stopId, String reason) {
    final rider = _requireRider();
    final run = _runOr404(id);
    if (run['riderId'] != rider.id) _forbidden('Esta ruta no es tuya');
    final stop = _stops(run).where((s) => s['id'] == stopId).firstOrNull ?? _notFound('Parada no encontrada');
    if (stop['type'] == 'BUYER_DROPOFF') _bad('Para una entrega fallida usa «No se pudo entregar» en el envío');
    if (stop['status'] == 'DONE' || stop['status'] == 'FAILED') _bad('Esta parada ya se cerró');
    if (reason.trim().length < 5) _bad('Describe qué pasó');
    stop
      ..['status'] = 'FAILED'
      ..['failReason'] = reason.trim()
      ..['completedAt'] = _now()
      ..['updatedAt'] = _now();
    if (stop['sellerId'] == _sellerId) {
      _notify('No pudimos recoger tu pedido', 'Motivo: ${reason.trim()}. Lo recogeremos en la próxima ruta.', link: '/sales');
    }
    _maybeComplete(run);
    return _action(run, 'Recojo fallido: los pedidos de esta tienda pasan a la próxima ruta');
  }

  void _maybeComplete(Json run) {
    if (!_open(run)) return;
    if (_stops(run).every((s) => s['status'] == 'DONE' || s['status'] == 'FAILED' || s['status'] == 'SKIPPED')) {
      run
        ..['status'] = 'COMPLETED'
        ..['completedAt'] = _now()
        ..['updatedAt'] = _now();
    }
  }

  /// `POST /delivery/location { points }` (respaldo del socket). 05-11-2026:
  /// también sin ruta si el repartidor está en turno (las motos en espera).
  Json ingestLocation(List<Json> points) {
    final rider = _requireRider();
    final active = _runs.any((r) => r['riderId'] == rider.id && r['status'] == 'IN_PROGRESS');
    if (!active && !riderOnDuty(rider.id)) return {'accepted': 0, 'reason': 'Fuera de turno y sin ruta activa: no se comparte la ubicación'};
    if (points.isNotEmpty) _logistics.lastPositions[rider.id] = {...points.last, 'ts': DateTime.now().millisecondsSinceEpoch};
    return {'accepted': points.length.clamp(0, 100), 'reason': null};
  }

  // ── Generación de rutas (depósito) ─────────────────────────────────

  Set<String> _ordersInOpenRuns(String type) => {
        for (final run in _runs)
          if (_open(run) && run['type'] == type)
            for (final s in _stops(run))
              if (s['status'] == 'PENDING' || s['status'] == 'ARRIVED' || s['status'] == 'DONE') ...[for (final id in s['orderIds'] as List) asString(id)],
      };

  Set<String> _shipmentsInOpenRuns() => {
        for (final run in _runs)
          if (_open(run) && run['type'] == 'DELIVERY')
            for (final s in _stops(run))
              if (s['type'] == 'BUYER_DROPOFF' && s['status'] != 'SKIPPED') asString(s['shipmentId']),
      };

  /// Pedido listo (estándar): entra a una ruta de recojo PLANNED del depósito
  /// (el backend las genera en la mañana; el demo las arma al instante).
  void onOrdersReady(String shipmentId, String sellerId) {
    final s = _shipmentOf(shipmentId);
    final whId = s?.originWarehouseId;
    if (s == null || whId == null) return;
    final pickup = _ref.read(storePickupProvider(sellerId));
    if (pickup?.pin == null) return;
    final orderIds = [
      for (final o in _orders.ordersOfShipment(shipmentId))
        if (o.sellerId == sellerId && o.readyAt != null && o.pickedUpAt == null) o.id,
    ];
    final taken = _ordersInOpenRuns('PICKUP');
    final pending = orderIds.where((id) => !taken.contains(id)).toList();
    if (pending.isEmpty) return;
    var run = _runs.where((r) => r['type'] == 'PICKUP' && r['status'] == 'PLANNED' && r['warehouseId'] == whId).firstOrNull;
    run ??= _newRun('PICKUP', warehouseId: whId);
    final stop = _stops(run).where((x) => x['type'] == 'STORE_PICKUP' && x['sellerId'] == sellerId).firstOrNull;
    if (stop != null) {
      (stop['orderIds'] as List).addAll(pending);
    } else {
      _newStop(run, 'STORE_PICKUP', sellerId: sellerId, pin: pickup!.pin!, zoneId: pickup.pickupZone?.id, orderIds: pending);
    }
    if (!_stops(run).any((x) => x['type'] == 'WAREHOUSE')) {
      final w = _warehouse(whId)!;
      _newStop(run, 'WAREHOUSE', warehouseId: whId, pin: _warehousePin(w));
    }
    _resequence(run);
    run['updatedAt'] = _now();
  }

  /// Envío consolidado en el depósito: entra a una ruta de entrega PLANNED
  /// de su zona.
  void _queueForDelivery(Shipment s, String warehouseId) {
    if (_shipmentsInOpenRuns().contains(s.id)) return;
    final pin = s.dropoffPin;
    if (pin == null) return;
    final zoneId = s.dropoffZone?.id;
    var run = _runs.where((r) => r['type'] == 'DELIVERY' && r['status'] == 'PLANNED' && r['warehouseId'] == warehouseId && r['zoneId'] == zoneId).firstOrNull;
    run ??= _newRun('DELIVERY', warehouseId: warehouseId, zoneId: zoneId);
    _newStop(run, 'BUYER_DROPOFF', shipmentId: s.id, pin: pin, zoneId: zoneId, orderIds: [for (final o in _orders.ordersOfShipment(s.id)) if (o.wasPaid) o.id]);
    _resequence(run);
    run['updatedAt'] = _now();
  }

  bool _inWindow(Json w, String from, String to) {
    final now = DateTime.now();
    final m = now.hour * 60 + now.minute;
    return m >= ReceptionWindow.minutesOf(asString(w[from])) && m < ReceptionWindow.minutesOf(asString(w[to]));
  }

  /// `POST /warehouse/runs/generate { types? }` (con `force` el admin genera
  /// fuera de horario).
  /// 05-11-2026: las rutas armadas se asignan a los repartidores del turno de
  /// ese tipo en curso ([assign]); sin turno quedan sin repartidor.
  Json generateRuns({List<RunType>? types, bool force = false, String? warehouseId, bool assign = true}) {
    final w = _myWarehouse(warehouseId);
    final whId = asString(w['id']);
    final pickupOpen = force || _inWindow(w, 'routeWindowStart', 'routeCutoff');
    final deliveryOpen = force || _inWindow(w, 'deliveryWindowStart', 'deliveryWindowEnd');
    final wants = types ?? [if (pickupOpen) RunType.pickup, if (deliveryOpen) RunType.delivery];
    if (wants.isEmpty) {
      _bad('Fuera de horario: el recojo se genera de ${w['routeWindowStart']} a ${w['routeCutoff']} y la entrega de ${w['deliveryWindowStart']} a ${w['deliveryWindowEnd']}');
    }
    if (wants.contains(RunType.pickup) && !pickupOpen) _bad('Las rutas de recojo solo se generan en la mañana (${w['routeWindowStart']}–${w['routeCutoff']})');
    if (wants.contains(RunType.delivery) && !deliveryOpen) _bad('Las rutas de entrega solo se generan en la tarde (${w['deliveryWindowStart']}–${w['deliveryWindowEnd']})');
    var pickupRuns = 0, deliveryRuns = 0, pickupStops = 0, deliveryStops = 0;
    final zones = <String?, ({int runs, int stops})>{};
    final storesWithoutLocation = <String>[];
    final shipmentsWithoutLocation = <String>[];
    final outsideWindow = <String>[];
    void count(String? zone, int stops) {
      final prev = zones[zone] ?? (runs: 0, stops: 0);
      zones[zone] = (runs: prev.runs + 1, stops: prev.stops + stops);
    }

    if (wants.contains(RunType.pickup)) {
      final before = _runs.where((r) => r['type'] == 'PICKUP' && r['status'] == 'PLANNED' && r['warehouseId'] == whId).length;
      final taken = _ordersInOpenRuns('PICKUP');
      final shipments = _ref.read(shipmentsProvider).where((s) => s.originWarehouseId == whId && !s.isPriority);
      for (final s in shipments) {
        final sellers = {
          for (final o in _orders.ordersOfShipment(s.id))
            if (o.readyAt != null && o.pickedUpAt == null && o.deliveryStatus == DeliveryStatus.readyForPickup && !taken.contains(o.id)) o.sellerId,
        };
        for (final sellerId in sellers) {
          if (_ref.read(storePickupProvider(sellerId))?.pin == null) {
            storesWithoutLocation.add(sellerId);
            continue;
          }
          onOrdersReady(s.id, sellerId);
        }
      }
      final runs = _runs.where((r) => r['type'] == 'PICKUP' && r['status'] == 'PLANNED' && r['warehouseId'] == whId).toList();
      pickupRuns = runs.length - before < 0 ? 0 : runs.length - before;
      for (final r in runs) {
        pickupStops += _stops(r).length;
        count(asStringOrNull(r['zoneId']), _stops(r).length);
      }
      w['lastAutoRoutedOn'] = _now();
    }
    if (wants.contains(RunType.delivery)) {
      final before = _runs.where((r) => r['type'] == 'DELIVERY' && r['status'] == 'PLANNED' && r['warehouseId'] == whId).length;
      for (final s in _ref.read(shipmentsProvider)) {
        final here = (s.status == DeliveryStatus.atWarehouse && s.originWarehouseId == whId && !s.isIntercity) ||
            (s.status == DeliveryStatus.atDestCity && s.destWarehouseId == whId);
        if (!here) continue;
        if (s.dropoffPin == null) {
          shipmentsWithoutLocation.add(s.id);
          continue;
        }
        final end = s.reception == null ? null : ReceptionWindow.minutesOf(s.reception!.to);
        final now = DateTime.now();
        if (end != null && now.hour * 60 + now.minute > end - 30 && !force) {
          outsideWindow.add(s.id);
          continue;
        }
        _queueForDelivery(s, whId);
      }
      final runs = _runs.where((r) => r['type'] == 'DELIVERY' && r['status'] == 'PLANNED' && r['warehouseId'] == whId).toList();
      deliveryRuns = runs.length - before < 0 ? 0 : runs.length - before;
      for (final r in runs) {
        deliveryStops += _stops(r).length;
        count(asStringOrNull(r['zoneId']), _stops(r).length);
      }
      w['lastAutoDeliveryRoutedOn'] = _now();
    }
    final assigned = assign ? _assignPlannedRuns(whId) : 0;
    return {
      'warehouseId': whId,
      'serviceDate': isoDay(DateTime.now()),
      'provider': 'LOCAL',
      'pickupRuns': pickupRuns,
      'deliveryRuns': deliveryRuns,
      'pickupStops': pickupStops,
      'deliveryStops': deliveryStops,
      'zones': [for (final e in zones.entries) {'zoneId': e.key, 'runs': e.value.runs, 'stops': e.value.stops}],
      'skipped': {
        'storesWithoutLocation': storesWithoutLocation,
        'shipmentsWithoutLocation': shipmentsWithoutLocation,
        'outsideReceptionWindow': outsideWindow,
      },
      'message': pickupStops + deliveryStops == 0
          ? 'No hay paquetes nuevos para rutear'
          : 'Rutas listas: $pickupStops paradas de recojo y $deliveryStops de entrega',
      'assigned': assigned,
    };
  }

  Json _runPage(Iterable<Json> list, {RunStatus? status, RunType? type, String? date, int page = 1, int limit = 30}) {
    final filtered = [
      for (final r in list)
        if ((status == null || r['status'] == status.api) && (type == null || r['type'] == type.api) && (date == null || r['serviceDate'] == date)) r,
    ]..sort((a, b) => asString(b['createdAt']).compareTo(asString(a['createdAt'])));
    final start = ((page - 1) * limit).clamp(0, filtered.length);
    final end = (start + limit).clamp(0, filtered.length);
    return {
      'data': [for (final r in filtered.sublist(start, end)) _runJson(r)],
      'total': filtered.length,
      'page': page,
      'limit': limit,
    };
  }

  /// `GET /warehouse/runs`.
  Json warehouseRuns({String? warehouseId, RunStatus? status, RunType? type, String? date, int page = 1, int limit = 30}) {
    final whId = asString(_myWarehouse(warehouseId)['id']);
    return _runPage(_runs.where((r) => r['warehouseId'] == whId), status: status, type: type, date: date, page: page, limit: limit);
  }

  // ── Custodia: etiqueta, QR de entrega y escaneo ────────────────────

  static String labelCode(String orderId, int version) => 'JL-$orderId-V$version';

  /// `GET /orders/:orderId/label?reprint=`: etiqueta para pegar al paquete.
  /// Al reimprimir sube la versión y la anterior deja de valer.
  Json packageLabel(String orderId, {bool reprint = false}) {
    final order = _orderOf(orderId) ?? _notFound('Orden no encontrada');
    final role = _role;
    if (role != AppRole.admin && order.sellerId != _sellerId) _forbidden('Solo la tienda del pedido puede imprimir su etiqueta');
    if (order.paymentStatus != PaymentStatus.heldInEscrow) _bad('La orden no está pagada');
    if (order.readyAt == null) _bad('Marca el pedido como listo antes de imprimir la etiqueta');
    final s = _shipmentOf(order.shipmentId) ?? _notFound('Envío no encontrado');
    var version = order.labelVersion == 0 ? 1 : order.labelVersion;
    if (reprint) version++;
    if (version != order.labelVersion) _orders.mockReplaceOrder(order.copyWith(labelVersion: version));
    final w = _warehouse(s.originWarehouseId);
    final zone = s.dropoffZone;
    final route = s.isPriority
        ? 'PRIORITARIO · directo al comprador'
        : s.isIntercity
            ? '${s.originCity} → ${w?['code'] ?? 'depósito'} → ${s.destCity}'
            : 'Depósito ${w?['code'] ?? ''} → ${zone?.name ?? s.destCity}';
    final product = order.items.first.product;
    return {
      'orderId': order.id,
      'shipmentId': s.id,
      'labelVersion': version,
      'code': labelCode(order.id, version),
      // El mock no dibuja PNG: la app arma el QR con `code`.
      'qrImageBase64': '',
      'zone': MockBackend.zoneView(zone),
      'labelSvg': '',
      'print': {
        'storeName': order.sellerName,
        'product': product.title,
        'quantity': order.unitCount,
        'size': order.size,
        'deliveryType': s.deliveryType.api,
        'route': route,
        'zoneCode': zone?.code,
        'zoneName': zone?.name,
        'zoneColor': zone?.color,
        'shortId': order.id.replaceAll(RegExp(r'[^0-9]'), '').padLeft(6, '0').substring(0, 6),
      },
    };
  }

  /// `GET /orders/:orderId/delivery-qr`: QR del comprador, un solo uso y
  /// 10 minutos. Pedir otro invalida el anterior.
  Json deliveryQr(String orderId) {
    final order = _orderOf(orderId) ?? _notFound('Orden no encontrada');
    if (order.buyerId != currentBuyerKey) _forbidden('Solo el comprador puede ver el QR de entrega');
    final s = _shipmentOf(order.shipmentId) ?? _notFound('Envío no encontrado');
    if (s.status != DeliveryStatus.inTransit) _bad('El QR de entrega se activa cuando tu pedido está en camino');
    if (order.paymentStatus != PaymentStatus.heldInEscrow) _bad('Este pedido ya no se puede entregar');
    final code = 'JD-${s.id}-${1000 + _random.nextInt(9000)}';
    final expires = DateTime.now().add(const Duration(minutes: 10));
    _deliveryQrs[s.id] = {'code': code, 'expiresAt': expires, 'used': false};
    return {'shipmentId': s.id, 'code': code, 'qrImageBase64': '', 'expiresAt': _iso(expires)};
  }

  /// Códigos que se pueden escanear ahora (solo para el botón «Simular
  /// escaneo» del demo): etiquetas vigentes y QR de entrega sin usar.
  List<({String code, String label})> scannableCodes() {
    final out = <({String code, String label})>[];
    final role = _role;
    for (final o in _ref.read(ordersProvider)) {
      if (o.labelVersion == 0 || o.paymentStatus != PaymentStatus.heldInEscrow) continue;
      final relevant = switch (role) {
        AppRole.delivery => o.deliveryStatus == DeliveryStatus.readyForPickup || o.deliveryStatus == DeliveryStatus.atWarehouse,
        _ => o.deliveryStatus == DeliveryStatus.pickedUp || o.deliveryStatus == DeliveryStatus.readyForPickup || o.deliveryStatus == DeliveryStatus.withCarrier,
      };
      if (relevant) out.add((code: labelCode(o.id, o.labelVersion), label: 'Etiqueta ${o.id} · ${o.title}'));
    }
    if (role == AppRole.delivery) {
      for (final e in _deliveryQrs.entries) {
        final expires = e.value['expiresAt'] as DateTime;
        if (e.value['used'] != true && expires.isAfter(DateTime.now())) {
          out.add((code: asString(e.value['code']), label: 'QR de entrega del comprador (${e.key})'));
        }
      }
    }
    return out;
  }

  /// `POST /handoffs/scan { code, lat?, lng?, warehouseId? }`: un solo
  /// endpoint; la respuesta dice qué pasó en `action`.
  Json scan(String rawCode, {double? lat, double? lng, String? warehouseId}) {
    final code = rawCode.trim();
    if (code.startsWith('JD-')) return _scanDeliveryQr(code);
    if (!code.startsWith('JL-')) _bad('Código no reconocido: escanea la etiqueta del paquete o el QR del comprador');
    final body = code.substring(3);
    final cut = body.lastIndexOf('-V');
    if (cut <= 0) _bad('Código no reconocido');
    final orderId = body.substring(0, cut);
    final version = int.tryParse(body.substring(cut + 2)) ?? -1;
    final order = _orderOf(orderId) ?? _notFound('Paquete no encontrado');
    if (version != order.labelVersion) _bad('Esta etiqueta fue reemplazada: usa la etiqueta reimpresa');
    final s = _shipmentOf(order.shipmentId) ?? _notFound('Envío no encontrado');
    switch (_role) {
      case AppRole.delivery:
        return _scanByRider(order, s);
      case AppRole.warehouseOperator:
      case AppRole.admin:
        return _receiveAtWarehouse(order, s, warehouseId: warehouseId, method: HandoffMethod.qr);
      default:
        _forbidden('Solo el repartidor y el operador del depósito escanean paquetes');
    }
  }

  Json _scanResponse(HandoffAction action, String message, Order o, Shipment s,
          {String? runId, String? stopId, bool? stopDone, bool? shipmentLoaded, bool? shipmentPickedUp, String? shelfCode, DeliveryZone? zone, DeliveryStatus? status, bool? consolidated, DateTime? deadline}) =>
      {
        'action': action.api,
        'message': message,
        'runId': runId,
        'stopId': stopId,
        'stopDone': stopDone,
        'shipmentLoaded': shipmentLoaded,
        'shipmentPickedUp': shipmentPickedUp,
        'orderId': o.id,
        'shipmentId': s.id,
        'shelfCode': shelfCode,
        'zone': MockBackend.zoneView(zone),
        'deliveryStatus': (status ?? _orderOf(o.id)?.deliveryStatus)?.api,
        'shipmentConsolidated': consolidated,
        'method': 'QR',
        'shipment': null,
        'confirmationDeadline': _iso(deadline),
      };

  Json _scanByRider(Order order, Shipment s) {
    final rider = _requireRider();
    final now = DateTime.now();
    // Prioritario: recojo en la tienda con la etiqueta.
    if (s.isPriority || !s.viaWarehouse) {
      if (s.pickupRiderId != rider.id) _forbidden('Este paquete no está asignado a ti en este momento');
      if (order.pickedUpAt != null) _bad('Este paquete ya fue recogido');
      if (s.status != DeliveryStatus.assigned) _bad('Este envío no está esperando recojo');
      _orders.mockReplaceOrder(order.copyWith(pickedUpAt: now));
      _addCustody(CustodyEventType.storePickup, orderId: order.id, shipmentId: s.id, runId: _openStopOfShipment(s.id)?.$1['id'] as String?);
      final pending = _orders.ordersOfShipment(s.id).where((x) => x.paymentStatus == PaymentStatus.heldInEscrow && x.pickedUpAt == null);
      final all = pending.isEmpty;
      if (all) {
        _orders.mockSetShipment(s.copyWith(status: DeliveryStatus.pickedUp, pickedUpAt: now));
        final run = _openStopOfShipment(s.id)?.$1;
        if (run != null) {
          for (final stop in _stops(run)) {
            if (stop['type'] == 'STORE_PICKUP') {
              stop['status'] = 'DONE';
              stop['completedAt'] = _now();
            }
          }
        }
      }
      return _scanResponse(HandoffAction.storePickup, all ? 'Recogiste todo el envío: ya puedes salir hacia el comprador' : 'Paquete recogido', order, s,
          shipmentPickedUp: all, status: all ? DeliveryStatus.pickedUp : order.deliveryStatus);
    }
    // Estándar: recojo en la ruta de la mañana.
    if (order.deliveryStatus == DeliveryStatus.readyForPickup) {
      final found = _openStopOfOrder(order.id, type: 'PICKUP');
      if (found == null) _bad('Este paquete todavía no está en una ruta de recojo');
      final (run, stop) = found;
      if (run['riderId'] == null) _bad('Acepta la ruta antes de recoger sus paquetes');
      if (run['riderId'] != rider.id) _forbidden('Este paquete no está asignado a ti en este momento');
      if (run['status'] != 'IN_PROGRESS') _bad('Inicia la ruta antes de recoger los paquetes');
      _orders.mockReplaceOrder(order.copyWith(deliveryStatus: DeliveryStatus.pickedUp, pickedUpAt: now, pickupStopId: asString(stop['id'])));
      _addCustody(CustodyEventType.storePickup, orderId: order.id, shipmentId: s.id, runId: asString(run['id']));
      final stopOrders = [for (final id in stop['orderIds'] as List) _orderOf(asString(id))].whereType<Order>();
      final done = stopOrders.every((o) => o.pickedUpAt != null);
      if (done) {
        stop['status'] = 'DONE';
        stop['completedAt'] = _now();
        stop['updatedAt'] = _now();
      }
      return _scanResponse(HandoffAction.storePickup, done ? 'Recogiste todos los paquetes de esta tienda' : 'Paquete recogido', order, s,
          runId: asString(run['id']), stopId: asString(stop['id']), stopDone: done, status: DeliveryStatus.pickedUp);
    }
    // Estándar: carga en el depósito para la ruta de la tarde.
    if (order.deliveryStatus == DeliveryStatus.atWarehouse || order.deliveryStatus == DeliveryStatus.atDestCity) {
      final found = _openStopOfShipment(s.id);
      if (found == null || found.$1['riderId'] != rider.id) _forbidden('Este paquete no está asignado a ti en este momento');
      final (run, stop) = found;
      if (run['status'] == 'IN_PROGRESS') _bad('La ruta ya salió: este paquete irá en la próxima ruta');
      final loaded = _logistics.loaded.putIfAbsent(asString(run['id']), () => <String>{});
      if (!loaded.add(order.id)) _bad('Este paquete ya está cargado');
      _addCustody(CustodyEventType.loadedForDelivery, orderId: order.id, shipmentId: s.id, runId: asString(run['id']), warehouseId: order.warehouseId);
      final all = _orders.ordersOfShipment(s.id).where((o) => o.wasPaid).every((o) => loaded.contains(o.id));
      if (all) {
        // Al cargar el último paquete el envío sale a reparto (IN_TRANSIT).
        final contact = rider.contact;
        _orders.mockSetShipment(s.isIntercity
            ? s.copyWith(status: DeliveryStatus.inTransit, dropoffRiderId: rider.id, dropoffRiderName: rider.name, dropoffRider: contact)
            : s.copyWith(status: DeliveryStatus.inTransit, pickupRiderId: rider.id, pickupRiderName: rider.name, pickupRider: contact));
      }
      return _scanResponse(HandoffAction.loadedForDelivery, all ? 'Envío completo cargado' : 'Paquete cargado: faltan otros del mismo envío', order, s,
          runId: asString(run['id']), stopId: asString(stop['id']), shipmentLoaded: all, status: all ? DeliveryStatus.inTransit : order.deliveryStatus);
    }
    if (order.deliveryStatus == DeliveryStatus.pickedUp) _bad('Este paquete ya fue recogido: entrégalo en el depósito');
    _bad('Este paquete no está listo para recoger');
  }

  String _shelfCode(Json w, Shipment s) {
    final zone = s.dropoffZone?.code ?? 'SZ';
    final tail = s.id.replaceAll(RegExp(r'[^0-9A-Za-z]'), '').toUpperCase();
    final short = tail.length >= 6 ? tail.substring(tail.length - 6) : tail.padLeft(6, '0');
    return '${w['code']}-$zone-$short';
  }

  /// Recepción en el depósito (escaneo o `POST /warehouse/receive`).
  Json _receiveAtWarehouse(Order order, Shipment s, {String? warehouseId, required HandoffMethod method}) {
    final w = _myWarehouse(warehouseId);
    final whId = asString(w['id']);
    final atDest = s.isIntercity && s.destWarehouseId == whId && s.status == DeliveryStatus.withCarrier;
    final atOrigin = s.originWarehouseId == whId &&
        (order.deliveryStatus == DeliveryStatus.pickedUp || order.deliveryStatus == DeliveryStatus.readyForPickup);
    if (order.warehouseId == whId && (order.deliveryStatus == DeliveryStatus.atWarehouse || order.deliveryStatus == DeliveryStatus.atDestCity)) {
      _bad('Este paquete ya está en el depósito (estante ${order.shelfCode ?? '-'})');
    }
    if (!atDest && !atOrigin) _bad('Este paquete no viene a este depósito');
    final shelf = _shelfCode(w, s);
    final status = atDest ? DeliveryStatus.atDestCity : DeliveryStatus.atWarehouse;
    final now = DateTime.now();
    _orders.mockReplaceOrder(order.copyWith(
      deliveryStatus: status,
      warehouseId: whId,
      shelfCode: shelf,
      receivedAtWarehouseAt: now,
      pickedUpAt: order.pickedUpAt ?? now,
    ));
    _addCustody(atDest ? CustodyEventType.destWarehouseReceived : CustodyEventType.warehouseReceived,
        orderId: order.id, shipmentId: s.id, method: method, warehouseId: whId);
    final packages = _orders.ordersOfShipment(s.id).where((o) => o.wasPaid);
    final consolidated = packages.every((o) => o.warehouseId == whId && (o.deliveryStatus == status));
    if (consolidated) {
      final next = s.copyWith(status: status, arrivedAt: atDest ? now : null);
      _orders.mockSetShipment(next, orderChange: (o) => o.copyWith(warehouseId: whId, shelfCode: shelf));
      if (!s.isIntercity || atDest) _queueForDelivery(next, whId);
      if (s.buyerId == currentBuyerKey) {
        _notify(atDest ? 'Tu pedido llegó a ${s.destCity}' : 'Tu pedido está en el depósito',
            atDest ? 'Sale a reparto en la próxima ruta de la tarde.' : 'Lo entregaremos en el reparto de la tarde.',
            link: _orders.firstOrderLink(s.id));
      }
    }
    // Ruta de recojo: si todo lo recogido ya llegó, la parada del depósito queda hecha.
    for (final run in _runs.where((r) => r['type'] == 'PICKUP' && r['status'] == 'IN_PROGRESS' && r['warehouseId'] == whId)) {
      final picked = [
        for (final st in _stops(run))
          if (st['type'] == 'STORE_PICKUP')
            for (final id in st['orderIds'] as List) _orderOf(asString(id)),
      ].whereType<Order>().where((o) => o.pickedUpAt != null);
      if (picked.isNotEmpty && picked.every((o) => o.warehouseId == whId)) {
        final pendingStores = _stops(run).where((st) => st['type'] == 'STORE_PICKUP' && (st['status'] == 'PENDING' || st['status'] == 'ARRIVED'));
        if (pendingStores.isEmpty) {
          for (final st in _stops(run)) {
            if (st['type'] == 'WAREHOUSE') {
              st['status'] = 'DONE';
              st['completedAt'] = _now();
            }
          }
          _maybeComplete(run);
        }
      }
    }
    return _scanResponse(HandoffAction.warehouseReceived, consolidated ? 'Recibido: el envío está completo' : 'Recibido: faltan otros paquetes del envío', order, s,
        shelfCode: shelf, zone: s.dropoffZone, status: status, consolidated: consolidated);
  }

  Json _scanDeliveryQr(String code) {
    if (_role != AppRole.delivery) _forbidden('Solo el repartidor escanea el QR de entrega');
    final rider = _requireRider();
    final entry = _deliveryQrs.entries.where((e) => e.value['code'] == code).firstOrNull;
    if (entry == null) _bad('El QR de entrega venció: pide al comprador que lo actualice');
    if (entry.value['used'] == true) _bad('Este QR de entrega ya se usó');
    if ((entry.value['expiresAt'] as DateTime).isBefore(DateTime.now())) _bad('El QR de entrega venció: pide al comprador que lo actualice');
    final s = _shipmentOf(entry.key) ?? _notFound('Envío no encontrado');
    if (s.currentRiderId != rider.id) _forbidden('Este paquete no está asignado a ti en este momento');
    if (s.status != DeliveryStatus.inTransit) _bad('El envío no está en camino');
    entry.value['used'] = true;
    _orders.mockDeliver(s);
    onShipmentDelivered(s.id, method: HandoffMethod.qr);
    final first = _orders.ordersOfShipment(s.id).first;
    return _scanResponse(HandoffAction.delivered, 'Entrega confirmada. El pago se libera a la tienda en 24 h si no hay reclamos.', first, s,
        status: DeliveryStatus.delivered, deadline: DateTime.now().add(kConfirmationWindow));
  }

  /// Entregado (QR o PIN): la parada de la ruta queda hecha y se registra
  /// en la custodia.
  void onShipmentDelivered(String shipmentId, {bool byPin = false, HandoffMethod? method}) {
    final how = method ?? (byPin ? HandoffMethod.pin : HandoffMethod.qr);
    final found = _openStopOfShipment(shipmentId);
    for (final o in _orders.ordersOfShipment(shipmentId)) {
      if (o.wasPaid) _addCustody(CustodyEventType.delivered, orderId: o.id, shipmentId: shipmentId, method: how, runId: found?.$1['id'] as String?);
    }
    if (found == null) return;
    final (run, stop) = found;
    stop
      ..['status'] = 'DONE'
      ..['completedAt'] = _now()
      ..['updatedAt'] = _now();
    _maybeComplete(run);
    // La moto quedó libre: toma el prioritario que esperaba.
    assignQueuedPriority();
  }

  /// Entrega fallida: la parada queda fallida y se registra en la custodia.
  void onShipmentFailed(String shipmentId, String reason) {
    final found = _openStopOfShipment(shipmentId);
    for (final o in _orders.ordersOfShipment(shipmentId)) {
      if (o.wasPaid) _addCustody(CustodyEventType.deliveryFailed, orderId: o.id, shipmentId: shipmentId, method: HandoffMethod.manual, runId: found?.$1['id'] as String?);
    }
    if (found == null) return;
    final (run, stop) = found;
    stop
      ..['status'] = 'FAILED'
      ..['failReason'] = reason
      ..['completedAt'] = _now();
    _maybeComplete(run);
    assignQueuedPriority();
  }

  /// Prioritario: al tomar el envío se crea una ruta PRIORITY para el rastreo.
  void onPriorityClaimed(String shipmentId, String riderId) {
    final s = _shipmentOf(shipmentId);
    if (s == null || _openStopOfShipment(shipmentId) != null) return;
    final whId = warehouseAreas()[s.originZone]?.id;
    final run = _newRun('PRIORITY', warehouseId: whId ?? 'wh_lpz', status: 'ASSIGNED', riderId: riderId, plannedStartAt: DateTime.now());
    run['warehouseId'] = null;
    for (final sellerId in {for (final o in _orders.ordersOfShipment(shipmentId)) if (o.wasPaid) o.sellerId}) {
      final p = _ref.read(storePickupProvider(sellerId));
      if (p?.pin == null) continue;
      _newStop(run, 'STORE_PICKUP', sellerId: sellerId, pin: p!.pin!, zoneId: p.pickupZone?.id,
          orderIds: [for (final o in _orders.ordersOfShipment(shipmentId)) if (o.sellerId == sellerId && o.wasPaid) o.id]);
    }
    final pin = s.dropoffPin;
    if (pin != null) _newStop(run, 'BUYER_DROPOFF', shipmentId: shipmentId, pin: pin, zoneId: s.dropoffZone?.id);
  }

  /// Prioritario: el repartidor salió hacia el comprador.
  void onPriorityStarted(String shipmentId) {
    final found = _openStopOfShipment(shipmentId);
    if (found == null) return;
    final run = found.$1;
    for (final st in _stops(run)) {
      if (st['type'] == 'STORE_PICKUP' && st['status'] != 'DONE') {
        st['status'] = 'DONE';
        st['completedAt'] = _now();
      }
    }
    run
      ..['status'] = 'IN_PROGRESS'
      ..['startedAt'] = _now();
    _ensureTicker();
  }

  /// Recojo manual del prioritario (`POST /delivery/orders/:orderId/pickup`).
  void onManualPickup(String orderId) {
    final o = _orderOf(orderId);
    if (o == null) return;
    _addCustody(CustodyEventType.storePickup, orderId: orderId, shipmentId: o.shipmentId, method: HandoffMethod.manual);
  }

  // ── Rastreo ────────────────────────────────────────────────────────

  List<Json> _custodyOf(String shipmentId) => [
        for (final e in [..._custody.where((c) => c['shipmentId'] == shipmentId)]..sort((a, b) => asString(a['createdAt']).compareTo(asString(b['createdAt']))))
          {
            'id': e['id'],
            'type': e['type'],
            'orderId': e['orderId'],
            'method': e['method'],
            'runId': e['runId'],
            'createdAt': e['createdAt'],
            'warehouse': _warehouseRef(asStringOrNull(e['warehouseId'])),
          },
      ];

  /// `GET /shipments/:id/custody`.
  List<Json> custody(String shipmentId) {
    _shipmentOf(shipmentId) ?? _notFound('Envío no encontrado');
    return _custodyOf(shipmentId);
  }

  /// `GET /shipments/:id/tracking` (`ShipmentTrackingDto`).
  Json tracking(String shipmentId) {
    final s = _shipmentOf(shipmentId) ?? _notFound('Envío no encontrado');
    final found = _openStopOfShipment(shipmentId);
    Json? run;
    Json? live;
    if (found != null) {
      final (r, stop) = found;
      final etas = _etas(r);
      final ahead = _stops(r).where((x) => (x['status'] == 'PENDING' || x['status'] == 'ARRIVED') && asInt(x['sequence']) < asInt(stop['sequence'])).length;
      run = {
        'id': r['id'],
        'stopId': stop['id'],
        'stopsAway': r['status'] == 'IN_PROGRESS' ? ahead : null,
        'etaAt': _iso(etas[stop['id']]),
        'geometry': _role == AppRole.admin ? _runJson(r)['geometry'] : null,
      };
      final pos = _livePosition(r);
      if (pos != null && (pos.next?['id'] == stop['id'] || _role == AppRole.admin) && s.status == DeliveryStatus.inTransit) {
        live = {'lat': pos.pos.lat, 'lng': pos.pos.lng, 'ts': DateTime.now().millisecondsSinceEpoch, 'heading': pos.heading.round()};
      }
    }
    final contact = s.currentRiderId == null ? null : (s.currentRiderId == s.dropoffRiderId ? s.dropoffRider : s.pickupRider);
    return {
      'shipmentId': s.id,
      'status': s.status.api,
      'deliveryType': s.deliveryType.api,
      'isIntercity': s.isIntercity,
      'estimatedDispatchDate': _iso(s.estimatedDispatchDate),
      'deliveredAt': _iso(s.deliveredAt),
      'carrier': s.carrierName == null ? null : {'name': s.carrierName, 'trackingCode': s.carrierTrackingCode},
      'rider': s.status == DeliveryStatus.inTransit && contact != null
          ? {'displayName': contact.displayName, 'vehicleType': contact.vehicleType ?? 'Moto', 'licensePlate': contact.licensePlate, 'phone': contact.phone}
          : null,
      'run': run,
      'live': live,
      'timeline': _custodyOf(shipmentId),
    };
  }

  /// La pantalla de seguimiento se suscribe (`trackShipment`) y deja de
  /// hacerlo al salir (`untrackShipment`).
  void track(String shipmentId) {
    _logistics.tracked.add(shipmentId);
    _ensureTicker();
    _bus.emit(TrackingSnapshotEvent(shipmentId: shipmentId, json: tracking(shipmentId)));
  }

  void untrack(String shipmentId) => _logistics.tracked.remove(shipmentId);

  void _ensureTicker() {
    _ticker ??= Timer.periodic(const Duration(seconds: 4), (_) => _tick());
  }

  void _emitArrived(Json run, Json stop) {
    if (stop['arrivedNotifiedAt'] != null) return;
    stop['arrivedNotifiedAt'] = _now();
    final shipmentId = asStringOrNull(stop['shipmentId']);
    _bus.emit(RiderNearEvent(runId: asString(run['id']), shipmentId: shipmentId, stopId: asString(stop['id']), arrived: true));
    if (shipmentId != null && _shipmentOf(shipmentId)?.buyerId == currentBuyerKey) {
      _notify('Tu repartidor llegó', 'Muéstrale tu QR de entrega para recibir el pedido.', link: _orders.firstOrderLink(shipmentId));
    }
    if (stop['type'] == 'STORE_PICKUP' && stop['sellerId'] == _sellerId) {
      _notify('El repartidor llegó a tu tienda', 'Entrégale los paquetes con la etiqueta pegada.', link: '/sales');
    }
  }

  /// Cada 4 s: mueve a los repartidores de las rutas en curso y emite los
  /// eventos de rastreo (como el socket).
  void _tick() {
    for (final run in _runs.where((r) => r['status'] == 'IN_PROGRESS')) {
      final live = _livePosition(run);
      final next = live?.next;
      if (live == null || next == null) continue;
      final pin = _stopPin(next);
      final distance = live.pos.distanceTo(pin);
      final eta = (distance / 1000 / _kSpeedKmh * 3600).round();
      final shipmentId = asStringOrNull(next['shipmentId']);
      final isPickup = next['type'] == 'STORE_PICKUP';
      final interested = (shipmentId != null && _logistics.tracked.contains(shipmentId)) || (isPickup && next['sellerId'] == _sellerId);
      if (interested) {
        _bus.emit(RiderLocationUpdatedEvent(
          runId: asString(run['id']),
          stopId: asString(next['id']),
          lat: live.pos.lat,
          lng: live.pos.lng,
          heading: live.heading,
          speed: _kSpeedKmh / 3.6,
          ts: DateTime.now(),
          distanceM: distance,
          etaSeconds: eta,
          isPickup: isPickup,
          shipmentId: shipmentId,
        ));
      }
      for (final id in _logistics.tracked) {
        final stop = _stops(run).where((s) => s['shipmentId'] == id && s['type'] == 'BUYER_DROPOFF').firstOrNull;
        if (stop == null) continue;
        final ahead = _stops(run).where((x) => (x['status'] == 'PENDING' || x['status'] == 'ARRIVED') && asInt(x['sequence']) < asInt(stop['sequence'])).length;
        _bus.emit(DeliveryProgressEvent(shipmentId: id, runId: asString(run['id']), stopsAway: ahead, etaAt: _etas(run)[stop['id']]));
      }
      if (live.t >= 0.6 && next['nearNotifiedAt'] == null) {
        next['nearNotifiedAt'] = _now();
        _bus.emit(RiderNearEvent(runId: asString(run['id']), shipmentId: shipmentId, stopId: asString(next['id']), etaSeconds: eta));
        if (shipmentId != null && _shipmentOf(shipmentId)?.buyerId == currentBuyerKey) {
          _notify('Tu repartidor está cerca', 'Llega en unos minutos. Ten listo tu QR de entrega.', link: _orders.firstOrderLink(shipmentId));
        }
        if (isPickup && next['sellerId'] == _sellerId) {
          _notify('El repartidor está cerca', 'Llega en unos minutos a recoger tus paquetes.', link: '/sales');
        }
      }
      if (live.t >= 1 && next['status'] == 'PENDING') {
        next['status'] = 'ARRIVED';
        next['arrivedAt'] = _now();
        _emitArrived(run, next);
      }
    }
  }

  // ── Depósito ───────────────────────────────────────────────────────

  Json _inventoryShipment(Shipment s) => {
        'id': s.id,
        'status': s.status.api,
        'isIntercity': s.isIntercity,
        'destCity': s.destCity,
        'originWarehouseId': s.originWarehouseId,
        'destWarehouseId': s.destWarehouseId,
        'estimatedDispatchDate': _iso(s.estimatedDispatchDate),
        'receptionFrom': s.receptionFrom,
        'receptionTo': s.receptionTo,
        'dropoffZone': MockBackend.zoneView(s.dropoffZone),
      };

  /// `GET /warehouse/inventory`: lo que hay en el depósito, por envío y por
  /// zona (color), con el próximo paso.
  Json inventory({String? warehouseId}) {
    final w = _myWarehouse(warehouseId);
    final whId = asString(w['id']);
    final here = [
      for (final o in _ref.read(ordersProvider))
        if (o.warehouseId == whId && (o.deliveryStatus == DeliveryStatus.atWarehouse || o.deliveryStatus == DeliveryStatus.atDestCity)) o,
    ];
    final byShipment = <String, List<Order>>{};
    for (final o in here) {
      byShipment.putIfAbsent(o.shipmentId, () => []).add(o);
    }
    final entries = <Json>[];
    final zones = <String?, ({DeliveryZone? zone, int shipments, int packages})>{};
    for (final e in byShipment.entries) {
      final s = _shipmentOf(e.key);
      if (s == null) continue;
      final all = _orders.ordersOfShipment(s.id).where((o) => o.wasPaid).toList();
      final complete = all.every((o) => o.warehouseId == whId && e.value.contains(o));
      final step = !complete
          ? 'WAITING_PACKAGES'
          : (s.isIntercity && s.originWarehouseId == whId && s.status != DeliveryStatus.atDestCity ? 'DISPATCH_TO_CARRIER' : 'DELIVERY_RUN');
      entries.add({
        'shipment': _inventoryShipment(s),
        'shelfCode': e.value.first.shelfCode,
        'packages': [
          for (final o in e.value)
            {
              'id': o.id,
              'quantity': o.unitCount,
              'size': o.size,
              'shelfCode': o.shelfCode,
              'receivedAtWarehouseAt': _iso(o.receivedAtWarehouseAt),
              'deliveryStatus': o.deliveryStatus.api,
              'product': {'title': o.items.first.product.title, 'seller': {'storeName': o.sellerName}},
              'shipment': _inventoryShipment(s),
            },
        ],
        'nextStep': step,
      });
      final key = s.dropoffZone?.id;
      final prev = zones[key] ?? (zone: s.dropoffZone, shipments: 0, packages: 0);
      zones[key] = (zone: s.dropoffZone, shipments: prev.shipments + 1, packages: prev.packages + e.value.length);
    }
    return {
      'warehouse': {'id': w['id'], 'code': w['code'], 'name': w['name']},
      'zones': [for (final z in zones.values) {'zone': MockBackend.zoneView(z.zone), 'shipments': z.shipments, 'packages': z.packages}],
      'shipments': entries,
      'packages': here.length,
    };
  }

  /// `GET /warehouse/discrepancies`: recogidos hace más de 6 h y no
  /// recibidos, e interciudad atrasados.
  Json discrepancies({String? warehouseId}) {
    final w = _myWarehouse(warehouseId);
    final whId = asString(w['id']);
    final limit = DateTime.now().subtract(const Duration(hours: 6));
    final notReceived = <Json>[];
    for (final o in _ref.read(ordersProvider)) {
      final s = _shipmentOf(o.shipmentId);
      if (s == null || s.originWarehouseId != whId) continue;
      if (o.deliveryStatus != DeliveryStatus.pickedUp || o.pickedUpAt == null || o.pickedUpAt!.isAfter(limit)) continue;
      Json? pickupStop;
      for (final run in _runs) {
        for (final st in _stops(run)) {
          if (st['id'] == o.pickupStopId || (st['orderIds'] as List).contains(o.id)) {
            final rider = _ref.read(riderByIdProvider(asString(run['riderId'])));
            pickupStop = {
              'runId': run['id'],
              'run': {
                'rider': rider == null ? null : {'id': rider.id, 'user': {'displayName': rider.name, 'phone': rider.phone}},
              },
            };
          }
        }
      }
      notReceived.add({
        'id': o.id,
        'pickedUpAt': _iso(o.pickedUpAt),
        'product': {'title': o.items.first.product.title, 'seller': {'storeName': o.sellerName}},
        'pickupStop': pickupStop,
      });
    }
    final carrierLate = [
      for (final s in _ref.read(shipmentsProvider))
        if (s.originWarehouseId == whId &&
            s.status == DeliveryStatus.withCarrier &&
            s.dispatchedAt != null &&
            s.dispatchedAt!.add(Duration(days: (s.estimatedDays ?? 1) + 1)).isBefore(DateTime.now()))
          {
            'id': s.id,
            'dispatchedAt': _iso(s.dispatchedAt),
            'estimatedDays': s.estimatedDays ?? 1,
            'carrierName': s.carrierName,
            'carrierTrackingCode': s.carrierTrackingCode,
          },
    ];
    return {'warehouse': {'id': w['id'], 'code': w['code']}, 'notReceived': notReceived, 'carrierLate': carrierLate};
  }

  /// `POST /warehouse/receive { orderId }` (manual; lo normal es escanear).
  Json receivePackage(String orderId, {String? warehouseId}) {
    final order = _orderOf(orderId) ?? _notFound('Paquete no encontrado');
    final s = _shipmentOf(order.shipmentId) ?? _notFound('Envío no encontrado');
    final r = _receiveAtWarehouse(order, s, warehouseId: warehouseId, method: HandoffMethod.manual);
    return {
      'orderId': order.id,
      'shipmentId': s.id,
      'shelfCode': r['shelfCode'],
      'zone': r['zone'],
      'deliveryStatus': r['deliveryStatus'],
      'shipmentConsolidated': r['shipmentConsolidated'] ?? false,
      'message': r['message'],
    };
  }

  /// `POST /warehouse/shipments/:id/dispatch { carrierName,
  /// carrierTrackingCode?, carrierReceiptUrl? }` (interciudad).
  Json dispatchToCarrier(String shipmentId, {required String carrierName, String? trackingCode, String? receiptUrl}) {
    final s = _shipmentOf(shipmentId) ?? _notFound('Envío no encontrado');
    final w = _myWarehouse(null);
    if (!s.isIntercity) _bad('Solo los envíos interciudad se despachan al transporte');
    if (s.originWarehouseId != w['id'] && _role != AppRole.admin) _forbidden('Este envío no sale de tu depósito');
    if (s.status != DeliveryStatus.atWarehouse) _bad('El envío todavía no está completo en el depósito');
    if (carrierName.trim().isEmpty) _bad('Indica la empresa de transporte');
    _orders.mockSetShipment(s.copyWith(
      status: DeliveryStatus.withCarrier,
      carrierName: carrierName.trim(),
      carrierTrackingCode: trackingCode == null || trackingCode.trim().isEmpty ? null : trackingCode.trim(),
      dispatchedAt: DateTime.now(),
    ));
    for (final o in _orders.ordersOfShipment(shipmentId)) {
      if (o.wasPaid) _addCustody(CustodyEventType.dispatchedToCarrier, orderId: o.id, shipmentId: shipmentId, method: HandoffMethod.manual, warehouseId: asString(w['id']));
    }
    if (s.buyerId == currentBuyerKey) {
      _notify('Tu pedido viaja a ${s.destCity}', 'Lo enviamos por ${carrierName.trim()}.', link: _orders.firstOrderLink(s.id));
    }
    return {'shipmentId': s.id, 'status': 'WITH_CARRIER', 'message': 'Despachado por ${carrierName.trim()}'};
  }

  // ── Admin ──────────────────────────────────────────────────────────

  /// `GET /admin/delivery/runs`.
  Json adminRuns({String? warehouseId, RunStatus? status, RunType? type, String? date, int page = 1, int limit = 30}) {
    _runShiftCron();
    return _runPage(_runs.where((r) => warehouseId == null || r['warehouseId'] == warehouseId), status: status, type: type, date: date, page: page, limit: limit);
  }

  /// `GET /admin/delivery/runs/:id`.
  Json adminRun(String id) => _runJson(_runOr404(id));

  /// `PATCH /admin/delivery/runs/:id/rider { riderId | null }`.
  Json reassignRun(String id, String? riderId) {
    final run = _runOr404(id);
    if (!_open(run)) _bad('La ruta ya terminó');
    if (riderId == null) {
      if (run['status'] == 'IN_PROGRESS') _bad('No se puede liberar una ruta en curso');
      run
        ..['riderId'] = null
        ..['status'] = 'PLANNED'
        ..['assignedAt'] = null;
    } else {
      final rider = _ref.read(riderByIdProvider(riderId)) ?? _notFound('Repartidor no encontrado');
      if (!rider.isStandard && run['type'] != 'PRIORITY') _bad('Las rutas son para repartidores estándar');
      run
        ..['riderId'] = riderId
        ..['status'] = run['status'] == 'PLANNED' ? 'ASSIGNED' : run['status']
        ..['assignedAt'] = _now();
    }
    run['updatedAt'] = _now();
    return _runJson(run);
  }

  /// `POST /admin/delivery/runs/:id/cancel`: los paquetes vuelven a la próxima ruta.
  Json cancelRun(String id) {
    final run = _runOr404(id);
    if (!_open(run)) _bad('La ruta ya terminó');
    run
      ..['status'] = 'CANCELLED'
      ..['cancelledAt'] = _now()
      ..['updatedAt'] = _now();
    _logistics.loaded.remove(run['id']);
    return {'message': 'Ruta cancelada: sus paquetes vuelven a la próxima ruta'};
  }

  /// `GET /admin/delivery/map?warehouseId=|zone=`: depósitos, repartidores
  /// en línea y rutas abiertas.
  Json adminMap({String? warehouseId, String? zone}) {
    final runs = _runs.where((r) => _open(r) && (warehouseId == null || r['warehouseId'] == warehouseId) && (zone == null || r['zoneId'] == zone)).toList();
    final riders = <Json>[];
    for (final run in runs.where((r) => r['status'] == 'IN_PROGRESS' && r['riderId'] != null)) {
      final live = _livePosition(run);
      if (live == null) continue;
      riders.add({
        'riderId': run['riderId'],
        'runId': run['id'],
        'lat': live.pos.lat,
        'lng': live.pos.lng,
        'accuracy': 8,
        'heading': live.heading.round(),
        'speed': _kSpeedKmh / 3.6,
        'ts': DateTime.now().millisecondsSinceEpoch,
        'displayName': _ref.read(riderByIdProvider(asString(run['riderId'])))?.name,
      });
    }
    return {
      'warehouses': [for (final w in _warehouses) if (warehouseId == null || w['id'] == warehouseId) w],
      'riders': riders,
      'runs': [
        for (final run in runs)
          () {
            _measure(run);
            final etas = _etas(run);
            return {
              'id': run['id'],
              'type': run['type'],
              'status': run['status'],
              'riderId': run['riderId'],
              'warehouseId': run['warehouseId'],
              'distanceM': run['distanceM'],
              'durationS': run['durationS'],
              'stops': [
                for (final s in _stops(run))
                  {
                    'id': s['id'],
                    'sequence': s['sequence'],
                    'type': s['type'],
                    'status': s['status'],
                    'lat': asDouble(s['lat']).toStringAsFixed(6),
                    'lng': asDouble(s['lng']).toStringAsFixed(6),
                    'etaAt': _iso(etas[s['id']]),
                    'shipmentId': s['shipmentId'],
                    'sellerId': s['sellerId'],
                  },
              ],
            };
          }(),
      ],
    };
  }

  // ── Semilla ────────────────────────────────────────────────────────

  void _seedLogisticsState() {
    final now = DateTime.now();
    final shipments = {for (final s in MockSeeds.shipments()) s.id: s};
    final pickups = MockSeeds.storePickups();
    GeoPoint pinOf(String sellerId) => pickups[sellerId]?.pin ?? const GeoPoint(-16.5, -68.13);
    String? zoneOf(String sellerId) => pickups[sellerId]?.pickupZone?.id;
    final lpz = _warehousePin(_warehouse('wh_lpz')!);

    // Ruta de recojo de esta mañana (terminada): recogió ORD-98441/42/43 en
    // Tejidos Illimani. ORD-98441 nunca llegó al depósito («Faltantes»).
    final old = _newRun('PICKUP', warehouseId: 'wh_lpz', status: 'COMPLETED', riderId: 'rider_1', plannedStartAt: now.subtract(const Duration(hours: 8)));
    old['startedAt'] = _iso(now.subtract(const Duration(hours: 8)));
    old['completedAt'] = _iso(now.subtract(const Duration(hours: 5)));
    final oldStop = _newStop(old, 'STORE_PICKUP', sellerId: 'seller_4', pin: pinOf('seller_4'), zoneId: zoneOf('seller_4'),
        orderIds: ['ORD-98441', 'ORD-98442', 'ORD-98443']);
    oldStop['id'] = 'stop_old_2';
    oldStop['status'] = 'DONE';
    oldStop['completedAt'] = _iso(now.subtract(const Duration(hours: 7)));
    final oldWh = _newStop(old, 'WAREHOUSE', warehouseId: 'wh_lpz', pin: lpz);
    oldWh['status'] = 'DONE';
    oldWh['completedAt'] = _iso(now.subtract(const Duration(hours: 5)));
    for (final (orderId, shipmentId, hours) in [('ORD-98441', 'SH-509', 7), ('ORD-98442', 'SH-510', 5), ('ORD-98443', 'SH-511', 7)]) {
      _addCustody(CustodyEventType.storePickup, orderId: orderId, shipmentId: shipmentId, runId: asString(old['id']), at: now.subtract(Duration(hours: hours)));
    }
    _addCustody(CustodyEventType.warehouseReceived, orderId: 'ORD-98442', shipmentId: 'SH-510', warehouseId: 'wh_lpz', at: now.subtract(const Duration(hours: 4)));
    _addCustody(CustodyEventType.warehouseReceived, orderId: 'ORD-98443', shipmentId: 'SH-511', warehouseId: 'wh_lpz', at: now.subtract(const Duration(hours: 6)));

    // Ruta de recojo asignada por el turno «Recojo La Paz»: MacCenter
    // (ORD-98440 de SH-509).
    final pick = _newRun('PICKUP', warehouseId: 'wh_lpz', status: 'ASSIGNED', riderId: 'rider_1');
    pick['shiftId'] = 'shift_lpz_pick';
    _newStop(pick, 'STORE_PICKUP', sellerId: 'seller_2', pin: pinOf('seller_2'), zoneId: zoneOf('seller_2'), orderIds: ['ORD-98440']);
    _newStop(pick, 'WAREHOUSE', warehouseId: 'wh_lpz', pin: lpz);

    // Ruta de entrega EN CURSO de Esteban (rider_1): lleva SH-511 a Daniela.
    final sh511 = shipments['SH-511'];
    if (sh511?.dropoffPin != null) {
      final del = _newRun('DELIVERY', warehouseId: 'wh_lpz', zoneId: sh511!.dropoffZone?.id, status: 'IN_PROGRESS', riderId: 'rider_1',
          plannedStartAt: now.subtract(const Duration(minutes: 20)));
      del['startedAt'] = _iso(now.subtract(const Duration(seconds: 20)));
      _newStop(del, 'BUYER_DROPOFF', shipmentId: 'SH-511', pin: sh511.dropoffPin!, zoneId: sh511.dropoffZone?.id, orderIds: ['ORD-98443']);
      _logistics.loaded[asString(del['id'])] = {'ORD-98443'};
      _addCustody(CustodyEventType.loadedForDelivery, orderId: 'ORD-98443', shipmentId: 'SH-511', runId: asString(del['id']), warehouseId: 'wh_lpz',
          at: now.subtract(const Duration(minutes: 25)));
    }

    // Ruta de entrega PLANNED para la tarde: SH-510 (Ciudad Satélite).
    final sh510 = shipments['SH-510'];
    if (sh510?.dropoffPin != null) {
      final plan = _newRun('DELIVERY', warehouseId: 'wh_lpz', zoneId: sh510!.dropoffZone?.id);
      _newStop(plan, 'BUYER_DROPOFF', shipmentId: 'SH-510', pin: sh510.dropoffPin!, zoneId: sh510.dropoffZone?.id, orderIds: ['ORD-98442']);
    }
    _ensureTicker();
  }
}

/// Estado mutable de la logística del mock.
class _MockV4Logistics {
  final List<Json> runs = [];
  final List<Json> custody = [];
  final Map<String, Json> deliveryQrs = {};

  /// runId → órdenes cargadas en el depósito.
  final Map<String, Set<String>> loaded = {};
  final Set<String> tracked = {};
  final Map<String, Json> lastPositions = {};

  /// Turnos de reparto (05-11-2026).
  final List<Json> shifts = [];

  /// Moto → cuándo recibió su último prioritario (ms).
  final Map<String, int> lastPriorityAt = {};
}
