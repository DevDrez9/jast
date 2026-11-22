// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Logística v4: zonas, mapas, depósitos, rutas, custodia QR y rastreo.

class AdminDeliveryMapDto {
  const AdminDeliveryMapDto({
    required this.warehouses,
    required this.riders,
    required this.runs,
  });

  factory AdminDeliveryMapDto.fromJson(Json json) => AdminDeliveryMapDto(
        warehouses: [for (final e in asJsonList(json['warehouses'])) WarehouseEntity.fromJson(e)],
        riders: [for (final e in asJsonList(json['riders'])) AdminMapRiderDto.fromJson(e)],
        runs: [for (final e in asJsonList(json['runs'])) AdminMapRunDto.fromJson(e)],
      );

  final List<WarehouseEntity> warehouses;
  /// Repartidores con posición de los últimos 2 min
  final List<AdminMapRiderDto> riders;
  /// Rutas abiertas (PLANNED, ASSIGNED, IN_PROGRESS), máx. 200
  final List<AdminMapRunDto> runs;

  Json toJson() => {
        'warehouses': [for (final e in warehouses) e.toJson()],
        'riders': [for (final e in riders) e.toJson()],
        'runs': [for (final e in runs) e.toJson()],
      };
}

class AdminDeliveryZoneDto {
  const AdminDeliveryZoneDto({
    required this.id,
    required this.department,
    required this.city,
    required this.area,
    required this.name,
    required this.code,
    required this.color,
    required this.textColor,
    required this.sortOrder,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.counts,
  });

  factory AdminDeliveryZoneDto.fromJson(Json json) => AdminDeliveryZoneDto(
        id: asString(json['id']),
        department: enumFromApi(BolivianDepartment.values, json['department'], BolivianDepartment.values.first),
        city: asString(json['city']),
        area: asString(json['area']),
        name: asString(json['name']),
        code: asString(json['code']),
        color: asString(json['color']),
        textColor: asString(json['textColor']),
        sortOrder: asInt(json['sortOrder']),
        isActive: asBool(json['isActive']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        counts: json['_count'] is Map ? ZoneUsageCountDto.fromJson(asJson(json['_count'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Ciudad canónica. Ej.: `La Paz`.
  final String city;
  /// Área de reparto (La Paz y El Alto comparten área): decide el depósito. Ej.: `LA_PAZ:la paz el alto`.
  final String area;
  /// Ej.: `Sopocachi`.
  final String name;
  /// Código corto (1–6), se imprime en la etiqueta y en el estante. Ej.: `SOP`.
  final String code;
  /// Color de la zona (#RRGGBB). No se repite entre zonas activas del mismo área. Ej.: `#E53935`.
  final String color;
  /// Texto legible sobre `color`. Ej.: `#FFFFFF`.
  final String textColor;
  /// Ej.: `0`.
  final int sortOrder;
  /// Ej.: `True`.
  final bool isActive;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  /// Solo en el listado
  final ZoneUsageCountDto? counts;

  Json toJson() => {
        'id': id,
        'department': department.api,
        'city': city,
        'area': area,
        'name': name,
        'code': code,
        'color': color,
        'textColor': textColor,
        'sortOrder': sortOrder,
        'isActive': isActive,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        '_count': counts?.toJson(),
      };
}

class AdminMapRiderDto {
  const AdminMapRiderDto({
    required this.riderId,
    this.runId,
    required this.lat,
    required this.lng,
    required this.accuracy,
    required this.heading,
    required this.speed,
    required this.ts,
    this.displayName,
  });

  factory AdminMapRiderDto.fromJson(Json json) => AdminMapRiderDto(
        riderId: asString(json['riderId']),
        runId: asStringOrNull(json['runId']),
        lat: asDouble(json['lat']),
        lng: asDouble(json['lng']),
        accuracy: asInt(json['accuracy']),
        heading: asInt(json['heading']),
        speed: asDouble(json['speed']),
        ts: asInt(json['ts']),
        displayName: asStringOrNull(json['displayName']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String riderId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? runId;
  /// Ej.: `-16.5103`.
  final double lat;
  /// Ej.: `-68.1267`.
  final double lng;
  /// Ej.: `12`.
  final int accuracy;
  /// Ej.: `90`.
  final int heading;
  /// m/s. Ej.: `6.5`.
  final double speed;
  /// Ej.: `1760464800000`.
  final int ts;
  /// Ej.: `Carlos Mamani`.
  final String? displayName;

  Json toJson() => {
        'riderId': riderId,
        'runId': runId,
        'lat': lat,
        'lng': lng,
        'accuracy': accuracy,
        'heading': heading,
        'speed': speed,
        'ts': ts,
        'displayName': displayName,
      };
}

class AdminMapRunDto {
  const AdminMapRunDto({
    required this.id,
    required this.type,
    required this.status,
    this.riderId,
    this.warehouseId,
    this.distanceM,
    this.durationS,
    required this.stops,
  });

  factory AdminMapRunDto.fromJson(Json json) => AdminMapRunDto(
        id: asString(json['id']),
        type: enumFromApi(RunType.values, json['type'], RunType.values.first),
        status: enumFromApi(RunStatus.values, json['status'], RunStatus.values.first),
        riderId: asStringOrNull(json['riderId']),
        warehouseId: asStringOrNull(json['warehouseId']),
        distanceM: _dblN(json['distanceM']),
        durationS: _intN(json['durationS']),
        stops: [for (final e in asJsonList(json['stops'])) AdminMapStopDto.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `PICKUP`.
  final RunType type;
  /// Ej.: `IN_PROGRESS`.
  final RunStatus status;
  final String? riderId;
  final String? warehouseId;
  final double? distanceM;
  final int? durationS;
  final List<AdminMapStopDto> stops;

  Json toJson() => {
        'id': id,
        'type': type.api,
        'status': status.api,
        'riderId': riderId,
        'warehouseId': warehouseId,
        'distanceM': distanceM,
        'durationS': durationS,
        'stops': [for (final e in stops) e.toJson()],
      };
}

class AdminMapStopDto {
  const AdminMapStopDto({
    required this.id,
    required this.sequence,
    required this.type,
    required this.status,
    required this.lat,
    required this.lng,
    this.etaAt,
    this.shipmentId,
    this.sellerId,
  });

  factory AdminMapStopDto.fromJson(Json json) => AdminMapStopDto(
        id: asString(json['id']),
        sequence: asInt(json['sequence']),
        type: enumFromApi(StopType.values, json['type'], StopType.values.first),
        status: enumFromApi(StopStatus.values, json['status'], StopStatus.values.first),
        lat: asDouble(json['lat']),
        lng: asDouble(json['lng']),
        etaAt: asDate(json['etaAt']),
        shipmentId: asStringOrNull(json['shipmentId']),
        sellerId: asStringOrNull(json['sellerId']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `1`.
  final int sequence;
  /// Ej.: `STORE_PICKUP`.
  final StopType type;
  /// Ej.: `PENDING`.
  final StopStatus status;
  /// Decimal(9,6) serializado como string (Decimal: llega como string.) Ej.: `-16.510300`.
  final double lat;
  /// Decimal(9,6) serializado como string (Decimal: llega como string.) Ej.: `-68.126700`.
  final double lng;
  final DateTime? etaAt;
  final String? shipmentId;
  final String? sellerId;

  Json toJson() => {
        'id': id,
        'sequence': sequence,
        'type': type.api,
        'status': status.api,
        'lat': _money(lat),
        'lng': _money(lng),
        'etaAt': _dateOut(etaAt),
        'shipmentId': shipmentId,
        'sellerId': sellerId,
      };
}

class CustodyEventDto {
  const CustodyEventDto({
    required this.id,
    required this.type,
    this.orderId,
    required this.method,
    this.runId,
    required this.createdAt,
    this.warehouse,
  });

  factory CustodyEventDto.fromJson(Json json) => CustodyEventDto(
        id: asString(json['id']),
        type: enumFromApi(CustodyEventType.values, json['type'], CustodyEventType.values.first),
        orderId: asStringOrNull(json['orderId']),
        method: enumFromApi(HandoffMethod.values, json['method'], HandoffMethod.values.first),
        runId: asStringOrNull(json['runId']),
        createdAt: _date(json['createdAt']),
        warehouse: json['warehouse'] is Map ? CustodyWarehouseDto.fromJson(asJson(json['warehouse'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `WAREHOUSE_RECEIVED`.
  final CustodyEventType type;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? orderId;
  /// Ej.: `QR`.
  final HandoffMethod method;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? runId;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  final CustodyWarehouseDto? warehouse;

  Json toJson() => {
        'id': id,
        'type': type.api,
        'orderId': orderId,
        'method': method.api,
        'runId': runId,
        'createdAt': _dateOut(createdAt),
        'warehouse': warehouse?.toJson(),
      };
}

class CustodyWarehouseDto {
  const CustodyWarehouseDto({
    required this.id,
    required this.code,
    required this.name,
  });

  factory CustodyWarehouseDto.fromJson(Json json) => CustodyWarehouseDto(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `LPZ`.
  final String code;
  /// Ej.: `Depósito La Paz`.
  final String name;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
      };
}

class DeliveryQrDto {
  const DeliveryQrDto({
    required this.shipmentId,
    required this.code,
    required this.qrImageBase64,
    required this.expiresAt,
  });

  factory DeliveryQrDto.fromJson(Json json) => DeliveryQrDto(
        shipmentId: asString(json['shipmentId']),
        code: asString(json['code']),
        qrImageBase64: asString(json['qrImageBase64']),
        expiresAt: _date(json['expiresAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String shipmentId;
  /// QR de un solo uso. Ej.: `JP1.k1.XyZ…`.
  final String code;
  /// Ej.: `data:image/png;base64,iVBORw0KGgo…`.
  final String qrImageBase64;
  /// Vence a los DELIVERY_QR_TTL_SECONDS (10 min); se puede pedir otro. Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime expiresAt;

  Json toJson() => {
        'shipmentId': shipmentId,
        'code': code,
        'qrImageBase64': qrImageBase64,
        'expiresAt': _dateOut(expiresAt),
      };
}

class DeliveryRunDto {
  const DeliveryRunDto({
    required this.id,
    required this.type,
    required this.status,
    this.warehouseId,
    this.riderId,
    this.zoneId,
    this.shiftId,
    required this.serviceDate,
    required this.provider,
    this.optimizationRef,
    this.geometry,
    this.distanceM,
    this.durationS,
    this.plannedStartAt,
    this.estimatedEndAt,
    this.estimatedMinutes,
    this.createdById,
    this.assignedAt,
    this.startedAt,
    this.completedAt,
    this.cancelledAt,
    required this.createdAt,
    required this.updatedAt,
    this.warehouse,
    this.zone,
    this.rider,
    required this.packages,
    required this.stopsCount,
    required this.stops,
    this.statusLabel,
    this.phase,
    this.hasGeometry = false,
    this.canStart,
    this.queuePosition,
  });

  factory DeliveryRunDto.fromJson(Json json) => DeliveryRunDto(
        id: asString(json['id']),
        type: enumFromApi(RunType.values, json['type'], RunType.values.first),
        status: enumFromApi(RunStatus.values, json['status'], RunStatus.values.first),
        warehouseId: asStringOrNull(json['warehouseId']),
        riderId: asStringOrNull(json['riderId']),
        zoneId: asStringOrNull(json['zoneId']),
        shiftId: asStringOrNull(json['shiftId']),
        serviceDate: asString(json['serviceDate']),
        provider: enumFromApi(MapsProvider.values, json['provider'], MapsProvider.values.first),
        optimizationRef: asStringOrNull(json['optimizationRef']),
        geometry: asJsonOrNull(json['geometry']),
        distanceM: _intN(json['distanceM']),
        durationS: _intN(json['durationS']),
        plannedStartAt: asDate(json['plannedStartAt']),
        estimatedEndAt: asDate(json['estimatedEndAt']),
        estimatedMinutes: _intN(json['estimatedMinutes']),
        createdById: asStringOrNull(json['createdById']),
        assignedAt: asDate(json['assignedAt']),
        startedAt: asDate(json['startedAt']),
        completedAt: asDate(json['completedAt']),
        cancelledAt: asDate(json['cancelledAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        warehouse: json['warehouse'] is Map ? RunWarehouseDto.fromJson(asJson(json['warehouse'])) : null,
        zone: json['zone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['zone'])) : null,
        rider: json['rider'] is Map ? RunRiderDto.fromJson(asJson(json['rider'])) : null,
        packages: asInt(json['packages']),
        stopsCount: asInt(json['stopsCount']),
        stops: [for (final e in asJsonList(json['stops'])) RunStopDto.fromJson(e)],
        statusLabel: asStringOrNull(json['statusLabel']),
        phase: enumFromApiOrNull(RunPhase.values, json['phase']),
        hasGeometry: json['hasGeometry'] is bool ? json['hasGeometry'] as bool : json['geometry'] is Map,
        canStart: json['canStart'] is bool ? json['canStart'] as bool : null,
        queuePosition: json['queuePosition'] == null ? null : asInt(json['queuePosition']),
      );

  /// 19-11 («Mis rutas»): se puede iniciar ahora. Es la regla del back; si no
  /// viene (detalle, admin, demo), el front la deduce.
  final bool? canStart;

  /// 19-11: orden entre las asignadas (1 = la siguiente) o null.
  final int? queuePosition;

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// PICKUP (mañana), DELIVERY (tarde) o PRIORITY (un envío prioritario) Ej.: `DELIVERY`.
  final RunType type;
  /// Ej.: `ASSIGNED`.
  final RunStatus status;
  /// null en PRIORITY. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? warehouseId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? riderId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? zoneId;
  /// 05-11-2026: turno que la generó (null si fue manual).
  final String? shiftId;
  /// Día de servicio. Ej.: `2026-10-14T00:00:00.000Z`.
  final String serviceDate;
  /// Ej.: `LOCAL`.
  final MapsProvider provider;
  final String? optimizationRef;
  /// GeoJSON LineString del recorrido completo (para dibujar en el mapa)
  final Json? geometry;
  /// Ej.: `12500`.
  final int? distanceM;
  /// Solo manejo (s) Ej.: `2700`.
  final int? durationS;
  /// Salida planificada (entrega: inicio del reparto de la tarde) Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime? plannedStartAt;
  /// Fin estimado (manejo + paradas + esperas por horario) Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime? estimatedEndAt;
  /// Tiempo estimado del recorrido completo, en minutos. Ej.: `95`.
  final int? estimatedMinutes;
  final String? createdById;
  final DateTime? assignedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  final RunWarehouseDto? warehouse;
  /// Zona de la ruta (null = varias zonas)
  final DeliveryZoneViewEntity? zone;
  final RunRiderDto? rider;
  /// Paquetes de la ruta. Ej.: `7`.
  final int packages;
  /// Ej.: `5`.
  final int stopsCount;
  /// Paradas en orden de visita
  final List<RunStopDto> stops;
  /// 05-11 noche: etiqueta del estado que manda el back («Asignada», «En
  /// curso», «Yendo a la tienda», «En camino al comprador»…).
  final String? statusLabel;
  /// Solo en una PRIORITY en curso: `TO_STORE` / `TO_BUYER`.
  final RunPhase? phase;
  /// Los listados vienen con `geometry: null`: el recorrido está en el detalle.
  final bool hasGeometry;


  Json toJson() => {
        'id': id,
        'type': type.api,
        'status': status.api,
        'warehouseId': warehouseId,
        'riderId': riderId,
        'zoneId': zoneId,
        'shiftId': shiftId,
        'serviceDate': serviceDate,
        'provider': provider.api,
        'optimizationRef': optimizationRef,
        'geometry': geometry,
        'distanceM': distanceM,
        'durationS': durationS,
        'plannedStartAt': _dateOut(plannedStartAt),
        'estimatedEndAt': _dateOut(estimatedEndAt),
        'estimatedMinutes': estimatedMinutes,
        'createdById': createdById,
        'assignedAt': _dateOut(assignedAt),
        'startedAt': _dateOut(startedAt),
        'completedAt': _dateOut(completedAt),
        'cancelledAt': _dateOut(cancelledAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'warehouse': warehouse?.toJson(),
        'zone': zone?.toJson(),
        'rider': rider?.toJson(),
        'packages': packages,
        'stopsCount': stopsCount,
        'stops': [for (final e in stops) e.toJson()],
        'statusLabel': statusLabel,
        'phase': phase?.api,
        if (canStart != null) 'canStart': canStart,
        if (queuePosition != null) 'queuePosition': queuePosition,
        'hasGeometry': hasGeometry,
      };
}

class DeliveryZoneDto {
  const DeliveryZoneDto({
    required this.id,
    required this.department,
    required this.city,
    required this.area,
    required this.name,
    required this.code,
    required this.color,
    required this.textColor,
    required this.sortOrder,
  });

  factory DeliveryZoneDto.fromJson(Json json) => DeliveryZoneDto(
        id: asString(json['id']),
        department: enumFromApi(BolivianDepartment.values, json['department'], BolivianDepartment.values.first),
        city: asString(json['city']),
        area: asString(json['area']),
        name: asString(json['name']),
        code: asString(json['code']),
        color: asString(json['color']),
        textColor: asString(json['textColor']),
        sortOrder: asInt(json['sortOrder']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Ciudad canónica. Ej.: `La Paz`.
  final String city;
  /// Área de reparto (La Paz y El Alto comparten área): decide el depósito. Ej.: `LA_PAZ:la paz el alto`.
  final String area;
  /// Ej.: `Sopocachi`.
  final String name;
  /// Código corto (1–6), se imprime en la etiqueta y en el estante. Ej.: `SOP`.
  final String code;
  /// Color de la zona (#RRGGBB). No se repite entre zonas activas del mismo área. Ej.: `#E53935`.
  final String color;
  /// Texto legible sobre `color`. Ej.: `#FFFFFF`.
  final String textColor;
  /// Ej.: `0`.
  final int sortOrder;

  Json toJson() => {
        'id': id,
        'department': department.api,
        'city': city,
        'area': area,
        'name': name,
        'code': code,
        'color': color,
        'textColor': textColor,
        'sortOrder': sortOrder,
      };
}

class DiscrepancyCarrierLateDto {
  const DiscrepancyCarrierLateDto({
    required this.id,
    this.dispatchedAt,
    required this.estimatedDays,
    this.carrierName,
    this.carrierTrackingCode,
  });

  factory DiscrepancyCarrierLateDto.fromJson(Json json) => DiscrepancyCarrierLateDto(
        id: asString(json['id']),
        dispatchedAt: asDate(json['dispatchedAt']),
        estimatedDays: asInt(json['estimatedDays']),
        carrierName: asStringOrNull(json['carrierName']),
        carrierTrackingCode: asStringOrNull(json['carrierTrackingCode']),
      );

  /// Shipment.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime? dispatchedAt;
  /// Ej.: `2`.
  final int estimatedDays;
  /// Ej.: `Trans Copacabana`.
  final String? carrierName;
  final String? carrierTrackingCode;

  Json toJson() => {
        'id': id,
        'dispatchedAt': _dateOut(dispatchedAt),
        'estimatedDays': estimatedDays,
        'carrierName': carrierName,
        'carrierTrackingCode': carrierTrackingCode,
      };
}

class DiscrepancyNotReceivedDto {
  const DiscrepancyNotReceivedDto({
    required this.id,
    required this.pickedUpAt,
    required this.product,
    this.pickupStop,
  });

  factory DiscrepancyNotReceivedDto.fromJson(Json json) => DiscrepancyNotReceivedDto(
        id: asString(json['id']),
        pickedUpAt: _date(json['pickedUpAt']),
        product: InventoryPackageProductDto.fromJson(asJson(json['product'])),
        pickupStop: asJsonOrNull(json['pickupStop']),
      );

  /// OrderTicket.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime pickedUpAt;
  final InventoryPackageProductDto product;
  /// Ruta de recojo y repartidor que lo levantó
  final Json? pickupStop;

  Json toJson() => {
        'id': id,
        'pickedUpAt': _dateOut(pickedUpAt),
        'product': product.toJson(),
        'pickupStop': pickupStop,
      };
}

class GenerationSkippedDto {
  const GenerationSkippedDto({
    required this.storesWithoutLocation,
    required this.shipmentsWithoutLocation,
    required this.outsideReceptionWindow,
  });

  factory GenerationSkippedDto.fromJson(Json json) => GenerationSkippedDto(
        storesWithoutLocation: asStringList(json['storesWithoutLocation']),
        shipmentsWithoutLocation: asStringList(json['shipmentsWithoutLocation']),
        outsideReceptionWindow: asStringList(json['outsideReceptionWindow']),
      );

  /// sellerId de tiendas sin zona/pin de recojo
  final List<String> storesWithoutLocation;
  /// shipmentId de envíos sin pin de entrega
  final List<String> shipmentsWithoutLocation;
  /// shipmentId cuyo horario de recepción ya pasó hoy: salen el próximo día hábil
  final List<String> outsideReceptionWindow;

  Json toJson() => {
        'storesWithoutLocation': storesWithoutLocation,
        'shipmentsWithoutLocation': shipmentsWithoutLocation,
        'outsideReceptionWindow': outsideReceptionWindow,
      };
}

class GenerationZoneDto {
  const GenerationZoneDto({
    this.zoneId,
    required this.runs,
    required this.stops,
  });

  factory GenerationZoneDto.fromJson(Json json) => GenerationZoneDto(
        zoneId: asStringOrNull(json['zoneId']),
        runs: asInt(json['runs']),
        stops: asInt(json['stops']),
      );

  /// null = paradas sin zona. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? zoneId;
  /// Ej.: `1`.
  final int runs;
  /// Ej.: `6`.
  final int stops;

  Json toJson() => {
        'zoneId': zoneId,
        'runs': runs,
        'stops': stops,
      };
}

class HandoffScanResponseDto {
  const HandoffScanResponseDto({
    required this.action,
    required this.message,
    this.runId,
    this.stopId,
    this.stopDone,
    this.shipmentLoaded,
    this.shipmentPickedUp,
    this.orderId,
    this.shipmentId,
    this.shelfCode,
    this.zone,
    this.deliveryStatus,
    this.shipmentConsolidated,
    this.method,
    this.shipment,
    this.confirmationDeadline,
  });

  factory HandoffScanResponseDto.fromJson(Json json) => HandoffScanResponseDto(
        action: enumFromApi(HandoffAction.values, json['action'], HandoffAction.values.first),
        message: asString(json['message']),
        runId: asStringOrNull(json['runId']),
        stopId: asStringOrNull(json['stopId']),
        stopDone: _boolN(json['stopDone']),
        shipmentLoaded: _boolN(json['shipmentLoaded']),
        shipmentPickedUp: _boolN(json['shipmentPickedUp']),
        orderId: asStringOrNull(json['orderId']),
        shipmentId: asStringOrNull(json['shipmentId']),
        shelfCode: asStringOrNull(json['shelfCode']),
        zone: json['zone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['zone'])) : null,
        deliveryStatus: enumFromApiOrNull(DeliveryStatus.values, json['deliveryStatus']),
        shipmentConsolidated: _boolN(json['shipmentConsolidated']),
        method: enumFromApiOrNull(HandoffMethod.values, json['method']),
        shipment: json['shipment'] is Map ? ShipmentEntity.fromJson(asJson(json['shipment'])) : null,
        confirmationDeadline: asDate(json['confirmationDeadline']),
      );

  /// Qué hizo el escaneo. El resto de los campos depende de la acción (ver descripción del endpoint) Ej.: `STORE_PICKUP`.
  final HandoffAction action;
  /// Ej.: `Pedido recogido`.
  final String message;
  /// STORE_PICKUP (estándar) y LOADED_FOR_DELIVERY. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? runId;
  /// STORE_PICKUP (estándar) y LOADED_FOR_DELIVERY. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? stopId;
  /// STORE_PICKUP estándar: true = se recogió todo en esa tienda. Ej.: `False`.
  final bool? stopDone;
  /// LOADED_FOR_DELIVERY: true = el envío quedó cargado completo (pasa a IN_TRANSIT) Ej.: `False`.
  final bool? shipmentLoaded;
  /// STORE_PICKUP prioritario: true = se recogieron todas las órdenes del envío. Ej.: `False`.
  final bool? shipmentPickedUp;
  /// WAREHOUSE_RECEIVED. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? orderId;
  /// WAREHOUSE_RECEIVED. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? shipmentId;
  /// WAREHOUSE_RECEIVED. Ej.: `LPZ-SOP-1A2B3C`.
  final String? shelfCode;
  /// WAREHOUSE_RECEIVED
  final DeliveryZoneViewEntity? zone;
  /// WAREHOUSE_RECEIVED. Ej.: `AT_WAREHOUSE`.
  final DeliveryStatus? deliveryStatus;
  /// WAREHOUSE_RECEIVED. Ej.: `False`.
  final bool? shipmentConsolidated;
  /// DELIVERED. Ej.: `QR`.
  final HandoffMethod? method;
  /// DELIVERED: el envío entregado
  final ShipmentEntity? shipment;
  /// DELIVERED: el pago se libera a la tienda en esta fecha (+24 h) Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime? confirmationDeadline;

  Json toJson() => {
        'action': action.api,
        'message': message,
        'runId': runId,
        'stopId': stopId,
        'stopDone': stopDone,
        'shipmentLoaded': shipmentLoaded,
        'shipmentPickedUp': shipmentPickedUp,
        'orderId': orderId,
        'shipmentId': shipmentId,
        'shelfCode': shelfCode,
        'zone': zone?.toJson(),
        'deliveryStatus': deliveryStatus?.api,
        'shipmentConsolidated': shipmentConsolidated,
        'method': method?.api,
        'shipment': shipment?.toJson(),
        'confirmationDeadline': _dateOut(confirmationDeadline),
      };
}

class InventoryEntryDto {
  const InventoryEntryDto({
    required this.shipment,
    this.shelfCode,
    required this.packages,
    required this.nextStep,
  });

  factory InventoryEntryDto.fromJson(Json json) => InventoryEntryDto(
        shipment: InventoryShipmentDto.fromJson(asJson(json['shipment'])),
        shelfCode: asStringOrNull(json['shelfCode']),
        packages: [for (final e in asJsonList(json['packages'])) InventoryPackageDto.fromJson(e)],
        nextStep: enumFromApi(InventoryNextStep.values, json['nextStep'], InventoryNextStep.values.first),
      );

  final InventoryShipmentDto shipment;
  /// Estante del envío. Ej.: `LPZ-SOP-1A2B3C`.
  final String? shelfCode;
  final List<InventoryPackageDto> packages;
  /// Qué sigue: despachar al transporte (interciudad), esperar la ruta de entrega, o esperar paquetes que faltan del mismo envío. Ej.: `DELIVERY_RUN`.
  final InventoryNextStep nextStep;

  Json toJson() => {
        'shipment': shipment.toJson(),
        'shelfCode': shelfCode,
        'packages': [for (final e in packages) e.toJson()],
        'nextStep': nextStep.api,
      };
}

class InventoryPackageDto {
  const InventoryPackageDto({
    required this.id,
    required this.quantity,
    this.size,
    this.shelfCode,
    this.receivedAtWarehouseAt,
    required this.deliveryStatus,
    required this.product,
    required this.shipment,
  });

  factory InventoryPackageDto.fromJson(Json json) => InventoryPackageDto(
        id: asString(json['id']),
        quantity: asInt(json['quantity']),
        size: asStringOrNull(json['size']),
        shelfCode: asStringOrNull(json['shelfCode']),
        receivedAtWarehouseAt: asDate(json['receivedAtWarehouseAt']),
        deliveryStatus: enumFromApi(DeliveryStatus.values, json['deliveryStatus'], DeliveryStatus.values.first),
        product: InventoryPackageProductDto.fromJson(asJson(json['product'])),
        shipment: InventoryShipmentDto.fromJson(asJson(json['shipment'])),
      );

  /// OrderTicket.id (un paquete = una orden) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `1`.
  final int quantity;
  final String? size;
  /// Ej.: `LPZ-SOP-1A2B3C`.
  final String? shelfCode;
  final DateTime? receivedAtWarehouseAt;
  /// Ej.: `AT_WAREHOUSE`.
  final DeliveryStatus deliveryStatus;
  final InventoryPackageProductDto product;
  final InventoryShipmentDto shipment;

  Json toJson() => {
        'id': id,
        'quantity': quantity,
        'size': size,
        'shelfCode': shelfCode,
        'receivedAtWarehouseAt': _dateOut(receivedAtWarehouseAt),
        'deliveryStatus': deliveryStatus.api,
        'product': product.toJson(),
        'shipment': shipment.toJson(),
      };
}

class InventoryPackageProductDto {
  const InventoryPackageProductDto({
    required this.title,
    required this.seller,
  });

  factory InventoryPackageProductDto.fromJson(Json json) => InventoryPackageProductDto(
        title: asString(json['title']),
        seller: asJson(json['seller']),
      );

  /// Ej.: `Polera oversize`.
  final String title;
  final Json seller;

  Json toJson() => {
        'title': title,
        'seller': seller,
      };
}

class InventoryShipmentDto {
  const InventoryShipmentDto({
    required this.id,
    required this.status,
    required this.isIntercity,
    required this.destCity,
    this.originWarehouseId,
    this.destWarehouseId,
    this.estimatedDispatchDate,
    this.receptionFrom,
    this.receptionTo,
    this.dropoffZone,
  });

  factory InventoryShipmentDto.fromJson(Json json) => InventoryShipmentDto(
        id: asString(json['id']),
        status: enumFromApi(DeliveryStatus.values, json['status'], DeliveryStatus.values.first),
        isIntercity: asBool(json['isIntercity']),
        destCity: asString(json['destCity']),
        originWarehouseId: asStringOrNull(json['originWarehouseId']),
        destWarehouseId: asStringOrNull(json['destWarehouseId']),
        estimatedDispatchDate: asDay(json['estimatedDispatchDate']),
        receptionFrom: asStringOrNull(json['receptionFrom']),
        receptionTo: asStringOrNull(json['receptionTo']),
        dropoffZone: json['dropoffZone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['dropoffZone'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `AT_WAREHOUSE`.
  final DeliveryStatus status;
  /// Ej.: `False`.
  final bool isIntercity;
  /// Ej.: `La Paz`.
  final String destCity;
  final String? originWarehouseId;
  final String? destWarehouseId;
  final DateTime? estimatedDispatchDate;
  /// Ej.: `15:00`.
  final String? receptionFrom;
  /// Ej.: `18:00`.
  final String? receptionTo;
  final DeliveryZoneViewEntity? dropoffZone;

  Json toJson() => {
        'id': id,
        'status': status.api,
        'isIntercity': isIntercity,
        'destCity': destCity,
        'originWarehouseId': originWarehouseId,
        'destWarehouseId': destWarehouseId,
        'estimatedDispatchDate': _dateOut(estimatedDispatchDate),
        'receptionFrom': receptionFrom,
        'receptionTo': receptionTo,
        'dropoffZone': dropoffZone?.toJson(),
      };
}

class InventoryZoneDto {
  const InventoryZoneDto({
    this.zone,
    required this.shipments,
    required this.packages,
  });

  factory InventoryZoneDto.fromJson(Json json) => InventoryZoneDto(
        zone: json['zone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['zone'])) : null,
        shipments: asInt(json['shipments']),
        packages: asInt(json['packages']),
      );

  /// null = envíos sin zona (direcciones viejas)
  final DeliveryZoneViewEntity? zone;
  /// Ej.: `4`.
  final int shipments;
  /// Ej.: `9`.
  final int packages;

  Json toJson() => {
        'zone': zone?.toJson(),
        'shipments': shipments,
        'packages': packages,
      };
}

class LabelPrintDto {
  const LabelPrintDto({
    required this.storeName,
    required this.product,
    required this.quantity,
    this.size,
    required this.deliveryType,
    required this.route,
    this.zoneCode,
    this.zoneName,
    this.zoneColor,
    required this.shortId,
  });

  factory LabelPrintDto.fromJson(Json json) => LabelPrintDto(
        storeName: asString(json['storeName']),
        product: asString(json['product']),
        quantity: asInt(json['quantity']),
        size: asStringOrNull(json['size']),
        deliveryType: enumFromApi(DeliveryType.values, json['deliveryType'], DeliveryType.values.first),
        route: asString(json['route']),
        zoneCode: asStringOrNull(json['zoneCode']),
        zoneName: asStringOrNull(json['zoneName']),
        zoneColor: asStringOrNull(json['zoneColor']),
        shortId: asString(json['shortId']),
      );

  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  /// Ej.: `Polera oversize`.
  final String product;
  /// Ej.: `1`.
  final int quantity;
  final String? size;
  /// Ej.: `STANDARD`.
  final DeliveryType deliveryType;
  /// "PRIORITARIO · directo al comprador" o "Depósito LPZ[ → Ciudad destino]". Ej.: `Depósito LPZ`.
  final String route;
  /// Ej.: `SOP`.
  final String? zoneCode;
  /// Ej.: `Sopocachi`.
  final String? zoneName;
  /// Ej.: `#E53935`.
  final String? zoneColor;
  /// Id corto de la orden. Ej.: `3F1C2A9E`.
  final String shortId;

  Json toJson() => {
        'storeName': storeName,
        'product': product,
        'quantity': quantity,
        'size': size,
        'deliveryType': deliveryType.api,
        'route': route,
        'zoneCode': zoneCode,
        'zoneName': zoneName,
        'zoneColor': zoneColor,
        'shortId': shortId,
      };
}

class LocationIngestResponseDto {
  const LocationIngestResponseDto({
    required this.accepted,
    this.reason,
  });

  factory LocationIngestResponseDto.fromJson(Json json) => LocationIngestResponseDto(
        accepted: asInt(json['accepted']),
        reason: asStringOrNull(json['reason']),
      );

  /// Puntos aceptados (los viejos, repetidos o imposibles se descartan) Ej.: `3`.
  final int accepted;
  /// Solo cuando accepted = 0. Ej.: `Sin ruta activa: no se comparte la ubicación`.
  final String? reason;

  Json toJson() => {
        'accepted': accepted,
        'reason': reason,
      };
}

class LocationPointDto {
  const LocationPointDto({
    required this.lat,
    required this.lng,
    this.accuracy,
    this.heading,
    this.speed,
    this.ts,
  });

  factory LocationPointDto.fromJson(Json json) => LocationPointDto(
        lat: asDouble(json['lat']),
        lng: asDouble(json['lng']),
        accuracy: _intN(json['accuracy']),
        heading: _intN(json['heading']),
        speed: _dblN(json['speed']),
        ts: _intN(json['ts']),
      );

  /// Ej.: `-16.5003`.
  final double lat;
  /// Ej.: `-68.1301`.
  final double lng;
  /// Precisión en metros. Ej.: `8`.
  final int? accuracy;
  /// Rumbo en grados. Ej.: `90`.
  final int? heading;
  /// Velocidad en m/s. Ej.: `6.2`.
  final double? speed;
  /// epoch ms en que se tomó la posición. Ej.: `1791915699373`.
  final int? ts;

  Json toJson() => {
        'lat': lat,
        'lng': lng,
        'accuracy': accuracy,
        'heading': heading,
        'speed': speed,
        'ts': ts,
      };
}

class MapsConfigDto {
  const MapsConfigDto({
    required this.provider,
    this.mapboxPublicToken,
    required this.styleUrl,
    required this.optimizationV2,
  });

  factory MapsConfigDto.fromJson(Json json) => MapsConfigDto(
        provider: enumFromApi(MapsProvider.values, json['provider'], MapsProvider.values.first),
        mapboxPublicToken: asStringOrNull(json['mapboxPublicToken']),
        styleUrl: asString(json['styleUrl']),
        optimizationV2: asBool(json['optimizationV2']),
      );

  /// Proveedor de rutas activo en el servidor. Ej.: `LOCAL`.
  final MapsProvider provider;
  /// Token PÚBLICO de Mapbox para los mapas del front (null = sin configurar: mostrar el mapa con otro proveedor o sin mapa base)
  final String? mapboxPublicToken;
  /// Ej.: `mapbox://styles/mapbox/streets-v12`.
  final String styleUrl;
  /// Ej.: `False`.
  final bool optimizationV2;

  Json toJson() => {
        'provider': provider.api,
        'mapboxPublicToken': mapboxPublicToken,
        'styleUrl': styleUrl,
        'optimizationV2': optimizationV2,
      };
}

class PackageLabelDto {
  const PackageLabelDto({
    required this.orderId,
    required this.shipmentId,
    required this.labelVersion,
    required this.code,
    required this.qrImageBase64,
    this.zone,
    required this.labelSvg,
    required this.print,
  });

  factory PackageLabelDto.fromJson(Json json) => PackageLabelDto(
        orderId: asString(json['orderId']),
        shipmentId: asString(json['shipmentId']),
        labelVersion: asInt(json['labelVersion']),
        code: asString(json['code']),
        qrImageBase64: asString(json['qrImageBase64']),
        zone: json['zone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['zone'])) : null,
        labelSvg: asString(json['labelSvg']),
        print: LabelPrintDto.fromJson(asJson(json['print'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String orderId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String shipmentId;
  /// Sube con ?reprint=true; la etiqueta anterior deja de valer. Ej.: `1`.
  final int labelVersion;
  /// Contenido cifrado del QR (no tiene datos legibles del comprador) Ej.: `JP1.k1.AbC…`.
  final String code;
  /// PNG del QR (data URL) Ej.: `data:image/png;base64,iVBORw0KGgo…`.
  final String qrImageBase64;
  /// Zona de entrega (color de la etiqueta)
  final DeliveryZoneViewEntity? zone;
  /// Etiqueta lista para imprimir (300×440): franjas con el color y código de la zona, QR negro sobre blanco. Ej.: `<svg xmlns="http://www.w3.org/2000/svg" width="300" height="440">…</svg>`.
  final String labelSvg;
  /// Datos sueltos para armar una etiqueta propia
  final LabelPrintDto print;

  Json toJson() => {
        'orderId': orderId,
        'shipmentId': shipmentId,
        'labelVersion': labelVersion,
        'code': code,
        'qrImageBase64': qrImageBase64,
        'zone': zone?.toJson(),
        'labelSvg': labelSvg,
        'print': print.toJson(),
      };
}

class RunActionResponseDto {
  const RunActionResponseDto({
    required this.id,
    required this.type,
    required this.status,
    this.warehouseId,
    this.riderId,
    this.zoneId,
    required this.serviceDate,
    required this.provider,
    this.optimizationRef,
    this.geometry,
    this.distanceM,
    this.durationS,
    this.plannedStartAt,
    this.estimatedEndAt,
    this.estimatedMinutes,
    this.createdById,
    this.assignedAt,
    this.startedAt,
    this.completedAt,
    this.cancelledAt,
    required this.createdAt,
    required this.updatedAt,
    this.warehouse,
    this.zone,
    this.rider,
    required this.packages,
    required this.stopsCount,
    required this.stops,
    required this.message,
    this.skipped,
  });

  factory RunActionResponseDto.fromJson(Json json) => RunActionResponseDto(
        id: asString(json['id']),
        type: enumFromApi(RunType.values, json['type'], RunType.values.first),
        status: enumFromApi(RunStatus.values, json['status'], RunStatus.values.first),
        warehouseId: asStringOrNull(json['warehouseId']),
        riderId: asStringOrNull(json['riderId']),
        zoneId: asStringOrNull(json['zoneId']),
        serviceDate: asString(json['serviceDate']),
        provider: enumFromApi(MapsProvider.values, json['provider'], MapsProvider.values.first),
        optimizationRef: asStringOrNull(json['optimizationRef']),
        geometry: asJsonOrNull(json['geometry']),
        distanceM: _intN(json['distanceM']),
        durationS: _intN(json['durationS']),
        plannedStartAt: asDate(json['plannedStartAt']),
        estimatedEndAt: asDate(json['estimatedEndAt']),
        estimatedMinutes: _intN(json['estimatedMinutes']),
        createdById: asStringOrNull(json['createdById']),
        assignedAt: asDate(json['assignedAt']),
        startedAt: asDate(json['startedAt']),
        completedAt: asDate(json['completedAt']),
        cancelledAt: asDate(json['cancelledAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        warehouse: json['warehouse'] is Map ? RunWarehouseDto.fromJson(asJson(json['warehouse'])) : null,
        zone: json['zone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['zone'])) : null,
        rider: json['rider'] is Map ? RunRiderDto.fromJson(asJson(json['rider'])) : null,
        packages: asInt(json['packages']),
        stopsCount: asInt(json['stopsCount']),
        stops: [for (final e in asJsonList(json['stops'])) RunStopDto.fromJson(e)],
        message: asString(json['message']),
        skipped: _intN(json['skipped']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// PICKUP (mañana), DELIVERY (tarde) o PRIORITY (un envío prioritario) Ej.: `DELIVERY`.
  final RunType type;
  /// Ej.: `ASSIGNED`.
  final RunStatus status;
  /// null en PRIORITY. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? warehouseId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? riderId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? zoneId;
  /// Día de servicio. Ej.: `2026-10-14T00:00:00.000Z`.
  final String serviceDate;
  /// Ej.: `LOCAL`.
  final MapsProvider provider;
  final String? optimizationRef;
  /// GeoJSON LineString del recorrido completo (para dibujar en el mapa)
  final Json? geometry;
  /// Ej.: `12500`.
  final int? distanceM;
  /// Solo manejo (s) Ej.: `2700`.
  final int? durationS;
  /// Salida planificada (entrega: inicio del reparto de la tarde) Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime? plannedStartAt;
  /// Fin estimado (manejo + paradas + esperas por horario) Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime? estimatedEndAt;
  /// Tiempo estimado del recorrido completo, en minutos. Ej.: `95`.
  final int? estimatedMinutes;
  final String? createdById;
  final DateTime? assignedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  final RunWarehouseDto? warehouse;
  /// Zona de la ruta (null = varias zonas)
  final DeliveryZoneViewEntity? zone;
  final RunRiderDto? rider;
  /// Paquetes de la ruta. Ej.: `7`.
  final int packages;
  /// Ej.: `5`.
  final int stopsCount;
  /// Paradas en orden de visita
  final List<RunStopDto> stops;
  /// Ej.: `Ruta asignada. Carga los paquetes en el depósito escaneando sus etiquetas.`.
  final String message;
  /// Solo en start: paradas de entrega que salieron de la ruta por no cargarse. Ej.: `0`.
  final int? skipped;

  Json toJson() => {
        'id': id,
        'type': type.api,
        'status': status.api,
        'warehouseId': warehouseId,
        'riderId': riderId,
        'zoneId': zoneId,
        'serviceDate': serviceDate,
        'provider': provider.api,
        'optimizationRef': optimizationRef,
        'geometry': geometry,
        'distanceM': distanceM,
        'durationS': durationS,
        'plannedStartAt': _dateOut(plannedStartAt),
        'estimatedEndAt': _dateOut(estimatedEndAt),
        'estimatedMinutes': estimatedMinutes,
        'createdById': createdById,
        'assignedAt': _dateOut(assignedAt),
        'startedAt': _dateOut(startedAt),
        'completedAt': _dateOut(completedAt),
        'cancelledAt': _dateOut(cancelledAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'warehouse': warehouse?.toJson(),
        'zone': zone?.toJson(),
        'rider': rider?.toJson(),
        'packages': packages,
        'stopsCount': stopsCount,
        'stops': [for (final e in stops) e.toJson()],
        'message': message,
        'skipped': skipped,
      };
}

class RunGenerationResultDto {
  const RunGenerationResultDto({
    required this.warehouseId,
    required this.serviceDate,
    required this.provider,
    required this.pickupRuns,
    required this.deliveryRuns,
    required this.pickupStops,
    required this.deliveryStops,
    required this.zones,
    required this.skipped,
    required this.message,
    this.assigned,
  });

  factory RunGenerationResultDto.fromJson(Json json) => RunGenerationResultDto(
        warehouseId: asString(json['warehouseId']),
        serviceDate: asString(json['serviceDate']),
        provider: enumFromApi(MapsProvider.values, json['provider'], MapsProvider.values.first),
        pickupRuns: asInt(json['pickupRuns']),
        deliveryRuns: asInt(json['deliveryRuns']),
        pickupStops: asInt(json['pickupStops']),
        deliveryStops: asInt(json['deliveryStops']),
        zones: [for (final e in asJsonList(json['zones'])) GenerationZoneDto.fromJson(e)],
        skipped: GenerationSkippedDto.fromJson(asJson(json['skipped'])),
        message: asString(json['message']),
        assigned: _intN(json['assigned']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String warehouseId;
  /// Día de servicio (hora de Bolivia) Ej.: `2026-10-14`.
  final String serviceDate;
  /// LOCAL mientras no haya MAPBOX_SECRET_TOKEN. Ej.: `LOCAL`.
  final MapsProvider provider;
  /// Ej.: `2`.
  final int pickupRuns;
  /// Ej.: `0`.
  final int deliveryRuns;
  /// Ej.: `9`.
  final int pickupStops;
  /// Ej.: `0`.
  final int deliveryStops;
  /// Rutas y paradas por zona
  final List<GenerationZoneDto> zones;
  final GenerationSkippedDto skipped;
  /// Ej.: `2 ruta(s) de recojo generadas`.
  final String message;
  /// 05-11-2026: rutas asignadas a repartidores del turno en curso (sin
  /// turno quedan sin repartidor y las asigna el admin).
  final int? assigned;

  Json toJson() => {
        'warehouseId': warehouseId,
        'serviceDate': serviceDate,
        'provider': provider.api,
        'pickupRuns': pickupRuns,
        'deliveryRuns': deliveryRuns,
        'pickupStops': pickupStops,
        'deliveryStops': deliveryStops,
        'zones': [for (final e in zones) e.toJson()],
        'skipped': skipped.toJson(),
        'message': message,
        'assigned': assigned,
      };
}

class RunPageDto {
  const RunPageDto({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory RunPageDto.fromJson(Json json) => RunPageDto(
        data: [for (final e in asJsonList(json['data'])) DeliveryRunDto.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<DeliveryRunDto> data;
  /// Ej.: `12`.
  final int total;
  /// Ej.: `1`.
  final int page;
  /// Ej.: `20`.
  final int limit;

  Json toJson() => {
        'data': [for (final e in data) e.toJson()],
        'total': total,
        'page': page,
        'limit': limit,
      };
}

class RunProductMiniDto {
  const RunProductMiniDto({
    required this.id,
    required this.title,
    this.imageUrls,
  });

  factory RunProductMiniDto.fromJson(Json json) => RunProductMiniDto(
        id: asString(json['id']),
        title: asString(json['title']),
        imageUrls: json['imageUrls'] is List ? asStringList(json['imageUrls']) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Polera oversize`.
  final String title;
  /// Solo en los pedidos de recojo
  final List<String>? imageUrls;

  Json toJson() => {
        'id': id,
        'title': title,
        'imageUrls': imageUrls,
      };
}

class RunRiderDto {
  const RunRiderDto({
    required this.id,
    required this.riderType,
    required this.vehicleType,
    this.licensePlate,
    this.displayName,
    required this.phone,
  });

  factory RunRiderDto.fromJson(Json json) => RunRiderDto(
        id: asString(json['id']),
        riderType: enumFromApi(RiderType.values, json['riderType'], RiderType.values.first),
        vehicleType: asString(json['vehicleType']),
        licensePlate: asStringOrNull(json['licensePlate']),
        displayName: asStringOrNull(json['displayName']),
        phone: asString(json['phone']),
      );

  /// DeliveryProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `STANDARD`.
  final RiderType riderType;
  /// Ej.: `MOTO`.
  final String vehicleType;
  /// Ej.: `1234-ABC`.
  final String? licensePlate;
  /// Ej.: `Carlos Mamani`.
  final String? displayName;
  /// Ej.: `70000000`.
  final String phone;

  Json toJson() => {
        'id': id,
        'riderType': riderType.api,
        'vehicleType': vehicleType,
        'licensePlate': licensePlate,
        'displayName': displayName,
        'phone': phone,
      };
}

class RunStopDto {
  const RunStopDto({
    required this.id,
    required this.runId,
    required this.sequence,
    required this.type,
    required this.status,
    this.sellerId,
    this.shipmentId,
    this.warehouseId,
    required this.lat,
    required this.lng,
    this.zoneId,
    this.zone,
    this.etaAt,
    this.legDurationS,
    this.legDistanceM,
    this.arrivedAt,
    this.completedAt,
    this.failReason,
    this.nearNotifiedAt,
    this.arrivedNotifiedAt,
    required this.createdAt,
    required this.updatedAt,
    this.seller,
    required this.orders,
    this.shipment,
  });

  factory RunStopDto.fromJson(Json json) => RunStopDto(
        id: asString(json['id']),
        runId: asString(json['runId']),
        sequence: asInt(json['sequence']),
        type: enumFromApi(StopType.values, json['type'], StopType.values.first),
        status: enumFromApi(StopStatus.values, json['status'], StopStatus.values.first),
        sellerId: asStringOrNull(json['sellerId']),
        shipmentId: asStringOrNull(json['shipmentId']),
        warehouseId: asStringOrNull(json['warehouseId']),
        lat: asDouble(json['lat']),
        lng: asDouble(json['lng']),
        zoneId: asStringOrNull(json['zoneId']),
        zone: json['zone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['zone'])) : null,
        etaAt: asDate(json['etaAt']),
        legDurationS: _intN(json['legDurationS']),
        legDistanceM: _intN(json['legDistanceM']),
        arrivedAt: asDate(json['arrivedAt']),
        completedAt: asDate(json['completedAt']),
        failReason: asStringOrNull(json['failReason']),
        nearNotifiedAt: asDate(json['nearNotifiedAt']),
        arrivedNotifiedAt: asDate(json['arrivedNotifiedAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        seller: json['seller'] is Map ? RunStopSellerDto.fromJson(asJson(json['seller'])) : null,
        orders: [for (final e in asJsonList(json['orders'])) RunStopOrderDto.fromJson(e)],
        shipment: json['shipment'] is Map ? RunStopShipmentDto.fromJson(asJson(json['shipment'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String runId;
  /// Ej.: `1`.
  final int sequence;
  /// STORE_PICKUP = tienda, BUYER_DROPOFF = comprador, WAREHOUSE = vuelta al depósito. Ej.: `BUYER_DROPOFF`.
  final StopType type;
  /// Ej.: `PENDING`.
  final StopStatus status;
  final String? sellerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? shipmentId;
  final String? warehouseId;
  /// Decimal(9,6) serializado como string (Decimal: llega como string.) Ej.: `-16.510300`.
  final double lat;
  /// Decimal(9,6) serializado como string (Decimal: llega como string.) Ej.: `-68.126700`.
  final double lng;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? zoneId;
  final DeliveryZoneViewEntity? zone;
  /// ETA planificado (se recalcula al iniciar y al cerrar paradas) Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime? etaAt;
  /// Manejo desde la parada anterior (s) Ej.: `540`.
  final int? legDurationS;
  /// Ej.: `2300`.
  final int? legDistanceM;
  final DateTime? arrivedAt;
  final DateTime? completedAt;
  final String? failReason;
  final DateTime? nearNotifiedAt;
  final DateTime? arrivedNotifiedAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  /// Solo en STORE_PICKUP
  final RunStopSellerDto? seller;
  /// STORE_PICKUP: pedidos a recoger en esta tienda (vacío en las demás)
  final List<RunStopOrderDto> orders;
  /// Solo en BUYER_DROPOFF
  final RunStopShipmentDto? shipment;

  Json toJson() => {
        'id': id,
        'runId': runId,
        'sequence': sequence,
        'type': type.api,
        'status': status.api,
        'sellerId': sellerId,
        'shipmentId': shipmentId,
        'warehouseId': warehouseId,
        'lat': _money(lat),
        'lng': _money(lng),
        'zoneId': zoneId,
        'zone': zone?.toJson(),
        'etaAt': _dateOut(etaAt),
        'legDurationS': legDurationS,
        'legDistanceM': legDistanceM,
        'arrivedAt': _dateOut(arrivedAt),
        'completedAt': _dateOut(completedAt),
        'failReason': failReason,
        'nearNotifiedAt': _dateOut(nearNotifiedAt),
        'arrivedNotifiedAt': _dateOut(arrivedNotifiedAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'seller': seller?.toJson(),
        'orders': [for (final e in orders) e.toJson()],
        'shipment': shipment?.toJson(),
      };
}

class RunStopOrderDto {
  const RunStopOrderDto({
    required this.id,
    required this.quantity,
    this.size,
    required this.deliveryStatus,
    required this.paymentStatus,
    required this.product,
  });

  factory RunStopOrderDto.fromJson(Json json) => RunStopOrderDto(
        id: asString(json['id']),
        quantity: asInt(json['quantity']),
        size: asStringOrNull(json['size']),
        deliveryStatus: enumFromApi(DeliveryStatus.values, json['deliveryStatus'], DeliveryStatus.values.first),
        paymentStatus: enumFromApi(PaymentStatus.values, json['paymentStatus'], PaymentStatus.values.first),
        product: RunProductMiniDto.fromJson(asJson(json['product'])),
      );

  /// OrderTicket.id (paquete a recoger en esta tienda) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `1`.
  final int quantity;
  final String? size;
  /// Ej.: `READY_FOR_PICKUP`.
  final DeliveryStatus deliveryStatus;
  /// Ej.: `HELD_IN_ESCROW`.
  final PaymentStatus paymentStatus;
  final RunProductMiniDto product;

  Json toJson() => {
        'id': id,
        'quantity': quantity,
        'size': size,
        'deliveryStatus': deliveryStatus.api,
        'paymentStatus': paymentStatus.api,
        'product': product.toJson(),
      };
}

class RunStopSellerDto {
  const RunStopSellerDto({
    required this.id,
    required this.storeName,
    this.pickupReference,
    this.pickupPhone,
    this.pickupHours,
  });

  factory RunStopSellerDto.fromJson(Json json) => RunStopSellerDto(
        id: asString(json['id']),
        storeName: asString(json['storeName']),
        pickupReference: asStringOrNull(json['pickupReference']),
        pickupPhone: asStringOrNull(json['pickupPhone']),
        pickupHours: asStringOrNull(json['pickupHours']),
      );

  /// sellerId. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  /// Ej.: `Galería Central, planta baja`.
  final String? pickupReference;
  /// Ej.: `70000000`.
  final String? pickupPhone;
  /// Ej.: `Lun–Sáb 9:00–13:00`.
  final String? pickupHours;

  Json toJson() => {
        'id': id,
        'storeName': storeName,
        'pickupReference': pickupReference,
        'pickupPhone': pickupPhone,
        'pickupHours': pickupHours,
      };
}

class RunStopShipmentDto {
  const RunStopShipmentDto({
    required this.id,
    required this.status,
    required this.deliveryType,
    this.dropoffReference,
    this.dropoffPhone,
    this.receptionFrom,
    this.receptionTo,
    this.buyerName,
    required this.orders,
  });

  factory RunStopShipmentDto.fromJson(Json json) => RunStopShipmentDto(
        id: asString(json['id']),
        status: enumFromApi(DeliveryStatus.values, json['status'], DeliveryStatus.values.first),
        deliveryType: enumFromApi(DeliveryType.values, json['deliveryType'], DeliveryType.values.first),
        dropoffReference: asStringOrNull(json['dropoffReference']),
        dropoffPhone: asStringOrNull(json['dropoffPhone']),
        receptionFrom: asStringOrNull(json['receptionFrom']),
        receptionTo: asStringOrNull(json['receptionTo']),
        buyerName: asStringOrNull(json['buyerName']),
        orders: [for (final e in asJsonList(json['orders'])) RunStopShipmentOrderDto.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// IN_TRANSIT = ya cargado en la ruta. Ej.: `AT_WAREHOUSE`.
  final DeliveryStatus status;
  /// Ej.: `STANDARD`.
  final DeliveryType deliveryType;
  /// null en el pool (antes de aceptar la ruta) Ej.: `Portón negro`.
  final String? dropoffReference;
  /// null en el pool. Ej.: `70000000`.
  final String? dropoffPhone;
  /// Horario de recepción del comprador (HH:mm) Ej.: `15:00`.
  final String? receptionFrom;
  /// Ej.: `18:00`.
  final String? receptionTo;
  /// null en el pool. Ej.: `Daniela Rojas`.
  final String? buyerName;
  final List<RunStopShipmentOrderDto> orders;

  Json toJson() => {
        'id': id,
        'status': status.api,
        'deliveryType': deliveryType.api,
        'dropoffReference': dropoffReference,
        'dropoffPhone': dropoffPhone,
        'receptionFrom': receptionFrom,
        'receptionTo': receptionTo,
        'buyerName': buyerName,
        'orders': [for (final e in orders) e.toJson()],
      };
}

class RunStopShipmentOrderDto {
  const RunStopShipmentOrderDto({
    required this.id,
    required this.quantity,
    this.size,
    required this.deliveryStatus,
    this.shelfCode,
    required this.product,
  });

  factory RunStopShipmentOrderDto.fromJson(Json json) => RunStopShipmentOrderDto(
        id: asString(json['id']),
        quantity: asInt(json['quantity']),
        size: asStringOrNull(json['size']),
        deliveryStatus: enumFromApi(DeliveryStatus.values, json['deliveryStatus'], DeliveryStatus.values.first),
        shelfCode: asStringOrNull(json['shelfCode']),
        product: RunProductMiniDto.fromJson(asJson(json['product'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `1`.
  final int quantity;
  final String? size;
  /// Ej.: `AT_WAREHOUSE`.
  final DeliveryStatus deliveryStatus;
  /// Estante donde buscarlo al cargar. Ej.: `LPZ-SOP-1A2B3C`.
  final String? shelfCode;
  final RunProductMiniDto product;

  Json toJson() => {
        'id': id,
        'quantity': quantity,
        'size': size,
        'deliveryStatus': deliveryStatus.api,
        'shelfCode': shelfCode,
        'product': product.toJson(),
      };
}

class RunWarehouseDto {
  const RunWarehouseDto({
    required this.id,
    required this.code,
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
    this.phone,
  });

  factory RunWarehouseDto.fromJson(Json json) => RunWarehouseDto(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
        address: asString(json['address']),
        lat: asDouble(json['lat']),
        lng: asDouble(json['lng']),
        phone: asStringOrNull(json['phone']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `LPZ`.
  final String code;
  /// Ej.: `Depósito La Paz`.
  final String name;
  /// Ej.: `Av. 6 de Agosto 2000`.
  final String address;
  /// Decimal(9,6) serializado como string (Decimal: llega como string.) Ej.: `-16.510300`.
  final double lat;
  /// Decimal(9,6) serializado como string (Decimal: llega como string.) Ej.: `-68.126700`.
  final double lng;
  final String? phone;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'address': address,
        'lat': _money(lat),
        'lng': _money(lng),
        'phone': phone,
      };
}

class ShipmentTrackingDto {
  const ShipmentTrackingDto({
    required this.shipmentId,
    required this.status,
    required this.deliveryType,
    required this.isIntercity,
    this.estimatedDispatchDate,
    this.estimatedDispatchLabel,
    this.receptionFrom,
    this.receptionTo,
    this.deliveredAt,
    this.carrier,
    this.rider,
    this.run,
    this.live,
    required this.timeline,
  });

  factory ShipmentTrackingDto.fromJson(Json json) => ShipmentTrackingDto(
        shipmentId: asString(json['shipmentId']),
        status: enumFromApi(DeliveryStatus.values, json['status'], DeliveryStatus.values.first),
        deliveryType: enumFromApi(DeliveryType.values, json['deliveryType'], DeliveryType.values.first),
        isIntercity: asBool(json['isIntercity']),
        estimatedDispatchDate: asDay(json['estimatedDispatchDate']),
        estimatedDispatchLabel: asStringOrNull(json['estimatedDispatchLabel']),
        receptionFrom: asStringOrNull(asJsonOrNull(json['receptionWindow'])?['from']),
        receptionTo: asStringOrNull(asJsonOrNull(json['receptionWindow'])?['to']),
        deliveredAt: asDate(json['deliveredAt']),
        carrier: json['carrier'] is Map ? TrackingCarrierDto.fromJson(asJson(json['carrier'])) : null,
        rider: json['rider'] is Map ? TrackingRiderDto.fromJson(asJson(json['rider'])) : null,
        run: json['run'] is Map ? TrackingRunDto.fromJson(asJson(json['run'])) : null,
        live: json['live'] is Map ? TrackingLiveDto.fromJson(asJson(json['live'])) : null,
        timeline: [for (final e in asJsonList(json['timeline'])) CustodyEventDto.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String shipmentId;
  /// Ej.: `IN_TRANSIT`.
  final DeliveryStatus status;
  /// Ej.: `STANDARD`.
  final DeliveryType deliveryType;
  /// Ej.: `False`.
  final bool isIntercity;
  final DateTime? estimatedDispatchDate;
  /// 19-11: «hoy», «mañana», «el vie 20 nov»
  final String? estimatedDispatchLabel;
  /// 19-11: `receptionWindow` (horario de recepción del comprador), «HH:mm»
  final String? receptionFrom;
  final String? receptionTo;
  final DateTime? deliveredAt;
  /// Interciudad: transporte y guía
  final TrackingCarrierDto? carrier;
  /// Solo con el envío IN_TRANSIT
  final TrackingRiderDto? rider;
  /// Ruta activa con la parada de este envío
  final TrackingRunDto? run;
  /// Posición en vivo: comprador cuando su entrega es la siguiente parada y el envío está IN_TRANSIT; tienda cuando su recojo es el siguiente; admin siempre
  final TrackingLiveDto? live;
  /// Línea de tiempo de traspasos
  final List<CustodyEventDto> timeline;

  Json toJson() => {
        'shipmentId': shipmentId,
        'status': status.api,
        'deliveryType': deliveryType.api,
        'isIntercity': isIntercity,
        'estimatedDispatchDate': _dateOut(estimatedDispatchDate),
        'estimatedDispatchLabel': estimatedDispatchLabel,
        if (receptionFrom != null) 'receptionWindow': {'from': receptionFrom, 'to': receptionTo},
        'deliveredAt': _dateOut(deliveredAt),
        'carrier': carrier?.toJson(),
        'rider': rider?.toJson(),
        'run': run?.toJson(),
        'live': live?.toJson(),
        'timeline': [for (final e in timeline) e.toJson()],
      };
}

class TrackingCarrierDto {
  const TrackingCarrierDto({
    required this.name,
    this.trackingCode,
  });

  factory TrackingCarrierDto.fromJson(Json json) => TrackingCarrierDto(
        name: asString(json['name']),
        trackingCode: asStringOrNull(json['trackingCode']),
      );

  /// Ej.: `Trans Copacabana`.
  final String name;
  final String? trackingCode;

  Json toJson() => {
        'name': name,
        'trackingCode': trackingCode,
      };
}

class TrackingLiveDto {
  const TrackingLiveDto({
    required this.lat,
    required this.lng,
    required this.ts,
    this.heading,
  });

  factory TrackingLiveDto.fromJson(Json json) => TrackingLiveDto(
        lat: asDouble(json['lat']),
        lng: asDouble(json['lng']),
        ts: asInt(json['ts']),
        heading: _intN(json['heading']),
      );

  /// Ej.: `-16.5103`.
  final double lat;
  /// Ej.: `-68.1267`.
  final double lng;
  /// Epoch en ms de la posición. Ej.: `1760464800000`.
  final int ts;
  /// Ej.: `90`.
  final int? heading;

  Json toJson() => {
        'lat': lat,
        'lng': lng,
        'ts': ts,
        'heading': heading,
      };
}

class TrackingRiderDto {
  const TrackingRiderDto({
    this.displayName,
    required this.vehicleType,
    this.licensePlate,
    required this.phone,
  });

  factory TrackingRiderDto.fromJson(Json json) => TrackingRiderDto(
        displayName: asStringOrNull(json['displayName']),
        vehicleType: asString(json['vehicleType']),
        licensePlate: asStringOrNull(json['licensePlate']),
        phone: asString(json['phone']),
      );

  /// Ej.: `Carlos Mamani`.
  final String? displayName;
  /// Ej.: `MOTO`.
  final String vehicleType;
  /// Ej.: `1234-ABC`.
  final String? licensePlate;
  /// Ej.: `70000000`.
  final String phone;

  Json toJson() => {
        'displayName': displayName,
        'vehicleType': vehicleType,
        'licensePlate': licensePlate,
        'phone': phone,
      };
}

class TrackingRunDto {
  const TrackingRunDto({
    required this.id,
    required this.stopId,
    this.stopsAway,
    this.etaAt,
    this.geometry,
  });

  factory TrackingRunDto.fromJson(Json json) => TrackingRunDto(
        id: asString(json['id']),
        stopId: asString(json['stopId']),
        stopsAway: _intN(json['stopsAway']),
        etaAt: asDate(json['etaAt']),
        geometry: asJsonOrNull(json['geometry']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Parada de este envío (o de la tienda que pregunta) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String stopId;
  /// Paradas antes de la tuya (0 = eres la siguiente) Ej.: `2`.
  final int? stopsAway;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime? etaAt;
  /// GeoJSON del recorrido: solo para ADMIN
  final Json? geometry;

  Json toJson() => {
        'id': id,
        'stopId': stopId,
        'stopsAway': stopsAway,
        'etaAt': _dateOut(etaAt),
        'geometry': geometry,
      };
}

class WarehouseDiscrepanciesDto {
  const WarehouseDiscrepanciesDto({
    required this.warehouse,
    required this.notReceived,
    required this.carrierLate,
  });

  factory WarehouseDiscrepanciesDto.fromJson(Json json) => WarehouseDiscrepanciesDto(
        warehouse: asJson(json['warehouse']),
        notReceived: [for (final e in asJsonList(json['notReceived'])) DiscrepancyNotReceivedDto.fromJson(e)],
        carrierLate: [for (final e in asJsonList(json['carrierLate'])) DiscrepancyCarrierLateDto.fromJson(e)],
      );

  final Json warehouse;
  /// Recogidos hace más de WAREHOUSE_MISSING_HOURS (6 h) y no recibidos en el depósito
  final List<DiscrepancyNotReceivedDto> notReceived;
  /// Interciudad con el transporte más de estimatedDays + 1 días
  final List<DiscrepancyCarrierLateDto> carrierLate;

  Json toJson() => {
        'warehouse': warehouse,
        'notReceived': [for (final e in notReceived) e.toJson()],
        'carrierLate': [for (final e in carrierLate) e.toJson()],
      };
}

class WarehouseDispatchResponseDto {
  const WarehouseDispatchResponseDto({
    required this.shipmentId,
    required this.status,
    required this.message,
  });

  factory WarehouseDispatchResponseDto.fromJson(Json json) => WarehouseDispatchResponseDto(
        shipmentId: asString(json['shipmentId']),
        status: enumFromApi(DeliveryStatus.values, json['status'], DeliveryStatus.values.first),
        message: asString(json['message']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String shipmentId;
  /// Ej.: `WITH_CARRIER`.
  final DeliveryStatus status;
  /// Ej.: `Envío despachado al transporte`.
  final String message;

  Json toJson() => {
        'shipmentId': shipmentId,
        'status': status.api,
        'message': message,
      };
}

class WarehouseEntity {
  const WarehouseEntity({
    required this.id,
    required this.code,
    required this.name,
    required this.department,
    required this.city,
    required this.zone,
    required this.address,
    required this.lat,
    required this.lng,
    this.phone,
    required this.isActive,
    required this.routeWindowStart,
    required this.routeCutoff,
    required this.deliveryWindowStart,
    required this.deliveryWindowEnd,
    required this.workDays,
    required this.maxStopsPerRun,
    required this.maxPackagesPerRun,
    this.lastAutoRoutedOn,
    this.lastAutoDeliveryRoutedOn,
    required this.createdAt,
    required this.updatedAt,
  });

  factory WarehouseEntity.fromJson(Json json) => WarehouseEntity(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
        department: enumFromApi(BolivianDepartment.values, json['department'], BolivianDepartment.values.first),
        city: asString(json['city']),
        zone: asString(json['zone']),
        address: asString(json['address']),
        lat: asDouble(json['lat']),
        lng: asDouble(json['lng']),
        phone: asStringOrNull(json['phone']),
        isActive: asBool(json['isActive']),
        routeWindowStart: asString(json['routeWindowStart']),
        routeCutoff: asString(json['routeCutoff']),
        deliveryWindowStart: asString(json['deliveryWindowStart']),
        deliveryWindowEnd: asString(json['deliveryWindowEnd']),
        workDays: [for (final e in _list(json['workDays'])) asInt(e)],
        maxStopsPerRun: asInt(json['maxStopsPerRun']),
        maxPackagesPerRun: asInt(json['maxPackagesPerRun']),
        lastAutoRoutedOn: asDate(json['lastAutoRoutedOn']),
        lastAutoDeliveryRoutedOn: asDate(json['lastAutoDeliveryRoutedOn']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Código corto: va en el código de estante. Ej.: `LPZ`.
  final String code;
  /// Ej.: `Depósito La Paz`.
  final String name;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Ej.: `La Paz`.
  final String city;
  /// Área de reparto que atiende. Ej.: `LA_PAZ:la paz el alto`.
  final String zone;
  /// Ej.: `Av. 6 de Agosto 2000`.
  final String address;
  /// Decimal(9,6) serializado como string (Decimal: llega como string.) Ej.: `-16.510300`.
  final double lat;
  /// Decimal(9,6) serializado como string (Decimal: llega como string.) Ej.: `-68.126700`.
  final double lng;
  final String? phone;
  /// Ej.: `True`.
  final bool isActive;
  /// Inicio del recojo (mañana), hora de Bolivia. Ej.: `08:00`.
  final String routeWindowStart;
  /// Corte del recojo: a esta hora se genera la última ronda. Ej.: `13:00`.
  final String routeCutoff;
  /// Inicio del reparto (tarde): se generan solas las rutas de entrega. Ej.: `14:00`.
  final String deliveryWindowStart;
  /// Ej.: `19:00`.
  final String deliveryWindowEnd;
  /// 1 = lunes … 7 = domingo
  final List<int> workDays;
  /// Ej.: `10`.
  final int maxStopsPerRun;
  /// Ej.: `30`.
  final int maxPackagesPerRun;
  final DateTime? lastAutoRoutedOn;
  final DateTime? lastAutoDeliveryRoutedOn;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'department': department.api,
        'city': city,
        'zone': zone,
        'address': address,
        'lat': _money(lat),
        'lng': _money(lng),
        'phone': phone,
        'isActive': isActive,
        'routeWindowStart': routeWindowStart,
        'routeCutoff': routeCutoff,
        'deliveryWindowStart': deliveryWindowStart,
        'deliveryWindowEnd': deliveryWindowEnd,
        'workDays': workDays,
        'maxStopsPerRun': maxStopsPerRun,
        'maxPackagesPerRun': maxPackagesPerRun,
        'lastAutoRoutedOn': _dateOut(lastAutoRoutedOn),
        'lastAutoDeliveryRoutedOn': _dateOut(lastAutoDeliveryRoutedOn),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class WarehouseInventoryDto {
  const WarehouseInventoryDto({
    required this.warehouse,
    required this.zones,
    required this.shipments,
    required this.packages,
  });

  factory WarehouseInventoryDto.fromJson(Json json) => WarehouseInventoryDto(
        warehouse: WarehouseRefDto.fromJson(asJson(json['warehouse'])),
        zones: [for (final e in asJsonList(json['zones'])) InventoryZoneDto.fromJson(e)],
        shipments: [for (final e in asJsonList(json['shipments'])) InventoryEntryDto.fromJson(e)],
        packages: asInt(json['packages']),
      );

  final WarehouseRefDto warehouse;
  /// Resumen por zona/color, ordenado por nombre
  final List<InventoryZoneDto> zones;
  /// Un elemento por envío, con sus paquetes y su estante
  final List<InventoryEntryDto> shipments;
  /// Total de paquetes en el depósito. Ej.: `9`.
  final int packages;

  Json toJson() => {
        'warehouse': warehouse.toJson(),
        'zones': [for (final e in zones) e.toJson()],
        'shipments': [for (final e in shipments) e.toJson()],
        'packages': packages,
      };
}

class WarehouseReceiveResponseDto {
  const WarehouseReceiveResponseDto({
    required this.orderId,
    required this.shipmentId,
    required this.shelfCode,
    this.zone,
    required this.deliveryStatus,
    required this.shipmentConsolidated,
    required this.message,
  });

  factory WarehouseReceiveResponseDto.fromJson(Json json) => WarehouseReceiveResponseDto(
        orderId: asString(json['orderId']),
        shipmentId: asString(json['shipmentId']),
        shelfCode: asString(json['shelfCode']),
        zone: json['zone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['zone'])) : null,
        deliveryStatus: enumFromApi(DeliveryStatus.values, json['deliveryStatus'], DeliveryStatus.values.first),
        shipmentConsolidated: asBool(json['shipmentConsolidated']),
        message: asString(json['message']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String orderId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String shipmentId;
  /// Estante: CODIGO_DEPOSITO-CODIGO_ZONA-XXXXXX. Ej.: `LPZ-SOP-1A2B3C`.
  final String shelfCode;
  /// Zona de entrega (color para separar el paquete)
  final DeliveryZoneViewEntity? zone;
  /// Ej.: `AT_WAREHOUSE`.
  final DeliveryStatus deliveryStatus;
  /// true = llegaron todos los paquetes del envío. Ej.: `False`.
  final bool shipmentConsolidated;
  /// Ej.: `Paquete recibido. Guárdalo en el estante LPZ-SOP-1A2B3C`.
  final String message;

  Json toJson() => {
        'orderId': orderId,
        'shipmentId': shipmentId,
        'shelfCode': shelfCode,
        'zone': zone?.toJson(),
        'deliveryStatus': deliveryStatus.api,
        'shipmentConsolidated': shipmentConsolidated,
        'message': message,
      };
}

class WarehouseRefDto {
  const WarehouseRefDto({
    required this.id,
    required this.code,
    required this.name,
  });

  factory WarehouseRefDto.fromJson(Json json) => WarehouseRefDto(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `LPZ`.
  final String code;
  /// Ej.: `Depósito La Paz`.
  final String name;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
      };
}

class WarehouseStaffDto {
  const WarehouseStaffDto({
    required this.id,
    this.isActive,
    required this.user,
  });

  factory WarehouseStaffDto.fromJson(Json json) => WarehouseStaffDto(
        id: asString(json['id']),
        isActive: _boolN(json['isActive']),
        user: WarehouseStaffUserDto.fromJson(asJson(json['user'])),
      );

  /// WarehouseStaff.id (para quitarlo) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Solo en el detalle (el listado trae solo los activos) Ej.: `True`.
  final bool? isActive;
  final WarehouseStaffUserDto user;

  Json toJson() => {
        'id': id,
        'isActive': isActive,
        'user': user.toJson(),
      };
}

class WarehouseStaffUserDto {
  const WarehouseStaffUserDto({
    required this.id,
    required this.email,
    this.displayName,
    this.phone,
  });

  factory WarehouseStaffUserDto.fromJson(Json json) => WarehouseStaffUserDto(
        id: asString(json['id']),
        email: asString(json['email']),
        displayName: asStringOrNull(json['displayName']),
        phone: asStringOrNull(json['phone']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `deposito@jota.test`.
  final String email;
  /// Ej.: `Operador Depósito`.
  final String? displayName;
  /// Solo en el detalle. Ej.: `70000000`.
  final String? phone;

  Json toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'phone': phone,
      };
}

class WarehouseWithStaffDto {
  const WarehouseWithStaffDto({
    required this.id,
    required this.code,
    required this.name,
    required this.department,
    required this.city,
    required this.zone,
    required this.address,
    required this.lat,
    required this.lng,
    this.phone,
    required this.isActive,
    required this.routeWindowStart,
    required this.routeCutoff,
    required this.deliveryWindowStart,
    required this.deliveryWindowEnd,
    required this.workDays,
    required this.maxStopsPerRun,
    required this.maxPackagesPerRun,
    this.lastAutoRoutedOn,
    this.lastAutoDeliveryRoutedOn,
    required this.createdAt,
    required this.updatedAt,
    required this.staff,
  });

  factory WarehouseWithStaffDto.fromJson(Json json) => WarehouseWithStaffDto(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
        department: enumFromApi(BolivianDepartment.values, json['department'], BolivianDepartment.values.first),
        city: asString(json['city']),
        zone: asString(json['zone']),
        address: asString(json['address']),
        lat: asDouble(json['lat']),
        lng: asDouble(json['lng']),
        phone: asStringOrNull(json['phone']),
        isActive: asBool(json['isActive']),
        routeWindowStart: asString(json['routeWindowStart']),
        routeCutoff: asString(json['routeCutoff']),
        deliveryWindowStart: asString(json['deliveryWindowStart']),
        deliveryWindowEnd: asString(json['deliveryWindowEnd']),
        workDays: [for (final e in _list(json['workDays'])) asInt(e)],
        maxStopsPerRun: asInt(json['maxStopsPerRun']),
        maxPackagesPerRun: asInt(json['maxPackagesPerRun']),
        lastAutoRoutedOn: asDate(json['lastAutoRoutedOn']),
        lastAutoDeliveryRoutedOn: asDate(json['lastAutoDeliveryRoutedOn']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        staff: [for (final e in asJsonList(json['staff'])) WarehouseStaffDto.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Código corto: va en el código de estante. Ej.: `LPZ`.
  final String code;
  /// Ej.: `Depósito La Paz`.
  final String name;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Ej.: `La Paz`.
  final String city;
  /// Área de reparto que atiende. Ej.: `LA_PAZ:la paz el alto`.
  final String zone;
  /// Ej.: `Av. 6 de Agosto 2000`.
  final String address;
  /// Decimal(9,6) serializado como string (Decimal: llega como string.) Ej.: `-16.510300`.
  final double lat;
  /// Decimal(9,6) serializado como string (Decimal: llega como string.) Ej.: `-68.126700`.
  final double lng;
  final String? phone;
  /// Ej.: `True`.
  final bool isActive;
  /// Inicio del recojo (mañana), hora de Bolivia. Ej.: `08:00`.
  final String routeWindowStart;
  /// Corte del recojo: a esta hora se genera la última ronda. Ej.: `13:00`.
  final String routeCutoff;
  /// Inicio del reparto (tarde): se generan solas las rutas de entrega. Ej.: `14:00`.
  final String deliveryWindowStart;
  /// Ej.: `19:00`.
  final String deliveryWindowEnd;
  /// 1 = lunes … 7 = domingo
  final List<int> workDays;
  /// Ej.: `10`.
  final int maxStopsPerRun;
  /// Ej.: `30`.
  final int maxPackagesPerRun;
  final DateTime? lastAutoRoutedOn;
  final DateTime? lastAutoDeliveryRoutedOn;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  final List<WarehouseStaffDto> staff;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'department': department.api,
        'city': city,
        'zone': zone,
        'address': address,
        'lat': _money(lat),
        'lng': _money(lng),
        'phone': phone,
        'isActive': isActive,
        'routeWindowStart': routeWindowStart,
        'routeCutoff': routeCutoff,
        'deliveryWindowStart': deliveryWindowStart,
        'deliveryWindowEnd': deliveryWindowEnd,
        'workDays': workDays,
        'maxStopsPerRun': maxStopsPerRun,
        'maxPackagesPerRun': maxPackagesPerRun,
        'lastAutoRoutedOn': _dateOut(lastAutoRoutedOn),
        'lastAutoDeliveryRoutedOn': _dateOut(lastAutoDeliveryRoutedOn),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'staff': [for (final e in staff) e.toJson()],
      };
}

class ZoneUsageCountDto {
  const ZoneUsageCountDto({
    required this.addresses,
    required this.stores,
  });

  factory ZoneUsageCountDto.fromJson(Json json) => ZoneUsageCountDto(
        addresses: asInt(json['addresses']),
        stores: asInt(json['stores']),
      );

  /// Direcciones de compradores que usan la zona. Ej.: `12`.
  final int addresses;
  /// Tiendas que recogen en la zona. Ej.: `3`.
  final int stores;

  Json toJson() => {
        'addresses': addresses,
        'stores': stores,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class AddWarehouseStaffDto {
  const AddWarehouseStaffDto({
    this.userId,
    this.email,
    this.phone,
    this.password,
    this.displayName,
  });

  /// Usuario existente. Si no se envía, se crea uno con email/phone/password.
  final String? userId;
  /// Ej.: `operador@jota.bo`.
  final String? email;
  /// Ej.: `+59171111111`.
  final String? phone;
  /// Ej.: `Clave123!`.
  final String? password;
  /// Ej.: `Juan (depósito)`.
  final String? displayName;

  Json toJson() => {
        if (userId != null) 'userId': userId,
        if (email != null) 'email': email,
        if (phone != null) 'phone': phone,
        if (password != null) 'password': password,
        if (displayName != null) 'displayName': displayName,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateDeliveryZoneDto {
  const CreateDeliveryZoneDto({
    required this.department,
    required this.city,
    required this.name,
    required this.code,
    required this.color,
    this.sortOrder,
  });

  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Ej.: `La Paz`.
  final String city;
  /// Nombre que ven el comprador y la tienda al elegir su zona. Ej.: `Sopocachi`.
  final String name;
  /// Código corto (1-6 letras/números) que se imprime en la etiqueta. Ej.: `SOP`.
  final String code;
  /// Color de la zona (#RRGGBB): etiqueta QR, estantes y mapa. Único entre las zonas activas del área. Ej.: `#E53935`.
  final String color;
  /// Orden en la lista. Ej.: `10`.
  final int? sortOrder;

  Json toJson() => {
        'department': department.api,
        'city': city,
        'name': name,
        'code': code,
        'color': color,
        if (sortOrder != null) 'sortOrder': sortOrder,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateWarehouseDto {
  const CreateWarehouseDto({
    required this.code,
    required this.name,
    required this.department,
    required this.city,
    required this.address,
    required this.lat,
    required this.lng,
    this.phone,
    this.routeWindowStart,
    this.routeCutoff,
    this.deliveryWindowStart,
    this.deliveryWindowEnd,
    this.workDays,
    this.maxStopsPerRun,
    this.maxPackagesPerRun,
  });

  /// Código corto (2-8 letras/números), va en el código de estante. Ej.: `LPZ`.
  final String code;
  /// Ej.: `Depósito La Paz`.
  final String name;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Ej.: `La Paz`.
  final String city;
  /// Ej.: `Av. 6 de Agosto #123`.
  final String address;
  /// Ej.: `-16.5103`.
  final double lat;
  /// Ej.: `-68.1253`.
  final double lng;
  /// Ej.: `+59170000000`.
  final String? phone;
  /// RECOJO (mañana): desde qué hora se generan rutas de recojo (hora de Bolivia) Ej.: `08:00`.
  final String? routeWindowStart;
  /// RECOJO: corte de la mañana. A esta hora se genera la última ronda de recojo; lo listo después sale el próximo día hábil. Ej.: `13:00`.
  final String? routeCutoff;
  /// REPARTO (tarde): inicio. A esta hora se generan solas las rutas de entrega. Ej.: `14:00`.
  final String? deliveryWindowStart;
  /// REPARTO: fin de la tarde (no se generan rutas de entrega después) Ej.: `19:00`.
  final String? deliveryWindowEnd;
  /// Días hábiles: 1 = lunes … 7 = domingo
  final List<String>? workDays;
  /// Paradas máximas por ruta (con Mapbox v1 el tope es 11) Ej.: `10`.
  final int? maxStopsPerRun;
  /// Paquetes máximos por ruta. Ej.: `30`.
  final int? maxPackagesPerRun;

  Json toJson() => {
        'code': code,
        'name': name,
        'department': department.api,
        'city': city,
        'address': address,
        'lat': lat,
        'lng': lng,
        if (phone != null) 'phone': phone,
        if (routeWindowStart != null) 'routeWindowStart': routeWindowStart,
        if (routeCutoff != null) 'routeCutoff': routeCutoff,
        if (deliveryWindowStart != null) 'deliveryWindowStart': deliveryWindowStart,
        if (deliveryWindowEnd != null) 'deliveryWindowEnd': deliveryWindowEnd,
        if (workDays != null) 'workDays': workDays,
        if (maxStopsPerRun != null) 'maxStopsPerRun': maxStopsPerRun,
        if (maxPackagesPerRun != null) 'maxPackagesPerRun': maxPackagesPerRun,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class DispatchFromWarehouseDto {
  const DispatchFromWarehouseDto({
    required this.carrierName,
    this.carrierTrackingCode,
    this.carrierReceiptUrl,
  });

  /// Ej.: `Trans Copacabana`.
  final String carrierName;
  /// Ej.: `GUIA-123`.
  final String? carrierTrackingCode;
  /// Ej.: `https://storage/.../guia.jpg`.
  final String? carrierReceiptUrl;

  Json toJson() => {
        'carrierName': carrierName,
        if (carrierTrackingCode != null) 'carrierTrackingCode': carrierTrackingCode,
        if (carrierReceiptUrl != null) 'carrierReceiptUrl': carrierReceiptUrl,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class FailStopDto {
  const FailStopDto({
    required this.reason,
  });

  /// Ej.: `Tienda cerrada`.
  final String reason;

  Json toJson() => {
        'reason': reason,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class GenerateRunsDto {
  const GenerateRunsDto({
    this.types,
  });

  /// PICKUP solo en la mañana, DELIVERY solo en la tarde. Por defecto: los que estén en horario
  final List<RunType>? types;

  Json toJson() => {
        if (types != null) 'types': [for (final e in types!) e.api],
      };
}

/// Body de request: `toJson` omite los campos nulos.
class LocationBatchDto {
  const LocationBatchDto({
    required this.points,
  });

  /// Hasta 100 puntos (lo acumulado sin señal)
  final List<LocationPointDto> points;

  Json toJson() => {
        'points': [for (final e in points) e.toJson()],
      };
}

/// Body de request: `toJson` omite los campos nulos.
class ReassignRunDto {
  const ReassignRunDto({
    this.riderId,
    this.nullFields = const {},
  });

  /// DeliveryProfile.id (null = liberar la ruta)
  final String? riderId;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `riderId`.
  final Set<String> nullFields;

  Json toJson() => {
        if (riderId != null) 'riderId': riderId else if (nullFields.contains('riderId')) 'riderId': null,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class ReceivePackageDto {
  const ReceivePackageDto({
    required this.orderId,
  });

  /// Recepción manual (sin escanear) por id de orden
  final String orderId;

  Json toJson() => {
        'orderId': orderId,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class ScanDto {
  const ScanDto({
    required this.code,
    this.lat,
    this.lng,
    this.warehouseId,
  });

  /// Contenido del QR escaneado (etiqueta del paquete o QR de entrega del comprador) Ej.: `JP1.k1.AbC...`.
  final String code;
  /// Ej.: `-16.5`.
  final double? lat;
  /// Ej.: `-68.13`.
  final double? lng;
  /// Solo admin: depósito en el que recibe
  final String? warehouseId;

  Json toJson() => {
        'code': code,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (warehouseId != null) 'warehouseId': warehouseId,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateDeliveryZoneDto {
  const UpdateDeliveryZoneDto({
    this.department,
    this.city,
    this.name,
    this.code,
    this.color,
    this.sortOrder,
    this.isActive,
  });

  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `La Paz`.
  final String? city;
  /// Nombre que ven el comprador y la tienda al elegir su zona. Ej.: `Sopocachi`.
  final String? name;
  /// Código corto (1-6 letras/números) que se imprime en la etiqueta. Ej.: `SOP`.
  final String? code;
  /// Color de la zona (#RRGGBB): etiqueta QR, estantes y mapa. Único entre las zonas activas del área. Ej.: `#E53935`.
  final String? color;
  /// Orden en la lista. Ej.: `10`.
  final int? sortOrder;
  /// false = la zona deja de ofrecerse (las direcciones que la usan deben elegir otra)
  final bool? isActive;

  Json toJson() => {
        if (department != null) 'department': department!.api,
        if (city != null) 'city': city,
        if (name != null) 'name': name,
        if (code != null) 'code': code,
        if (color != null) 'color': color,
        if (sortOrder != null) 'sortOrder': sortOrder,
        if (isActive != null) 'isActive': isActive,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateWarehouseDto {
  const UpdateWarehouseDto({
    this.code,
    this.name,
    this.department,
    this.city,
    this.address,
    this.lat,
    this.lng,
    this.phone,
    this.routeWindowStart,
    this.routeCutoff,
    this.deliveryWindowStart,
    this.deliveryWindowEnd,
    this.workDays,
    this.maxStopsPerRun,
    this.maxPackagesPerRun,
    this.isActive,
  });

  /// Código corto (2-8 letras/números), va en el código de estante. Ej.: `LPZ`.
  final String? code;
  /// Ej.: `Depósito La Paz`.
  final String? name;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `La Paz`.
  final String? city;
  /// Ej.: `Av. 6 de Agosto #123`.
  final String? address;
  /// Ej.: `-16.5103`.
  final double? lat;
  /// Ej.: `-68.1253`.
  final double? lng;
  /// Ej.: `+59170000000`.
  final String? phone;
  /// RECOJO (mañana): desde qué hora se generan rutas de recojo (hora de Bolivia) Ej.: `08:00`.
  final String? routeWindowStart;
  /// RECOJO: corte de la mañana. A esta hora se genera la última ronda de recojo; lo listo después sale el próximo día hábil. Ej.: `13:00`.
  final String? routeCutoff;
  /// REPARTO (tarde): inicio. A esta hora se generan solas las rutas de entrega. Ej.: `14:00`.
  final String? deliveryWindowStart;
  /// REPARTO: fin de la tarde (no se generan rutas de entrega después) Ej.: `19:00`.
  final String? deliveryWindowEnd;
  /// Días hábiles: 1 = lunes … 7 = domingo
  final List<String>? workDays;
  /// Paradas máximas por ruta (con Mapbox v1 el tope es 11) Ej.: `10`.
  final int? maxStopsPerRun;
  /// Paquetes máximos por ruta. Ej.: `30`.
  final int? maxPackagesPerRun;
  final bool? isActive;

  Json toJson() => {
        if (code != null) 'code': code,
        if (name != null) 'name': name,
        if (department != null) 'department': department!.api,
        if (city != null) 'city': city,
        if (address != null) 'address': address,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (phone != null) 'phone': phone,
        if (routeWindowStart != null) 'routeWindowStart': routeWindowStart,
        if (routeCutoff != null) 'routeCutoff': routeCutoff,
        if (deliveryWindowStart != null) 'deliveryWindowStart': deliveryWindowStart,
        if (deliveryWindowEnd != null) 'deliveryWindowEnd': deliveryWindowEnd,
        if (workDays != null) 'workDays': workDays,
        if (maxStopsPerRun != null) 'maxStopsPerRun': maxStopsPerRun,
        if (maxPackagesPerRun != null) 'maxPackagesPerRun': maxPackagesPerRun,
        if (isActive != null) 'isActive': isActive,
      };
}
