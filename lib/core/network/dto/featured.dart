// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Destacados, vistas y portada.

class AdminCreditPlacementDto {
  const AdminCreditPlacementDto({
    required this.id,
    required this.status,
    this.productId,
  });

  factory AdminCreditPlacementDto.fromJson(Json json) => AdminCreditPlacementDto(
        id: asString(json['id']),
        status: enumFromApi(PlacementStatus.values, json['status'], PlacementStatus.values.first),
        productId: asStringOrNull(json['productId']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `ACTIVE`.
  final PlacementStatus status;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? productId;

  Json toJson() => {
        'id': id,
        'status': status.api,
        'productId': productId,
      };
}

class AdminFeaturedCreditDto {
  const AdminFeaturedCreditDto({
    required this.id,
    required this.sellerId,
    required this.days,
    required this.status,
    this.planId,
    required this.salesTarget,
    required this.reason,
    this.usedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.seller,
    this.placement,
  });

  factory AdminFeaturedCreditDto.fromJson(Json json) => AdminFeaturedCreditDto(
        id: asString(json['id']),
        sellerId: asString(json['sellerId']),
        days: asInt(json['days']),
        status: enumFromApi(FeaturedCreditStatus.values, json['status'], FeaturedCreditStatus.values.first),
        planId: asStringOrNull(json['planId']),
        salesTarget: asInt(json['salesTarget']),
        reason: asString(json['reason']),
        usedAt: asDate(json['usedAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        seller: asJson(json['seller']),
        placement: json['placement'] is Map ? AdminCreditPlacementDto.fromJson(asJson(json['placement'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Días de destacado del premio. Ej.: `7`.
  final int days;
  /// Ej.: `AVAILABLE`.
  final FeaturedCreditStatus status;
  /// Plan con el que se ganó. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? planId;
  /// Ventas que lo generaron. Ej.: `100`.
  final int salesTarget;
  /// Ej.: `SALES_REWARD`.
  final String reason;
  final DateTime? usedAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  final Json seller;
  final AdminCreditPlacementDto? placement;

  Json toJson() => {
        'id': id,
        'sellerId': sellerId,
        'days': days,
        'status': status.api,
        'planId': planId,
        'salesTarget': salesTarget,
        'reason': reason,
        'usedAt': _dateOut(usedAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'seller': seller,
        'placement': placement?.toJson(),
      };
}

class CreditPlacementDto {
  const CreditPlacementDto({
    required this.id,
    required this.status,
    required this.startsAt,
    required this.endsAt,
    required this.product,
  });

  factory CreditPlacementDto.fromJson(Json json) => CreditPlacementDto(
        id: asString(json['id']),
        status: enumFromApi(PlacementStatus.values, json['status'], PlacementStatus.values.first),
        startsAt: _date(json['startsAt']),
        endsAt: _date(json['endsAt']),
        product: asJson(json['product']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `ACTIVE`.
  final PlacementStatus status;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime startsAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime endsAt;
  final Json product;

  Json toJson() => {
        'id': id,
        'status': status.api,
        'startsAt': _dateOut(startsAt),
        'endsAt': _dateOut(endsAt),
        'product': product,
      };
}

class CreditsProgressDto {
  const CreditsProgressDto({
    required this.salesCounted,
    required this.salesTarget,
    required this.remaining,
    required this.rewardDays,
  });

  factory CreditsProgressDto.fromJson(Json json) => CreditsProgressDto(
        salesCounted: asInt(json['salesCounted']),
        salesTarget: asInt(json['salesTarget']),
        remaining: asInt(json['remaining']),
        rewardDays: asInt(json['rewardDays']),
      );

  /// Ventas contadas hacia el próximo premio. Ej.: `37`.
  final int salesCounted;
  /// Ej.: `100`.
  final int salesTarget;
  /// Ej.: `63`.
  final int remaining;
  /// Ej.: `7`.
  final int rewardDays;

  Json toJson() => {
        'salesCounted': salesCounted,
        'salesTarget': salesTarget,
        'remaining': remaining,
        'rewardDays': rewardDays,
      };
}

class FeaturedAvailabilityDto {
  const FeaturedAvailabilityDto({
    required this.rateId,
    required this.pricePerDay,
    required this.amount,
    required this.minDays,
    required this.maxDays,
    this.maxSlots,
    this.slotsLeft,
    required this.available,
    required this.startsAt,
    required this.endsAt,
  });

  factory FeaturedAvailabilityDto.fromJson(Json json) => FeaturedAvailabilityDto(
        rateId: asString(json['rateId']),
        pricePerDay: asDouble(json['pricePerDay']),
        amount: asDouble(json['amount']),
        minDays: asInt(json['minDays']),
        maxDays: asInt(json['maxDays']),
        maxSlots: _intN(json['maxSlots']),
        slotsLeft: _intN(json['slotsLeft']),
        available: asBool(json['available']),
        startsAt: _date(json['startsAt']),
        endsAt: _date(json['endsAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String rateId;
  /// (Decimal: llega como string.) Ej.: `10`.
  final double pricePerDay;
  /// pricePerDay × days (Decimal: llega como string.) Ej.: `70`.
  final double amount;
  /// Ej.: `1`.
  final int minDays;
  /// Ej.: `30`.
  final int maxDays;
  /// Ej.: `8`.
  final int? maxSlots;
  /// null = sin límite. Ej.: `3`.
  final int? slotsLeft;
  /// Ej.: `True`.
  final bool available;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime startsAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime endsAt;

  Json toJson() => {
        'rateId': rateId,
        'pricePerDay': _money(pricePerDay),
        'amount': _money(amount),
        'minDays': minDays,
        'maxDays': maxDays,
        'maxSlots': maxSlots,
        'slotsLeft': slotsLeft,
        'available': available,
        'startsAt': _dateOut(startsAt),
        'endsAt': _dateOut(endsAt),
      };
}

class FeaturedCancelResponseDto {
  const FeaturedCancelResponseDto({
    required this.id,
    required this.sellerId,
    required this.target,
    this.productId,
    required this.rateId,
    this.department,
    this.paymentIntentId,
    required this.pricePerDay,
    required this.days,
    required this.amount,
    required this.refundedAmount,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    this.expiryNotifiedAt,
    required this.createdAt,
    required this.updatedAt,
    this.product,
    required this.seller,
    this.paymentIntent,
    this.creditId,
    required this.isReward,
    required this.message,
    required this.refunded,
  });

  factory FeaturedCancelResponseDto.fromJson(Json json) => FeaturedCancelResponseDto(
        id: asString(json['id']),
        sellerId: asString(json['sellerId']),
        target: enumFromApi(FeaturedTarget.values, json['target'], FeaturedTarget.values.first),
        productId: asStringOrNull(json['productId']),
        rateId: asString(json['rateId']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        paymentIntentId: asStringOrNull(json['paymentIntentId']),
        pricePerDay: asDouble(json['pricePerDay']),
        days: asInt(json['days']),
        amount: asDouble(json['amount']),
        refundedAmount: asDouble(json['refundedAmount']),
        startsAt: _date(json['startsAt']),
        endsAt: _date(json['endsAt']),
        status: enumFromApi(PlacementStatus.values, json['status'], PlacementStatus.values.first),
        expiryNotifiedAt: asDate(json['expiryNotifiedAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        product: json['product'] is Map ? PlacementProductDto.fromJson(asJson(json['product'])) : null,
        seller: StoreMiniDto.fromJson(asJson(json['seller'])),
        paymentIntent: json['paymentIntent'] is Map ? PlacementPaymentDto.fromJson(asJson(json['paymentIntent'])) : null,
        creditId: asStringOrNull(json['creditId']),
        isReward: asBool(json['isReward']),
        message: asString(json['message']),
        refunded: asString(json['refunded']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `PRODUCT`.
  final FeaturedTarget target;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? productId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String rateId;
  /// Departamento de la tarifa (null = nacional)
  final BolivianDepartment? department;
  /// null en los destacados de premio. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? paymentIntentId;
  /// (Decimal: llega como string.) Ej.: `10`.
  final double pricePerDay;
  /// Ej.: `7`.
  final int days;
  /// (Decimal: llega como string.) Ej.: `70`.
  final double amount;
  /// Monto devuelto (cancelación con reembolso prorrateado) (Decimal: llega como string.) Ej.: `0`.
  final double refundedAmount;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime startsAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime endsAt;
  /// Ej.: `SCHEDULED`.
  final PlacementStatus status;
  final DateTime? expiryNotifiedAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final PlacementProductDto? product;
  final StoreMiniDto seller;
  /// null en los destacados de premio
  final PlacementPaymentDto? paymentIntent;
  /// Premio canjeado (1 destacado cada N ventas)
  final String? creditId;
  /// true = destacado de premio: monto 0, sin QR; cancelarlo no reembolsa. Ej.: `False`.
  final bool isReward;
  /// Ej.: `Destacado cancelado`.
  final String message;
  /// Monto devuelto ahora. Ej.: `30`.
  final String refunded;

  Json toJson() => {
        'id': id,
        'sellerId': sellerId,
        'target': target.api,
        'productId': productId,
        'rateId': rateId,
        'department': department?.api,
        'paymentIntentId': paymentIntentId,
        'pricePerDay': _money(pricePerDay),
        'days': days,
        'amount': _money(amount),
        'refundedAmount': _money(refundedAmount),
        'startsAt': _dateOut(startsAt),
        'endsAt': _dateOut(endsAt),
        'status': status.api,
        'expiryNotifiedAt': _dateOut(expiryNotifiedAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'product': product?.toJson(),
        'seller': seller.toJson(),
        'paymentIntent': paymentIntent?.toJson(),
        'creditId': creditId,
        'isReward': isReward,
        'message': message,
        'refunded': refunded,
      };
}

class FeaturedCreditsMineDto {
  const FeaturedCreditsMineDto({
    required this.benefitActive,
    required this.plan,
    this.progress,
    required this.available,
    required this.credits,
  });

  factory FeaturedCreditsMineDto.fromJson(Json json) => FeaturedCreditsMineDto(
        benefitActive: asBool(json['benefitActive']),
        plan: asJson(json['plan']),
        progress: json['progress'] is Map ? CreditsProgressDto.fromJson(asJson(json['progress'])) : null,
        available: asInt(json['available']),
        credits: [for (final e in asJsonList(json['credits'])) MyFeaturedCreditDto.fromJson(e)],
      );

  /// El plan vigente tiene el beneficio "1 destacado cada N ventas". Ej.: `True`.
  final bool benefitActive;
  final Json plan;
  /// null si el plan no tiene el beneficio
  final CreditsProgressDto? progress;
  /// Premios sin usar. Ej.: `1`.
  final int available;
  final List<MyFeaturedCreditDto> credits;

  Json toJson() => {
        'benefitActive': benefitActive,
        'plan': plan,
        'progress': progress?.toJson(),
        'available': available,
        'credits': [for (final e in credits) e.toJson()],
      };
}

class FeaturedPlacementEntity {
  const FeaturedPlacementEntity({
    required this.id,
    required this.sellerId,
    required this.target,
    this.productId,
    required this.rateId,
    this.department,
    this.paymentIntentId,
    required this.pricePerDay,
    required this.days,
    required this.amount,
    required this.refundedAmount,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    this.expiryNotifiedAt,
    required this.createdAt,
    required this.updatedAt,
    this.product,
    required this.seller,
    this.paymentIntent,
    this.creditId,
    required this.isReward,
  });

  factory FeaturedPlacementEntity.fromJson(Json json) => FeaturedPlacementEntity(
        id: asString(json['id']),
        sellerId: asString(json['sellerId']),
        target: enumFromApi(FeaturedTarget.values, json['target'], FeaturedTarget.values.first),
        productId: asStringOrNull(json['productId']),
        rateId: asString(json['rateId']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        paymentIntentId: asStringOrNull(json['paymentIntentId']),
        pricePerDay: asDouble(json['pricePerDay']),
        days: asInt(json['days']),
        amount: asDouble(json['amount']),
        refundedAmount: asDouble(json['refundedAmount']),
        startsAt: _date(json['startsAt']),
        endsAt: _date(json['endsAt']),
        status: enumFromApi(PlacementStatus.values, json['status'], PlacementStatus.values.first),
        expiryNotifiedAt: asDate(json['expiryNotifiedAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        product: json['product'] is Map ? PlacementProductDto.fromJson(asJson(json['product'])) : null,
        seller: StoreMiniDto.fromJson(asJson(json['seller'])),
        paymentIntent: json['paymentIntent'] is Map ? PlacementPaymentDto.fromJson(asJson(json['paymentIntent'])) : null,
        creditId: asStringOrNull(json['creditId']),
        isReward: asBool(json['isReward']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `PRODUCT`.
  final FeaturedTarget target;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? productId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String rateId;
  /// Departamento de la tarifa (null = nacional)
  final BolivianDepartment? department;
  /// null en los destacados de premio. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? paymentIntentId;
  /// (Decimal: llega como string.) Ej.: `10`.
  final double pricePerDay;
  /// Ej.: `7`.
  final int days;
  /// (Decimal: llega como string.) Ej.: `70`.
  final double amount;
  /// Monto devuelto (cancelación con reembolso prorrateado) (Decimal: llega como string.) Ej.: `0`.
  final double refundedAmount;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime startsAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime endsAt;
  /// Ej.: `SCHEDULED`.
  final PlacementStatus status;
  final DateTime? expiryNotifiedAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final PlacementProductDto? product;
  final StoreMiniDto seller;
  /// null en los destacados de premio
  final PlacementPaymentDto? paymentIntent;
  /// Premio canjeado (1 destacado cada N ventas)
  final String? creditId;
  /// true = destacado de premio: monto 0, sin QR; cancelarlo no reembolsa. Ej.: `False`.
  final bool isReward;

  Json toJson() => {
        'id': id,
        'sellerId': sellerId,
        'target': target.api,
        'productId': productId,
        'rateId': rateId,
        'department': department?.api,
        'paymentIntentId': paymentIntentId,
        'pricePerDay': _money(pricePerDay),
        'days': days,
        'amount': _money(amount),
        'refundedAmount': _money(refundedAmount),
        'startsAt': _dateOut(startsAt),
        'endsAt': _dateOut(endsAt),
        'status': status.api,
        'expiryNotifiedAt': _dateOut(expiryNotifiedAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'product': product?.toJson(),
        'seller': seller.toJson(),
        'paymentIntent': paymentIntent?.toJson(),
        'creditId': creditId,
        'isReward': isReward,
      };
}

class FeaturedPurchaseResponseDto {
  const FeaturedPurchaseResponseDto({
    required this.placement,
    required this.paymentIntent,
    required this.qrData,
    required this.paymentIntentId,
    required this.qrExpiresAt,
  });

  factory FeaturedPurchaseResponseDto.fromJson(Json json) => FeaturedPurchaseResponseDto(
        placement: FeaturedPlacementEntity.fromJson(asJson(json['placement'])),
        paymentIntent: PaymentIntentEntity.fromJson(asJson(json['paymentIntent'])),
        qrData: QrDataDto.fromJson(asJson(json['qrData'])),
        paymentIntentId: asString(json['paymentIntentId']),
        qrExpiresAt: _date(json['qrExpiresAt']),
      );

  final FeaturedPlacementEntity placement;
  /// QR del destacado (purpose=FEATURED)
  final PaymentIntentEntity paymentIntent;
  final QrDataDto qrData;
  /// Igual a paymentIntent.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String paymentIntentId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime qrExpiresAt;

  Json toJson() => {
        'placement': placement.toJson(),
        'paymentIntent': paymentIntent.toJson(),
        'qrData': qrData.toJson(),
        'paymentIntentId': paymentIntentId,
        'qrExpiresAt': _dateOut(qrExpiresAt),
      };
}

class FeaturedRateEntity {
  const FeaturedRateEntity({
    required this.id,
    required this.target,
    this.department,
    required this.pricePerDay,
    this.maxSlots,
    required this.minDays,
    required this.maxDays,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory FeaturedRateEntity.fromJson(Json json) => FeaturedRateEntity(
        id: asString(json['id']),
        target: enumFromApi(FeaturedTarget.values, json['target'], FeaturedTarget.values.first),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        pricePerDay: asDouble(json['pricePerDay']),
        maxSlots: _intN(json['maxSlots']),
        minDays: asInt(json['minDays']),
        maxDays: asInt(json['maxDays']),
        isActive: asBool(json['isActive']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `PRODUCT`.
  final FeaturedTarget target;
  /// null = todo el país
  final BolivianDepartment? department;
  /// Precio por día (Bs) (Decimal: llega como string.) Ej.: `10`.
  final double pricePerDay;
  /// Cupos simultáneos; null = sin límite. Ej.: `8`.
  final int? maxSlots;
  /// Ej.: `1`.
  final int minDays;
  /// Ej.: `30`.
  final int maxDays;
  /// Ej.: `True`.
  final bool isActive;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'target': target.api,
        'department': department?.api,
        'pricePerDay': _money(pricePerDay),
        'maxSlots': maxSlots,
        'minDays': minDays,
        'maxDays': maxDays,
        'isActive': isActive,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class FeaturedRevenueDayDto {
  const FeaturedRevenueDayDto({
    required this.date,
    required this.amount,
    required this.count,
  });

  factory FeaturedRevenueDayDto.fromJson(Json json) => FeaturedRevenueDayDto(
        date: asString(json['date']),
        amount: asDouble(json['amount']),
        count: asInt(json['count']),
      );

  /// Día (hora de Bolivia) Ej.: `2026-10-01`.
  final String date;
  /// (Decimal: llega como string.) Ej.: `140`.
  final double amount;
  /// Ej.: `2`.
  final int count;

  Json toJson() => {
        'date': date,
        'amount': _money(amount),
        'count': count,
      };
}

class FeaturedRevenueDto {
  const FeaturedRevenueDto({
    required this.from,
    required this.to,
    required this.total,
    required this.count,
    required this.days,
  });

  factory FeaturedRevenueDto.fromJson(Json json) => FeaturedRevenueDto(
        from: _date(json['from']),
        to: _date(json['to']),
        total: asDouble(json['total']),
        count: asInt(json['count']),
        days: [for (final e in asJsonList(json['days'])) FeaturedRevenueDayDto.fromJson(e)],
      );

  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime from;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime to;
  /// (Decimal: llega como string.) Ej.: `980`.
  final double total;
  /// Ej.: `14`.
  final int count;
  final List<FeaturedRevenueDayDto> days;

  Json toJson() => {
        'from': _dateOut(from),
        'to': _dateOut(to),
        'total': _money(total),
        'count': count,
        'days': [for (final e in days) e.toJson()],
      };
}

class HomeCategoryDto {
  const HomeCategoryDto({
    required this.id,
    required this.name,
  });

  factory HomeCategoryDto.fromJson(Json json) => HomeCategoryDto(
        id: asString(json['id']),
        name: asString(json['name']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Ropa`.
  final String name;

  Json toJson() => {
        'id': id,
        'name': name,
      };
}

class HomeFeaturedItemDto {
  const HomeFeaturedItemDto({
    required this.id,
    required this.sponsored,
    this.department,
    this.city,
    required this.viewCount,
    this.title,
    this.price,
    this.imageUrls,
    this.stockAvailable,
    this.purchasable = true,
    this.unavailableReason,
    this.publishedAt,
    this.sellerId,
    this.seller,
    this.offers,
    this.storeName,
    this.logoUrl,
    this.bannerUrl,
    this.isVerified,
    this.storeCategory,
  });

  factory HomeFeaturedItemDto.fromJson(Json json) => HomeFeaturedItemDto(
        id: asString(json['id']),
        sponsored: asBool(json['sponsored']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
        viewCount: asInt(json['viewCount']),
        title: asStringOrNull(json['title']),
        price: _dblN(json['price']),
        imageUrls: json['imageUrls'] is List ? asStringList(json['imageUrls']) : null,
        stockAvailable: _intN(json['stockAvailable']),
        purchasable: json['purchasable'] == null ? true : asBool(json['purchasable']),
        unavailableReason: asStringOrNull(json['unavailableMessage']) ?? asStringOrNull(json['unavailableReason']),
        publishedAt: asDate(json['publishedAt']),
        sellerId: asStringOrNull(json['sellerId']),
        seller: json['seller'] is Map ? HomeSellerDto.fromJson(asJson(json['seller'])) : null,
        offers: json['offers'] is List ? [for (final e in asJsonList(json['offers'])) OfferEntity.fromJson(e)] : null,
        storeName: asStringOrNull(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
        bannerUrl: asStringOrNull(json['bannerUrl']),
        isVerified: _boolN(json['isVerified']),
        storeCategory: json['storeCategory'] is Map ? HomeCategoryDto.fromJson(asJson(json['storeCategory'])) : null,
      );

  /// Product.id (type=products) o SellerProfile.id (type=stores) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// true = destacado pagado vigente. Ej.: `True`.
  final bool sponsored;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `La Paz`.
  final String? city;
  /// Ej.: `120`.
  final int viewCount;
  /// Solo productos. Ej.: `Polera oversize`.
  final String? title;
  /// Solo productos (Decimal: llega como string.) Ej.: `100`.
  final double? price;
  /// Solo productos
  final List<String>? imageUrls;
  /// Solo productos. Ej.: `10`.
  final int? stockAvailable;
  /// `false` si la tienda llegó al límite de su plan u otro bloqueo.
  final bool purchasable;
  final String? unavailableReason;
  /// Solo productos
  final DateTime? publishedAt;
  /// Solo productos. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? sellerId;
  /// Solo productos
  final HomeSellerDto? seller;
  /// Solo productos: oferta vigente (0 o 1)
  final List<OfferEntity>? offers;
  /// Solo tiendas. Ej.: `Tienda Don Pepe`.
  final String? storeName;
  /// Solo tiendas
  final String? logoUrl;
  /// Solo tiendas
  final String? bannerUrl;
  /// Solo tiendas: KYC aprobado. Ej.: `True`.
  final bool? isVerified;
  /// Solo tiendas
  final HomeCategoryDto? storeCategory;

  Json toJson() => {
        'id': id,
        'sponsored': sponsored,
        'department': department?.api,
        'city': city,
        'viewCount': viewCount,
        'title': title,
        'price': _money(price),
        'imageUrls': imageUrls,
        'stockAvailable': stockAvailable,
        'publishedAt': _dateOut(publishedAt),
        'sellerId': sellerId,
        'seller': seller?.toJson(),
        'offers': offers?.map((e) => e.toJson()).toList(),
        'storeName': storeName,
        'logoUrl': logoUrl,
        'bannerUrl': bannerUrl,
        'isVerified': isVerified,
        'storeCategory': storeCategory?.toJson(),
      };

  /// `type == 'stores'`: el ítem es una tienda (`id` = SellerProfile.id).
  bool get isStore => storeName != null && title == null;
}

class HomeFeaturedResponseDto {
  const HomeFeaturedResponseDto({
    required this.type,
    required this.items,
  });

  factory HomeFeaturedResponseDto.fromJson(Json json) => HomeFeaturedResponseDto(
        type: asString(json['type']),
        items: [for (final e in asJsonList(json['items'])) HomeFeaturedItemDto.fromJson(e)],
      );

  /// Ej.: `products`.
  final String type;
  /// Primero los destacados pagados, luego los más vistos de 7 días
  final List<HomeFeaturedItemDto> items;

  Json toJson() => {
        'type': type,
        'items': [for (final e in items) e.toJson()],
      };
}

class HomeSellerDto {
  const HomeSellerDto({
    required this.storeName,
    this.logoUrl,
  });

  factory HomeSellerDto.fromJson(Json json) => HomeSellerDto(
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
      );

  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  final String? logoUrl;

  Json toJson() => {
        'storeName': storeName,
        'logoUrl': logoUrl,
      };
}

class MyFeaturedCreditDto {
  const MyFeaturedCreditDto({
    required this.id,
    required this.sellerId,
    required this.days,
    required this.status,
    this.planId,
    required this.salesTarget,
    required this.reason,
    this.usedAt,
    required this.createdAt,
    required this.updatedAt,
    this.placement,
  });

  factory MyFeaturedCreditDto.fromJson(Json json) => MyFeaturedCreditDto(
        id: asString(json['id']),
        sellerId: asString(json['sellerId']),
        days: asInt(json['days']),
        status: enumFromApi(FeaturedCreditStatus.values, json['status'], FeaturedCreditStatus.values.first),
        planId: asStringOrNull(json['planId']),
        salesTarget: asInt(json['salesTarget']),
        reason: asString(json['reason']),
        usedAt: asDate(json['usedAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        placement: json['placement'] is Map ? CreditPlacementDto.fromJson(asJson(json['placement'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Días de destacado del premio. Ej.: `7`.
  final int days;
  /// Ej.: `AVAILABLE`.
  final FeaturedCreditStatus status;
  /// Plan con el que se ganó. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? planId;
  /// Ventas que lo generaron. Ej.: `100`.
  final int salesTarget;
  /// Ej.: `SALES_REWARD`.
  final String reason;
  final DateTime? usedAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  /// Destacado en el que se canjeó
  final CreditPlacementDto? placement;

  Json toJson() => {
        'id': id,
        'sellerId': sellerId,
        'days': days,
        'status': status.api,
        'planId': planId,
        'salesTarget': salesTarget,
        'reason': reason,
        'usedAt': _dateOut(usedAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'placement': placement?.toJson(),
      };
}

class PlacementPaymentDto {
  const PlacementPaymentDto({
    required this.id,
    required this.status,
    this.qrCodeUrl,
    required this.qrExpiresAt,
    required this.refundedAmount,
    this.paidAt,
  });

  factory PlacementPaymentDto.fromJson(Json json) => PlacementPaymentDto(
        id: asString(json['id']),
        status: enumFromApi(IntentStatus.values, json['status'], IntentStatus.values.first),
        qrCodeUrl: asStringOrNull(json['qrCodeUrl']),
        qrExpiresAt: _date(json['qrExpiresAt']),
        refundedAmount: asDouble(json['refundedAmount']),
        paidAt: asDate(json['paidAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `PAID`.
  final IntentStatus status;
  /// Solo en «Mis destacados» mientras está AWAITING_PAYMENT. Ej.: `data:image/png;base64,...`.
  final String? qrCodeUrl;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime qrExpiresAt;
  /// (Decimal: llega como string.) Ej.: `0`.
  final double refundedAmount;
  final DateTime? paidAt;

  Json toJson() => {
        'id': id,
        'status': status.api,
        'qrCodeUrl': qrCodeUrl,
        'qrExpiresAt': _dateOut(qrExpiresAt),
        'refundedAmount': _money(refundedAmount),
        'paidAt': _dateOut(paidAt),
      };
}

class PlacementProductDto {
  const PlacementProductDto({
    required this.id,
    required this.title,
    required this.imageUrls,
  });

  factory PlacementProductDto.fromJson(Json json) => PlacementProductDto(
        id: asString(json['id']),
        title: asString(json['title']),
        imageUrls: asStringList(json['imageUrls']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Polera oversize`.
  final String title;
  final List<String> imageUrls;

  Json toJson() => {
        'id': id,
        'title': title,
        'imageUrls': imageUrls,
      };
}

class RecordViewResponseDto {
  const RecordViewResponseDto({
    required this.counted,
  });

  factory RecordViewResponseDto.fromJson(Json json) => RecordViewResponseDto(
        counted: asBool(json['counted']),
      );

  /// false si ya se contó en los últimos 30 min o es el dueño/encargado. Ej.: `True`.
  final bool counted;

  Json toJson() => {
        'counted': counted,
      };
}

class RedeemCreditResponseDto {
  const RedeemCreditResponseDto({
    required this.placement,
    required this.message,
  });

  factory RedeemCreditResponseDto.fromJson(Json json) => RedeemCreditResponseDto(
        placement: FeaturedPlacementEntity.fromJson(asJson(json['placement'])),
        message: asString(json['message']),
      );

  /// Destacado creado (isReward: true, monto 0, sin paymentIntent)
  final FeaturedPlacementEntity placement;
  /// Ej.: `Destacado activado por 7 día(s)`.
  final String message;

  Json toJson() => {
        'placement': placement.toJson(),
        'message': message,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CancelPlacementDto {
  const CancelPlacementDto({
    this.refund,
  });

  /// Reembolsar los días no usados (prorrateado)
  final bool? refund;

  Json toJson() => {
        if (refund != null) 'refund': refund,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreatePlacementDto {
  const CreatePlacementDto({
    required this.target,
    this.productId,
    this.startsAt,
    required this.days,
  });

  /// STORE = destacar la tienda; PRODUCT = destacar un producto
  final FeaturedTarget target;
  /// Obligatorio si target=PRODUCT
  final String? productId;
  /// Inicio del destacado (por defecto: apenas se confirme el pago) Ej.: `2026-10-05T00:00:00-04:00`.
  final DateTime? startsAt;
  /// Ej.: `7`.
  final int days;

  Json toJson() => {
        'target': target.api,
        if (productId != null) 'productId': productId,
        if (startsAt != null) 'startsAt': _dateOut(startsAt),
        'days': days,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class RecordViewDto {
  const RecordViewDto({
    required this.type,
    required this.id,
  });

  /// Ej.: `PRODUCT`.
  final ViewTarget type;
  /// Product.id o SellerProfile.id
  final String id;

  Json toJson() => {
        'type': type.api,
        'id': id,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class RedeemCreditDto {
  const RedeemCreditDto({
    required this.productId,
    this.startsAt,
  });

  /// Producto activo de la tienda a destacar
  final String productId;
  /// Inicio (por defecto: ahora). Hasta 60 días por adelantado. Ej.: `2026-10-20T00:00:00-04:00`.
  final DateTime? startsAt;

  Json toJson() => {
        'productId': productId,
        if (startsAt != null) 'startsAt': _dateOut(startsAt),
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpsertFeaturedRateDto {
  const UpsertFeaturedRateDto({
    required this.target,
    this.department,
    required this.pricePerDay,
    this.maxSlots,
    this.minDays,
    this.maxDays,
    this.isActive,
    this.nullFields = const {},
  });

  final FeaturedTarget target;
  /// Vacío = tarifa para todo el país
  final BolivianDepartment? department;
  /// Precio por día en Bs. Ej.: `10`.
  final double pricePerDay;
  /// Cupos simultáneos (null u omitido = sin límite) Ej.: `8`.
  final int? maxSlots;
  final int? minDays;
  final int? maxDays;
  final bool? isActive;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `maxSlots`.
  final Set<String> nullFields;

  Json toJson() => {
        'target': target.api,
        if (department != null) 'department': department!.api,
        'pricePerDay': pricePerDay,
        if (maxSlots != null) 'maxSlots': maxSlots else if (nullFields.contains('maxSlots')) 'maxSlots': null,
        if (minDays != null) 'minDays': minDays,
        if (maxDays != null) 'maxDays': maxDays,
        if (isActive != null) 'isActive': isActive,
      };
}
