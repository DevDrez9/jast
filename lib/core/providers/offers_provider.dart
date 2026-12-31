import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/catalog/presentation/models/catalog_models.dart';
import '../../features/offers_ranking/domain/offer_model.dart';
import '../constants/app_enums.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../auth/auth_provider.dart';
import '../config/app_env.dart';
import '../mock/mock_seeds.dart';
import '../network/api/offers_api.dart';
import '../network/api_call.dart';
import '../network/mappers/catalog_dto_mappers.dart';
import 'catalog_provider.dart';

/// Ofertas de la tienda del usuario. Crear o cancelar una oferta cambia el
/// precio del producto en el catálogo (productsProvider). API:
/// `GET /offers/mine`, `POST /offers` y `PATCH /offers/:id/cancel`.
class OffersNotifier extends StateNotifier<List<Offer>> {
  OffersNotifier(this._ref, {bool loggedIn = false})
      : super(AppEnv.useMock ? MockSeeds.myOffers(CatalogMockData.currentSellerId) : const []) {
    if (AppEnv.useApi && loggedIn) load();
  }

  final Ref _ref;

  OffersApi get _api => _ref.read(offersApiProvider);

  /// GET /offers/mine (solo tiendas; para el resto responde 403 y queda vacío).
  Future<void> load() async {
    if (AppEnv.useMock) return;
    try {
      final list = [for (final o in await _api.getMyOffers()) o.toDomain()];
      if (mounted) state = list;
    } catch (_) {}
  }

  /// Crea la oferta y aplica el precio rebajado al producto.
  /// Si el producto ya tenía una oferta activa, la reemplaza. Devuelve el
  /// error o null.
  Future<String?> create(Offer offer) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.createOffer(createOfferDtoFrom(offer)));
      if (error == null) {
        await load();
        // El precio con oferta lo calcula el backend.
        await _ref.read(productsProvider.notifier).fetch(offer.productId).catchError((_) => null);
      }
      return error;
    }
    _mockCreate(offer);
    return null;
  }

  void _mockCreate(Offer offer) {
    final products = _ref.read(productsProvider.notifier);
    final product = _ref.read(productByIdProvider(offer.productId));
    if (product == null) return;
    state = [
      offer,
      for (final o in state)
        if (o.productId == offer.productId && o.status == OfferStatus.active)
          o.copyWith(status: OfferStatus.cancelled)
        else
          o,
    ];
    products.update(
      product.copyWith(
        activeOffer: OfferDetails(
          offerPrice: offer.applyTo(product.price),
          endDate: offer.endDate,
          isPercentage: offer.discountType == OfferDiscountType.percentage,
        ),
      ),
    );
  }

  /// Cancela la oferta y el producto vuelve a su precio de lista.
  Future<String?> cancel(String offerId) async {
    if (AppEnv.useApi) {
      String? productId;
      for (final o in state) {
        if (o.id == offerId) productId = o.productId;
      }
      final error = await apiTry(() => _api.cancelOffer(offerId));
      if (error == null) {
        await load();
        if (productId != null) await _ref.read(productsProvider.notifier).fetch(productId).catchError((_) => null);
      }
      return error;
    }
    _mockCancel(offerId);
    return null;
  }

  void _mockCancel(String offerId) {
    String? productId;
    for (final o in state) {
      if (o.id == offerId) productId = o.productId;
    }
    if (productId == null) return;
    state = [
      for (final o in state)
        o.id == offerId ? o.copyWith(status: OfferStatus.cancelled) : o,
    ];
    final product = _ref.read(productByIdProvider(productId));
    if (product != null) {
      _ref.read(productsProvider.notifier).update(product.copyWith(clearOffer: true));
    }
  }
}

final offersProvider = StateNotifierProvider<OffersNotifier, List<Offer>>((ref) {
  final scope = ref.watch(sessionScopeProvider);
  return OffersNotifier(ref, loggedIn: scope != null);
});

/// Ofertas de la tienda del usuario logueado (más recientes primero).
final myOffersProvider = Provider<List<Offer>>((ref) {
  // Con la API, `GET /offers/mine` ya trae solo las de la tienda: no se
  // filtra por los productos cargados (si «Mi tienda» no se había abierto,
  // la lista salía vacía).
  final mine = ref.watch(myProductsProvider).map((p) => p.id).toSet();
  final list = ref.watch(offersProvider).where((o) => AppEnv.useApi || mine.contains(o.productId)).toList();
  list.sort((a, b) {
    if (a.status == OfferStatus.active && b.status != OfferStatus.active) return -1;
    if (b.status == OfferStatus.active && a.status != OfferStatus.active) return 1;
    return b.endDate.compareTo(a.endDate);
  });
  return list;
});

/// Productos del vendedor que se pueden poner en oferta (activos y con stock).
final offerableProductsProvider = Provider<List<Product>>((ref) {
  return ref
      .watch(myProductsProvider)
      .where((p) => p.status == ProductStatus.active && !p.isOutOfStock)
      .toList();
});
