part of 'mock_v4.dart';

// Planes, suscripciones y premios de destacado (v4).
// `GET /plans`, `/stores/me/subscription*`, `/featured/credits*`,
// `/admin/plans/*` y `/admin/featured/credits`.

extension MockV4Plans on MockV4 {
  // ── Estado ─────────────────────────────────────────────────────────

  List<Json> get _plans => _store.plans;
  List<Json> get _subs => _store.subscriptions;
  Map<String, String> get _sellerPlan => _store.sellerPlan;
  List<Json> get _credits => _store.credits;
  Map<String, int> get _salesCounted => _store.salesCounted;

  Json? _plan(String? id) {
    if (id == null) return null;
    for (final p in _plans) {
      if (p['id'] == id) return p;
    }
    return null;
  }

  Json get _defaultPlan => _plans.firstWhere((p) => p['isDefault'] == true, orElse: () => _plans.first);

  List<Json> _optionsOf(Json plan, {bool activeOnly = true}) =>
      [for (final o in asJsonList(plan['options'])) if (!activeOnly || o['isActive'] == true) o];

  /// (plan, opción) de un `planOptionId`.
  (Json, Json)? _option(String optionId) {
    for (final p in _plans) {
      for (final o in asJsonList(p['options'])) {
        if (o['id'] == optionId) return (p, o);
      }
    }
    return null;
  }

  Json? _noneOption(Json plan) {
    for (final o in _optionsOf(plan)) {
      if (o['billingPeriod'] == 'NONE') return o;
    }
    return null;
  }

  Json? _activeSub(String sellerId) {
    for (final s in _subs) {
      if (s['sellerId'] == sellerId && (s['status'] == 'ACTIVE' || s['status'] == 'GRACE')) return s;
    }
    return null;
  }

  Json? _pendingSub(String sellerId) {
    for (final s in _subs) {
      if (s['sellerId'] == sellerId && s['status'] == 'PENDING_PAYMENT') return s;
    }
    return null;
  }

  /// Plan que rige hoy: el de la suscripción ACTIVE/GRACE o el plan
  /// asignado (opción NONE), o el plan por defecto.
  Json currentPlan(String sellerId) {
    final sub = _activeSub(sellerId);
    if (sub != null) return _plan(asString(sub['planId'])) ?? _defaultPlan;
    return _plan(_sellerPlan[sellerId]) ?? _defaultPlan;
  }

  List<Json> benefitsOf(Json plan) => V4Fixtures.benefitsOf(plan);

  bool hasBenefit(String sellerId, PlanBenefitCode code) =>
      benefitsOf(currentPlan(sellerId)).any((b) => b['code'] == code.api && b['comingSoon'] != true);

  /// Comisión vigente (%): la congelada en la suscripción o la opción NONE.
  double commissionOf(String sellerId) {
    final sub = _activeSub(sellerId);
    if (sub != null) return asDouble(sub['commissionSnapshot']);
    final plan = currentPlan(sellerId);
    final none = _noneOption(plan) ?? _noneOption(_defaultPlan);
    return asDouble(none?['commissionPercentage'], 7);
  }

  /// `SellerTermsDto` (plan y comisión que rigen hoy).
  Json termsOf(String sellerId) {
    final plan = currentPlan(sellerId);
    final sub = _activeSub(sellerId);
    return {
      'planId': plan['id'],
      'planCode': plan['code'],
      'planName': plan['name'],
      'commissionPercentage': _money(commissionOf(sellerId)),
      'salesLimitPerPeriod': plan['salesLimitPerPeriod'],
      'activeProductsLimit': plan['activeProductsLimit'],
      'subscriptionId': sub?['id'],
      'subscriptionStatus': sub?['status'],
      'billingPeriod': sub?['billingPeriod'] ?? 'NONE',
    };
  }

  /// `MePlanDto` (`sellerProfile.plan` de `/users/me`).
  Json mePlanOf(String sellerId) {
    final plan = currentPlan(sellerId);
    return {
      'id': plan['id'],
      'code': plan['code'],
      'name': plan['name'],
      'salesLimitPerPeriod': plan['salesLimitPerPeriod'],
      'activeProductsLimit': plan['activeProductsLimit'],
      'hasEarningsReport': plan['hasEarningsReport'],
      'hasLivesWithoutVerification': plan['hasLivesWithoutVerification'],
      'featuredEverySales': plan['featuredEverySales'],
      'featuredRewardDays': plan['featuredRewardDays'],
      'benefits': benefitsOf(plan),
    };
  }

  // ── Planes (público) ───────────────────────────────────────────────

  Json _planWithBenefits(Json p, {bool activeOptionsOnly = true}) => {
        ...p,
        'options': _optionsOf(p, activeOnly: activeOptionsOnly),
        'benefits': benefitsOf(p),
      };

  /// `GET /plans`: planes activos y públicos con sus opciones activas.
  List<Json> plans() => [
        for (final p in [..._plans]..sort((a, b) => asInt(a['sortOrder']).compareTo(asInt(b['sortOrder']))))
          if (p['isActive'] == true && p['isPublic'] == true && p['deletedAt'] == null) _planWithBenefits(p),
      ];

  // ── Mi suscripción ─────────────────────────────────────────────────

  Json _subMini(Json s) {
    final plan = _plan(asString(s['planId'])) ?? _defaultPlan;
    final opt = _option(asString(s['planOptionId']))?.$2;
    Json? scheduled;
    final sid = asStringOrNull(s['scheduledPlanOptionId']);
    if (sid != null) {
      final so = _option(sid);
      if (so != null) {
        scheduled = {
          'id': so.$2['id'],
          'billingPeriod': so.$2['billingPeriod'],
          'price': so.$2['price'],
          'commissionPercentage': so.$2['commissionPercentage'],
          'isActive': so.$2['isActive'],
          'plan': {'id': so.$1['id'], 'code': so.$1['code'], 'name': so.$1['name']},
        };
      }
    }
    return {
      ...s,
      'plan': {
        'id': plan['id'],
        'code': plan['code'],
        'name': plan['name'],
        'salesLimitPerPeriod': plan['salesLimitPerPeriod'],
        'activeProductsLimit': plan['activeProductsLimit'],
      },
      'planOption': {
        'id': opt?['id'] ?? s['planOptionId'],
        'billingPeriod': opt?['billingPeriod'] ?? s['billingPeriod'],
        'price': opt?['price'] ?? s['priceSnapshot'],
        'commissionPercentage': opt?['commissionPercentage'] ?? s['commissionSnapshot'],
        'isActive': opt?['isActive'] ?? true,
      },
      'scheduledPlanOption': scheduled,
    };
  }

  /// `SubscriptionPaymentDto` de un QR de suscripción.
  Json? _paymentOf(String? intentId) {
    if (intentId == null) return null;
    final i = _orders.intentById(intentId);
    if (i == null) return null;
    return {
      'paymentIntentId': i.id,
      'amount': _money(i.totalAmount),
      'status': i.status.api,
      'qrData': {'qrImageBase64': '', 'expirationDate': _iso(i.qrExpiresAt)},
    };
  }

  /// `GET /stores/me/subscription` (`MySubscriptionDto`).
  Json mySubscription() {
    final sellerId = _sellerId;
    final current = _activeSub(sellerId);
    final pending = _pendingSub(sellerId);
    Json? payable(String? intentId) {
      final p = _paymentOf(intentId);
      return p != null && p['status'] == 'AWAITING_PAYMENT' ? p : null;
    }

    return {
      'terms': termsOf(sellerId),
      'benefits': benefitsOf(currentPlan(sellerId)),
      'current': current == null
          ? null
          : {..._subMini(current), 'renewalPayment': payable(asStringOrNull(current['renewalIntentId']))},
      'pending': pending == null ? null : {..._subMini(pending), 'payment': payable(asStringOrNull(pending['paymentIntentId']))},
    };
  }

  /// QR de cobro de una suscripción (mismo `PaymentIntent` que el checkout,
  /// `purpose: SUBSCRIPTION`): se paga en la misma pantalla de QR.
  PaymentIntent _subscriptionIntent(String subscriptionId, double amount) {
    final now = DateTime.now();
    final intent = PaymentIntent(
      id: 'PI-S${_seq++}',
      purpose: PaymentPurpose.subscription,
      ownerId: _sellerId,
      itemsAmount: amount,
      deliveryAmount: 0,
      status: IntentStatus.awaitingPayment,
      createdAt: now,
      qrExpiresAt: now.add(kOrderQrLifetime),
      subscriptionId: subscriptionId,
    );
    _orders.registerIntent(intent);
    return intent;
  }

  DateTime _periodEnd(DateTime start, String period) =>
      period == 'ANNUAL' ? DateTime(start.year + 1, start.month, start.day, start.hour) : DateTime(start.year, start.month + 1, start.day, start.hour);

  Json _newSub(String sellerId, Json plan, Json option, {required String status, DateTime? start, String? note, String? assignedBy}) {
    final now = DateTime.now();
    final period = asString(option['billingPeriod']);
    final begin = start ?? now;
    return {
      'id': _newId('sub'),
      'sellerId': sellerId,
      'planId': plan['id'],
      'planOptionId': option['id'],
      'status': status,
      'billingPeriod': period,
      'priceSnapshot': option['price'],
      'commissionSnapshot': option['commissionPercentage'],
      'currentPeriodStart': status == 'ACTIVE' ? _iso(begin) : null,
      'currentPeriodEnd': status == 'ACTIVE' && period != 'NONE' ? _iso(_periodEnd(begin, period)) : null,
      'graceEndsAt': null,
      'autoRenew': true,
      'cancelAtPeriodEnd': false,
      'scheduledPlanOptionId': null,
      'assignedById': assignedBy,
      'note': note,
      'renewalNotice7dAt': null,
      'renewalNotice1dAt': null,
      'cancelledAt': null,
      'createdAt': _iso(now),
      'updatedAt': _iso(now),
    };
  }

  int _rank(Json plan) => asInt(plan['sortOrder']);

  /// `POST /stores/me/subscription { planOptionId }`.
  /// - Opción paga → QR (`payment`); al pagarse se activa.
  /// - NONE → cambio inmediato (o programado si hay una suscripción paga vigente).
  /// - Bajar de plan → `scheduled: true`, se aplica al fin del período.
  Json subscribe(String planOptionId) {
    final sellerId = _sellerId;
    final found = _option(planOptionId) ?? _notFound('Opción de plan no encontrada');
    final (plan, option) = found;
    if (plan['isActive'] != true || option['isActive'] != true) _bad('Esta opción ya no está disponible');
    final current = _activeSub(sellerId);
    final currentPlanJson = currentPlan(sellerId);
    final period = asString(option['billingPeriod']);
    if (current != null && current['planOptionId'] == planOptionId) {
      _bad('Ya tienes esta opción activa. Para extenderla usa «Renovar».');
    }
    // Bajar de plan (o pasar a solo comisión) con una suscripción paga vigente: se programa.
    if (current != null && (period == 'NONE' || _rank(plan) < _rank(currentPlanJson))) {
      current['scheduledPlanOptionId'] = planOptionId;
      current['updatedAt'] = _now();
      final end = asDate(current['currentPeriodEnd']);
      return {
        'message': 'Tu plan cambiará a ${plan['name']} (${_periodLabel(period)}) el ${_day(end)}, al terminar el período actual.',
        'scheduled': true,
        'subscriptionId': current['id'],
        'payment': null,
        'subscription': _subMini(current),
      };
    }
    if (period == 'NONE') {
      _sellerPlan[sellerId] = asString(plan['id']);
      final pending = _pendingSub(sellerId);
      if (pending != null) _cancelPendingSub(pending);
      return {
        'message': 'Listo: ahora estás en el plan ${plan['name']} (solo comisión, ${option['commissionPercentage']}%).',
        'scheduled': false,
        'subscriptionId': null,
        'payment': null,
        'subscription': null,
      };
    }
    // Opción paga: una sola suscripción pendiente a la vez.
    final previous = _pendingSub(sellerId);
    if (previous != null) _cancelPendingSub(previous);
    final sub = _newSub(sellerId, plan, option, status: 'PENDING_PAYMENT');
    final intent = _subscriptionIntent(asString(sub['id']), asDouble(option['price']));
    sub['paymentIntentId'] = intent.id;
    _subs.add(sub);
    return {
      'message': 'Paga el QR para activar ${plan['name']} (${_periodLabel(period)}).',
      'scheduled': false,
      'subscriptionId': sub['id'],
      'payment': _paymentOf(intent.id),
      'subscription': _subMini(sub),
    };
  }

  void _cancelPendingSub(Json pending) {
    pending['status'] = 'CANCELLED';
    pending['cancelledAt'] = _now();
    final intentId = asStringOrNull(pending['paymentIntentId']);
    if (intentId != null) {
      final i = _orders.intentById(intentId);
      if (i != null && i.isAwaiting) _orders.registerIntent(i.copyWith(status: IntentStatus.cancelled));
    }
  }

  /// `POST /stores/me/subscription/renew` → QR. El período nuevo empieza
  /// cuando termina el actual.
  Json renew() {
    final current = _activeSub(_sellerId) ?? _bad('No tienes una suscripción para renovar');
    if (current['billingPeriod'] == 'NONE') _bad('El plan de solo comisión no se renueva');
    final intent = _subscriptionIntent(asString(current['id']), asDouble(current['priceSnapshot']));
    current['renewalIntentId'] = intent.id;
    return {
      'message': 'Paga el QR para renovar: el período nuevo empieza cuando termine el actual.',
      'subscriptionId': current['id'],
      'payment': _paymentOf(intent.id),
    };
  }

  /// `PATCH /stores/me/subscription { autoRenew?, cancelAtPeriodEnd? }`.
  Json updateMySubscription({bool? autoRenew, bool? cancelAtPeriodEnd}) {
    final current = _activeSub(_sellerId) ?? _bad('No tienes una suscripción activa');
    if (autoRenew != null) current['autoRenew'] = autoRenew;
    if (cancelAtPeriodEnd != null) current['cancelAtPeriodEnd'] = cancelAtPeriodEnd;
    current['updatedAt'] = _now();
    return _subMini(current);
  }

  /// `DELETE /stores/me/subscription/pending`.
  Json cancelPendingSubscription() {
    final pending = _pendingSub(_sellerId) ?? _bad('No tienes un pago de suscripción pendiente');
    _cancelPendingSub(pending);
    return {'message': 'Descartamos el QR pendiente'};
  }

  /// Webhook: pagaron el QR de una suscripción (alta, cambio o renovación).
  void onSubscriptionPaid(String intentId) {
    for (final s in _subs) {
      if (s['paymentIntentId'] == intentId && s['status'] == 'PENDING_PAYMENT') {
        final sellerId = asString(s['sellerId']);
        final previous = _activeSub(sellerId);
        if (previous != null) {
          previous['status'] = 'CANCELLED';
          previous['cancelledAt'] = _now();
        }
        final now = DateTime.now();
        s['status'] = 'ACTIVE';
        s['currentPeriodStart'] = _iso(now);
        s['currentPeriodEnd'] = _iso(_periodEnd(now, asString(s['billingPeriod'])));
        s['updatedAt'] = _now();
        _sellerPlan[sellerId] = asString(s['planId']);
        return;
      }
      if (s['renewalIntentId'] == intentId) {
        final end = asDate(s['currentPeriodEnd']) ?? DateTime.now();
        s['currentPeriodEnd'] = _iso(_periodEnd(end, asString(s['billingPeriod'])));
        s['status'] = 'ACTIVE';
        s['graceEndsAt'] = null;
        s['renewalIntentId'] = null;
        s['updatedAt'] = _now();
        return;
      }
    }
  }

  /// El QR de la suscripción venció o se canceló sin pago.
  void onSubscriptionPaymentVoided(String intentId) {
    for (final s in _subs) {
      if (s['renewalIntentId'] == intentId) s['renewalIntentId'] = null;
    }
  }

  /// Pruebas: termina el período de la suscripción vigente. Con
  /// renovación automática pasa a GRACE (5 días); sin ella, o si ya estaba
  /// en gracia, EXPIRED y la tienda cae al plan de respaldo.
  String simulateSubscriptionExpiry() {
    final current = _activeSub(_sellerId);
    if (current == null) return 'No hay una suscripción vigente';
    final scheduled = asStringOrNull(current['scheduledPlanOptionId']);
    if (scheduled != null) {
      final (plan, option) = _option(scheduled)!;
      current['status'] = 'EXPIRED';
      if (option['billingPeriod'] == 'NONE') {
        _sellerPlan[_sellerId] = asString(plan['id']);
      } else {
        final next = _newSub(_sellerId, plan, option, status: 'ACTIVE');
        _subs.add(next);
        _sellerPlan[_sellerId] = asString(plan['id']);
      }
      _notify('Tu plan cambió', 'Se aplicó el cambio programado a ${plan['name']}.', type: NotificationType.finance, category: 'Plan');
      return 'Se aplicó el cambio programado a ${plan['name']}';
    }
    if (current['status'] == 'ACTIVE' && current['autoRenew'] == true && current['cancelAtPeriodEnd'] != true) {
      current['status'] = 'GRACE';
      current['graceEndsAt'] = _iso(DateTime.now().add(const Duration(days: 5)));
      _notify('Tu suscripción venció', 'Tienes 5 días de gracia para renovarla. Después pasarás al plan de respaldo.',
          type: NotificationType.finance, category: 'Plan', link: '/subscriptions/mine');
      return 'Suscripción en gracia (5 días)';
    }
    current['status'] = 'EXPIRED';
    final plan = _plan(asString(current['planId']));
    final fallback = _plan(asStringOrNull(plan?['fallbackPlanId'])) ?? _defaultPlan;
    _sellerPlan[_sellerId] = asString(fallback['id']);
    _notify('Tu suscripción terminó', 'Ahora estás en el plan ${fallback['name']}.', type: NotificationType.finance, category: 'Plan',
        link: '/subscriptions/plans');
    return 'Suscripción vencida: plan ${fallback['name']}';
  }

  /// Pruebas: aviso de vencimiento (7 días o 1 día antes).
  void simulateRenewalNotice() {
    final current = _activeSub(_sellerId);
    if (current == null) return;
    current['renewalNotice7dAt'] = _now();
    _notify('Tu plan vence pronto', 'Tu suscripción ${_plan(asString(current['planId']))?['name']} vence en 7 días.',
        type: NotificationType.finance, category: 'Plan', link: '/subscriptions/mine');
  }

  static String _periodLabel(String period) => switch (period) {
        'MONTHLY' => 'mensual',
        'ANNUAL' => 'anual',
        _ => 'solo comisión',
      };

  static String _day(DateTime? d) => d == null ? 'fin del período' : '${d.day}/${d.month}/${d.year}';

  // ── Premios de destacado ───────────────────────────────────────────

  Json _creditJson(Json c) {
    Json? placement;
    final pid = asStringOrNull(c['placementId']);
    if (pid != null) {
      for (final p in _ref.read(featuredPlacementsProvider)) {
        if (p.id == pid) {
          final product = p.productId == null ? null : _ref.read(productsProvider).where((x) => x.id == p.productId).firstOrNull;
          placement = {
            'id': p.id,
            'status': p.effectiveStatus.api,
            'startsAt': _iso(p.startsAt),
            'endsAt': _iso(p.endsAt),
            'product': {'id': p.productId, 'title': product?.title ?? 'Producto'},
          };
        }
      }
    }
    return {...c, 'placement': placement}..remove('placementId');
  }

  /// `GET /featured/credits` (`FeaturedCreditsMineDto`).
  Json myCredits() {
    final sellerId = _sellerId;
    final plan = currentPlan(sellerId);
    final every = plan['featuredEverySales'] == null ? null : asInt(plan['featuredEverySales']);
    final mine = [for (final c in _credits) if (c['sellerId'] == sellerId) c]
      ..sort((a, b) => asString(b['createdAt']).compareTo(asString(a['createdAt'])));
    final counted = _salesCounted[sellerId] ?? 0;
    return {
      'benefitActive': every != null,
      'plan': {'code': plan['code'], 'name': plan['name']},
      'progress': every == null
          ? null
          : {
              'salesCounted': counted,
              'salesTarget': every,
              'remaining': (every - counted).clamp(0, every),
              'rewardDays': plan['featuredRewardDays'],
            },
      'available': mine.where((c) => c['status'] == 'AVAILABLE').length,
      'credits': [for (final c in mine) _creditJson(c)],
    };
  }

  /// `POST /featured/credits/:id/redeem { productId, startsAt? }`: destacado
  /// sin pago (`isReward`) por los días del premio.
  Json redeemCredit(String creditId, {required String productId, DateTime? startsAt}) {
    final credit = _credits.where((c) => c['id'] == creditId && c['sellerId'] == _sellerId).firstOrNull ??
        _notFound('Premio no encontrado');
    if (credit['status'] != 'AVAILABLE') _bad('Este premio ya se usó');
    final product = _ref.read(productsProvider).where((p) => p.id == productId).firstOrNull ?? _notFound('Producto no encontrado');
    if (product.sellerId != _sellerId) _forbidden('Solo puedes destacar tus productos');
    if (product.status != ProductStatus.active) _bad('El producto debe estar activo para destacarlo');
    final availability = _ref.read(featuredPlacementsProvider.notifier).availability(FeaturedTarget.product);
    final begin = startsAt ?? DateTime.now();
    if (!availability.hasRoom && !begin.isAfter(DateTime.now())) _bad('No hay cupos de destacado disponibles en esas fechas');
    final days = asInt(credit['days'], 7);
    final placement = FeaturedPlacement(
      id: _newId('fp'),
      sellerId: _sellerId,
      target: FeaturedTarget.product,
      productId: productId,
      days: days,
      startsAt: begin,
      amount: 0,
      paymentIntentId: '',
      createdAt: DateTime.now(),
      department: _ref.read(storePickupProvider(_sellerId))?.department ?? BolivianDepartment.laPaz,
      status: begin.isAfter(DateTime.now()) ? PlacementStatus.scheduled : PlacementStatus.active,
      creditId: creditId,
      isReward: true,
    );
    _ref.read(featuredPlacementsProvider.notifier).putPlacement(placement);
    credit['status'] = 'USED';
    credit['usedAt'] = _now();
    credit['updatedAt'] = _now();
    credit['placementId'] = placement.id;
    return {
      'placement': {
        'id': placement.id,
        'sellerId': placement.sellerId,
        'target': 'PRODUCT',
        'productId': productId,
        'rateId': 'reward',
        'department': placement.department.api,
        'paymentIntentId': null,
        'pricePerDay': '0',
        'days': days,
        'amount': '0',
        'refundedAmount': '0',
        'startsAt': _iso(placement.startsAt),
        'endsAt': _iso(placement.endsAt),
        'status': placement.status.api,
        'expiryNotifiedAt': null,
        'createdAt': _iso(placement.createdAt),
        'updatedAt': _iso(placement.createdAt),
        'product': {'id': product.id, 'title': product.title, 'imageUrls': product.imageUrls},
        'seller': {'id': _sellerId, 'storeName': CatalogMockData.sellerOf(_sellerId)?.storeName ?? '', 'logoUrl': null},
        'paymentIntent': null,
        'creditId': creditId,
        'isReward': true,
      },
      'message': '¡Listo! "${product.title}" queda destacado $days días gracias a tu premio.',
    };
  }

  /// Cancelaron un destacado de premio que no había empezado: el premio vuelve.
  void restoreCredit(String creditId) {
    for (final c in _credits) {
      if (c['id'] == creditId) {
        c['status'] = 'AVAILABLE';
        c['usedAt'] = null;
        c['placementId'] = null;
        c['updatedAt'] = _now();
      }
    }
  }

  /// El pago de una orden se liberó a la tienda: cuenta una venta (una vez
  /// por orden) para el premio «1 destacado gratis cada N ventas».
  void onSaleReleased(Order order) {
    final sellerId = order.sellerId;
    if (!_store.countedOrders.add(order.id)) return;
    final plan = currentPlan(sellerId);
    final every = plan['featuredEverySales'];
    if (every == null) return;
    final target = asInt(every);
    final counted = (_salesCounted[sellerId] ?? 0) + 1;
    if (counted < target) {
      _salesCounted[sellerId] = counted;
      return;
    }
    _salesCounted[sellerId] = 0;
    _credits.add({
      'id': _newId('credit'),
      'sellerId': sellerId,
      'days': plan['featuredRewardDays'],
      'status': 'AVAILABLE',
      'planId': plan['id'],
      'salesTarget': target,
      'reason': 'Premio por $target ventas concretadas',
      'usedAt': null,
      'placementId': null,
      'createdAt': _now(),
      'updatedAt': _now(),
    });
    if (sellerId == _sellerId) {
      _notify('¡Ganaste un destacado!', 'Llegaste a $target ventas: destaca un producto gratis por ${plan['featuredRewardDays']} días.',
          type: NotificationType.promo, category: 'Destacados', link: '/store/featured-credits');
    }
  }

  /// `GET /admin/featured/credits?status=`.
  List<Json> adminCredits({FeaturedCreditStatus? status}) => [
        for (final c in _credits)
          if (status == null || c['status'] == status.api)
            {
              ...c,
              'seller': {'id': c['sellerId'], 'storeName': CatalogMockData.sellerOf(asString(c['sellerId']))?.storeName ?? ''},
              'placement': c['placementId'] == null
                  ? null
                  : {
                      'id': c['placementId'],
                      'status': _creditJson(c)['placement']?['status'] ?? 'ACTIVE',
                      'productId': (_creditJson(c)['placement']?['product'] as Map?)?['id'],
                    },
            }..remove('placementId'),
      ];

  // ── Admin: planes ──────────────────────────────────────────────────

  int _sellersOn(String planId) {
    final sellers = {for (final s in CatalogMockData.mockSellers.keys) s};
    return sellers.where((s) => currentPlan(s)['id'] == planId).length;
  }

  Json _planRef(String? id) {
    final p = _plan(id);
    return p == null ? const {} : {'id': p['id'], 'code': p['code'], 'name': p['name']};
  }

  /// `GET /admin/plans` (`AdminPlanDto`, todas las opciones).
  List<Json> adminPlans() => [
        for (final p in [..._plans]..sort((a, b) => asInt(a['sortOrder']).compareTo(asInt(b['sortOrder']))))
          if (p['deletedAt'] == null)
            {
              ..._planWithBenefits(p, activeOptionsOnly: false),
              'fallbackPlan': p['fallbackPlanId'] == null ? null : _planRef(asString(p['fallbackPlanId'])),
              '_count': {'sellers': _sellersOn(asString(p['id']))},
            },
      ];

  /// `GET /admin/plans/:id` (`AdminPlanDetailDto`).
  Json adminPlan(String id) {
    final p = _plan(id) ?? _notFound('Plan no encontrado');
    return {...p, 'options': _optionsOf(p, activeOnly: false), 'fallbackPlan': p['fallbackPlanId'] == null ? null : _planRef(asString(p['fallbackPlanId']))};
  }

  Json _optionInput(String planId, Json o) {
    final period = asString(o['billingPeriod']);
    final price = asDouble(o['price']);
    final commission = asDouble(o['commissionPercentage']);
    if (period == 'NONE' && price != 0) _bad('La opción NONE (solo comisión) tiene precio 0');
    if (period != 'NONE' && price <= 0) _bad('El precio debe ser mayor a 0');
    if (commission < 0 || commission > 50) _bad('La comisión debe estar entre 0 y 50%');
    return {
      'id': _newId('opt'),
      'planId': planId,
      'billingPeriod': period,
      'price': _money(price),
      'commissionPercentage': _money(commission),
      'isActive': true,
      'createdAt': _now(),
      'updatedAt': _now(),
    };
  }

  /// `POST /admin/plans` → `SubscriptionPlanEntity`.
  Json createPlan(Json body) {
    final code = asString(body['code']).trim().toUpperCase();
    if (code.length < 2) _bad('El código del plan es obligatorio');
    if (_plans.any((p) => p['code'] == code && p['deletedAt'] == null)) _conflict('Ya existe un plan con el código $code');
    final options = asJsonList(body['options']);
    if (options.isEmpty) _bad('El plan necesita al menos una opción');
    final id = _newId('plan');
    final plan = <String, dynamic>{
      'id': id,
      'code': code,
      'name': asString(body['name']).trim(),
      'description': body['description'],
      'isActive': true,
      'isPublic': body['isPublic'] ?? true,
      'isDefault': body['isDefault'] ?? false,
      'salesLimitPerPeriod': body['salesLimitPerPeriod'],
      'activeProductsLimit': body['activeProductsLimit'],
      'fallbackPlanId': body['fallbackPlanId'],
      'hasEarningsReport': body['hasEarningsReport'] ?? false,
      'hasLivesWithoutVerification': body['hasLivesWithoutVerification'] ?? false,
      'featuredEverySales': body['featuredEverySales'],
      'featuredRewardDays': body['featuredRewardDays'] ?? 7,
      'sortOrder': body['sortOrder'] ?? _plans.length,
      'options': [for (final o in options) _optionInput(id, o)],
      'createdAt': _now(),
      'updatedAt': _now(),
      'deletedAt': null,
    };
    if (plan['isDefault'] == true) {
      for (final p in _plans) {
        p['isDefault'] = false;
      }
    }
    _plans.add(plan);
    return plan;
  }

  /// `PATCH /admin/plans/:id` → `SubscriptionPlanEntity`.
  Json updatePlan(String id, Json body) {
    final p = _plan(id) ?? _notFound('Plan no encontrado');
    for (final e in body.entries) {
      p[e.key] = e.value;
    }
    if (body['isDefault'] == true) {
      for (final x in _plans) {
        if (x['id'] != id) x['isDefault'] = false;
      }
    }
    p['updatedAt'] = _now();
    return p;
  }

  /// `DELETE /admin/plans/:id`.
  Json deletePlan(String id) {
    final p = _plan(id) ?? _notFound('Plan no encontrado');
    if (p['isDefault'] == true) _bad('No se puede eliminar el plan por defecto');
    if (_sellersOn(id) > 0) _bad('Hay tiendas en este plan: asígnales otro antes de eliminarlo');
    p['isActive'] = false;
    p['deletedAt'] = _now();
    return {'message': 'Plan ${p['name']} eliminado'};
  }

  /// `POST /admin/plans/:id/options`: crea una opción nueva (las
  /// suscripciones vigentes conservan su precio) y desactiva la anterior del
  /// mismo período.
  Json upsertPlanOption(String id, Json body) {
    final p = _plan(id) ?? _notFound('Plan no encontrado');
    final option = _optionInput(id, body);
    final options = [
      for (final o in asJsonList(p['options']))
        o['billingPeriod'] == option['billingPeriod'] && o['isActive'] == true ? {...o, 'isActive': false, 'updatedAt': _now()} : o,
      option,
    ];
    p['options'] = options;
    p['updatedAt'] = _now();
    return p;
  }

  /// `DELETE /admin/plans/:id/options/:optionId`.
  Json deactivatePlanOption(String id, String optionId) {
    final p = _plan(id) ?? _notFound('Plan no encontrado');
    p['options'] = [
      for (final o in asJsonList(p['options'])) o['id'] == optionId ? {...o, 'isActive': false, 'updatedAt': _now()} : o,
    ];
    return adminPlan(id);
  }

  /// `GET /admin/plans/subscriptions` (`AdminSubscriptionPageDto`).
  Json adminSubscriptions({SellerSubscriptionStatus? status, String? sellerId, DateTime? expiringBefore, int page = 1, int limit = 50}) {
    final list = [
      for (final s in _subs)
        if ((status == null || s['status'] == status.api) &&
            (sellerId == null || s['sellerId'] == sellerId) &&
            (expiringBefore == null || (asDate(s['currentPeriodEnd'])?.isBefore(expiringBefore) ?? false)))
          s,
    ]..sort((a, b) => asString(b['createdAt']).compareTo(asString(a['createdAt'])));
    final start = ((page - 1) * limit).clamp(0, list.length);
    final end = (start + limit).clamp(0, list.length);
    return {
      'items': [
        for (final s in list.sublist(start, end))
          {
            ..._subMini(s),
            'seller': {'id': s['sellerId'], 'storeName': CatalogMockData.sellerOf(asString(s['sellerId']))?.storeName ?? ''},
          },
      ],
      'total': list.length,
      'page': page,
      'limit': limit,
    };
  }

  /// `GET /admin/plans/revenue?from=&to=` (`PlanRevenueDto`).
  Json adminPlansRevenue({required DateTime from, required DateTime to}) {
    final byPlan = <String, ({int payments, double amount})>{};
    for (final i in _ref.read(paymentIntentsProvider)) {
      if (i.purpose != PaymentPurpose.subscription || i.status != IntentStatus.paid) continue;
      final at = i.paidAt ?? i.createdAt;
      if (at.isBefore(from) || at.isAfter(to)) continue;
      final sub = _subs.where((s) => s['id'] == i.subscriptionId).firstOrNull;
      final planId = asString(sub?['planId'], 'otros');
      final prev = byPlan[planId] ?? (payments: 0, amount: 0.0);
      byPlan[planId] = (payments: prev.payments + 1, amount: prev.amount + i.totalAmount);
    }
    for (final s in _store.seedRevenue) {
      final at = asDate(s['paidAt'])!;
      if (at.isBefore(from) || at.isAfter(to)) continue;
      final planId = asString(s['planId']);
      final prev = byPlan[planId] ?? (payments: 0, amount: 0.0);
      byPlan[planId] = (payments: prev.payments + 1, amount: prev.amount + asDouble(s['amount']));
    }
    final total = byPlan.values.fold<double>(0, (s, v) => s + v.amount);
    return {
      'from': _iso(from),
      'to': _iso(to),
      'total': _money(total),
      'byPlan': [
        for (final e in byPlan.entries)
          {'plan': _plan(e.key) == null ? null : _planRef(e.key), 'payments': e.value.payments, 'amount': _money(e.value.amount)},
      ],
    };
  }

  /// `POST /admin/plans/sellers/:sellerId/assign { planOptionId, charge?,
  /// periodStart?, periodEnd?, note? }`. Sin `charge` se activa al instante.
  Json adminAssignPlan(String sellerId, Json body) {
    final found = _option(asString(body['planOptionId'])) ?? _notFound('Opción de plan no encontrada');
    final (plan, option) = found;
    final charge = body['charge'] == true && option['billingPeriod'] != 'NONE';
    final current = _activeSub(sellerId);
    if (option['billingPeriod'] == 'NONE') {
      if (current != null) {
        current['status'] = 'CANCELLED';
        current['cancelledAt'] = _now();
      }
      _sellerPlan[sellerId] = asString(plan['id']);
      return {'message': 'Plan ${plan['name']} (solo comisión) asignado', 'scheduled': false, 'subscriptionId': null, 'payment': null, 'subscription': null};
    }
    if (charge) {
      final sub = _newSub(sellerId, plan, option, status: 'PENDING_PAYMENT', note: asStringOrNull(body['note']), assignedBy: 'admin');
      final intent = _subscriptionIntent(asString(sub['id']), asDouble(option['price']));
      sub['paymentIntentId'] = intent.id;
      _subs.add(sub);
      return {'message': 'Se generó el QR de cobro para la tienda', 'scheduled': false, 'subscriptionId': sub['id'], 'payment': _paymentOf(intent.id), 'subscription': _subMini(sub)};
    }
    if (current != null) {
      current['status'] = 'CANCELLED';
      current['cancelledAt'] = _now();
    }
    final start = asDate(body['periodStart']);
    final sub = _newSub(sellerId, plan, option, status: 'ACTIVE', start: start, note: asStringOrNull(body['note']), assignedBy: 'admin');
    final end = asDate(body['periodEnd']);
    if (end != null) sub['currentPeriodEnd'] = _iso(end);
    _subs.add(sub);
    _sellerPlan[sellerId] = asString(plan['id']);
    return {'message': 'Plan ${plan['name']} asignado sin cobro', 'scheduled': false, 'subscriptionId': sub['id'], 'payment': null, 'subscription': _subMini(sub)};
  }

  // ── Semilla ────────────────────────────────────────────────────────

  void _seedPlansState() {
    _store.plans.addAll([for (final p in V4Fixtures.plans) Map<String, dynamic>.of(p)]);
    // TechZone (la tienda del mock): Tienda Oficial anual, como el seed de staging.
    final (oficial, annual) = _option('opt_oficial_year')!;
    _store.subscriptions.add(_newSub('seller_1', oficial, annual, status: 'ACTIVE', start: DateTime.now().subtract(const Duration(days: 120))));
    _store.sellerPlan['seller_1'] = 'plan_oficial';
    final (pro, monthly) = _option('opt_pro_month')!;
    _store.subscriptions.add(_newSub('seller_2', pro, monthly, status: 'ACTIVE', start: DateTime.now().subtract(const Duration(days: 10))));
    _store.sellerPlan['seller_2'] = 'plan_pro';
    // Progreso del premio: 7 de 10 ventas y un premio disponible.
    _store.salesCounted['seller_1'] = 7;
    _store.credits.add({
      'id': 'credit_1',
      'sellerId': 'seller_1',
      'days': 7,
      'status': 'AVAILABLE',
      'planId': 'plan_oficial',
      'salesTarget': 10,
      'reason': 'Premio por 10 ventas concretadas',
      'usedAt': null,
      'placementId': null,
      'createdAt': ago(days: 3),
      'updatedAt': ago(days: 3),
    });
    // Ingresos por planes de los últimos meses (para el panel del admin).
    for (var i = 0; i < 6; i++) {
      _store.seedRevenue.add({'planId': i.isEven ? 'plan_pro' : 'plan_oficial', 'amount': i.isEven ? '149' : '399', 'paidAt': ago(days: 5 + i * 9)});
    }
  }
}

/// Estado mutable del mock v4 (para que las extensiones lo compartan).
class _MockV4Store {
  final List<Json> plans = [];
  final List<Json> subscriptions = [];
  final Map<String, String> sellerPlan = {};
  final List<Json> credits = [];
  final Map<String, int> salesCounted = {};
  final Set<String> countedOrders = {};
  final List<Json> seedRevenue = [];
  final List<Json> identities = [];
  final List<Json> applications = [];
}
