// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Planes de suscripción v4: planes, opciones, beneficios y mi suscripción.

class AdminPlanDetailDto {
  const AdminPlanDetailDto({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.isActive,
    required this.isPublic,
    required this.isDefault,
    this.salesLimitPerPeriod,
    this.activeProductsLimit,
    this.fallbackPlanId,
    required this.hasEarningsReport,
    required this.hasLivesWithoutVerification,
    this.featuredEverySales,
    required this.featuredRewardDays,
    required this.sortOrder,
    required this.options,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.fallbackPlan,
  });

  factory AdminPlanDetailDto.fromJson(Json json) => AdminPlanDetailDto(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
        description: asStringOrNull(json['description']),
        isActive: asBool(json['isActive']),
        isPublic: asBool(json['isPublic']),
        isDefault: asBool(json['isDefault']),
        salesLimitPerPeriod: _intN(json['salesLimitPerPeriod']),
        activeProductsLimit: _intN(json['activeProductsLimit']),
        fallbackPlanId: asStringOrNull(json['fallbackPlanId']),
        hasEarningsReport: asBool(json['hasEarningsReport']),
        hasLivesWithoutVerification: asBool(json['hasLivesWithoutVerification']),
        featuredEverySales: _intN(json['featuredEverySales']),
        featuredRewardDays: asInt(json['featuredRewardDays']),
        sortOrder: asInt(json['sortOrder']),
        options: [for (final e in asJsonList(json['options'])) PlanOptionEntity.fromJson(e)],
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        fallbackPlan: json['fallbackPlan'] is Map ? PlanRefDto.fromJson(asJson(json['fallbackPlan'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Código estable del plan. Ej.: `PRO`.
  final String code;
  /// Ej.: `Tienda Pro`.
  final String name;
  final String? description;
  /// Ej.: `True`.
  final bool isActive;
  /// Visible para que las tiendas lo elijan. Ej.: `True`.
  final bool isPublic;
  /// Plan de toda tienda sin suscripción. Ej.: `False`.
  final bool isDefault;
  /// Ventas por mes (null = sin límite) Ej.: `50`.
  final int? salesLimitPerPeriod;
  /// null = ilimitado
  final int? activeProductsLimit;
  /// Plan al que pasa la tienda al vencer (null = plan por defecto)
  final String? fallbackPlanId;
  /// Beneficio: reporte de ganancias (GET /stores/me/earnings) Ej.: `True`.
  final bool hasEarningsReport;
  /// Beneficio PRÓXIMAMENTE: lives sin verificación (solo se muestra) Ej.: `False`.
  final bool hasLivesWithoutVerification;
  /// Beneficio: 1 destacado gratis cada N ventas (null = sin el beneficio) Ej.: `100`.
  final int? featuredEverySales;
  /// Días del destacado de premio. Ej.: `7`.
  final int featuredRewardDays;
  /// Ej.: `0`.
  final int sortOrder;
  final List<PlanOptionEntity> options;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final PlanRefDto? fallbackPlan;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'description': description,
        'isActive': isActive,
        'isPublic': isPublic,
        'isDefault': isDefault,
        'salesLimitPerPeriod': salesLimitPerPeriod,
        'activeProductsLimit': activeProductsLimit,
        'fallbackPlanId': fallbackPlanId,
        'hasEarningsReport': hasEarningsReport,
        'hasLivesWithoutVerification': hasLivesWithoutVerification,
        'featuredEverySales': featuredEverySales,
        'featuredRewardDays': featuredRewardDays,
        'sortOrder': sortOrder,
        'options': [for (final e in options) e.toJson()],
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'fallbackPlan': fallbackPlan?.toJson(),
      };
}

class AdminPlanDto {
  const AdminPlanDto({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.isActive,
    required this.isPublic,
    required this.isDefault,
    this.salesLimitPerPeriod,
    this.activeProductsLimit,
    this.fallbackPlanId,
    required this.hasEarningsReport,
    required this.hasLivesWithoutVerification,
    this.featuredEverySales,
    required this.featuredRewardDays,
    required this.sortOrder,
    required this.options,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.benefits,
    this.fallbackPlan,
    required this.counts,
  });

  factory AdminPlanDto.fromJson(Json json) => AdminPlanDto(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
        description: asStringOrNull(json['description']),
        isActive: asBool(json['isActive']),
        isPublic: asBool(json['isPublic']),
        isDefault: asBool(json['isDefault']),
        salesLimitPerPeriod: _intN(json['salesLimitPerPeriod']),
        activeProductsLimit: _intN(json['activeProductsLimit']),
        fallbackPlanId: asStringOrNull(json['fallbackPlanId']),
        hasEarningsReport: asBool(json['hasEarningsReport']),
        hasLivesWithoutVerification: asBool(json['hasLivesWithoutVerification']),
        featuredEverySales: _intN(json['featuredEverySales']),
        featuredRewardDays: asInt(json['featuredRewardDays']),
        sortOrder: asInt(json['sortOrder']),
        options: [for (final e in asJsonList(json['options'])) PlanOptionEntity.fromJson(e)],
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        benefits: [for (final e in asJsonList(json['benefits'])) PlanBenefitDto.fromJson(e)],
        fallbackPlan: json['fallbackPlan'] is Map ? PlanRefDto.fromJson(asJson(json['fallbackPlan'])) : null,
        counts: PlanSellersCountDto.fromJson(asJson(json['_count'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Código estable del plan. Ej.: `PRO`.
  final String code;
  /// Ej.: `Tienda Pro`.
  final String name;
  final String? description;
  /// Ej.: `True`.
  final bool isActive;
  /// Visible para que las tiendas lo elijan. Ej.: `True`.
  final bool isPublic;
  /// Plan de toda tienda sin suscripción. Ej.: `False`.
  final bool isDefault;
  /// Ventas por mes (null = sin límite) Ej.: `50`.
  final int? salesLimitPerPeriod;
  /// null = ilimitado
  final int? activeProductsLimit;
  /// Plan al que pasa la tienda al vencer (null = plan por defecto)
  final String? fallbackPlanId;
  /// Beneficio: reporte de ganancias (GET /stores/me/earnings) Ej.: `True`.
  final bool hasEarningsReport;
  /// Beneficio PRÓXIMAMENTE: lives sin verificación (solo se muestra) Ej.: `False`.
  final bool hasLivesWithoutVerification;
  /// Beneficio: 1 destacado gratis cada N ventas (null = sin el beneficio) Ej.: `100`.
  final int? featuredEverySales;
  /// Días del destacado de premio. Ej.: `7`.
  final int featuredRewardDays;
  /// Ej.: `0`.
  final int sortOrder;
  final List<PlanOptionEntity> options;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  /// Beneficios listos para mostrar en la comparación de planes
  final List<PlanBenefitDto> benefits;
  /// Plan de respaldo al vencer
  final PlanRefDto? fallbackPlan;
  final PlanSellersCountDto counts;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'description': description,
        'isActive': isActive,
        'isPublic': isPublic,
        'isDefault': isDefault,
        'salesLimitPerPeriod': salesLimitPerPeriod,
        'activeProductsLimit': activeProductsLimit,
        'fallbackPlanId': fallbackPlanId,
        'hasEarningsReport': hasEarningsReport,
        'hasLivesWithoutVerification': hasLivesWithoutVerification,
        'featuredEverySales': featuredEverySales,
        'featuredRewardDays': featuredRewardDays,
        'sortOrder': sortOrder,
        'options': [for (final e in options) e.toJson()],
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'benefits': [for (final e in benefits) e.toJson()],
        'fallbackPlan': fallbackPlan?.toJson(),
        '_count': counts.toJson(),
      };
}

class AdminSubscriptionItemDto {
  const AdminSubscriptionItemDto({
    required this.id,
    required this.sellerId,
    required this.planId,
    required this.planOptionId,
    required this.status,
    required this.billingPeriod,
    required this.priceSnapshot,
    required this.commissionSnapshot,
    this.currentPeriodStart,
    this.currentPeriodEnd,
    this.graceEndsAt,
    required this.autoRenew,
    required this.cancelAtPeriodEnd,
    this.scheduledPlanOptionId,
    this.assignedById,
    this.note,
    this.renewalNotice7dAt,
    this.renewalNotice1dAt,
    this.cancelledAt,
    required this.createdAt,
    required this.updatedAt,
    required this.plan,
    required this.planOption,
    this.scheduledPlanOption,
    required this.seller,
  });

  factory AdminSubscriptionItemDto.fromJson(Json json) => AdminSubscriptionItemDto(
        id: asString(json['id']),
        sellerId: asString(json['sellerId']),
        planId: asString(json['planId']),
        planOptionId: asString(json['planOptionId']),
        status: enumFromApi(SellerSubscriptionStatus.values, json['status'], SellerSubscriptionStatus.values.first),
        billingPeriod: enumFromApi(BillingPeriod.values, json['billingPeriod'], BillingPeriod.values.first),
        priceSnapshot: asDouble(json['priceSnapshot']),
        commissionSnapshot: asDouble(json['commissionSnapshot']),
        currentPeriodStart: asDate(json['currentPeriodStart']),
        currentPeriodEnd: asDate(json['currentPeriodEnd']),
        graceEndsAt: asDate(json['graceEndsAt']),
        autoRenew: asBool(json['autoRenew']),
        cancelAtPeriodEnd: asBool(json['cancelAtPeriodEnd']),
        scheduledPlanOptionId: asStringOrNull(json['scheduledPlanOptionId']),
        assignedById: asStringOrNull(json['assignedById']),
        note: asStringOrNull(json['note']),
        renewalNotice7dAt: asDate(json['renewalNotice7dAt']),
        renewalNotice1dAt: asDate(json['renewalNotice1dAt']),
        cancelledAt: asDate(json['cancelledAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        plan: SubPlanMiniDto.fromJson(asJson(json['plan'])),
        planOption: SubOptionMiniDto.fromJson(asJson(json['planOption'])),
        scheduledPlanOption: json['scheduledPlanOption'] is Map ? ScheduledOptionDto.fromJson(asJson(json['scheduledPlanOption'])) : null,
        seller: asJson(json['seller']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String planId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String planOptionId;
  /// Ej.: `ACTIVE`.
  final SellerSubscriptionStatus status;
  /// Ej.: `ANNUAL`.
  final BillingPeriod billingPeriod;
  /// Precio congelado al contratar (Decimal: llega como string.) Ej.: `490`.
  final double priceSnapshot;
  /// Comisión % congelada mientras dure la suscripción (Decimal: llega como string.) Ej.: `3`.
  final double commissionSnapshot;
  final DateTime? currentPeriodStart;
  final DateTime? currentPeriodEnd;
  /// Fin de la gracia (status GRACE)
  final DateTime? graceEndsAt;
  /// Ej.: `True`.
  final bool autoRenew;
  /// Ej.: `False`.
  final bool cancelAtPeriodEnd;
  /// Bajada de plan programada para el fin del período
  final String? scheduledPlanOptionId;
  /// Admin que la asignó (acuerdo especial)
  final String? assignedById;
  final String? note;
  final DateTime? renewalNotice7dAt;
  final DateTime? renewalNotice1dAt;
  final DateTime? cancelledAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  final SubPlanMiniDto plan;
  final SubOptionMiniDto planOption;
  final ScheduledOptionDto? scheduledPlanOption;
  final Json seller;

  Json toJson() => {
        'id': id,
        'sellerId': sellerId,
        'planId': planId,
        'planOptionId': planOptionId,
        'status': status.api,
        'billingPeriod': billingPeriod.api,
        'priceSnapshot': _money(priceSnapshot),
        'commissionSnapshot': _money(commissionSnapshot),
        'currentPeriodStart': _dateOut(currentPeriodStart),
        'currentPeriodEnd': _dateOut(currentPeriodEnd),
        'graceEndsAt': _dateOut(graceEndsAt),
        'autoRenew': autoRenew,
        'cancelAtPeriodEnd': cancelAtPeriodEnd,
        'scheduledPlanOptionId': scheduledPlanOptionId,
        'assignedById': assignedById,
        'note': note,
        'renewalNotice7dAt': _dateOut(renewalNotice7dAt),
        'renewalNotice1dAt': _dateOut(renewalNotice1dAt),
        'cancelledAt': _dateOut(cancelledAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'plan': plan.toJson(),
        'planOption': planOption.toJson(),
        'scheduledPlanOption': scheduledPlanOption?.toJson(),
        'seller': seller,
      };
}

class AdminSubscriptionPageDto {
  const AdminSubscriptionPageDto({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory AdminSubscriptionPageDto.fromJson(Json json) => AdminSubscriptionPageDto(
        items: [for (final e in asJsonList(json['items'])) AdminSubscriptionItemDto.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<AdminSubscriptionItemDto> items;
  /// Ej.: `40`.
  final int total;
  /// Ej.: `1`.
  final int page;
  /// Ej.: `20`.
  final int limit;

  Json toJson() => {
        'items': [for (final e in items) e.toJson()],
        'total': total,
        'page': page,
        'limit': limit,
      };
}

class CurrentSubscriptionDto {
  const CurrentSubscriptionDto({
    required this.id,
    required this.sellerId,
    required this.planId,
    required this.planOptionId,
    required this.status,
    required this.billingPeriod,
    required this.priceSnapshot,
    required this.commissionSnapshot,
    this.currentPeriodStart,
    this.currentPeriodEnd,
    this.graceEndsAt,
    required this.autoRenew,
    required this.cancelAtPeriodEnd,
    this.scheduledPlanOptionId,
    this.assignedById,
    this.note,
    this.renewalNotice7dAt,
    this.renewalNotice1dAt,
    this.cancelledAt,
    required this.createdAt,
    required this.updatedAt,
    required this.plan,
    required this.planOption,
    this.scheduledPlanOption,
    this.renewalPayment,
  });

  factory CurrentSubscriptionDto.fromJson(Json json) => CurrentSubscriptionDto(
        id: asString(json['id']),
        sellerId: asString(json['sellerId']),
        planId: asString(json['planId']),
        planOptionId: asString(json['planOptionId']),
        status: enumFromApi(SellerSubscriptionStatus.values, json['status'], SellerSubscriptionStatus.values.first),
        billingPeriod: enumFromApi(BillingPeriod.values, json['billingPeriod'], BillingPeriod.values.first),
        priceSnapshot: asDouble(json['priceSnapshot']),
        commissionSnapshot: asDouble(json['commissionSnapshot']),
        currentPeriodStart: asDate(json['currentPeriodStart']),
        currentPeriodEnd: asDate(json['currentPeriodEnd']),
        graceEndsAt: asDate(json['graceEndsAt']),
        autoRenew: asBool(json['autoRenew']),
        cancelAtPeriodEnd: asBool(json['cancelAtPeriodEnd']),
        scheduledPlanOptionId: asStringOrNull(json['scheduledPlanOptionId']),
        assignedById: asStringOrNull(json['assignedById']),
        note: asStringOrNull(json['note']),
        renewalNotice7dAt: asDate(json['renewalNotice7dAt']),
        renewalNotice1dAt: asDate(json['renewalNotice1dAt']),
        cancelledAt: asDate(json['cancelledAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        plan: SubPlanMiniDto.fromJson(asJson(json['plan'])),
        planOption: SubOptionMiniDto.fromJson(asJson(json['planOption'])),
        scheduledPlanOption: json['scheduledPlanOption'] is Map ? ScheduledOptionDto.fromJson(asJson(json['scheduledPlanOption'])) : null,
        renewalPayment: json['renewalPayment'] is Map ? SubscriptionPaymentDto.fromJson(asJson(json['renewalPayment'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String planId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String planOptionId;
  /// Ej.: `ACTIVE`.
  final SellerSubscriptionStatus status;
  /// Ej.: `ANNUAL`.
  final BillingPeriod billingPeriod;
  /// Precio congelado al contratar (Decimal: llega como string.) Ej.: `490`.
  final double priceSnapshot;
  /// Comisión % congelada mientras dure la suscripción (Decimal: llega como string.) Ej.: `3`.
  final double commissionSnapshot;
  final DateTime? currentPeriodStart;
  final DateTime? currentPeriodEnd;
  /// Fin de la gracia (status GRACE)
  final DateTime? graceEndsAt;
  /// Ej.: `True`.
  final bool autoRenew;
  /// Ej.: `False`.
  final bool cancelAtPeriodEnd;
  /// Bajada de plan programada para el fin del período
  final String? scheduledPlanOptionId;
  /// Admin que la asignó (acuerdo especial)
  final String? assignedById;
  final String? note;
  final DateTime? renewalNotice7dAt;
  final DateTime? renewalNotice1dAt;
  final DateTime? cancelledAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  final SubPlanMiniDto plan;
  final SubOptionMiniDto planOption;
  final ScheduledOptionDto? scheduledPlanOption;
  /// QR de renovación vigente (si se pidió)
  final SubscriptionPaymentDto? renewalPayment;

  Json toJson() => {
        'id': id,
        'sellerId': sellerId,
        'planId': planId,
        'planOptionId': planOptionId,
        'status': status.api,
        'billingPeriod': billingPeriod.api,
        'priceSnapshot': _money(priceSnapshot),
        'commissionSnapshot': _money(commissionSnapshot),
        'currentPeriodStart': _dateOut(currentPeriodStart),
        'currentPeriodEnd': _dateOut(currentPeriodEnd),
        'graceEndsAt': _dateOut(graceEndsAt),
        'autoRenew': autoRenew,
        'cancelAtPeriodEnd': cancelAtPeriodEnd,
        'scheduledPlanOptionId': scheduledPlanOptionId,
        'assignedById': assignedById,
        'note': note,
        'renewalNotice7dAt': _dateOut(renewalNotice7dAt),
        'renewalNotice1dAt': _dateOut(renewalNotice1dAt),
        'cancelledAt': _dateOut(cancelledAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'plan': plan.toJson(),
        'planOption': planOption.toJson(),
        'scheduledPlanOption': scheduledPlanOption?.toJson(),
        'renewalPayment': renewalPayment?.toJson(),
      };
}

class MySubscriptionDto {
  const MySubscriptionDto({
    required this.terms,
    required this.benefits,
    this.current,
    this.pending,
  });

  factory MySubscriptionDto.fromJson(Json json) => MySubscriptionDto(
        terms: SellerTermsDto.fromJson(asJson(json['terms'])),
        benefits: [for (final e in asJsonList(json['benefits'])) PlanBenefitDto.fromJson(e)],
        current: json['current'] is Map ? CurrentSubscriptionDto.fromJson(asJson(json['current'])) : null,
        pending: json['pending'] is Map ? PendingSubscriptionDto.fromJson(asJson(json['pending'])) : null,
      );

  /// Plan y comisión que rigen hoy
  final SellerTermsDto terms;
  /// Beneficios del plan vigente
  final List<PlanBenefitDto> benefits;
  /// Suscripción ACTIVE o GRACE
  final CurrentSubscriptionDto? current;
  /// Suscripción PENDING_PAYMENT
  final PendingSubscriptionDto? pending;

  Json toJson() => {
        'terms': terms.toJson(),
        'benefits': [for (final e in benefits) e.toJson()],
        'current': current?.toJson(),
        'pending': pending?.toJson(),
      };
}

class PendingSubscriptionDto {
  const PendingSubscriptionDto({
    required this.id,
    required this.sellerId,
    required this.planId,
    required this.planOptionId,
    required this.status,
    required this.billingPeriod,
    required this.priceSnapshot,
    required this.commissionSnapshot,
    this.currentPeriodStart,
    this.currentPeriodEnd,
    this.graceEndsAt,
    required this.autoRenew,
    required this.cancelAtPeriodEnd,
    this.scheduledPlanOptionId,
    this.assignedById,
    this.note,
    this.renewalNotice7dAt,
    this.renewalNotice1dAt,
    this.cancelledAt,
    required this.createdAt,
    required this.updatedAt,
    required this.plan,
    required this.planOption,
    this.scheduledPlanOption,
    this.payment,
  });

  factory PendingSubscriptionDto.fromJson(Json json) => PendingSubscriptionDto(
        id: asString(json['id']),
        sellerId: asString(json['sellerId']),
        planId: asString(json['planId']),
        planOptionId: asString(json['planOptionId']),
        status: enumFromApi(SellerSubscriptionStatus.values, json['status'], SellerSubscriptionStatus.values.first),
        billingPeriod: enumFromApi(BillingPeriod.values, json['billingPeriod'], BillingPeriod.values.first),
        priceSnapshot: asDouble(json['priceSnapshot']),
        commissionSnapshot: asDouble(json['commissionSnapshot']),
        currentPeriodStart: asDate(json['currentPeriodStart']),
        currentPeriodEnd: asDate(json['currentPeriodEnd']),
        graceEndsAt: asDate(json['graceEndsAt']),
        autoRenew: asBool(json['autoRenew']),
        cancelAtPeriodEnd: asBool(json['cancelAtPeriodEnd']),
        scheduledPlanOptionId: asStringOrNull(json['scheduledPlanOptionId']),
        assignedById: asStringOrNull(json['assignedById']),
        note: asStringOrNull(json['note']),
        renewalNotice7dAt: asDate(json['renewalNotice7dAt']),
        renewalNotice1dAt: asDate(json['renewalNotice1dAt']),
        cancelledAt: asDate(json['cancelledAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        plan: SubPlanMiniDto.fromJson(asJson(json['plan'])),
        planOption: SubOptionMiniDto.fromJson(asJson(json['planOption'])),
        scheduledPlanOption: json['scheduledPlanOption'] is Map ? ScheduledOptionDto.fromJson(asJson(json['scheduledPlanOption'])) : null,
        payment: json['payment'] is Map ? SubscriptionPaymentDto.fromJson(asJson(json['payment'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String planId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String planOptionId;
  /// Ej.: `ACTIVE`.
  final SellerSubscriptionStatus status;
  /// Ej.: `ANNUAL`.
  final BillingPeriod billingPeriod;
  /// Precio congelado al contratar (Decimal: llega como string.) Ej.: `490`.
  final double priceSnapshot;
  /// Comisión % congelada mientras dure la suscripción (Decimal: llega como string.) Ej.: `3`.
  final double commissionSnapshot;
  final DateTime? currentPeriodStart;
  final DateTime? currentPeriodEnd;
  /// Fin de la gracia (status GRACE)
  final DateTime? graceEndsAt;
  /// Ej.: `True`.
  final bool autoRenew;
  /// Ej.: `False`.
  final bool cancelAtPeriodEnd;
  /// Bajada de plan programada para el fin del período
  final String? scheduledPlanOptionId;
  /// Admin que la asignó (acuerdo especial)
  final String? assignedById;
  final String? note;
  final DateTime? renewalNotice7dAt;
  final DateTime? renewalNotice1dAt;
  final DateTime? cancelledAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  final SubPlanMiniDto plan;
  final SubOptionMiniDto planOption;
  final ScheduledOptionDto? scheduledPlanOption;
  /// QR vigente para pagarla (null si venció: volver a elegir la opción)
  final SubscriptionPaymentDto? payment;

  Json toJson() => {
        'id': id,
        'sellerId': sellerId,
        'planId': planId,
        'planOptionId': planOptionId,
        'status': status.api,
        'billingPeriod': billingPeriod.api,
        'priceSnapshot': _money(priceSnapshot),
        'commissionSnapshot': _money(commissionSnapshot),
        'currentPeriodStart': _dateOut(currentPeriodStart),
        'currentPeriodEnd': _dateOut(currentPeriodEnd),
        'graceEndsAt': _dateOut(graceEndsAt),
        'autoRenew': autoRenew,
        'cancelAtPeriodEnd': cancelAtPeriodEnd,
        'scheduledPlanOptionId': scheduledPlanOptionId,
        'assignedById': assignedById,
        'note': note,
        'renewalNotice7dAt': _dateOut(renewalNotice7dAt),
        'renewalNotice1dAt': _dateOut(renewalNotice1dAt),
        'cancelledAt': _dateOut(cancelledAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'plan': plan.toJson(),
        'planOption': planOption.toJson(),
        'scheduledPlanOption': scheduledPlanOption?.toJson(),
        'payment': payment?.toJson(),
      };
}

class PlanRefDto {
  const PlanRefDto({
    required this.id,
    required this.code,
    required this.name,
  });

  factory PlanRefDto.fromJson(Json json) => PlanRefDto(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `PARTICULAR`.
  final String code;
  /// Ej.: `Particular`.
  final String name;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
      };
}

class PlanRevenueDto {
  const PlanRevenueDto({
    required this.from,
    required this.to,
    required this.total,
    required this.byPlan,
  });

  factory PlanRevenueDto.fromJson(Json json) => PlanRevenueDto(
        from: asString(json['from']),
        to: asString(json['to']),
        total: asDouble(json['total']),
        byPlan: [for (final e in asJsonList(json['byPlan'])) PlanRevenueRowDto.fromJson(e)],
      );

  /// Ej.: `2026-10-01`.
  final String from;
  /// Ej.: `2026-10-31`.
  final String to;
  /// (Decimal: llega como string.) Ej.: `5880.00`.
  final double total;
  final List<PlanRevenueRowDto> byPlan;

  Json toJson() => {
        'from': from,
        'to': to,
        'total': _money(total),
        'byPlan': [for (final e in byPlan) e.toJson()],
      };
}

class PlanRevenueRowDto {
  const PlanRevenueRowDto({
    this.plan,
    required this.payments,
    required this.amount,
  });

  factory PlanRevenueRowDto.fromJson(Json json) => PlanRevenueRowDto(
        plan: json['plan'] is Map ? PlanRefDto.fromJson(asJson(json['plan'])) : null,
        payments: asInt(json['payments']),
        amount: asDouble(json['amount']),
      );

  final PlanRefDto? plan;
  /// Ej.: `12`.
  final int payments;
  /// (Decimal: llega como string.) Ej.: `5880.00`.
  final double amount;

  Json toJson() => {
        'plan': plan?.toJson(),
        'payments': payments,
        'amount': _money(amount),
      };
}

class PlanSellersCountDto {
  const PlanSellersCountDto({
    required this.sellers,
  });

  factory PlanSellersCountDto.fromJson(Json json) => PlanSellersCountDto(
        sellers: asInt(json['sellers']),
      );

  /// Tiendas en este plan. Ej.: `25`.
  final int sellers;

  Json toJson() => {
        'sellers': sellers,
      };
}

class PlanWithBenefitsDto {
  const PlanWithBenefitsDto({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.isActive,
    required this.isPublic,
    required this.isDefault,
    this.salesLimitPerPeriod,
    this.activeProductsLimit,
    this.fallbackPlanId,
    required this.hasEarningsReport,
    required this.hasLivesWithoutVerification,
    this.featuredEverySales,
    required this.featuredRewardDays,
    required this.sortOrder,
    required this.options,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.benefits,
  });

  factory PlanWithBenefitsDto.fromJson(Json json) => PlanWithBenefitsDto(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
        description: asStringOrNull(json['description']),
        isActive: asBool(json['isActive']),
        isPublic: asBool(json['isPublic']),
        isDefault: asBool(json['isDefault']),
        salesLimitPerPeriod: _intN(json['salesLimitPerPeriod']),
        activeProductsLimit: _intN(json['activeProductsLimit']),
        fallbackPlanId: asStringOrNull(json['fallbackPlanId']),
        hasEarningsReport: asBool(json['hasEarningsReport']),
        hasLivesWithoutVerification: asBool(json['hasLivesWithoutVerification']),
        featuredEverySales: _intN(json['featuredEverySales']),
        featuredRewardDays: asInt(json['featuredRewardDays']),
        sortOrder: asInt(json['sortOrder']),
        options: [for (final e in asJsonList(json['options'])) PlanOptionEntity.fromJson(e)],
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        benefits: [for (final e in asJsonList(json['benefits'])) PlanBenefitDto.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Código estable del plan. Ej.: `PRO`.
  final String code;
  /// Ej.: `Tienda Pro`.
  final String name;
  final String? description;
  /// Ej.: `True`.
  final bool isActive;
  /// Visible para que las tiendas lo elijan. Ej.: `True`.
  final bool isPublic;
  /// Plan de toda tienda sin suscripción. Ej.: `False`.
  final bool isDefault;
  /// Ventas por mes (null = sin límite) Ej.: `50`.
  final int? salesLimitPerPeriod;
  /// null = ilimitado
  final int? activeProductsLimit;
  /// Plan al que pasa la tienda al vencer (null = plan por defecto)
  final String? fallbackPlanId;
  /// Beneficio: reporte de ganancias (GET /stores/me/earnings) Ej.: `True`.
  final bool hasEarningsReport;
  /// Beneficio PRÓXIMAMENTE: lives sin verificación (solo se muestra) Ej.: `False`.
  final bool hasLivesWithoutVerification;
  /// Beneficio: 1 destacado gratis cada N ventas (null = sin el beneficio) Ej.: `100`.
  final int? featuredEverySales;
  /// Días del destacado de premio. Ej.: `7`.
  final int featuredRewardDays;
  /// Ej.: `0`.
  final int sortOrder;
  final List<PlanOptionEntity> options;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  /// Beneficios listos para mostrar en la comparación de planes
  final List<PlanBenefitDto> benefits;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'description': description,
        'isActive': isActive,
        'isPublic': isPublic,
        'isDefault': isDefault,
        'salesLimitPerPeriod': salesLimitPerPeriod,
        'activeProductsLimit': activeProductsLimit,
        'fallbackPlanId': fallbackPlanId,
        'hasEarningsReport': hasEarningsReport,
        'hasLivesWithoutVerification': hasLivesWithoutVerification,
        'featuredEverySales': featuredEverySales,
        'featuredRewardDays': featuredRewardDays,
        'sortOrder': sortOrder,
        'options': [for (final e in options) e.toJson()],
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'benefits': [for (final e in benefits) e.toJson()],
      };
}

class RenewSubscriptionResponseDto {
  const RenewSubscriptionResponseDto({
    required this.message,
    required this.subscriptionId,
    required this.payment,
  });

  factory RenewSubscriptionResponseDto.fromJson(Json json) => RenewSubscriptionResponseDto(
        message: asString(json['message']),
        subscriptionId: asString(json['subscriptionId']),
        payment: SubscriptionPaymentDto.fromJson(asJson(json['payment'])),
      );

  /// Ej.: `Renovación pendiente de pago. Escanea el QR.`.
  final String message;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String subscriptionId;
  final SubscriptionPaymentDto payment;

  Json toJson() => {
        'message': message,
        'subscriptionId': subscriptionId,
        'payment': payment.toJson(),
      };
}

class ScheduledOptionDto {
  const ScheduledOptionDto({
    required this.id,
    required this.billingPeriod,
    required this.price,
    required this.commissionPercentage,
    this.isActive,
    required this.plan,
  });

  factory ScheduledOptionDto.fromJson(Json json) => ScheduledOptionDto(
        id: asString(json['id']),
        billingPeriod: enumFromApi(BillingPeriod.values, json['billingPeriod'], BillingPeriod.values.first),
        price: asDouble(json['price']),
        commissionPercentage: asDouble(json['commissionPercentage']),
        isActive: _boolN(json['isActive']),
        plan: PlanRefDto.fromJson(asJson(json['plan'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `ANNUAL`.
  final BillingPeriod billingPeriod;
  /// (Decimal: llega como string.) Ej.: `490`.
  final double price;
  /// (Decimal: llega como string.) Ej.: `3`.
  final double commissionPercentage;
  /// Ej.: `True`.
  final bool? isActive;
  final PlanRefDto plan;

  Json toJson() => {
        'id': id,
        'billingPeriod': billingPeriod.api,
        'price': _money(price),
        'commissionPercentage': _money(commissionPercentage),
        'isActive': isActive,
        'plan': plan.toJson(),
      };
}

class SellerSubscriptionDto {
  const SellerSubscriptionDto({
    required this.id,
    required this.sellerId,
    required this.planId,
    required this.planOptionId,
    required this.status,
    required this.billingPeriod,
    required this.priceSnapshot,
    required this.commissionSnapshot,
    this.currentPeriodStart,
    this.currentPeriodEnd,
    this.graceEndsAt,
    required this.autoRenew,
    required this.cancelAtPeriodEnd,
    this.scheduledPlanOptionId,
    this.assignedById,
    this.note,
    this.renewalNotice7dAt,
    this.renewalNotice1dAt,
    this.cancelledAt,
    required this.createdAt,
    required this.updatedAt,
    required this.plan,
    required this.planOption,
    this.scheduledPlanOption,
  });

  factory SellerSubscriptionDto.fromJson(Json json) => SellerSubscriptionDto(
        id: asString(json['id']),
        sellerId: asString(json['sellerId']),
        planId: asString(json['planId']),
        planOptionId: asString(json['planOptionId']),
        status: enumFromApi(SellerSubscriptionStatus.values, json['status'], SellerSubscriptionStatus.values.first),
        billingPeriod: enumFromApi(BillingPeriod.values, json['billingPeriod'], BillingPeriod.values.first),
        priceSnapshot: asDouble(json['priceSnapshot']),
        commissionSnapshot: asDouble(json['commissionSnapshot']),
        currentPeriodStart: asDate(json['currentPeriodStart']),
        currentPeriodEnd: asDate(json['currentPeriodEnd']),
        graceEndsAt: asDate(json['graceEndsAt']),
        autoRenew: asBool(json['autoRenew']),
        cancelAtPeriodEnd: asBool(json['cancelAtPeriodEnd']),
        scheduledPlanOptionId: asStringOrNull(json['scheduledPlanOptionId']),
        assignedById: asStringOrNull(json['assignedById']),
        note: asStringOrNull(json['note']),
        renewalNotice7dAt: asDate(json['renewalNotice7dAt']),
        renewalNotice1dAt: asDate(json['renewalNotice1dAt']),
        cancelledAt: asDate(json['cancelledAt']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        plan: SubPlanMiniDto.fromJson(asJson(json['plan'])),
        planOption: SubOptionMiniDto.fromJson(asJson(json['planOption'])),
        scheduledPlanOption: json['scheduledPlanOption'] is Map ? ScheduledOptionDto.fromJson(asJson(json['scheduledPlanOption'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String planId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String planOptionId;
  /// Ej.: `ACTIVE`.
  final SellerSubscriptionStatus status;
  /// Ej.: `ANNUAL`.
  final BillingPeriod billingPeriod;
  /// Precio congelado al contratar (Decimal: llega como string.) Ej.: `490`.
  final double priceSnapshot;
  /// Comisión % congelada mientras dure la suscripción (Decimal: llega como string.) Ej.: `3`.
  final double commissionSnapshot;
  final DateTime? currentPeriodStart;
  final DateTime? currentPeriodEnd;
  /// Fin de la gracia (status GRACE)
  final DateTime? graceEndsAt;
  /// Ej.: `True`.
  final bool autoRenew;
  /// Ej.: `False`.
  final bool cancelAtPeriodEnd;
  /// Bajada de plan programada para el fin del período
  final String? scheduledPlanOptionId;
  /// Admin que la asignó (acuerdo especial)
  final String? assignedById;
  final String? note;
  final DateTime? renewalNotice7dAt;
  final DateTime? renewalNotice1dAt;
  final DateTime? cancelledAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-14T18:00:00.000Z`.
  final DateTime updatedAt;
  final SubPlanMiniDto plan;
  final SubOptionMiniDto planOption;
  final ScheduledOptionDto? scheduledPlanOption;

  Json toJson() => {
        'id': id,
        'sellerId': sellerId,
        'planId': planId,
        'planOptionId': planOptionId,
        'status': status.api,
        'billingPeriod': billingPeriod.api,
        'priceSnapshot': _money(priceSnapshot),
        'commissionSnapshot': _money(commissionSnapshot),
        'currentPeriodStart': _dateOut(currentPeriodStart),
        'currentPeriodEnd': _dateOut(currentPeriodEnd),
        'graceEndsAt': _dateOut(graceEndsAt),
        'autoRenew': autoRenew,
        'cancelAtPeriodEnd': cancelAtPeriodEnd,
        'scheduledPlanOptionId': scheduledPlanOptionId,
        'assignedById': assignedById,
        'note': note,
        'renewalNotice7dAt': _dateOut(renewalNotice7dAt),
        'renewalNotice1dAt': _dateOut(renewalNotice1dAt),
        'cancelledAt': _dateOut(cancelledAt),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'plan': plan.toJson(),
        'planOption': planOption.toJson(),
        'scheduledPlanOption': scheduledPlanOption?.toJson(),
      };
}

class SubOptionMiniDto {
  const SubOptionMiniDto({
    required this.id,
    required this.billingPeriod,
    required this.price,
    required this.commissionPercentage,
    this.isActive,
  });

  factory SubOptionMiniDto.fromJson(Json json) => SubOptionMiniDto(
        id: asString(json['id']),
        billingPeriod: enumFromApi(BillingPeriod.values, json['billingPeriod'], BillingPeriod.values.first),
        price: asDouble(json['price']),
        commissionPercentage: asDouble(json['commissionPercentage']),
        isActive: _boolN(json['isActive']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `ANNUAL`.
  final BillingPeriod billingPeriod;
  /// (Decimal: llega como string.) Ej.: `490`.
  final double price;
  /// (Decimal: llega como string.) Ej.: `3`.
  final double commissionPercentage;
  /// Ej.: `True`.
  final bool? isActive;

  Json toJson() => {
        'id': id,
        'billingPeriod': billingPeriod.api,
        'price': _money(price),
        'commissionPercentage': _money(commissionPercentage),
        'isActive': isActive,
      };
}

class SubPlanMiniDto {
  const SubPlanMiniDto({
    required this.id,
    required this.code,
    required this.name,
    this.salesLimitPerPeriod,
    this.activeProductsLimit,
  });

  factory SubPlanMiniDto.fromJson(Json json) => SubPlanMiniDto(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
        salesLimitPerPeriod: _intN(json['salesLimitPerPeriod']),
        activeProductsLimit: _intN(json['activeProductsLimit']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `PARTICULAR`.
  final String code;
  /// Ej.: `Particular`.
  final String name;
  /// Ej.: `50`.
  final int? salesLimitPerPeriod;
  final int? activeProductsLimit;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'salesLimitPerPeriod': salesLimitPerPeriod,
        'activeProductsLimit': activeProductsLimit,
      };
}

class SubscribeResponseDto {
  const SubscribeResponseDto({
    required this.message,
    this.scheduled,
    this.subscriptionId,
    this.payment,
    this.subscription,
  });

  factory SubscribeResponseDto.fromJson(Json json) => SubscribeResponseDto(
        message: asString(json['message']),
        scheduled: _boolN(json['scheduled']),
        subscriptionId: asStringOrNull(json['subscriptionId']),
        payment: json['payment'] is Map ? SubscriptionPaymentDto.fromJson(asJson(json['payment'])) : null,
        subscription: json['subscription'] is Map ? SellerSubscriptionDto.fromJson(asJson(json['subscription'])) : null,
      );

  /// Ej.: `Pendiente de pago. Escanea el QR.`.
  final String message;
  /// true = bajada de plan programada para el fin del período (sin QR) Ej.: `False`.
  final bool? scheduled;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? subscriptionId;
  /// QR a pagar (null en opción NONE o cambio programado)
  final SubscriptionPaymentDto? payment;
  /// Solo en la asignación sin cobro del admin
  final SellerSubscriptionDto? subscription;

  Json toJson() => {
        'message': message,
        'scheduled': scheduled,
        'subscriptionId': subscriptionId,
        'payment': payment?.toJson(),
        'subscription': subscription?.toJson(),
      };
}

class SubscriptionPaymentDto {
  const SubscriptionPaymentDto({
    required this.paymentIntentId,
    required this.amount,
    required this.status,
    required this.qrData,
  });

  factory SubscriptionPaymentDto.fromJson(Json json) => SubscriptionPaymentDto(
        paymentIntentId: asString(json['paymentIntentId']),
        amount: asDouble(json['amount']),
        status: enumFromApi(IntentStatus.values, json['status'], IntentStatus.values.first),
        qrData: QrDataDto.fromJson(asJson(json['qrData'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String paymentIntentId;
  /// (Decimal: llega como string.) Ej.: `490`.
  final double amount;
  /// Ej.: `AWAITING_PAYMENT`.
  final IntentStatus status;
  final QrDataDto qrData;

  Json toJson() => {
        'paymentIntentId': paymentIntentId,
        'amount': _money(amount),
        'status': status.api,
        'qrData': qrData.toJson(),
      };
}

class SubscriptionPlanEntity {
  const SubscriptionPlanEntity({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.isActive,
    required this.isPublic,
    required this.isDefault,
    this.salesLimitPerPeriod,
    this.activeProductsLimit,
    this.fallbackPlanId,
    required this.hasEarningsReport,
    required this.hasLivesWithoutVerification,
    this.featuredEverySales,
    required this.featuredRewardDays,
    required this.sortOrder,
    required this.options,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  factory SubscriptionPlanEntity.fromJson(Json json) => SubscriptionPlanEntity(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
        description: asStringOrNull(json['description']),
        isActive: asBool(json['isActive']),
        isPublic: asBool(json['isPublic']),
        isDefault: asBool(json['isDefault']),
        salesLimitPerPeriod: _intN(json['salesLimitPerPeriod']),
        activeProductsLimit: _intN(json['activeProductsLimit']),
        fallbackPlanId: asStringOrNull(json['fallbackPlanId']),
        hasEarningsReport: asBool(json['hasEarningsReport']),
        hasLivesWithoutVerification: asBool(json['hasLivesWithoutVerification']),
        featuredEverySales: _intN(json['featuredEverySales']),
        featuredRewardDays: asInt(json['featuredRewardDays']),
        sortOrder: asInt(json['sortOrder']),
        options: [for (final e in asJsonList(json['options'])) PlanOptionEntity.fromJson(e)],
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Código estable del plan. Ej.: `PRO`.
  final String code;
  /// Ej.: `Tienda Pro`.
  final String name;
  final String? description;
  /// Ej.: `True`.
  final bool isActive;
  /// Visible para que las tiendas lo elijan. Ej.: `True`.
  final bool isPublic;
  /// Plan de toda tienda sin suscripción. Ej.: `False`.
  final bool isDefault;
  /// Ventas por mes (null = sin límite) Ej.: `50`.
  final int? salesLimitPerPeriod;
  /// null = ilimitado
  final int? activeProductsLimit;
  /// Plan al que pasa la tienda al vencer (null = plan por defecto)
  final String? fallbackPlanId;
  /// Beneficio: reporte de ganancias (GET /stores/me/earnings) Ej.: `True`.
  final bool hasEarningsReport;
  /// Beneficio PRÓXIMAMENTE: lives sin verificación (solo se muestra) Ej.: `False`.
  final bool hasLivesWithoutVerification;
  /// Beneficio: 1 destacado gratis cada N ventas (null = sin el beneficio) Ej.: `100`.
  final int? featuredEverySales;
  /// Días del destacado de premio. Ej.: `7`.
  final int featuredRewardDays;
  /// Ej.: `0`.
  final int sortOrder;
  final List<PlanOptionEntity> options;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'description': description,
        'isActive': isActive,
        'isPublic': isPublic,
        'isDefault': isDefault,
        'salesLimitPerPeriod': salesLimitPerPeriod,
        'activeProductsLimit': activeProductsLimit,
        'fallbackPlanId': fallbackPlanId,
        'hasEarningsReport': hasEarningsReport,
        'hasLivesWithoutVerification': hasLivesWithoutVerification,
        'featuredEverySales': featuredEverySales,
        'featuredRewardDays': featuredRewardDays,
        'sortOrder': sortOrder,
        'options': [for (final e in options) e.toJson()],
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
      };
}

/// Body de request: `toJson` omite los campos nulos.
class AssignPlanDto {
  const AssignPlanDto({
    required this.planOptionId,
    this.charge,
    this.periodStart,
    this.periodEnd,
    this.note,
  });

  final String planOptionId;
  /// true = genera el QR para que la tienda pague; false = se activa sin cobro
  final bool? charge;
  /// Inicio (sin cobro). Por defecto ahora. Ej.: `2026-10-13T00:00:00Z`.
  final String? periodStart;
  /// Fin (sin cobro). Por defecto inicio + período de la opción. Ej.: `2027-10-13T00:00:00Z`.
  final String? periodEnd;
  /// Ej.: `Acuerdo comercial feria 2026`.
  final String? note;

  Json toJson() => {
        'planOptionId': planOptionId,
        if (charge != null) 'charge': charge,
        if (periodStart != null) 'periodStart': periodStart,
        if (periodEnd != null) 'periodEnd': periodEnd,
        if (note != null) 'note': note,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreatePlanDto {
  const CreatePlanDto({
    required this.code,
    required this.name,
    this.description,
    this.isPublic,
    this.isDefault,
    this.salesLimitPerPeriod,
    this.activeProductsLimit,
    this.hasEarningsReport,
    this.hasLivesWithoutVerification,
    this.featuredEverySales,
    this.featuredRewardDays,
    this.fallbackPlanId,
    this.sortOrder,
    required this.options,
    this.nullFields = const {},
  });

  /// Código estable en mayúsculas (A-Z, 0-9, _). Ej.: `PRO`.
  final String code;
  /// Ej.: `Tienda Pro`.
  final String name;
  /// Ej.: `Más ventas al mes y comisión más baja pagando anual`.
  final String? description;
  /// false = solo lo asigna el admin
  final bool? isPublic;
  /// Plan de toda tienda sin suscripción. Debe tener una opción NONE.
  final bool? isDefault;
  /// Ventas por mes (null = sin límite) Ej.: `50`.
  final int? salesLimitPerPeriod;
  /// Productos activos (null = sin límite) Ej.: `100`.
  final int? activeProductsLimit;
  /// Beneficio: reporte de ganancias (GET /stores/me/earnings)
  final bool? hasEarningsReport;
  /// Beneficio PRÓXIMAMENTE: acceso a lives sin verificación (solo se muestra)
  final bool? hasLivesWithoutVerification;
  /// Beneficio: 1 producto destacado gratis cada N ventas concretadas (null = sin el beneficio) Ej.: `100`.
  final int? featuredEverySales;
  /// Días de destacado de cada premio. Ej.: `7`.
  final int? featuredRewardDays;
  /// Plan al que pasa la tienda cuando vence la suscripción (debe tener opción NONE). null = plan por defecto.
  final String? fallbackPlanId;
  /// Ej.: `10`.
  final int? sortOrder;
  /// Una opción por período (NONE, MONTHLY, ANNUAL).
  final List<PlanOptionInputDto> options;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `salesLimitPerPeriod`, `activeProductsLimit`, `featuredEverySales`, `fallbackPlanId`.
  final Set<String> nullFields;

  Json toJson() => {
        'code': code,
        'name': name,
        if (description != null) 'description': description,
        if (isPublic != null) 'isPublic': isPublic,
        if (isDefault != null) 'isDefault': isDefault,
        if (salesLimitPerPeriod != null) 'salesLimitPerPeriod': salesLimitPerPeriod else if (nullFields.contains('salesLimitPerPeriod')) 'salesLimitPerPeriod': null,
        if (activeProductsLimit != null) 'activeProductsLimit': activeProductsLimit else if (nullFields.contains('activeProductsLimit')) 'activeProductsLimit': null,
        if (hasEarningsReport != null) 'hasEarningsReport': hasEarningsReport,
        if (hasLivesWithoutVerification != null) 'hasLivesWithoutVerification': hasLivesWithoutVerification,
        if (featuredEverySales != null) 'featuredEverySales': featuredEverySales else if (nullFields.contains('featuredEverySales')) 'featuredEverySales': null,
        if (featuredRewardDays != null) 'featuredRewardDays': featuredRewardDays,
        if (fallbackPlanId != null) 'fallbackPlanId': fallbackPlanId else if (nullFields.contains('fallbackPlanId')) 'fallbackPlanId': null,
        if (sortOrder != null) 'sortOrder': sortOrder,
        'options': [for (final e in options) e.toJson()],
      };
}

/// Body de request: `toJson` omite los campos nulos.
class PlanOptionInputDto {
  const PlanOptionInputDto({
    required this.billingPeriod,
    required this.price,
    required this.commissionPercentage,
  });

  /// NONE = sin suscripción (solo comisión) Ej.: `MONTHLY`.
  final BillingPeriod billingPeriod;
  /// Precio en Bs del período. Debe ser 0 en NONE y mayor a 0 en MONTHLY/ANNUAL. Ej.: `49`.
  final double price;
  /// Comisión % por venta mientras rige esta opción. 0 = solo suscripción. Ej.: `4`.
  final double commissionPercentage;

  Json toJson() => {
        'billingPeriod': billingPeriod.api,
        'price': price,
        'commissionPercentage': commissionPercentage,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class SubscribeDto {
  const SubscribeDto({
    required this.planOptionId,
  });

  /// Opción del plan (GET /plans → options[].id)
  final String planOptionId;

  Json toJson() => {
        'planOptionId': planOptionId,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateMySubscriptionDto {
  const UpdateMySubscriptionDto({
    this.autoRenew,
    this.cancelAtPeriodEnd,
  });

  /// Recordar y generar la renovación al vencer
  final bool? autoRenew;
  /// true = no renovar: al terminar el período pasa al plan de respaldo
  final bool? cancelAtPeriodEnd;

  Json toJson() => {
        if (autoRenew != null) 'autoRenew': autoRenew,
        if (cancelAtPeriodEnd != null) 'cancelAtPeriodEnd': cancelAtPeriodEnd,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdatePlanDto {
  const UpdatePlanDto({
    this.name,
    this.description,
    this.isActive,
    this.isPublic,
    this.isDefault,
    this.salesLimitPerPeriod,
    this.activeProductsLimit,
    this.fallbackPlanId,
    this.hasEarningsReport,
    this.hasLivesWithoutVerification,
    this.featuredEverySales,
    this.featuredRewardDays,
    this.sortOrder,
    this.nullFields = const {},
  });

  final String? name;
  final String? description;
  final bool? isActive;
  final bool? isPublic;
  final bool? isDefault;
  final int? salesLimitPerPeriod;
  final int? activeProductsLimit;
  final String? fallbackPlanId;
  /// Beneficio: reporte de ganancias
  final bool? hasEarningsReport;
  /// Beneficio PRÓXIMAMENTE: lives sin verificación
  final bool? hasLivesWithoutVerification;
  /// 1 destacado gratis cada N ventas (null = quitar)
  final int? featuredEverySales;
  /// Días de cada premio
  final int? featuredRewardDays;
  final int? sortOrder;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `salesLimitPerPeriod`, `activeProductsLimit`, `fallbackPlanId`, `featuredEverySales`.
  final Set<String> nullFields;

  Json toJson() => {
        if (name != null) 'name': name,
        if (description != null) 'description': description,
        if (isActive != null) 'isActive': isActive,
        if (isPublic != null) 'isPublic': isPublic,
        if (isDefault != null) 'isDefault': isDefault,
        if (salesLimitPerPeriod != null) 'salesLimitPerPeriod': salesLimitPerPeriod else if (nullFields.contains('salesLimitPerPeriod')) 'salesLimitPerPeriod': null,
        if (activeProductsLimit != null) 'activeProductsLimit': activeProductsLimit else if (nullFields.contains('activeProductsLimit')) 'activeProductsLimit': null,
        if (fallbackPlanId != null) 'fallbackPlanId': fallbackPlanId else if (nullFields.contains('fallbackPlanId')) 'fallbackPlanId': null,
        if (hasEarningsReport != null) 'hasEarningsReport': hasEarningsReport,
        if (hasLivesWithoutVerification != null) 'hasLivesWithoutVerification': hasLivesWithoutVerification,
        if (featuredEverySales != null) 'featuredEverySales': featuredEverySales else if (nullFields.contains('featuredEverySales')) 'featuredEverySales': null,
        if (featuredRewardDays != null) 'featuredRewardDays': featuredRewardDays,
        if (sortOrder != null) 'sortOrder': sortOrder,
      };
}
