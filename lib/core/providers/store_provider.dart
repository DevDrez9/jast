import '../mock/fixtures/store_banner_fixture.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/delivery_zones.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/catalog/data/store_repository.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../../features/catalog/presentation/models/catalog_models.dart';
import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../network/api/payments_api.dart';
import '../network/api/stores_api.dart';
import '../network/dto/dto.dart';
import '../network/dto/store_discovery.dart';
import 'catalog_provider.dart' show errorMessage, publicStoreProvider;
import 'logistics_provider.dart';
import '../mock/v4/mock_v4.dart';
import '../v4/v4_providers.dart' show v4RefreshProvider;

/// Cuenta bancaria del vendedor (donde se liberan los pagos en custodia).
/// El backend guarda **una sola** cuenta (`PATCH /stores/bank-details`
/// la crea o reemplaza; `GET` la devuelve enmascarada) y no tiene borrar.
/// El estado es una lista de 0 o 1 elementos.
class BankDetailsNotifier extends StateNotifier<List<BankDetail>> {
  BankDetailsNotifier(this._ref) : super(AppEnv.useMock ? CatalogMockData.mockBankDetails.take(1).toList() : const []);

  final Ref _ref;
  StoreRepository get _repo => _ref.read(storeRepositoryProvider);

  /// Estado inicial desde GET /users/me (`hasBankAccount`, `bankName`)
  /// mientras llega el detalle enmascarado.
  void setFromSession({required bool hasAccount, String? bankName}) {
    state = hasAccount ? [BankDetail(bankName: bankName ?? 'Cuenta configurada', bankCode: '', accountNumber: '****')] : const [];
  }

  /// GET /stores/bank-details.
  Future<void> load() async {
    if (AppEnv.useMock) return;
    try {
      final d = await _repo.bankDetails();
      state = d == null ? const [] : [d];
    } catch (_) {}
  }

  /// PATCH /stores/bank-details: reemplaza la cuenta. Devuelve el error o null.
  Future<String?> save(BankDetail detail) async {
    if (AppEnv.useApi) {
      try {
        await _repo.updateBankDetails(detail);
      } catch (e) {
        return errorMessage(e);
      }
    }
    state = [detail];
    return null;
  }

  /// Solo para el mock de una tienda nueva (sin cuenta configurada).
  void reset() => state = const [];
}

final bankDetailsProvider =
    StateNotifierProvider<BankDetailsNotifier, List<BankDetail>>((ref) => BankDetailsNotifier(ref));

/// `sellerProfile.hasBankAccount` de GET /users/me.
final hasBankAccountProvider = Provider<bool>((ref) => ref.watch(bankDetailsProvider).isNotEmpty);

/// Perfil editable de la tienda (`PATCH /stores/profile`). La tienda nace
/// con nombre provisional `Tienda-xxxxxxxx`, LA_PAZ y ciudad "Por definir".
/// La dirección de recojo vive en [storePickupsProvider] (es lo que usa el
/// checkout para calcular el envío).
class StoreProfileState {
  const StoreProfileState({
    required this.storeName,
    required this.department,
    required this.city,
    this.logoUrl,
    this.bannerUrl,
    this.autoReplyEnabled = false,
    this.autoReplyTemplate,
    this.description,
    this.storeCategoryId,
    this.categories = const [],
    this.mapSettings = const StoreMapSettingsDto(),
    this.showWhatsapp = true,
  });

  /// «Sobre la tienda» (`description`, v3): en `PATCH /stores/profile`,
  /// `GET /stores/:sellerId` y `GET /users/me`.
  final String? description;

  final String storeName;
  final String? storeCategoryId;
  final List<IdNameDto> categories;
  final BolivianDepartment department;
  final String city;
  final String? logoUrl;
  final String? bannerUrl;
  final StoreMapSettingsDto mapSettings;
  final bool showWhatsapp;

  /// Respuesta automática del chat: al abrir una conversación nueva llega un
  /// mensaje AUTO_REPLY con precio, oferta, stock, tallas, medidas y envío.
  final bool autoReplyEnabled;
  final String? autoReplyTemplate;

  bool get isProvisional => storeName.startsWith('Tienda-') || city.isEmpty || city == 'Por definir';

  StoreProfileState copyWith({
    List<IdNameDto>? categories,
    String? storeName,
    BolivianDepartment? department,
    String? city,
    String? logoUrl,
    String? bannerUrl,
    bool? autoReplyEnabled,
    String? autoReplyTemplate,
    String? description,
    StoreMapSettingsDto? mapSettings,
    bool? showWhatsapp,
  }) =>
      StoreProfileState(
        description: description ?? this.description,
        storeName: storeName ?? this.storeName,
        categories: categories ?? this.categories,
        storeCategoryId: categories?.firstOrNull?.id ?? storeCategoryId,
        department: department ?? this.department,
        city: city ?? this.city,
        logoUrl: logoUrl ?? this.logoUrl,
        bannerUrl: bannerUrl ?? this.bannerUrl,
        autoReplyEnabled: autoReplyEnabled ?? this.autoReplyEnabled,
        autoReplyTemplate: autoReplyTemplate ?? this.autoReplyTemplate,
        mapSettings: mapSettings ?? this.mapSettings,
        showWhatsapp: showWhatsapp ?? this.showWhatsapp,
      );
}

/// Texto por defecto de la respuesta automática.
const kDefaultAutoReply = '¡Hola! Gracias por escribirnos. Te dejamos los datos del producto; en un momento te atiende alguien de la tienda.';

class StoreProfileNotifier extends StateNotifier<StoreProfileState> {
  StoreProfileNotifier(this._ref)
      : super(AppEnv.useMock
            ? const StoreProfileState(
                storeName: 'TechZone Bolivia',
                bannerUrl: mockStoreBannerUrl,
                department: BolivianDepartment.santaCruz,
                city: 'Santa Cruz',
                autoReplyEnabled: true,
                autoReplyTemplate: kDefaultAutoReply,
                description: 'Tecnología original con garantía: celulares, laptops y accesorios. Te asesoramos por el chat antes de comprar.',
              )
            // Con la API llega de GET /users/me (`sellerProfile`).
            : const StoreProfileState(storeName: '', department: BolivianDepartment.laPaz, city: ''));

  final Ref _ref;

  /// Desde GET /users/me → `sellerProfile` (v3: con `description`, recojo
  /// y respuesta automática).
  void setFromSession({
    required String storeName,
    String? storeCategoryId,
    List<IdNameDto> categories = const [],
    BolivianDepartment? department,
    String? city,
    String? logoUrl,
    String? bannerUrl,
    String? description,
    bool autoReplyEnabled = false,
    String? autoReplyTemplate,
    StorePickup? pickup,
    StoreMapSettingsDto mapSettings = const StoreMapSettingsDto(),
    bool showWhatsapp = true,
  }) {
    state = StoreProfileState(
      storeName: storeName,
      categories: categories,
      storeCategoryId: categories.firstOrNull?.id ?? storeCategoryId,
      department: department ?? BolivianDepartment.laPaz,
      city: city ?? '',
      logoUrl: logoUrl,
      bannerUrl: bannerUrl,
      description: description,
      autoReplyEnabled: autoReplyEnabled,
      autoReplyTemplate: autoReplyTemplate,
      mapSettings: mapSettings,
      showWhatsapp: showWhatsapp,
    );
    if (pickup != null) _ref.read(storePickupsProvider.notifier).set(CatalogMockData.currentSellerId, pickup);
  }

  /// PATCH /stores/profile: datos, `description`, dirección de recojo y
  /// respuesta automática. Devuelve el perfil propio completo (v3). En el
  /// backend el nombre es único (409).
  Future<String?> save({
    List<IdNameDto>? categories,
    required String storeName,
    required BolivianDepartment department,
    required String city,
    StorePickup? pickup,
    bool? autoReplyEnabled,
    String? autoReplyTemplate,
    String? description,
    String? logoUrl,
    StoreMapSettingsDto? mapSettings,
  }) async {
    if (AppEnv.useApi) {
      try {
        String? clean(String? v) => v == null || v.trim().isEmpty ? null : v.trim();
        await _ref.read(storesApiProvider).updateStoreProfile(UpdateStoreProfileDto(
              storeName: storeName.trim(),
              categoryIds: categories?.map((c) => c.id).toList(),
              storeCategoryId: categories?.firstOrNull?.id,
              logoUrl: logoUrl,
              department: department,
              city: city,
              description: clean(description),
              // v4: zona + pin de recojo (sin dirección escrita).
              pickupZoneId: pickup?.pickupZone?.id,
              pickupLat: pickup?.lat,
              pickupLng: pickup?.lng,
              pickupReference: clean(pickup?.reference),
              pickupPhone: clean(pickup?.phone),
              pickupHours: clean(pickup?.hours),
              autoReplyEnabled: autoReplyEnabled,
              autoReplyTemplate: clean(autoReplyTemplate),
              mapSettings: mapSettings,
            ));
      } catch (e) {
        return errorMessage(e);
      }
    }
    state = state.copyWith(
      categories: categories,
      storeName: storeName,
      department: department,
      city: city,
      logoUrl: logoUrl,
      autoReplyEnabled: autoReplyEnabled,
      autoReplyTemplate: autoReplyTemplate,
      description: description,
      mapSettings: mapSettings,
    );
    if (pickup != null) _ref.read(storePickupsProvider.notifier).set(CatalogMockData.currentSellerId, pickup);
    if (AppEnv.useMock) _syncMockSeller(pickup);
    _ref.invalidate(publicStoreProvider(CatalogMockData.currentSellerId));
    return null;
  }

  Future<String?> setWhatsappVisibility(bool showWhatsapp) async {
    if (AppEnv.useApi) {
      try {
        await _ref.read(storesApiProvider).updateStoreProfile(
          UpdateStoreProfileDto(showWhatsapp: showWhatsapp),
        );
      } catch (error) {
        return errorMessage(error);
      }
    }
    if (!mounted) return null;
    state = state.copyWith(showWhatsapp: showWhatsapp);
    if (AppEnv.useMock) _syncMockSeller();
    _ref.invalidate(publicStoreProvider(CatalogMockData.currentSellerId));
    return null;
  }

  void _syncMockSeller([StorePickup? pickup]) {
    final seller = CatalogMockData.sellerOf(CatalogMockData.currentSellerId);
    if (seller == null) return;
    CatalogMockData.registerSeller(SellerData(
      sellerId: seller.sellerId,
      categories: state.categories,
      storeName: state.storeName,
      storeIconUrl: state.logoUrl ?? seller.storeIconUrl,
      bannerUrl: state.bannerUrl ?? seller.bannerUrl,
      rating: seller.rating,
      reviewsCount: seller.reviewsCount,
      city: state.city,
      about: state.description ?? seller.about,
      address: pickup?.oneLine ?? seller.address,
      publicPoint: state.mapSettings.showOnMap ? state.mapSettings.point : null,
      publicAddress: state.mapSettings.showOnMap ? state.mapSettings.publicAddress : null,
      hasWhatsapp: state.showWhatsapp,
      userId: seller.userId,
      businesses: seller.businesses,
      productsCount: seller.productsCount,
      followersCount: seller.followersCount,
      createdAt: seller.createdAt,
      isOfficial: seller.isOfficial,
      viewCount: seller.viewCount,
    ));
  }

  Future<void> updateBanner(String url) async {
    if (AppEnv.useApi) {
      await _ref.read(storesApiProvider).updateStoreProfile(
        UpdateStoreProfileDto(bannerUrl: url),
      );
    }
    if (!mounted) return;
    state = state.copyWith(bannerUrl: url);
    if (AppEnv.useMock) _syncMockSeller();
    _ref.invalidate(publicStoreProvider(CatalogMockData.currentSellerId));
    _ref.invalidate(topRatedStoresProvider);
  }

  /// Tienda recién creada por registro con `ci` o `upgrade-to-seller` (mock).
  void resetProvisional() {
    final suffix = DateTime.now().millisecondsSinceEpoch.toRadixString(16);
    state = StoreProfileState(
      storeName: 'Tienda-${suffix.substring(suffix.length - 8)}',
      department: BolivianDepartment.laPaz,
      city: 'Por definir',
    );
  }
}

final storeProfileProvider =
    StateNotifierProvider<StoreProfileNotifier, StoreProfileState>((ref) => StoreProfileNotifier(ref));

/// Ranking de tiendas (`GET /stores/top-rated?city=`).
final topRatedStoresProvider = FutureProvider.family<List<SellerData>, String?>((ref, city) async {
  if (AppEnv.useMock) {
    // Demo: primero las tiendas de esa ciudad (misma zona), luego por rating.
    int local(SellerData s) => city != null && DeliveryZones.sameZone(s.city, city) ? 0 : 1;
    return CatalogMockData.mockSellers.values.toList()
      ..sort((a, b) {
        final byCity = local(a).compareTo(local(b));
        return byCity != 0 ? byCity : b.rating.compareTo(a.rating);
      });
  }
  final stores = await ref.read(storeRepositoryProvider).topRated(city: city);
  for (final s in stores) {
    CatalogMockData.registerSeller(s);
  }
  return stores;
});

String normalizeStoreName(String name) => name.trim().toLowerCase()
    .replaceAll('n\u0303', 'ñ')
    .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
    .replaceAll(RegExp('[áàâä]'), 'a')
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[íìîï]'), 'i')
    .replaceAll(RegExp('[óòôö]'), 'o')
    .replaceAll(RegExp('[úùûü]'), 'u');

// El inicio ya aplica debounce antes de actualizar searchQueryProvider.
final storeSearchProvider = FutureProvider.autoDispose.family<List<SellerData>, String>((ref, term) async {
  final q = term.trim();
  if (q.isEmpty) return const [];
  if (AppEnv.useMock) {
    final key = normalizeStoreName(q);
    return CatalogMockData.mockSellers.values
        .where((s) => normalizeStoreName(s.storeName).contains(key))
        .toList();
  }
  final page = await ref.watch(storeRepositoryProvider).searchStores(q: q);
  if (ref.mounted) {
    for (final seller in page.data) {
      CatalogMockData.registerSeller(seller);
    }
  }
  return page.data;
});

/// Plan que rige hoy para la tienda propia (v4): nombre, comisión, límites y
/// beneficios. Con la API sale de `GET /users/me` (`sellerProfile.plan` +
/// `planTerms`); en demo, del backend simulado. Los detalles de la
/// suscripción (período, renovación, QR pendiente) están en
/// `mySubscriptionProvider`.
class StorePlan {
  const StorePlan({
    required this.code,
    required this.name,
    required this.commission,
    this.productLimit,
    this.salesLimit,
    this.benefits = const [],
  });

  final String code;
  final String name;

  /// `commissionPercentage` vigente. Se congela en cada orden al comprar.
  final double commission;

  /// Productos activos (null = sin límite).
  final int? productLimit;

  /// Ventas por período (null = sin límite).
  final int? salesLimit;
  final List<PlanBenefitCode> benefits;

  String get label => name;
  bool has(PlanBenefitCode code) => benefits.contains(code);

  static const fallback = StorePlan(code: 'BASICO', name: 'Particular', commission: 7, productLimit: 5, salesLimit: 20);
}

/// Con la API: el plan de `GET /users/me` (lo carga la sesión).
final storePlanFromSessionProvider = StateProvider<StorePlan?>((ref) => null);

final storePlanProvider = Provider<StorePlan>((ref) {
  ref.watch(v4RefreshProvider);
  if (AppEnv.useMock) {
    final mock = ref.watch(mockV4Provider);
    final sellerId = CatalogMockData.currentSellerId;
    final plan = mock.currentPlan(sellerId);
    return StorePlan(
      code: plan['code'] as String,
      name: plan['name'] as String,
      commission: mock.commissionOf(sellerId),
      productLimit: plan['activeProductsLimit'] as int?,
      salesLimit: plan['salesLimitPerPeriod'] as int?,
      benefits: [for (final c in PlanBenefitCode.values) if (mock.hasBenefit(sellerId, c)) c],
    );
  }
  return ref.watch(storePlanFromSessionProvider) ?? StorePlan.fallback;
});

// ── Cobros (`GET /payments/my-payouts`) ───────────────────────────────

/// Pago a la tienda (`PayoutLogDto`).
class Payout {
  const Payout({required this.id, required this.amount, required this.createdAt, required this.eventType, this.orderId});
  final String id;
  final double amount;
  final DateTime createdAt;
  final String eventType;
  final String? orderId;

  /// El back manda un evento por paso (`PAYOUT_INITIATED`, `PAYOUT_COMPLETED`,
  /// `PAYOUT_FAILED`): solo `PAYOUT_COMPLETED` es dinero ya transferido.
  bool get isCompleted => eventType == 'PAYOUT_COMPLETED';
}

/// Suma de lo transferido a la tienda (solo `PAYOUT_COMPLETED`, sin duplicar
/// la misma orden).
double releasedFromPayouts(List<Payout> payouts) {
  final seen = <String>{};
  var total = 0.0;
  for (final p in payouts) {
    if (!p.isCompleted) continue;
    if (!seen.add(p.orderId ?? p.id)) continue;
    total += p.amount;
  }
  return total;
}

/// `GET /payments/my-payouts`. En demo, null (la pantalla usa sus datos).
final myPayoutsProvider = FutureProvider.autoDispose<List<Payout>?>((ref) async {
  if (AppEnv.useMock) return null;
  final list = await ref.read(paymentsApiProvider).getSellerPayouts();
  return [
    for (final p in list) Payout(id: p.id, amount: p.amount, createdAt: p.createdAt, eventType: p.eventType, orderId: p.orderId),
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
});
