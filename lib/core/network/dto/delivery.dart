// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Reparto: repartidores, envíos, tarifas.

class AdminRiderDto {
  const AdminRiderDto({
    required this.id,
    required this.userId,
    required this.isVerified,
    required this.isActive,
    this.department,
    this.city,
    this.vehicleType,
    this.licensePlate,
    required this.riderType,
    this.employmentType = EmploymentType.staff,
    required this.createdAt,
    required this.user,
  });

  factory AdminRiderDto.fromJson(Json json) => AdminRiderDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        isVerified: asBool(json['isVerified']),
        isActive: asBool(json['isActive']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
        vehicleType: asStringOrNull(json['vehicleType']),
        licensePlate: asStringOrNull(json['licensePlate']),
        riderType: enumFromApi(RiderType.values, json['riderType'], RiderType.values.first),
        employmentType: enumFromApi(EmploymentType.values, json['employmentType'], EmploymentType.staff),
        createdAt: _date(json['createdAt']),
        user: AdminRiderUserDto.fromJson(asJson(json['user'])),
      );

  /// DeliveryProfile.id (repartidor) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `True`.
  final bool isVerified;
  /// Ej.: `True`.
  final bool isActive;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `La Paz`.
  final String? city;
  /// Ej.: `Moto`.
  final String? vehicleType;
  /// Ej.: `1234ABC`.
  final String? licensePlate;
  /// PRIORITY: toma envíos prioritarios del pool (tienda → comprador). STANDARD: acepta rutas de recojo/entrega del depósito. Ej.: `STANDARD`.
  final RiderType riderType;
  /// 05-11-2026: STAFF (personal propio) o ASSOCIATE (asociado).
  final EmploymentType employmentType;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  final AdminRiderUserDto user;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'isVerified': isVerified,
        'isActive': isActive,
        'department': department?.api,
        'city': city,
        'vehicleType': vehicleType,
        'licensePlate': licensePlate,
        'riderType': riderType.api,
        'employmentType': employmentType.api,
        'createdAt': _dateOut(createdAt),
        'user': user.toJson(),
      };
}

class AdminRiderUserDto {
  const AdminRiderUserDto({
    required this.id,
    required this.email,
    required this.displayName,
    required this.phone,
    required this.status,
  });

  factory AdminRiderUserDto.fromJson(Json json) => AdminRiderUserDto(
        id: asString(json['id']),
        email: asString(json['email']),
        displayName: asString(json['displayName']),
        phone: asString(json['phone']),
        status: enumFromApi(AccountStatus.values, json['status'], AccountStatus.values.first),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `repartidor1@mail.com`.
  final String email;
  /// Ej.: `Carlos Mamani`.
  final String displayName;
  /// Ej.: `70000001`.
  final String phone;
  /// Ej.: `ACTIVE`.
  final AccountStatus status;

  Json toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'phone': phone,
        'status': status.api,
      };
}

class AdminShipmentActionDto {
  const AdminShipmentActionDto({
    required this.id,
    required this.paymentIntentId,
    required this.status,
    required this.isIntercity,
    required this.deliveryType,
    required this.originDepartment,
    required this.originCity,
    required this.destDepartment,
    required this.destCity,
    required this.originZone,
    required this.destZone,
    required this.buyerId,
    this.dropoffZoneId,
    this.dropoffZone,
    this.receptionFrom,
    this.receptionTo,
    this.dropoffReference,
    this.dropoffLat,
    this.dropoffLng,
    required this.dropoffPhone,
    this.pickupDeliveryId,
    this.dropoffDeliveryId,
    this.pickupRider,
    this.dropoffRider,
    this.carrierName,
    this.carrierTrackingCode,
    this.carrierReceiptUrl,
    required this.deliveryFee,
    required this.intercityFee,
    required this.estimatedDays,
    this.originWarehouseId,
    this.destWarehouseId,
    this.estimatedDispatchDate,
    required this.codeAttempts,
    this.assignedAt,
    this.pickedUpAt,
    this.dispatchedAt,
    this.arrivedAt,
    this.deliveredAt,
    this.failedReason,
    this.proofPhotoUrl,
    required this.deliveryFeeRefunded,
    required this.createdAt,
    required this.updatedAt,
    required this.message,
  });

  factory AdminShipmentActionDto.fromJson(Json json) => AdminShipmentActionDto(
        id: asString(json['id']),
        paymentIntentId: asString(json['paymentIntentId']),
        status: enumFromApi(DeliveryStatus.values, json['status'], DeliveryStatus.values.first),
        isIntercity: asBool(json['isIntercity']),
        deliveryType: enumFromApi(DeliveryType.values, json['deliveryType'], DeliveryType.values.first),
        originDepartment: enumFromApi(BolivianDepartment.values, json['originDepartment'], BolivianDepartment.values.first),
        originCity: asString(json['originCity']),
        destDepartment: enumFromApi(BolivianDepartment.values, json['destDepartment'], BolivianDepartment.values.first),
        destCity: asString(json['destCity']),
        originZone: asString(json['originZone']),
        destZone: asString(json['destZone']),
        buyerId: asString(json['buyerId']),
        dropoffZoneId: asStringOrNull(json['dropoffZoneId']),
        dropoffZone: json['dropoffZone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['dropoffZone'])) : null,
        receptionFrom: asStringOrNull(json['receptionFrom']),
        receptionTo: asStringOrNull(json['receptionTo']),
        dropoffReference: asStringOrNull(json['dropoffReference']),
        dropoffLat: _dblN(json['dropoffLat']),
        dropoffLng: _dblN(json['dropoffLng']),
        dropoffPhone: asString(json['dropoffPhone']),
        pickupDeliveryId: asStringOrNull(json['pickupDeliveryId']),
        dropoffDeliveryId: asStringOrNull(json['dropoffDeliveryId']),
        pickupRider: json['pickupRider'] is Map ? RiderContactDto.fromJson(asJson(json['pickupRider'])) : null,
        dropoffRider: json['dropoffRider'] is Map ? RiderContactDto.fromJson(asJson(json['dropoffRider'])) : null,
        carrierName: asStringOrNull(json['carrierName']),
        carrierTrackingCode: asStringOrNull(json['carrierTrackingCode']),
        carrierReceiptUrl: asStringOrNull(json['carrierReceiptUrl']),
        deliveryFee: asDouble(json['deliveryFee']),
        intercityFee: asDouble(json['intercityFee']),
        estimatedDays: asInt(json['estimatedDays']),
        originWarehouseId: asStringOrNull(json['originWarehouseId']),
        destWarehouseId: asStringOrNull(json['destWarehouseId']),
        estimatedDispatchDate: asDay(json['estimatedDispatchDate']),
        codeAttempts: asInt(json['codeAttempts']),
        assignedAt: asDate(json['assignedAt']),
        pickedUpAt: asDate(json['pickedUpAt']),
        dispatchedAt: asDate(json['dispatchedAt']),
        arrivedAt: asDate(json['arrivedAt']),
        deliveredAt: asDate(json['deliveredAt']),
        failedReason: asStringOrNull(json['failedReason']),
        proofPhotoUrl: asStringOrNull(json['proofPhotoUrl']),
        deliveryFeeRefunded: asBool(json['deliveryFeeRefunded']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        message: asString(json['message']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String paymentIntentId;
  /// Ej.: `AWAITING_STORE`.
  final DeliveryStatus status;
  /// true si la tienda está en otra zona de reparto (se suma envío + delivery extra) Ej.: `False`.
  final bool isIntercity;
  /// Delivery elegido en el checkout. PRIORITY = tarifa prioritaria (solo local): sale primero para los repartidores. Ej.: `STANDARD`.
  final DeliveryType deliveryType;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment originDepartment;
  /// Ej.: `La Paz`.
  final String originCity;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment destDepartment;
  /// Ej.: `La Paz`.
  final String destCity;
  /// Zona de reparto de origen (define qué repartidores ven el envío). La Paz y El Alto comparten zona. Ej.: `LA_PAZ:la paz el alto`.
  final String originZone;
  /// Zona de reparto de destino. Ej.: `LA_PAZ:la paz el alto`.
  final String destZone;
  /// BuyerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String buyerId;
  /// Zona de entrega (color en la etiqueta) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? dropoffZoneId;
  final DeliveryZoneViewEntity? dropoffZone;
  /// Horario de recepción del comprador (desde) Ej.: `15:00`.
  final String? receptionFrom;
  /// Horario de recepción del comprador (hasta) Ej.: `18:00`.
  final String? receptionTo;
  /// Ej.: `Edificio azul, piso 3`.
  final String? dropoffReference;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-16.510300`.
  final double? dropoffLat;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-68.126700`.
  final double? dropoffLng;
  /// Ej.: `70000000`.
  final String dropoffPhone;
  final String? pickupDeliveryId;
  final String? dropoffDeliveryId;
  /// Repartidor que recoge en la(s) tienda(s)
  final RiderContactDto? pickupRider;
  /// Repartidor que entrega al comprador (en un envío local es el mismo que recoge)
  final RiderContactDto? dropoffRider;
  final String? carrierName;
  final String? carrierTrackingCode;
  /// Foto del comprobante de la encomienda (interciudad)
  final String? carrierReceiptUrl;
  /// Costo de delivery cobrado: tarifa normal o prioritaria según deliveryType (Decimal: llega como string.) Ej.: `15`.
  final double deliveryFee;
  /// Interciudad: envío + delivery extra (Decimal: llega como string.) Ej.: `0`.
  final double intercityFee;
  /// Días estimados del transporte interciudad (0 = local) Ej.: `0`.
  final int estimatedDays;
  /// Estándar: depósito de origen (donde se consolida). null en prioritario
  final String? originWarehouseId;
  /// Interciudad: depósito de la ciudad destino
  final String? destWarehouseId;
  /// Estándar: día en que se recoge en la tienda y sale a reparto
  final DateTime? estimatedDispatchDate;
  /// Intentos de PIN usados (máx. 5) Ej.: `0`.
  final int codeAttempts;
  final DateTime? assignedAt;
  final DateTime? pickedUpAt;
  final DateTime? dispatchedAt;
  final DateTime? arrivedAt;
  final DateTime? deliveredAt;
  final String? failedReason;
  /// Foto de la entrega que subió el repartidor
  final String? proofPhotoUrl;
  /// true si en una disputa se le devolvió al comprador el costo del envío. Ej.: `False`.
  final bool deliveryFeeRefunded;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  /// Ej.: `Repartidor asignado`.
  final String message;

  Json toJson() => {
        'id': id,
        'paymentIntentId': paymentIntentId,
        'status': status.api,
        'isIntercity': isIntercity,
        'deliveryType': deliveryType.api,
        'originDepartment': originDepartment.api,
        'originCity': originCity,
        'destDepartment': destDepartment.api,
        'destCity': destCity,
        'originZone': originZone,
        'destZone': destZone,
        'buyerId': buyerId,
        'dropoffZoneId': dropoffZoneId,
        'dropoffZone': dropoffZone?.toJson(),
        'receptionFrom': receptionFrom,
        'receptionTo': receptionTo,
        'dropoffReference': dropoffReference,
        'dropoffLat': _money(dropoffLat),
        'dropoffLng': _money(dropoffLng),
        'dropoffPhone': dropoffPhone,
        'pickupDeliveryId': pickupDeliveryId,
        'dropoffDeliveryId': dropoffDeliveryId,
        'pickupRider': pickupRider?.toJson(),
        'dropoffRider': dropoffRider?.toJson(),
        'carrierName': carrierName,
        'carrierTrackingCode': carrierTrackingCode,
        'carrierReceiptUrl': carrierReceiptUrl,
        'deliveryFee': _money(deliveryFee),
        'intercityFee': _money(intercityFee),
        'estimatedDays': estimatedDays,
        'originWarehouseId': originWarehouseId,
        'destWarehouseId': destWarehouseId,
        'estimatedDispatchDate': _dateOut(estimatedDispatchDate),
        'codeAttempts': codeAttempts,
        'assignedAt': _dateOut(assignedAt),
        'pickedUpAt': _dateOut(pickedUpAt),
        'dispatchedAt': _dateOut(dispatchedAt),
        'arrivedAt': _dateOut(arrivedAt),
        'deliveredAt': _dateOut(deliveredAt),
        'failedReason': failedReason,
        'proofPhotoUrl': proofPhotoUrl,
        'deliveryFeeRefunded': deliveryFeeRefunded,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'message': message,
      };
}

class AdminShipmentListDto {
  const AdminShipmentListDto({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory AdminShipmentListDto.fromJson(Json json) => AdminShipmentListDto(
        data: [for (final e in asJsonList(json['data'])) RiderShipmentDto.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<RiderShipmentDto> data;
  /// Ej.: `37`.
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

class DeliverShipmentResponseDto {
  const DeliverShipmentResponseDto({
    required this.message,
    required this.shipment,
    required this.confirmationDeadline,
  });

  factory DeliverShipmentResponseDto.fromJson(Json json) => DeliverShipmentResponseDto(
        message: asString(json['message']),
        shipment: RiderShipmentDto.fromJson(asJson(json['shipment'])),
        confirmationDeadline: _date(json['confirmationDeadline']),
      );

  /// Ej.: `Entrega confirmada`.
  final String message;
  final RiderShipmentDto shipment;
  /// Hasta cuándo el comprador puede reclamar; después se libera el pago. Ej.: `2026-10-01T14:00:00.000Z`.
  final DateTime confirmationDeadline;

  Json toJson() => {
        'message': message,
        'shipment': shipment.toJson(),
        'confirmationDeadline': _dateOut(confirmationDeadline),
      };
}

class DeliveryRateEntity {
  const DeliveryRateEntity({
    required this.id,
    this.department,
    this.city,
    required this.fee,
    this.priorityFee,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DeliveryRateEntity.fromJson(Json json) => DeliveryRateEntity(
        id: asString(json['id']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
        fee: asDouble(json['fee']),
        priorityFee: _dblN(json['priorityFee']),
        isActive: asBool(json['isActive']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// null = tarifa general. Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// null = todo el departamento. Ej.: `La Paz`.
  final String? city;
  /// Costo fijo del delivery (Bs) (Decimal: llega como string.) Ej.: `15`.
  final double fee;
  /// Tarifa del delivery prioritario (Bs, Decimal como string). null = sin prioritario en esta tarifa (Decimal: llega como string.) Ej.: `25`.
  final double? priorityFee;
  /// Ej.: `True`.
  final bool isActive;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'department': department?.api,
        'city': city,
        'fee': _money(fee),
        'priorityFee': _money(priorityFee),
        'isActive': isActive,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class DeliveryReportByTypeDto {
  const DeliveryReportByTypeDto({
    required this.standard,
    required this.priority,
  });

  factory DeliveryReportByTypeDto.fromJson(Json json) => DeliveryReportByTypeDto(
        standard: DeliveryReportTypeTotalsDto.fromJson(asJson(json['STANDARD'])),
        priority: DeliveryReportTypeTotalsDto.fromJson(asJson(json['PRIORITY'])),
      );

  final DeliveryReportTypeTotalsDto standard;
  final DeliveryReportTypeTotalsDto priority;

  Json toJson() => {
        'STANDARD': standard.toJson(),
        'PRIORITY': priority.toJson(),
      };
}

class DeliveryReportDto {
  const DeliveryReportDto({
    required this.from,
    required this.to,
    required this.totalShipments,
    required this.totalFees,
    required this.byDeliveryType,
    required this.items,
  });

  factory DeliveryReportDto.fromJson(Json json) => DeliveryReportDto(
        from: _date(json['from']),
        to: _date(json['to']),
        totalShipments: asInt(json['totalShipments']),
        totalFees: asDouble(json['totalFees']),
        byDeliveryType: DeliveryReportByTypeDto.fromJson(asJson(json['byDeliveryType'])),
        items: [for (final e in asJsonList(json['items'])) DeliveryReportItemDto.fromJson(e)],
      );

  /// Ej.: `2026-10-01T00:00:00.000Z`.
  final DateTime from;
  /// Ej.: `2026-10-31T23:59:59.999Z`.
  final DateTime to;
  /// Ej.: `40`.
  final int totalShipments;
  /// Total cobrado por delivery en el rango (cada envío una vez) (Decimal: llega como string.) Ej.: `600`.
  final double totalFees;
  /// Envíos y cobros separados por delivery normal y prioritario
  final DeliveryReportByTypeDto byDeliveryType;
  /// Un ítem por repartidor, más entregas primero
  final List<DeliveryReportItemDto> items;

  Json toJson() => {
        'from': _dateOut(from),
        'to': _dateOut(to),
        'totalShipments': totalShipments,
        'totalFees': _money(totalFees),
        'byDeliveryType': byDeliveryType.toJson(),
        'items': [for (final e in items) e.toJson()],
      };
}

class DeliveryReportItemDto {
  const DeliveryReportItemDto({
    required this.deliveryProfileId,
    this.rider,
    required this.deliveries,
    required this.pickups,
    required this.dropoffs,
    required this.shipments,
    required this.collectedFees,
    required this.priorityDeliveries,
    required this.priorityFees,
  });

  factory DeliveryReportItemDto.fromJson(Json json) => DeliveryReportItemDto(
        deliveryProfileId: asString(json['deliveryProfileId']),
        rider: json['rider'] is Map ? AdminRiderDto.fromJson(asJson(json['rider'])) : null,
        deliveries: asInt(json['deliveries']),
        pickups: asInt(json['pickups']),
        dropoffs: asInt(json['dropoffs']),
        shipments: asStringList(json['shipments']),
        collectedFees: asDouble(json['collectedFees']),
        priorityDeliveries: asInt(json['priorityDeliveries']),
        priorityFees: asDouble(json['priorityFees']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String deliveryProfileId;
  final AdminRiderDto? rider;
  /// Envíos distintos en los que participó. Ej.: `12`.
  final int deliveries;
  /// Recojos en tienda. Ej.: `10`.
  final int pickups;
  /// Entregas al comprador. Ej.: `12`.
  final int dropoffs;
  final List<String> shipments;
  /// Suma de delivery + interciudad de sus envíos (Decimal como string) (Decimal: llega como string.) Ej.: `180`.
  final double collectedFees;
  /// De sus envíos, cuántos fueron con delivery prioritario. Ej.: `3`.
  final int priorityDeliveries;
  /// Lo cobrado por delivery prioritario en sus envíos (Decimal: llega como string.) Ej.: `75`.
  final double priorityFees;

  Json toJson() => {
        'deliveryProfileId': deliveryProfileId,
        'rider': rider?.toJson(),
        'deliveries': deliveries,
        'pickups': pickups,
        'dropoffs': dropoffs,
        'shipments': shipments,
        'collectedFees': _money(collectedFees),
        'priorityDeliveries': priorityDeliveries,
        'priorityFees': _money(priorityFees),
      };
}

class DeliveryReportTypeTotalsDto {
  const DeliveryReportTypeTotalsDto({
    required this.shipments,
    required this.fees,
  });

  factory DeliveryReportTypeTotalsDto.fromJson(Json json) => DeliveryReportTypeTotalsDto(
        shipments: asInt(json['shipments']),
        fees: asDouble(json['fees']),
      );

  /// Ej.: `30`.
  final int shipments;
  /// delivery + interciudad cobrado (Decimal: llega como string.) Ej.: `450`.
  final double fees;

  Json toJson() => {
        'shipments': shipments,
        'fees': _money(fees),
      };
}

class IntercityRateEntity {
  const IntercityRateEntity({
    required this.id,
    required this.originDepartment,
    required this.destDepartment,
    required this.shippingFee,
    required this.extraDeliveryFee,
    required this.estimatedDays,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory IntercityRateEntity.fromJson(Json json) => IntercityRateEntity(
        id: asString(json['id']),
        originDepartment: enumFromApi(BolivianDepartment.values, json['originDepartment'], BolivianDepartment.values.first),
        destDepartment: enumFromApi(BolivianDepartment.values, json['destDepartment'], BolivianDepartment.values.first),
        shippingFee: asDouble(json['shippingFee']),
        extraDeliveryFee: asDouble(json['extraDeliveryFee']),
        estimatedDays: asInt(json['estimatedDays']),
        isActive: asBool(json['isActive']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment originDepartment;
  /// Ej.: `SANTA_CRUZ`.
  final BolivianDepartment destDepartment;
  /// Transporte entre ciudades (Bs) (Decimal: llega como string.) Ej.: `25`.
  final double shippingFee;
  /// Delivery extra en destino (Bs) (Decimal: llega como string.) Ej.: `10`.
  final double extraDeliveryFee;
  /// Ej.: `2`.
  final int estimatedDays;
  /// Ej.: `True`.
  final bool isActive;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'originDepartment': originDepartment.api,
        'destDepartment': destDepartment.api,
        'shippingFee': _money(shippingFee),
        'extraDeliveryFee': _money(extraDeliveryFee),
        'estimatedDays': estimatedDays,
        'isActive': isActive,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class RiderEarningsDto {
  const RiderEarningsDto({
    required this.deliveries,
    required this.pickups,
    required this.dropoffs,
    required this.pickupStops,
    required this.priorityDeliveries,
    required this.fees,
    required this.priorityFees,
    required this.failed,
    required this.from,
    required this.to,
    required this.groupBy,
    required this.timezone,
    required this.currency,
    required this.riderType,
    required this.paidOutsideApp,
    required this.items,
  });

  factory RiderEarningsDto.fromJson(Json json) => RiderEarningsDto(
        deliveries: asInt(json['deliveries']),
        pickups: asInt(json['pickups']),
        dropoffs: asInt(json['dropoffs']),
        pickupStops: asInt(json['pickupStops']),
        priorityDeliveries: asInt(json['priorityDeliveries']),
        fees: asDouble(json['fees']),
        priorityFees: asDouble(json['priorityFees']),
        failed: asInt(json['failed']),
        from: _date(json['from']),
        to: _date(json['to']),
        groupBy: asString(json['groupBy']),
        timezone: asString(json['timezone']),
        currency: asString(json['currency']),
        riderType: enumFromApi(RiderType.values, json['riderType'], RiderType.values.first),
        paidOutsideApp: asBool(json['paidOutsideApp']),
        items: [for (final e in asJsonList(json['items'])) RiderEarningsItemDto.fromJson(e)],
      );

  /// Envíos entregados en los que participé (recojo y/o entrega) Ej.: `12`.
  final int deliveries;
  /// De esos envíos, recojos hechos por mí (prioritario o directo) Ej.: `3`.
  final int pickups;
  /// Entregas al comprador hechas por mí. Ej.: `12`.
  final int dropoffs;
  /// Recojos en tiendas de mis rutas estándar (el paquete va al depósito) Ej.: `20`.
  final int pickupStops;
  /// Ej.: `2`.
  final int priorityDeliveries;
  /// Delivery (+ interciudad) cobrado al comprador en esos envíos. Referencia: el pago al repartidor es fuera de la app (Decimal: llega como string.) Ej.: `180`.
  final double fees;
  /// Parte de `fees` por delivery prioritario (Decimal: llega como string.) Ej.: `50`.
  final double priorityFees;
  /// Entregas fallidas que registré. Ej.: `1`.
  final int failed;
  /// Ej.: `2026-09-15T04:00:00.000Z`.
  final DateTime from;
  /// Ej.: `2026-10-15T18:00:00.000Z`.
  final DateTime to;
  /// Ej.: `day`.
  final String groupBy;
  /// Ej.: `America/La_Paz`.
  final String timezone;
  /// Ej.: `BOB`.
  final String currency;
  /// Ej.: `STANDARD`.
  final RiderType riderType;
  /// El pago al repartidor se hace fuera de la app (no hay saldo ni liquidación en el back) Ej.: `True`.
  final bool paidOutsideApp;
  /// Solo períodos con actividad, del más antiguo al más reciente
  final List<RiderEarningsItemDto> items;

  Json toJson() => {
        'deliveries': deliveries,
        'pickups': pickups,
        'dropoffs': dropoffs,
        'pickupStops': pickupStops,
        'priorityDeliveries': priorityDeliveries,
        'fees': _money(fees),
        'priorityFees': _money(priorityFees),
        'failed': failed,
        'from': _dateOut(from),
        'to': _dateOut(to),
        'groupBy': groupBy,
        'timezone': timezone,
        'currency': currency,
        'riderType': riderType.api,
        'paidOutsideApp': paidOutsideApp,
        'items': [for (final e in items) e.toJson()],
      };
}

class RiderEarningsItemDto {
  const RiderEarningsItemDto({
    required this.deliveries,
    required this.pickups,
    required this.dropoffs,
    required this.pickupStops,
    required this.priorityDeliveries,
    required this.fees,
    required this.priorityFees,
    required this.failed,
    required this.period,
  });

  factory RiderEarningsItemDto.fromJson(Json json) => RiderEarningsItemDto(
        deliveries: asInt(json['deliveries']),
        pickups: asInt(json['pickups']),
        dropoffs: asInt(json['dropoffs']),
        pickupStops: asInt(json['pickupStops']),
        priorityDeliveries: asInt(json['priorityDeliveries']),
        fees: asDouble(json['fees']),
        priorityFees: asDouble(json['priorityFees']),
        failed: asInt(json['failed']),
        period: asString(json['period']),
      );

  /// Envíos entregados en los que participé (recojo y/o entrega) Ej.: `12`.
  final int deliveries;
  /// De esos envíos, recojos hechos por mí (prioritario o directo) Ej.: `3`.
  final int pickups;
  /// Entregas al comprador hechas por mí. Ej.: `12`.
  final int dropoffs;
  /// Recojos en tiendas de mis rutas estándar (el paquete va al depósito) Ej.: `20`.
  final int pickupStops;
  /// Ej.: `2`.
  final int priorityDeliveries;
  /// Delivery (+ interciudad) cobrado al comprador en esos envíos. Referencia: el pago al repartidor es fuera de la app (Decimal: llega como string.) Ej.: `180`.
  final double fees;
  /// Parte de `fees` por delivery prioritario (Decimal: llega como string.) Ej.: `50`.
  final double priorityFees;
  /// Entregas fallidas que registré. Ej.: `1`.
  final int failed;
  /// Día, o lunes de la semana (groupBy=week), en hora de Bolivia. Ej.: `2026-10-13`.
  final String period;

  Json toJson() => {
        'deliveries': deliveries,
        'pickups': pickups,
        'dropoffs': dropoffs,
        'pickupStops': pickupStops,
        'priorityDeliveries': priorityDeliveries,
        'fees': _money(fees),
        'priorityFees': _money(priorityFees),
        'failed': failed,
        'period': period,
      };
}

class RiderOrderDto {
  const RiderOrderDto({
    required this.id,
    required this.quantity,
    this.size,
    required this.deliveryStatus,
    required this.paymentStatus,
    this.readyAt,
    this.pickedUpAt,
    required this.product,
  });

  factory RiderOrderDto.fromJson(Json json) => RiderOrderDto(
        id: asString(json['id']),
        quantity: asInt(json['quantity']),
        size: asStringOrNull(json['size']),
        deliveryStatus: enumFromApi(DeliveryStatus.values, json['deliveryStatus'], DeliveryStatus.values.first),
        paymentStatus: enumFromApi(PaymentStatus.values, json['paymentStatus'], PaymentStatus.values.first),
        readyAt: asDate(json['readyAt']),
        pickedUpAt: asDate(json['pickedUpAt']),
        product: RiderOrderProductDto.fromJson(asJson(json['product'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `1`.
  final int quantity;
  /// Ej.: `M`.
  final String? size;
  /// Ej.: `READY_FOR_PICKUP`.
  final DeliveryStatus deliveryStatus;
  /// Ej.: `HELD_IN_ESCROW`.
  final PaymentStatus paymentStatus;
  final DateTime? readyAt;
  final DateTime? pickedUpAt;
  final RiderOrderProductDto product;

  Json toJson() => {
        'id': id,
        'quantity': quantity,
        'size': size,
        'deliveryStatus': deliveryStatus.api,
        'paymentStatus': paymentStatus.api,
        'readyAt': _dateOut(readyAt),
        'pickedUpAt': _dateOut(pickedUpAt),
        'product': product.toJson(),
      };
}

class RiderOrderProductDto {
  const RiderOrderProductDto({
    required this.id,
    required this.title,
    required this.imageUrls,
    required this.seller,
  });

  factory RiderOrderProductDto.fromJson(Json json) => RiderOrderProductDto(
        id: asString(json['id']),
        title: asString(json['title']),
        imageUrls: asStringList(json['imageUrls']),
        seller: RiderPickupStoreDto.fromJson(asJson(json['seller'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Polera oversize`.
  final String title;
  final List<String> imageUrls;
  /// Tienda y su ubicación de recojo (zona + pin)
  final RiderPickupStoreDto seller;

  Json toJson() => {
        'id': id,
        'title': title,
        'imageUrls': imageUrls,
        'seller': seller.toJson(),
      };
}

class RiderPickupStoreDto {
  const RiderPickupStoreDto({
    required this.id,
    required this.storeName,
    this.department,
    this.city,
    this.pickupZoneId,
    this.pickupZone,
    this.pickupReference,
    this.pickupLat,
    this.pickupLng,
    this.pickupPhone,
    this.pickupHours,
  });

  factory RiderPickupStoreDto.fromJson(Json json) => RiderPickupStoreDto(
        id: asString(json['id']),
        storeName: asString(json['storeName']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
        pickupZoneId: asStringOrNull(json['pickupZoneId']),
        pickupZone: json['pickupZone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['pickupZone'])) : null,
        pickupReference: asStringOrNull(json['pickupReference']),
        pickupLat: _dblN(json['pickupLat']),
        pickupLng: _dblN(json['pickupLng']),
        pickupPhone: asStringOrNull(json['pickupPhone']),
        pickupHours: asStringOrNull(json['pickupHours']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `La Paz`.
  final String? city;
  /// Zona de recojo (GET /delivery-zones). Con el pin, obligatoria para vender
  final String? pickupZoneId;
  final DeliveryZoneViewEntity? pickupZone;
  final String? pickupReference;
  /// (Decimal: llega como string.) Ej.: `-16.495700`.
  final double? pickupLat;
  /// (Decimal: llega como string.) Ej.: `-68.133600`.
  final double? pickupLng;
  /// Ej.: `70000000`.
  final String? pickupPhone;
  /// Ej.: `Lun a Sáb 9:00–19:00`.
  final String? pickupHours;

  Json toJson() => {
        'id': id,
        'storeName': storeName,
        'department': department?.api,
        'city': city,
        'pickupZoneId': pickupZoneId,
        'pickupZone': pickupZone?.toJson(),
        'pickupReference': pickupReference,
        'pickupLat': _money(pickupLat),
        'pickupLng': _money(pickupLng),
        'pickupPhone': pickupPhone,
        'pickupHours': pickupHours,
      };
}

class RiderShipmentActionDto {
  const RiderShipmentActionDto({
    required this.id,
    required this.paymentIntentId,
    required this.status,
    required this.isIntercity,
    required this.deliveryType,
    required this.originDepartment,
    required this.originCity,
    required this.destDepartment,
    required this.destCity,
    required this.originZone,
    required this.destZone,
    required this.buyerId,
    this.dropoffZoneId,
    this.dropoffZone,
    this.receptionFrom,
    this.receptionTo,
    this.dropoffReference,
    this.dropoffLat,
    this.dropoffLng,
    required this.dropoffPhone,
    this.pickupDeliveryId,
    this.dropoffDeliveryId,
    this.pickupRider,
    this.dropoffRider,
    this.carrierName,
    this.carrierTrackingCode,
    this.carrierReceiptUrl,
    required this.deliveryFee,
    required this.intercityFee,
    required this.estimatedDays,
    this.originWarehouseId,
    this.destWarehouseId,
    this.estimatedDispatchDate,
    required this.codeAttempts,
    this.assignedAt,
    this.pickedUpAt,
    this.dispatchedAt,
    this.arrivedAt,
    this.deliveredAt,
    this.failedReason,
    this.proofPhotoUrl,
    required this.deliveryFeeRefunded,
    required this.createdAt,
    required this.updatedAt,
    this.leg,
    this.buyerName,
    required this.orders,
    required this.message,
    this.shipmentPickedUp,
  });

  factory RiderShipmentActionDto.fromJson(Json json) => RiderShipmentActionDto(
        id: asString(json['id']),
        paymentIntentId: asString(json['paymentIntentId']),
        status: enumFromApi(DeliveryStatus.values, json['status'], DeliveryStatus.values.first),
        isIntercity: asBool(json['isIntercity']),
        deliveryType: enumFromApi(DeliveryType.values, json['deliveryType'], DeliveryType.values.first),
        originDepartment: enumFromApi(BolivianDepartment.values, json['originDepartment'], BolivianDepartment.values.first),
        originCity: asString(json['originCity']),
        destDepartment: enumFromApi(BolivianDepartment.values, json['destDepartment'], BolivianDepartment.values.first),
        destCity: asString(json['destCity']),
        originZone: asString(json['originZone']),
        destZone: asString(json['destZone']),
        buyerId: asString(json['buyerId']),
        dropoffZoneId: asStringOrNull(json['dropoffZoneId']),
        dropoffZone: json['dropoffZone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['dropoffZone'])) : null,
        receptionFrom: asStringOrNull(json['receptionFrom']),
        receptionTo: asStringOrNull(json['receptionTo']),
        dropoffReference: asStringOrNull(json['dropoffReference']),
        dropoffLat: _dblN(json['dropoffLat']),
        dropoffLng: _dblN(json['dropoffLng']),
        dropoffPhone: asString(json['dropoffPhone']),
        pickupDeliveryId: asStringOrNull(json['pickupDeliveryId']),
        dropoffDeliveryId: asStringOrNull(json['dropoffDeliveryId']),
        pickupRider: json['pickupRider'] is Map ? RiderContactDto.fromJson(asJson(json['pickupRider'])) : null,
        dropoffRider: json['dropoffRider'] is Map ? RiderContactDto.fromJson(asJson(json['dropoffRider'])) : null,
        carrierName: asStringOrNull(json['carrierName']),
        carrierTrackingCode: asStringOrNull(json['carrierTrackingCode']),
        carrierReceiptUrl: asStringOrNull(json['carrierReceiptUrl']),
        deliveryFee: asDouble(json['deliveryFee']),
        intercityFee: asDouble(json['intercityFee']),
        estimatedDays: asInt(json['estimatedDays']),
        originWarehouseId: asStringOrNull(json['originWarehouseId']),
        destWarehouseId: asStringOrNull(json['destWarehouseId']),
        estimatedDispatchDate: asDay(json['estimatedDispatchDate']),
        codeAttempts: asInt(json['codeAttempts']),
        assignedAt: asDate(json['assignedAt']),
        pickedUpAt: asDate(json['pickedUpAt']),
        dispatchedAt: asDate(json['dispatchedAt']),
        arrivedAt: asDate(json['arrivedAt']),
        deliveredAt: asDate(json['deliveredAt']),
        failedReason: asStringOrNull(json['failedReason']),
        proofPhotoUrl: asStringOrNull(json['proofPhotoUrl']),
        deliveryFeeRefunded: asBool(json['deliveryFeeRefunded']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        leg: enumFromApiOrNull(ShipmentLeg.values, json['leg']),
        buyerName: asStringOrNull(json['buyerName']),
        orders: [for (final e in asJsonList(json['orders'])) RiderOrderDto.fromJson(e)],
        message: asString(json['message']),
        shipmentPickedUp: _boolN(json['shipmentPickedUp']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String paymentIntentId;
  /// Ej.: `AWAITING_STORE`.
  final DeliveryStatus status;
  /// true si la tienda está en otra zona de reparto (se suma envío + delivery extra) Ej.: `False`.
  final bool isIntercity;
  /// Delivery elegido en el checkout. PRIORITY = tarifa prioritaria (solo local): sale primero para los repartidores. Ej.: `STANDARD`.
  final DeliveryType deliveryType;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment originDepartment;
  /// Ej.: `La Paz`.
  final String originCity;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment destDepartment;
  /// Ej.: `La Paz`.
  final String destCity;
  /// Zona de reparto de origen (define qué repartidores ven el envío). La Paz y El Alto comparten zona. Ej.: `LA_PAZ:la paz el alto`.
  final String originZone;
  /// Zona de reparto de destino. Ej.: `LA_PAZ:la paz el alto`.
  final String destZone;
  /// BuyerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String buyerId;
  /// Zona de entrega (color en la etiqueta) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? dropoffZoneId;
  final DeliveryZoneViewEntity? dropoffZone;
  /// Horario de recepción del comprador (desde) Ej.: `15:00`.
  final String? receptionFrom;
  /// Horario de recepción del comprador (hasta) Ej.: `18:00`.
  final String? receptionTo;
  /// Ej.: `Edificio azul, piso 3`.
  final String? dropoffReference;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-16.510300`.
  final double? dropoffLat;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-68.126700`.
  final double? dropoffLng;
  /// Ej.: `70000000`.
  final String dropoffPhone;
  final String? pickupDeliveryId;
  final String? dropoffDeliveryId;
  /// Repartidor que recoge en la(s) tienda(s)
  final RiderContactDto? pickupRider;
  /// Repartidor que entrega al comprador (en un envío local es el mismo que recoge)
  final RiderContactDto? dropoffRider;
  final String? carrierName;
  final String? carrierTrackingCode;
  /// Foto del comprobante de la encomienda (interciudad)
  final String? carrierReceiptUrl;
  /// Costo de delivery cobrado: tarifa normal o prioritaria según deliveryType (Decimal: llega como string.) Ej.: `15`.
  final double deliveryFee;
  /// Interciudad: envío + delivery extra (Decimal: llega como string.) Ej.: `0`.
  final double intercityFee;
  /// Días estimados del transporte interciudad (0 = local) Ej.: `0`.
  final int estimatedDays;
  /// Estándar: depósito de origen (donde se consolida). null en prioritario
  final String? originWarehouseId;
  /// Interciudad: depósito de la ciudad destino
  final String? destWarehouseId;
  /// Estándar: día en que se recoge en la tienda y sale a reparto
  final DateTime? estimatedDispatchDate;
  /// Intentos de PIN usados (máx. 5) Ej.: `0`.
  final int codeAttempts;
  final DateTime? assignedAt;
  final DateTime? pickedUpAt;
  final DateTime? dispatchedAt;
  final DateTime? arrivedAt;
  final DateTime? deliveredAt;
  final String? failedReason;
  /// Foto de la entrega que subió el repartidor
  final String? proofPhotoUrl;
  /// true si en una disputa se le devolvió al comprador el costo del envío. Ej.: `False`.
  final bool deliveryFeeRefunded;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  /// Solo en el pool: PICKUP = recoger en tiendas; DROPOFF = entregar un interciudad que llegó. null fuera del pool. Ej.: `PICKUP`.
  final ShipmentLeg? leg;
  /// Nombre del comprador (null en el pool) Ej.: `Daniela Rojas`.
  final String? buyerName;
  /// Órdenes pagadas del envío, con la tienda y su ubicación de recojo
  final List<RiderOrderDto> orders;
  /// Ej.: `Envío asignado. Recoge cada pedido en su tienda.`.
  final String message;
  /// Solo en pickup: todas las órdenes del envío ya fueron recogidas. Ej.: `True`.
  final bool? shipmentPickedUp;

  Json toJson() => {
        'id': id,
        'paymentIntentId': paymentIntentId,
        'status': status.api,
        'isIntercity': isIntercity,
        'deliveryType': deliveryType.api,
        'originDepartment': originDepartment.api,
        'originCity': originCity,
        'destDepartment': destDepartment.api,
        'destCity': destCity,
        'originZone': originZone,
        'destZone': destZone,
        'buyerId': buyerId,
        'dropoffZoneId': dropoffZoneId,
        'dropoffZone': dropoffZone?.toJson(),
        'receptionFrom': receptionFrom,
        'receptionTo': receptionTo,
        'dropoffReference': dropoffReference,
        'dropoffLat': _money(dropoffLat),
        'dropoffLng': _money(dropoffLng),
        'dropoffPhone': dropoffPhone,
        'pickupDeliveryId': pickupDeliveryId,
        'dropoffDeliveryId': dropoffDeliveryId,
        'pickupRider': pickupRider?.toJson(),
        'dropoffRider': dropoffRider?.toJson(),
        'carrierName': carrierName,
        'carrierTrackingCode': carrierTrackingCode,
        'carrierReceiptUrl': carrierReceiptUrl,
        'deliveryFee': _money(deliveryFee),
        'intercityFee': _money(intercityFee),
        'estimatedDays': estimatedDays,
        'originWarehouseId': originWarehouseId,
        'destWarehouseId': destWarehouseId,
        'estimatedDispatchDate': _dateOut(estimatedDispatchDate),
        'codeAttempts': codeAttempts,
        'assignedAt': _dateOut(assignedAt),
        'pickedUpAt': _dateOut(pickedUpAt),
        'dispatchedAt': _dateOut(dispatchedAt),
        'arrivedAt': _dateOut(arrivedAt),
        'deliveredAt': _dateOut(deliveredAt),
        'failedReason': failedReason,
        'proofPhotoUrl': proofPhotoUrl,
        'deliveryFeeRefunded': deliveryFeeRefunded,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'leg': leg?.api,
        'buyerName': buyerName,
        'orders': [for (final e in orders) e.toJson()],
        'message': message,
        'shipmentPickedUp': shipmentPickedUp,
      };
}

class RiderShipmentDto {
  const RiderShipmentDto({
    required this.id,
    required this.paymentIntentId,
    required this.status,
    required this.isIntercity,
    required this.deliveryType,
    required this.originDepartment,
    required this.originCity,
    required this.destDepartment,
    required this.destCity,
    required this.originZone,
    required this.destZone,
    required this.buyerId,
    this.dropoffZoneId,
    this.dropoffZone,
    this.receptionFrom,
    this.receptionTo,
    this.dropoffReference,
    this.dropoffLat,
    this.dropoffLng,
    required this.dropoffPhone,
    this.pickupDeliveryId,
    this.dropoffDeliveryId,
    this.pickupRider,
    this.dropoffRider,
    this.carrierName,
    this.carrierTrackingCode,
    this.carrierReceiptUrl,
    required this.deliveryFee,
    required this.intercityFee,
    required this.estimatedDays,
    this.originWarehouseId,
    this.destWarehouseId,
    this.estimatedDispatchDate,
    required this.codeAttempts,
    this.assignedAt,
    this.pickedUpAt,
    this.dispatchedAt,
    this.arrivedAt,
    this.deliveredAt,
    this.failedReason,
    this.proofPhotoUrl,
    required this.deliveryFeeRefunded,
    required this.createdAt,
    required this.updatedAt,
    this.leg,
    this.buyerName,
    required this.orders,
  });

  factory RiderShipmentDto.fromJson(Json json) => RiderShipmentDto(
        id: asString(json['id']),
        paymentIntentId: asString(json['paymentIntentId']),
        status: enumFromApi(DeliveryStatus.values, json['status'], DeliveryStatus.values.first),
        isIntercity: asBool(json['isIntercity']),
        deliveryType: enumFromApi(DeliveryType.values, json['deliveryType'], DeliveryType.values.first),
        originDepartment: enumFromApi(BolivianDepartment.values, json['originDepartment'], BolivianDepartment.values.first),
        originCity: asString(json['originCity']),
        destDepartment: enumFromApi(BolivianDepartment.values, json['destDepartment'], BolivianDepartment.values.first),
        destCity: asString(json['destCity']),
        originZone: asString(json['originZone']),
        destZone: asString(json['destZone']),
        buyerId: asString(json['buyerId']),
        dropoffZoneId: asStringOrNull(json['dropoffZoneId']),
        dropoffZone: json['dropoffZone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['dropoffZone'])) : null,
        receptionFrom: asStringOrNull(json['receptionFrom']),
        receptionTo: asStringOrNull(json['receptionTo']),
        dropoffReference: asStringOrNull(json['dropoffReference']),
        dropoffLat: _dblN(json['dropoffLat']),
        dropoffLng: _dblN(json['dropoffLng']),
        dropoffPhone: asString(json['dropoffPhone']),
        pickupDeliveryId: asStringOrNull(json['pickupDeliveryId']),
        dropoffDeliveryId: asStringOrNull(json['dropoffDeliveryId']),
        pickupRider: json['pickupRider'] is Map ? RiderContactDto.fromJson(asJson(json['pickupRider'])) : null,
        dropoffRider: json['dropoffRider'] is Map ? RiderContactDto.fromJson(asJson(json['dropoffRider'])) : null,
        carrierName: asStringOrNull(json['carrierName']),
        carrierTrackingCode: asStringOrNull(json['carrierTrackingCode']),
        carrierReceiptUrl: asStringOrNull(json['carrierReceiptUrl']),
        deliveryFee: asDouble(json['deliveryFee']),
        intercityFee: asDouble(json['intercityFee']),
        estimatedDays: asInt(json['estimatedDays']),
        originWarehouseId: asStringOrNull(json['originWarehouseId']),
        destWarehouseId: asStringOrNull(json['destWarehouseId']),
        estimatedDispatchDate: asDay(json['estimatedDispatchDate']),
        codeAttempts: asInt(json['codeAttempts']),
        assignedAt: asDate(json['assignedAt']),
        pickedUpAt: asDate(json['pickedUpAt']),
        dispatchedAt: asDate(json['dispatchedAt']),
        arrivedAt: asDate(json['arrivedAt']),
        deliveredAt: asDate(json['deliveredAt']),
        failedReason: asStringOrNull(json['failedReason']),
        proofPhotoUrl: asStringOrNull(json['proofPhotoUrl']),
        deliveryFeeRefunded: asBool(json['deliveryFeeRefunded']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        leg: enumFromApiOrNull(ShipmentLeg.values, json['leg']),
        buyerName: asStringOrNull(json['buyerName']),
        orders: [for (final e in asJsonList(json['orders'])) RiderOrderDto.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String paymentIntentId;
  /// Ej.: `AWAITING_STORE`.
  final DeliveryStatus status;
  /// true si la tienda está en otra zona de reparto (se suma envío + delivery extra) Ej.: `False`.
  final bool isIntercity;
  /// Delivery elegido en el checkout. PRIORITY = tarifa prioritaria (solo local): sale primero para los repartidores. Ej.: `STANDARD`.
  final DeliveryType deliveryType;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment originDepartment;
  /// Ej.: `La Paz`.
  final String originCity;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment destDepartment;
  /// Ej.: `La Paz`.
  final String destCity;
  /// Zona de reparto de origen (define qué repartidores ven el envío). La Paz y El Alto comparten zona. Ej.: `LA_PAZ:la paz el alto`.
  final String originZone;
  /// Zona de reparto de destino. Ej.: `LA_PAZ:la paz el alto`.
  final String destZone;
  /// BuyerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String buyerId;
  /// Zona de entrega (color en la etiqueta) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? dropoffZoneId;
  final DeliveryZoneViewEntity? dropoffZone;
  /// Horario de recepción del comprador (desde) Ej.: `15:00`.
  final String? receptionFrom;
  /// Horario de recepción del comprador (hasta) Ej.: `18:00`.
  final String? receptionTo;
  /// Ej.: `Edificio azul, piso 3`.
  final String? dropoffReference;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-16.510300`.
  final double? dropoffLat;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-68.126700`.
  final double? dropoffLng;
  /// Ej.: `70000000`.
  final String dropoffPhone;
  final String? pickupDeliveryId;
  final String? dropoffDeliveryId;
  /// Repartidor que recoge en la(s) tienda(s)
  final RiderContactDto? pickupRider;
  /// Repartidor que entrega al comprador (en un envío local es el mismo que recoge)
  final RiderContactDto? dropoffRider;
  final String? carrierName;
  final String? carrierTrackingCode;
  /// Foto del comprobante de la encomienda (interciudad)
  final String? carrierReceiptUrl;
  /// Costo de delivery cobrado: tarifa normal o prioritaria según deliveryType (Decimal: llega como string.) Ej.: `15`.
  final double deliveryFee;
  /// Interciudad: envío + delivery extra (Decimal: llega como string.) Ej.: `0`.
  final double intercityFee;
  /// Días estimados del transporte interciudad (0 = local) Ej.: `0`.
  final int estimatedDays;
  /// Estándar: depósito de origen (donde se consolida). null en prioritario
  final String? originWarehouseId;
  /// Interciudad: depósito de la ciudad destino
  final String? destWarehouseId;
  /// Estándar: día en que se recoge en la tienda y sale a reparto
  final DateTime? estimatedDispatchDate;
  /// Intentos de PIN usados (máx. 5) Ej.: `0`.
  final int codeAttempts;
  final DateTime? assignedAt;
  final DateTime? pickedUpAt;
  final DateTime? dispatchedAt;
  final DateTime? arrivedAt;
  final DateTime? deliveredAt;
  final String? failedReason;
  /// Foto de la entrega que subió el repartidor
  final String? proofPhotoUrl;
  /// true si en una disputa se le devolvió al comprador el costo del envío. Ej.: `False`.
  final bool deliveryFeeRefunded;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  /// Solo en el pool: PICKUP = recoger en tiendas; DROPOFF = entregar un interciudad que llegó. null fuera del pool. Ej.: `PICKUP`.
  final ShipmentLeg? leg;
  /// Nombre del comprador (null en el pool) Ej.: `Daniela Rojas`.
  final String? buyerName;
  /// Órdenes pagadas del envío, con la tienda y su ubicación de recojo
  final List<RiderOrderDto> orders;

  Json toJson() => {
        'id': id,
        'paymentIntentId': paymentIntentId,
        'status': status.api,
        'isIntercity': isIntercity,
        'deliveryType': deliveryType.api,
        'originDepartment': originDepartment.api,
        'originCity': originCity,
        'destDepartment': destDepartment.api,
        'destCity': destCity,
        'originZone': originZone,
        'destZone': destZone,
        'buyerId': buyerId,
        'dropoffZoneId': dropoffZoneId,
        'dropoffZone': dropoffZone?.toJson(),
        'receptionFrom': receptionFrom,
        'receptionTo': receptionTo,
        'dropoffReference': dropoffReference,
        'dropoffLat': _money(dropoffLat),
        'dropoffLng': _money(dropoffLng),
        'dropoffPhone': dropoffPhone,
        'pickupDeliveryId': pickupDeliveryId,
        'dropoffDeliveryId': dropoffDeliveryId,
        'pickupRider': pickupRider?.toJson(),
        'dropoffRider': dropoffRider?.toJson(),
        'carrierName': carrierName,
        'carrierTrackingCode': carrierTrackingCode,
        'carrierReceiptUrl': carrierReceiptUrl,
        'deliveryFee': _money(deliveryFee),
        'intercityFee': _money(intercityFee),
        'estimatedDays': estimatedDays,
        'originWarehouseId': originWarehouseId,
        'destWarehouseId': destWarehouseId,
        'estimatedDispatchDate': _dateOut(estimatedDispatchDate),
        'codeAttempts': codeAttempts,
        'assignedAt': _dateOut(assignedAt),
        'pickedUpAt': _dateOut(pickedUpAt),
        'dispatchedAt': _dateOut(dispatchedAt),
        'arrivedAt': _dateOut(arrivedAt),
        'deliveredAt': _dateOut(deliveredAt),
        'failedReason': failedReason,
        'proofPhotoUrl': proofPhotoUrl,
        'deliveryFeeRefunded': deliveryFeeRefunded,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'leg': leg?.api,
        'buyerName': buyerName,
        'orders': [for (final e in orders) e.toJson()],
      };
}

/// Body de request: `toJson` omite los campos nulos.
class AdminFailShipmentDto {
  const AdminFailShipmentDto({
    required this.reason,
  });

  final String reason;

  Json toJson() => {
        'reason': reason,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class AssignShipmentDto {
  const AssignShipmentDto({
    required this.deliveryProfileId,
    required this.leg,
  });

  /// DeliveryProfile.id del repartidor
  final String deliveryProfileId;
  /// PICKUP = recojo en origen; DROPOFF = entrega en destino (interciudad)
  final ShipmentLeg leg;

  Json toJson() => {
        'deliveryProfileId': deliveryProfileId,
        'leg': leg.api,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateRiderDto {
  const CreateRiderDto({
    required this.email,
    required this.phone,
    required this.password,
    required this.department,
    required this.city,
    this.vehicleType,
    this.licensePlate,
    this.riderType,
    this.employmentType,
    this.displayName,
  });

  /// Ej.: `repartidor1@mail.com`.
  final String email;
  /// Ej.: `70000001`.
  final String phone;
  /// Ej.: `ClaveSegura123`.
  final String password;
  final BolivianDepartment department;
  /// Ej.: `La Paz`.
  final String city;
  /// Ej.: `Moto`.
  final String? vehicleType;
  /// Ej.: `1234ABC`.
  final String? licensePlate;
  /// PRIORITY: motos (envíos prioritarios asignados). STANDARD: rutas desde el depósito.
  final RiderType? riderType;
  /// STAFF (personal, por defecto) o ASSOCIATE (asociado).
  final EmploymentType? employmentType;
  /// Nombre visible (por defecto, derivado del correo) Ej.: `Carlos Mamani`.
  final String? displayName;

  Json toJson() => {
        'email': email,
        'phone': phone,
        'password': password,
        'department': department.api,
        'city': city,
        if (vehicleType != null) 'vehicleType': vehicleType,
        if (licensePlate != null) 'licensePlate': licensePlate,
        if (riderType != null) 'riderType': riderType!.api,
        if (employmentType != null) 'employmentType': employmentType!.api,
        if (displayName != null) 'displayName': displayName,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class DeliverShipmentDto {
  const DeliverShipmentDto({
    required this.code,
    this.proofPhotoUrl,
  });

  /// PIN de 6 dígitos que muestra la app del comprador. Ej.: `482913`.
  final String code;
  /// Foto de la entrega (URL de /storage)
  final String? proofPhotoUrl;

  Json toJson() => {
        'code': code,
        if (proofPhotoUrl != null) 'proofPhotoUrl': proofPhotoUrl,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class DispatchShipmentDto {
  const DispatchShipmentDto({
    required this.carrierName,
    this.carrierTrackingCode,
    this.carrierReceiptUrl,
  });

  /// Ej.: `Trans Copacabana`.
  final String carrierName;
  /// Ej.: `GUIA-000123`.
  final String? carrierTrackingCode;
  /// Foto del comprobante de la encomienda
  final String? carrierReceiptUrl;

  Json toJson() => {
        'carrierName': carrierName,
        if (carrierTrackingCode != null) 'carrierTrackingCode': carrierTrackingCode,
        if (carrierReceiptUrl != null) 'carrierReceiptUrl': carrierReceiptUrl,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class FailShipmentDto {
  const FailShipmentDto({
    required this.reason,
  });

  /// Ej.: `El comprador no estaba en el domicilio`.
  final String reason;

  Json toJson() => {
        'reason': reason,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateRiderDto {
  const UpdateRiderDto({
    this.isVerified,
    this.isActive,
    this.department,
    this.city,
    this.vehicleType,
    this.licensePlate,
    this.riderType,
    this.employmentType,
    this.displayName,
  });

  final bool? isVerified;
  final bool? isActive;
  final BolivianDepartment? department;
  final String? city;
  final String? vehicleType;
  final String? licensePlate;
  final RiderType? riderType;
  /// Si cambia `riderType`, `department` o `city`, el back lo saca solo de
  /// los turnos que ya no le corresponden.
  final EmploymentType? employmentType;
  /// Ej.: `Carlos Mamani`.
  final String? displayName;

  Json toJson() => {
        if (isVerified != null) 'isVerified': isVerified,
        if (isActive != null) 'isActive': isActive,
        if (department != null) 'department': department!.api,
        if (city != null) 'city': city,
        if (vehicleType != null) 'vehicleType': vehicleType,
        if (licensePlate != null) 'licensePlate': licensePlate,
        if (riderType != null) 'riderType': riderType!.api,
        if (employmentType != null) 'employmentType': employmentType!.api,
        if (displayName != null) 'displayName': displayName,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpsertDeliveryRateDto {
  const UpsertDeliveryRateDto({
    this.department,
    this.city,
    required this.fee,
    this.priorityFee,
    this.isActive,
    this.nullFields = const {},
  });

  /// Vacío = tarifa general
  final BolivianDepartment? department;
  /// Vacío = todo el departamento. Ej.: `La Paz`.
  final String? city;
  /// Costo fijo del delivery en Bs. Ej.: `15`.
  final double fee;
  /// Tarifa del delivery PRIORITARIO en Bs (independiente de `fee`, no puede ser menor). `null` = sin prioritario en esta tarifa. Si no se envía, al actualizar se conserva la que tenía. Solo aplica a envíos locales. (Decimal: llega como string.) Ej.: `25`.
  final double? priorityFee;
  final bool? isActive;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `priorityFee`.
  final Set<String> nullFields;

  Json toJson() => {
        if (department != null) 'department': department!.api,
        if (city != null) 'city': city,
        'fee': fee,
        if (priorityFee != null) 'priorityFee': _money(priorityFee) else if (nullFields.contains('priorityFee')) 'priorityFee': null,
        if (isActive != null) 'isActive': isActive,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpsertIntercityRateDto {
  const UpsertIntercityRateDto({
    required this.originDepartment,
    required this.destDepartment,
    required this.shippingFee,
    required this.extraDeliveryFee,
    this.estimatedDays,
    this.isActive,
  });

  final BolivianDepartment originDepartment;
  final BolivianDepartment destDepartment;
  /// Transporte entre ciudades (Bs) Ej.: `25`.
  final double shippingFee;
  /// Delivery extra en la ciudad destino (Bs) Ej.: `10`.
  final double extraDeliveryFee;
  /// Ej.: `2`.
  final int? estimatedDays;
  final bool? isActive;

  Json toJson() => {
        'originDepartment': originDepartment.api,
        'destDepartment': destDepartment.api,
        'shippingFee': shippingFee,
        'extraDeliveryFee': extraDeliveryFee,
        if (estimatedDays != null) 'estimatedDays': estimatedDays,
        if (isActive != null) 'isActive': isActive,
      };
}
