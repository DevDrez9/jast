import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'home_location_provider.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../mock/v4/mock_v4.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../../features/catalog/presentation/models/catalog_models.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../mock/mock_seeds.dart';
import '../network/api/featured_admin_api.dart';
import '../network/api/featured_api.dart';
import '../network/api/home_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import '../network/mappers/catalog_dto_mappers.dart';
import '../network/mappers/commerce_dto_mappers.dart';
import '../network/mappers/store_dto_mappers.dart';
import '../utils/formatters.dart';
import 'catalog_provider.dart';
import 'logistics_provider.dart';
import 'notifications_provider.dart';
import 'orders_provider.dart';
import 'store_provider.dart';

// Destacados pagados (`/featured`, `/admin/featured`). El pago va directo a
// la plataforma (sin escrow) con un QR propio. Con la API: tarifas públicas
// (`GET /featured/rates`), mis destacados (`GET /featured/placements/mine`),
// compra (`POST /featured/placements`) y, para el admin, tarifas,
// destacados, cancelación con reembolso e ingresos.

/// Tarifa por día (`/admin/featured/rates`), por tipo y departamento, con cupos.
class FeaturedRate {
  const FeaturedRate({
    required this.id,
    required this.target,
    required this.pricePerDay,
    this.department,
    this.maxSlots,
    this.minDays = 1,
    this.maxDays = 30,
    this.isActive = true,
  });

  final String id;
  final FeaturedTarget target;
  final BolivianDepartment? department;
  final double pricePerDay;

  /// Cupos simultáneos (null = sin límite; si hay más, rotan por día).
  final int? maxSlots;
  final int minDays;
  final int maxDays;
  final bool isActive;
}

class FeaturedPlacement {
  const FeaturedPlacement({
    required this.id,
    required this.sellerId,
    required this.target,
    required this.days,
    required this.startsAt,
    required this.amount,
    required this.paymentIntentId,
    required this.createdAt,
    required this.department,
    this.productId,
    this.status = PlacementStatus.awaitingPayment,
    this.refundedAmount = 0,
    this.creditId,
    this.isReward = false,
  });

  /// v4: destacado canjeado con un premio (`isReward`): sin QR ni monto.
  final String? creditId;
  final bool isReward;

  final String id;
  final String sellerId;
  final FeaturedTarget target;
  final String? productId;
  final int days;
  final DateTime startsAt;
  final double amount;
  final String paymentIntentId;
  final DateTime createdAt;
  final BolivianDepartment department;
  final PlacementStatus status;
  final double refundedAmount;

  DateTime get endsAt => startsAt.add(Duration(days: days));

  /// Estado según el reloj (el backend rota cada 10 min).
  PlacementStatus get effectiveStatus {
    if (status == PlacementStatus.scheduled || status == PlacementStatus.active) {
      final now = DateTime.now();
      if (now.isAfter(endsAt)) return PlacementStatus.expired;
      if (!now.isBefore(startsAt)) return PlacementStatus.active;
      return PlacementStatus.scheduled;
    }
    return status;
  }

  /// Vence en menos de 24 h (el backend avisa).
  bool get endingSoon => effectiveStatus == PlacementStatus.active && endsAt.difference(DateTime.now()).inHours < 24;

  FeaturedPlacement copyWith({PlacementStatus? status, double? refundedAmount}) => FeaturedPlacement(
        id: id,
        sellerId: sellerId,
        target: target,
        productId: productId,
        days: days,
        startsAt: startsAt,
        amount: amount,
        paymentIntentId: paymentIntentId,
        createdAt: createdAt,
        department: department,
        status: status ?? this.status,
        refundedAmount: refundedAmount ?? this.refundedAmount,
        creditId: creditId,
        isReward: isReward,
      );
}

class FeaturedRatesNotifier extends StateNotifier<List<FeaturedRate>> {
  FeaturedRatesNotifier(this._ref) : super(AppEnv.useMock ? MockSeeds.featuredRates() : const []) {
    if (AppEnv.useApi) load();
  }

  final Ref _ref;
  int _seq = 10;

  /// API: el admin ve todas (`GET /admin/featured/rates`); el resto, las
  /// vigentes (`GET /featured/rates`).
  Future<void> load() async {
    if (AppEnv.useMock) return;
    final auth = _ref.read(authProvider);
    final isAdmin = auth is AuthAuthenticated && auth.isAdmin;
    try {
      final list = isAdmin ? await _ref.read(featuredAdminApiProvider).rates() : await _ref.read(featuredApiProvider).rates();
      if (mounted) state = [for (final r in list) r.toDomain()];
    } catch (_) {}
  }

  /// POST /admin/featured/rates (una por tipo y departamento).
  Future<String?> upsert({
    required FeaturedTarget target,
    BolivianDepartment? department,
    required double pricePerDay,
    int? maxSlots,
    int minDays = 1,
    int maxDays = 30,
    bool isActive = true,
  }) async {
    final existing = state.where((r) => r.target == target && r.department == department).toList();
    final rate = FeaturedRate(
      id: existing.isEmpty ? 'fr_${_seq++}' : existing.first.id,
      target: target,
      department: department,
      pricePerDay: pricePerDay,
      maxSlots: maxSlots,
      minDays: minDays,
      maxDays: maxDays,
      isActive: isActive,
    );
    if (AppEnv.useApi) {
      final error = await apiTry(() => _ref.read(featuredAdminApiProvider).upsertRate(upsertFeaturedRateDtoFrom(rate)));
      if (error == null) await load();
      return error;
    }
    state = existing.isEmpty ? [...state, rate] : [for (final r in state) r.id == rate.id ? rate : r];
    return null;
  }

  /// DELETE /admin/featured/rates/:id.
  Future<String?> remove(String id) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _ref.read(featuredAdminApiProvider).deleteRate(id));
      if (error == null) await load();
      return error;
    }
    state = state.where((r) => r.id != id).toList();
    return null;
  }
}

final featuredRatesProvider = StateNotifierProvider<FeaturedRatesNotifier, List<FeaturedRate>>((ref) {
  ref.watch(sessionScopeProvider);
  return FeaturedRatesNotifier(ref);
});

/// Tarifa que aplica: la del departamento o la general.
FeaturedRate? featuredRateFor(List<FeaturedRate> rates, FeaturedTarget target, BolivianDepartment department) {
  FeaturedRate? general;
  for (final r in rates) {
    if (!r.isActive || r.target != target) continue;
    if (r.department == department) return r;
    if (r.department == null) general = r;
  }
  return general;
}

/// Cupos (GET /featured/availability).
class FeaturedAvailability {
  const FeaturedAvailability({required this.rate, required this.used, required this.total});
  final FeaturedRate? rate;
  final int used;
  final int? total;
  bool get hasRoom => total == null || used < total!;

  /// Si se llenó igual se puede comprar: los destacados rotan por día.
  String get label => total == null
      ? 'Sin límite de cupos'
      : hasRoom
          ? '${total! - used} de $total cupos libres'
          : 'Cupos llenos: tu destacado rotará con los demás';
}

class FeaturedPlacementsNotifier extends StateNotifier<List<FeaturedPlacement>> {
  FeaturedPlacementsNotifier(this._ref, {bool loggedIn = false}) : super(AppEnv.useMock ? MockSeeds.featuredPlacements() : const []) {
    if (AppEnv.useApi && loggedIn) load();
  }

  final Ref _ref;

  /// API: mis destacados (tienda) y, si es admin, todos.
  Future<void> load() async {
    if (AppEnv.useMock) return;
    final auth = _ref.read(authProvider);
    if (auth is! AuthAuthenticated) return;
    final fallback = _departmentOf(CatalogMockData.currentSellerId);
    final byId = <String, FeaturedPlacement>{};
    try {
      if (auth.isSeller) {
        for (final p in await _ref.read(featuredApiProvider).mine()) {
          byId[p.id] = p.toDomain(fallbackDepartment: fallback);
        }
      }
      if (auth.isAdmin) {
        for (final p in await _ref.read(featuredAdminApiProvider).placements()) {
          byId[p.id] = p.toDomain(fallbackDepartment: fallback);
        }
      }
      if (mounted) state = byId.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {}
  }
  int _seq = 10;
  int _intentSeq = 10;

  FeaturedPlacement? _byId(String id) {
    for (final p in state) {
      if (p.id == id) return p;
    }
    return null;
  }

  void _put(FeaturedPlacement p) => state = [for (final x in state) x.id == p.id ? p : x];

  BolivianDepartment _departmentOf(String sellerId) =>
      _ref.read(storePickupProvider(sellerId))?.department ?? BolivianDepartment.laPaz;

  FeaturedAvailability availability(FeaturedTarget target, {String? sellerId}) {
    final department = _departmentOf(sellerId ?? CatalogMockData.currentSellerId);
    final rate = featuredRateFor(_ref.read(featuredRatesProvider), target, department);
    final used = state
        .where((p) => p.target == target && p.department == department && p.effectiveStatus == PlacementStatus.active)
        .length;
    return FeaturedAvailability(rate: rate, used: used, total: rate?.maxSlots);
  }

  /// POST /featured/placements { target, productId?, days, startsAt? } →
  /// QR. Devuelve el QR o el error.
  Future<(PaymentIntent?, String?)> create({required FeaturedTarget target, String? productId, required int days, DateTime? startsAt}) async {
    if (AppEnv.useApi) {
      if (target == FeaturedTarget.product && (productId == null || productId.isEmpty)) {
        return (null, 'Elige el producto que quieres destacar');
      }
      try {
        final r = await _ref.read(featuredApiProvider).create(
              createPlacementDtoFrom(target: target, productId: productId, startsAt: startsAt, days: days),
            );
        final intent = r.paymentIntent.toDomain(qrImage: r.qrData.qrImageBase64, featuredPlacementId: r.placement.id);
        // El QR se paga en la misma pantalla que el del checkout.
        _ref.read(ordersProvider.notifier).applyFromApi(intents: [intent]);
        final placement = r.placement.toDomain(fallbackDepartment: _departmentOf(CatalogMockData.currentSellerId));
        state = [placement, for (final p in state) if (p.id != placement.id) p];
        return (intent, null);
      } catch (e) {
        return (null, apiErrorText(e));
      }
    }
    return _mockCreate(target: target, productId: productId, days: days, startsAt: startsAt);
  }

  (PaymentIntent?, String?) _mockCreate({required FeaturedTarget target, String? productId, required int days, DateTime? startsAt}) {
    final sellerId = CatalogMockData.currentSellerId;
    final department = _departmentOf(sellerId);
    final rate = featuredRateFor(_ref.read(featuredRatesProvider), target, department);
    if (rate == null) return (null, 'No hay tarifa de destacados para tu departamento');
    if (days < rate.minDays || days > rate.maxDays) {
      return (null, 'Elige entre ${rate.minDays} y ${rate.maxDays} días');
    }
    if (target == FeaturedTarget.product && (productId == null || productId.isEmpty)) {
      return (null, 'Elige el producto que quieres destacar');
    }
    final now = DateTime.now();
    final amount = rate.pricePerDay * days;
    final placementId = 'fp_${_seq++}';
    final intent = PaymentIntent(
      id: 'PI-F${_intentSeq++}',
      purpose: PaymentPurpose.featured,
      ownerId: sellerId,
      itemsAmount: amount,
      deliveryAmount: 0,
      status: IntentStatus.awaitingPayment,
      createdAt: now,
      qrExpiresAt: now.add(kOrderQrLifetime),
      featuredPlacementId: placementId,
    );
    state = [
      FeaturedPlacement(
        id: placementId,
        sellerId: sellerId,
        target: target,
        productId: productId,
        days: days,
        startsAt: startsAt ?? now,
        amount: amount,
        paymentIntentId: intent.id,
        createdAt: now,
        department: department,
      ),
      ...state,
    ];
    _ref.read(ordersProvider.notifier).registerIntent(intent);
    return (intent, null);
  }

  /// v4: destacado de premio canjeado (`POST /featured/credits/:id/redeem`):
  /// sin QR ni pago. También sirve para guardar la respuesta de la API.
  void putPlacement(FeaturedPlacement placement) =>
      state = [placement, for (final p in state) if (p.id != placement.id) p];

  /// El QR se pagó: SCHEDULED o ACTIVE según la fecha de inicio.
  void markPaid(String placementId) {
    final p = _byId(placementId);
    if (p == null) return;
    final status = DateTime.now().isBefore(p.startsAt) ? PlacementStatus.scheduled : PlacementStatus.active;
    _put(p.copyWith(status: status));
    _ref.read(notificationsProvider.notifier).notify(
          'Destacado ${status == PlacementStatus.active ? 'activo' : 'programado'}',
          'Tu ${p.target == FeaturedTarget.product ? 'producto' : 'tienda'} aparecerá primero en la portada por ${p.days} días.',
          category: 'Destacados',
          link: '/store/featured',
        );
  }

  /// QR vencido o cancelado sin pago.
  void markUnpaid(String placementId, {required bool cancelled}) {
    final p = _byId(placementId);
    if (p == null || p.status != PlacementStatus.awaitingPayment) return;
    _put(p.copyWith(status: PlacementStatus.cancelled));
  }

  /// PATCH /admin/featured/placements/:id/cancel: reembolso prorrateado de
  /// los días no usados.
  Future<String?> adminCancel(String placementId) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _ref.read(featuredAdminApiProvider).cancel(placementId, const CancelPlacementDto(refund: true)));
      if (error == null) await load();
      return error;
    }
    final p = _byId(placementId);
    if (p == null) return 'Destacado no encontrado';
    final status = p.effectiveStatus;
    if (status != PlacementStatus.active && status != PlacementStatus.scheduled) return 'Solo se cancelan destacados vigentes';
    if (p.isReward) {
      // v4: cancelar un premio no reembolsa; si no había empezado, el premio
      // vuelve a estar disponible.
      _put(p.copyWith(status: PlacementStatus.cancelled));
      if (status == PlacementStatus.scheduled && p.creditId != null) _ref.read(mockV4Provider).restoreCredit(p.creditId!);
      return null;
    }
    final now = DateTime.now();
    final usedDays = status == PlacementStatus.scheduled ? 0 : now.difference(p.startsAt).inDays + 1;
    final unused = (p.days - usedDays).clamp(0, p.days);
    final refund = p.amount * unused / p.days;
    _put(p.copyWith(status: PlacementStatus.cancelled, refundedAmount: refund));
    _ref.read(notificationsProvider.notifier).notify(
          'Destacado cancelado',
          'Te devolvimos ${formatBs(refund)} por los $unused días no usados.',
          category: 'Destacados',
        );
    return null;
  }
}

final featuredPlacementsProvider = StateNotifierProvider<FeaturedPlacementsNotifier, List<FeaturedPlacement>>((ref) {
  final scope = ref.watch(sessionScopeProvider);
  return FeaturedPlacementsNotifier(ref, loggedIn: scope != null);
});

/// Destacados al abrir la pantalla (API: mis destacados y, si es admin, todos).
final featuredPlacementsLoaderProvider = FutureProvider.autoDispose<void>((ref) => ref.read(featuredPlacementsProvider.notifier).load());

/// Portada con la API (`GET /home/featured`): destacados pagados vigentes
/// primero (`sponsored`), luego los más vistos. Los productos y tiendas que
/// llegan se suman al catálogo y al directorio.
final homeFeaturedProductsProvider = FutureProvider<List<HomeFeaturedItemDto>>((ref) async {
  if (AppEnv.useMock) return const [];
  // Los destacados se venden por departamento: los de la ciudad del inicio.
  final department = ref.watch(homeLocationProvider.select((l) => l.department));
  final dto = await ref.read(homeApiProvider).featured(type: 'products', department: department, limit: 20);
  if (ref.mounted) {
    ref.read(productsProvider.notifier).putIfAbsent([for (final i in dto.items) if (!i.isStore) i.toProduct()]);
  }
  return dto.items;
});

final homeFeaturedStoresProvider = FutureProvider<List<HomeFeaturedItemDto>>((ref) async {
  if (AppEnv.useMock) return const [];
  final department = ref.watch(homeLocationProvider.select((l) => l.department));
  final dto = await ref.read(homeApiProvider).featured(type: 'stores', department: department, limit: 20);
  if (!ref.mounted) return dto.items;
  for (final i in dto.items) {
    if (i.isStore && CatalogMockData.sellerOf(i.id) == null) CatalogMockData.registerSeller(i.toStore());
  }
  return dto.items;
});

final homeOffersProvider = FutureProvider<List<Product>>((ref) async {
  const limit = 50;
  final (department, city) = ref.watch(homeLocationProvider.select(
    (location) => (location.department, location.national ? null : location.city.trim()),
  ));
  if (AppEnv.useMock) {
    final area = HomeCatalogPhase('', department: department, city: city);
    final now = DateTime.now();
    return ref.watch(catalogProvider).where((product) {
      final expires = product.activeOffer?.endDate;
      return product.canBuy && product.hasOffer && area.matches(product) &&
          (expires == null || expires.isAfter(now));
    }).take(limit).toList();
  }

  final dto = await ref.read(homeApiProvider).offers(department: department, city: city, limit: limit);
  final products = [
    for (final item in dto.items)
      if (!item.isStore) item.toProduct(),
  ].where((product) => product.hasOffer).toList();
  if (ref.mounted) ref.read(productsProvider.notifier).putIfAbsent(products);
  return products;
}, retry: (_, _) => null);

/// GET /featured/placements/mine.
final myPlacementsProvider = Provider<List<FeaturedPlacement>>((ref) {
  return ref.watch(featuredPlacementsProvider).where((p) => p.sellerId == CatalogMockData.currentSellerId).toList();
});

/// Destacados vigentes de la portada (primero en `GET /home/featured`).
final sponsoredProductIdsProvider = Provider<List<String>>((ref) {
  if (AppEnv.useApi) {
    return [for (final i in ref.watch(homeFeaturedProductsProvider).value ?? const <HomeFeaturedItemDto>[]) if (i.sponsored) i.id];
  }
  return [
    for (final p in ref.watch(featuredPlacementsProvider))
      if (p.target == FeaturedTarget.product && p.effectiveStatus == PlacementStatus.active && p.productId != null) p.productId!,
  ];
});

final sponsoredStoreIdsProvider = Provider<List<String>>((ref) {
  if (AppEnv.useApi) {
    return [for (final i in ref.watch(homeFeaturedStoresProvider).value ?? const <HomeFeaturedItemDto>[]) if (i.sponsored) i.id];
  }
  return [
    for (final p in ref.watch(featuredPlacementsProvider))
      if (p.target == FeaturedTarget.store && p.effectiveStatus == PlacementStatus.active) p.sellerId,
  ];
});

final _previousHomeStoreIdsProvider = Provider.family<List<String>, String?>((ref, city) => []);

/// La portada baraja el ranking por carga. La búsqueda conserva su orden.
final homeRankedStoresProvider = FutureProvider.family<List<SellerData>, String?>((ref, city) async {
  final stores = await ref.watch(topRatedStoresProvider(city).future);
  if (!ref.mounted) return stores;
  final sponsored = ref.read(sponsoredStoreIdsProvider).toSet();
  final organic = stores.where((s) => !sponsored.contains(s.sellerId)).toList()..shuffle();
  final previous = ref.read(_previousHomeStoreIdsProvider(city));
  if (organic.length > 1 && listEquals(
    organic.map((s) => s.sellerId).toList(),
    previous.where((id) => !sponsored.contains(id)).toList(),
  )) {
    organic.add(organic.removeAt(0));
  }
  final ranked = [...organic, for (final s in stores) if (sponsored.contains(s.sellerId)) s];
  previous
    ..clear()
    ..addAll(ranked.map((s) => s.sellerId));
  return ranked;
});

/// GET /admin/featured/revenue: cobrado menos reembolsos.
/// `GET /admin/featured/revenue?from=&to=` (v3): `{ from, to, total, count,
/// days[{ date, amount, count }] }`, con el día en hora de Bolivia.
class FeaturedRevenue {
  const FeaturedRevenue({required this.from, required this.to, required this.total, required this.count, required this.days});
  final DateTime from;
  final DateTime to;
  final double total;
  final int count;
  final List<({DateTime date, double amount, int count})> days;
}

/// Ingresos de los últimos 30 días (destacados pagados, menos reembolsos).
final featuredRevenueProvider = Provider<FeaturedRevenue>((ref) {
  final to = DateTime.now();
  final from = to.subtract(const Duration(days: 30));
  if (AppEnv.useApi) {
    return ref.watch(_featuredRevenueRemote).value ?? FeaturedRevenue(from: from, to: to, total: 0, count: 0, days: const []);
  }
  final paid = ref
      .watch(featuredPlacementsProvider)
      .where((p) =>
          p.createdAt.isAfter(from) &&
          (p.status == PlacementStatus.scheduled ||
              p.status == PlacementStatus.active ||
              p.status == PlacementStatus.expired ||
              (p.status == PlacementStatus.cancelled && p.refundedAmount > 0)))
      .toList();
  final byDay = <DateTime, ({double amount, int count})>{};
  for (final p in paid) {
    final d = DateTime(p.createdAt.year, p.createdAt.month, p.createdAt.day);
    final prev = byDay[d] ?? (amount: 0.0, count: 0);
    byDay[d] = (amount: prev.amount + p.amount - p.refundedAmount, count: prev.count + 1);
  }
  final days = [for (final e in byDay.entries) (date: e.key, amount: e.value.amount, count: e.value.count)]
    ..sort((a, b) => b.date.compareTo(a.date));
  return FeaturedRevenue(
    from: from,
    to: to,
    total: paid.fold<double>(0, (s, p) => s + p.amount - p.refundedAmount),
    count: paid.length,
    days: days,
  );
});

/// `GET /admin/featured/revenue?from=&to=` (últimos 30 días, ADMIN).
final _featuredRevenueRemote = FutureProvider.autoDispose<FeaturedRevenue>((ref) async {
  final to = DateTime.now();
  final from = to.subtract(const Duration(days: 30));
  String day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  return (await ref.read(featuredAdminApiProvider).revenue(from: day(from), to: day(to))).toDomain();
});

/// `GET /featured/availability?target=&days=&from=` (API): precio, rango de
/// días y cupos libres para la tienda logueada. En demo no se usa (la hoja
/// calcula con [FeaturedPlacementsNotifier.availability]).
final featuredAvailabilityProvider =
    FutureProvider.autoDispose.family<FeaturedAvailability, ({FeaturedTarget target, int days, DateTime? from})>((ref, k) async {
  try {
    String? day(DateTime? d) => d == null ? null : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final a = await ref.read(featuredApiProvider).availability(target: k.target, days: k.days, from: day(k.from));
    final rate = FeaturedRate(
      id: a.rateId,
      target: k.target,
      pricePerDay: a.pricePerDay,
      maxSlots: a.maxSlots,
      minDays: a.minDays,
      maxDays: a.maxDays,
    );
    final total = a.maxSlots;
    final left = a.slotsLeft;
    return FeaturedAvailability(rate: rate, used: total == null || left == null ? 0 : (total - left).clamp(0, total), total: total);
  } catch (_) {
    // Sin tarifa para el departamento (o días fuera de rango): sin precio.
    return const FeaturedAvailability(rate: null, used: 0, total: null);
  }
});
