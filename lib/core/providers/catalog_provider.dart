import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'analytics_provider.dart';
import 'featured_provider.dart';
import 'home_location_provider.dart';
import '../config/app_env.dart';
import '../network/api/categories_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import '../constants/app_enums.dart';
import '../error/app_exception.dart';
import '../../features/catalog/data/catalog_repository.dart';
import '../../features/catalog/data/store_repository.dart';
import '../../features/catalog/presentation/models/catalog_models.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';

/// Mensaje para mostrar de cualquier error (el backend ya los manda en español).
String errorMessage(Object e) => e is AppException ? e.message : 'Ocurrió un error inesperado';

final deletedProductIdsProvider = StateProvider<Set<String>>((ref) => const {});

/// Fuente única de productos. En mock arranca con los datos de ejemplo; en
/// modo API se llena con `GET /products` (catálogo) y `GET /products/mine`
/// (mis publicaciones). Lo que el vendedor crea, edita o pausa se refleja en
/// el catálogo del comprador.
class ProductsNotifier extends StateNotifier<List<Product>> {
  ProductsNotifier(this._ref) : super(AppEnv.useMock ? List.of(CatalogMockData.mockProducts) : const []);

  final Ref _ref;
  Set<String> get _deletedIds => _ref.read(deletedProductIdsProvider);

  CatalogRepository get _repo => _ref.read(catalogRepositoryProvider);

  /// Inserta o reemplaza por id (no toca el resto).
  void upsertAll(List<Product> products) {
    if (products.isEmpty) return;
    final current = {for (final p in state) p.id: p};
    final deleted = _deletedIds;
    final byId = {
      for (final p in products)
        if (!deleted.contains(p.id)) p.id: _keepDetail(p, current[p.id]),
    };
    if (byId.isEmpty) return;
    final kept = [for (final p in state) if (!byId.containsKey(p.id)) p];
    state = [...byId.values, ...kept];
  }

  /// Una tarjeta del listado no trae descripción ni medidas: si ya teníamos
  /// el detalle de ese producto, se conservan (precio, stock y oferta sí se
  /// actualizan con la tarjeta).
  Product _keepDetail(Product incoming, Product? old) {
    if (old == null || !incoming.isSummary || old.isSummary) return incoming;
    return incoming.copyWith(
      description: old.description,
      hasWhatsapp: old.hasWhatsapp,
      audience: incoming.audience ?? old.audience,
      chatGreeting: old.chatGreeting,
      productVariants: incoming.productVariants.isEmpty ? old.productVariants : null,
      measurements: old.measurements,
      variants: old.variants,
      imageUrls: old.imageUrls.length > incoming.imageUrls.length ? old.imageUrls : null,
      subcategoryId: incoming.subcategoryId.isEmpty ? old.subcategoryId : null,
      isSummary: false,
    );
  }

  /// GET /products?sellerId=&page= (página pública de una tienda). Devuelve
  /// si quedan más páginas.
  Future<bool> loadStore(String sellerId, {int page = 1}) async {
    final result = await _repo.search(sellerId: sellerId, page: page, limit: 30);
    upsertAll(result.items);
    return result.hasMore;
  }

  /// GET /products/mine.
  Future<void> loadMine({bool allPages = false}) async {
    if (AppEnv.useMock) return;
    final repo = _repo;
    var result = await repo.mine();
    final products = [...result.items];
    while (mounted && allPages && result.items.isNotEmpty && result.hasMore) {
      result = await repo.mine(page: result.page + 1);
      products.addAll(result.items);
    }
    if (mounted) upsertAll(products);
  }

  /// GET /products/:id (detalle; trae stock y oferta al día).
  Future<Product?> fetch(String id) async {
    if (_deletedIds.contains(id)) return null;
    try {
      final product = await _repo.product(id);
      if (!mounted || _deletedIds.contains(id)) return null;
      upsertAll([product]);
      return product;
    } on AppException catch (error) {
      if (mounted && AppEnv.useApi && error.isStorePausedNotFound) {
        final sellerId = state.where((p) => p.id == id).firstOrNull?.sellerId;
        if (sellerId == null || sellerId.isEmpty) {
          remove(id);
        } else {
          removeSeller(sellerId);
        }
      }
      rethrow;
    }
  }

  /// GET /stores/:sellerId (perfil público).
  Future<SellerData> fetchStoreProfile(String sellerId) async {
    try {
      return await _ref.read(storeRepositoryProvider).publicStore(sellerId);
    } on AppException catch (error) {
      if (mounted && AppEnv.useApi && error.isStorePausedNotFound) {
        removeSeller(sellerId);
      }
      rethrow;
    }
  }

  /// Agrega los que no están (resúmenes de favoritos, compras o ventas): no
  /// pisa un producto completo ya cargado.
  void putIfAbsent(List<Product> products) {
    final known = {for (final p in state) p.id};
    final deleted = _deletedIds;
    final fresh = [for (final p in products) if (!known.contains(p.id) && !deleted.contains(p.id) && p.id.isNotEmpty) p];
    if (fresh.isNotEmpty) state = [...state, ...fresh];
  }

  /// Cambio local (mock de stock reservado, sincronización).
  void update(Product product) {
    state = [
      for (final p in state) p.id == product.id ? product : p,
    ];
  }

  void add(Product product) => state = [product, ...state];

  void _refreshHomeProducts() {
    if (AppEnv.useMock) return;
    if (_ref.read(homeScrollProvider).offset > 0) return;
    _ref.invalidate(catalogFeedProvider);
    _ref.invalidate(homeFeaturedProductsProvider);
    _ref.invalidate(homeOffersProvider);
  }

  /// POST /products. Devuelve el error del backend o null.
  Future<String?> create(Product product) async {
    if (AppEnv.useMock) {
      add(product);
      _refreshHomeProducts();
      return null;
    }
    try {
      add(await _repo.create(product));
      _refreshHomeProducts();
      return null;
    } catch (e) {
      return errorMessage(e);
    }
  }

  /// PATCH /products/:id (+ PATCH /products/:id/status si cambió el estado).
  Future<String?> saveEdits(Product product, {ProductStatus? previousStatus}) async {
    if (AppEnv.useMock) {
      update(product);
      _refreshHomeProducts();
      return null;
    }
    Product? before;
    for (final p in state) {
      if (p.id == product.id) before = p;
    }
    var updated = false;
    try {
      var saved = await _repo.update(product,
        clearCostPrice: before?.costPrice != null && product.costPrice == null,
        clearAudience: before?.audience != null && product.audience == null,
      );
      updated = true;
      if (previousStatus != null && previousStatus != product.status) {
        await _repo.setStatus(product.id, product.status);
        saved = saved.copyWith(status: product.status);
      }
      update(saved);
      _refreshHomeProducts();
      return null;
    } catch (e) {
      // El PATCH principal puede haber tenido éxito antes del cambio de estado.
      if (updated) _refreshHomeProducts();
      return errorMessage(e);
    }
  }

  /// PATCH /products/:id/status: pausar ↔ reactivar.
  Future<String?> toggleStatus(String productId) async {
    Product? current;
    for (final p in state) {
      if (p.id == productId) current = p;
    }
    if (current == null) return 'Producto no encontrado';
    final next = current.status == ProductStatus.active ? ProductStatus.paused : ProductStatus.active;
    if (AppEnv.useApi) {
      try {
        await _repo.setStatus(productId, next);
      } catch (e) {
        return errorMessage(e);
      }
    }
    update(current.copyWith(status: next));
    _refreshHomeProducts();
    return null;
  }

  /// DELETE /products/:id: baja definitiva.
  Future<String?> delete(String productId) async {
    if (AppEnv.useApi) {
      try {
        await _repo.delete(productId);
      } catch (e) {
        return errorMessage(e);
      }
    }
    markDeleted(productId);
    if (AppEnv.useApi && _ref.read(homeScrollProvider).offset <= 0) {
      _ref.invalidate(catalogFeedProvider);
    }
    return null;
  }

  void markDeleted(String productId) {
    final deleted = _ref.read(deletedProductIdsProvider.notifier);
    deleted.state = {...deleted.state, productId};
    remove(productId);
    _ref.invalidate(productDetailProvider(productId));
    if (AppEnv.useApi) {
      _ref.invalidate(homeFeaturedProductsProvider);
      _ref.invalidate(homeOffersProvider);
    }
  }

  void remove(String productId) => removeWhere((p) => p.id == productId);

  void removeSeller(String sellerId) => removeWhere((p) => p.sellerId == sellerId);

  void removeWhere(bool Function(Product) predicate) {
    final remaining = state.where((p) => !predicate(p)).toList();
    if (remaining.length != state.length) state = remaining;
  }
}

final productsProvider =
    StateNotifierProvider<ProductsNotifier, List<Product>>((ref) {
  return ProductsNotifier(ref);
});

/// Productos visibles para compradores (solo activos).
final catalogProvider = Provider<List<Product>>((ref) {
  return ref
      .watch(productsProvider)
      .where((p) => p.status == ProductStatus.active)
      .toList();
});

/// Productos del vendedor logueado (todas sus publicaciones, cualquier estado).
final myProductsProvider = Provider<List<Product>>((ref) {
  return ref
      .watch(productsProvider)
      .where((p) => p.sellerId == CatalogMockData.currentSellerId)
      .toList();
});

/// Productos públicos de una tienda.
final storeProductsProvider =
    Provider.family<List<Product>, String>((ref, sellerId) {
  return ref.watch(catalogProvider).where((p) => p.sellerId == sellerId).toList();
});

final productByIdProvider = Provider.family<Product?, String>((ref, id) {
  for (final p in ref.watch(productsProvider)) {
    if (p.id == id) return p;
  }
  return null;
});

/// Detalle desde la API (`GET /products/:id`): refresca stock y oferta, y
/// sirve para abrir un producto que no está en la lista (enlace directo).
/// autoDispose: se vuelve a pedir cada vez que se abre el detalle (antes
/// quedaba en caché y el stock no bajaba después de comprar).
final productDetailProvider = FutureProvider.autoDispose.family<Product?, String>((ref, id) async {
  if (AppEnv.useMock) return null;
  return ref.read(productsProvider.notifier).fetch(id);
});

/// Categorías con subcategorías (`GET /categories`). Las administra el ADMIN.
class CategoriesNotifier extends StateNotifier<List<Category>> {
  CategoriesNotifier(this._ref) : super(AppEnv.useMock ? List.of(CatalogMockData.categories) : const []) {
    if (AppEnv.useApi) load();
  }

  final Ref _ref;
  CatalogRepository get _repo => _ref.read(catalogRepositoryProvider);

  /// Reintentos si `GET /categories` falla al abrir la app (túnel lento,
  /// red al despertar el teléfono). Antes quedaba solo «Todos» hasta
  /// reiniciar la app.
  static const _retryDelays = [Duration(seconds: 3), Duration(seconds: 10), Duration(seconds: 30)];
  Future<void>? _loading;

  Future<void> load({int attempt = 0}) => _loading ??= _load(attempt).whenComplete(() {
    _loading = null;
  });

  Future<void> _load(int attempt) async {
    try {
      final categories = await _repo.categories();
      if (mounted) {
        state = categories;
        CatalogMockData.registerCategories(categories);
      }
    } catch (_) {
      // El catálogo muestra su propio estado de error; aquí no bloquea.
      if (mounted && state.isEmpty && attempt < _retryDelays.length) {
        Future<void>.delayed(_retryDelays[attempt], () {
          if (mounted && state.isEmpty) load(attempt: attempt + 1);
        });
      }
    }
  }

  /// Refrescar la portada o «Reintentar»: vuelve a pedirlas si faltan.
  void reloadIfEmpty() {
    if (AppEnv.useApi && state.isEmpty) load();
  }

  CategoriesApi get _api => _ref.read(categoriesApiProvider);

  /// POST/PATCH /categories (ADMIN). Devuelve el error o null.
  Future<String?> save(Category category) async {
    final loading = _loading;
    if (loading != null) await loading;
    if (!mounted) return null;
    final previous = state.where((c) => c.id == category.id).firstOrNull;
    var saved = category;
    if (AppEnv.useApi) {
      final image = category.imageUrl.trim().isEmpty ? null : category.imageUrl.trim();
      final error = await apiTry(() async {
        final entity = previous != null
            ? await _api.updateCategory(
                category.id,
                UpdateCategoryDto(
                  name: category.name,
                  imageUrl: image,
                  clearImageUrl: image == null && previous.imageUrl.isNotEmpty,
                  requiresMeasurements: category.requiresMeasurements,
                ),
              )
            : await _api.createCategory(
                CreateCategoryDto(name: category.name, imageUrl: image, requiresMeasurements: category.requiresMeasurements),
              );
        saved = Category(
          id: entity.id,
          name: entity.name,
          imageUrl: entity.imageUrl ?? '',
          requiresMeasurements: entity.requiresMeasurements,
          subcategories: mounted
              ? state.where((c) => c.id == entity.id).firstOrNull?.subcategories ?? category.subcategories
              : category.subcategories,
        );
      });
      if (error != null || !mounted) return error;
    }
    final current = state;
    state = current.any((c) => c.id == saved.id)
        ? [for (final c in current) c.id == saved.id ? saved : c]
        : [...current, saved];
    if (AppEnv.useApi) CatalogMockData.registerCategories(state);
    return null;
  }

  /// DELETE /categories/:id (409 si tiene productos).
  Future<String?> remove(String id) async {
    if (AppEnv.useApi) {
      try {
        await _repo.deleteCategory(id);
      } catch (e) {
        return errorMessage(e);
      }
    }
    state = state.where((c) => c.id != id).toList();
    return null;
  }

  /// POST /categories/:id/subcategories o PATCH /categories/subcategories/:id
  /// (nombre y medidas obligatorias por talla, en snake_case).
  Future<String?> saveSubcategory(String categoryId, Subcategory sub, {required bool isNew}) async {
    if (AppEnv.useApi) {
      final fields = sub.measurementFields.isEmpty ? null : sub.measurementFields;
      final error = await apiTry(() async {
        if (isNew) {
          await _api.createSubcategory(categoryId, CreateSubcategoryDto(name: sub.name, measurementFields: fields));
        } else {
          await _api.updateSubcategory(sub.id, UpdateSubcategoryDto(name: sub.name, measurementFields: sub.measurementFields));
        }
      });
      if (error == null) await load();
      return error;
    }
    state = [
      for (final c in state)
        if (c.id == categoryId)
          Category(
            id: c.id,
            name: c.name,
            imageUrl: c.imageUrl,
            requiresMeasurements: c.requiresMeasurements,
            subcategories: isNew ? [...c.subcategories, sub] : [for (final x in c.subcategories) x.id == sub.id ? sub : x],
          )
        else
          c,
    ];
    CatalogMockData.registerCategories(state);
    return null;
  }

  /// DELETE /categories/subcategories/:id (409 si tiene productos).
  Future<String?> removeSubcategory(String categoryId, String subcategoryId) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.deleteSubcategory(subcategoryId));
      if (error == null) await load();
      return error;
    }
    state = [
      for (final c in state)
        if (c.id == categoryId)
          Category(
            id: c.id,
            name: c.name,
            imageUrl: c.imageUrl,
            requiresMeasurements: c.requiresMeasurements,
            subcategories: [for (final x in c.subcategories) if (x.id != subcategoryId) x],
          )
        else
          c,
    ];
    return null;
  }
}

final categoriesProvider =
    StateNotifierProvider<CategoriesNotifier, List<Category>>((ref) => CategoriesNotifier(ref));

/// Nombre de la categoría seleccionada o 'Todos'.
final selectedCategoryProvider = StateProvider<String>((ref) => 'Todos');
final catalogAudienceProvider = StateProvider<String?>((ref) => null);
final catalogAudienceSupportedProvider = StateProvider<bool>((ref) => true);

void _disableAudience(Ref ref) {
  ref.read(catalogAudienceSupportedProvider.notifier).state = false;
  // El cambio reinicia la búsqueda desde la primera página sin público.
  ref.read(catalogAudienceProvider.notifier).state = null;
}

final searchQueryProvider = StateProvider<String>((ref) => '');

/// Orden del catálogo (`GET /products?sort=mix|recent|popular`).
enum CatalogSort { mix, recent, popular }

final catalogSortProvider = StateProvider<CatalogSort>((ref) => CatalogSort.mix);

bool _isAudienceError(AppException error) =>
    RegExp(r'\b(?:audience|público)\b', caseSensitive: false)
        .hasMatch('${error.message} ${error.errorDetails}');

typedef CatalogFilters = ({
  String query,
  String category,
  String? categoryId,
  String? audience,
  CatalogSort sort,
  HomeLocationKey location,
});

class HomeScrollMemory {
  double offset = 0;
  bool userRefresh = false;
  CatalogFilters? loadedFilters;
}
final homeScrollProvider = Provider((ref) => HomeScrollMemory());
final homeReselectProvider = StateProvider<int>((ref) => 0);

List<String> mergeCatalogIds(List<String> ids, Iterable<String> incoming) =>
    {...ids, ...incoming}.toList();

final catalogLoadedAtProvider = StateProvider<DateTime?>((ref) => null);

/// Carga del catálogo de Inicio con los filtros y las fases de la ciudad.
final catalogFeedProvider = FutureProvider<void>((ref) async {
  if (AppEnv.useMock) {
    await Future<void>.delayed(const Duration(milliseconds: 650));
    return;
  }
  final locationKey = ref.watch(homeLocationProvider.select((value) => value.searchKey));
  final location = ref.read(homeLocationProvider);
  final q = ref.watch(searchQueryProvider).trim();
  final selected = ref.watch(selectedCategoryProvider);
  final audience = ref.watch(catalogAudienceProvider);
  final sort = ref.watch(catalogSortProvider);
  final categoryId = selected == 'Todos'
      ? null
      : ref.watch(categoriesProvider.select(
          (categories) => categories.where((c) => c.name == selected).firstOrNull?.id,
        ));
  final memory = ref.read(homeScrollProvider);
  final filters = (
    query: q,
    category: selected,
    categoryId: categoryId,
    audience: audience,
    sort: sort,
    location: locationKey,
  );
  bool isCurrent() => ref.mounted && ref.read(homeLocationProvider).searchKey == locationKey;
  if (q.isNotEmpty) {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!isCurrent()) return;
  }

  final search = _CatalogSearch(filters, location.catalogPhases);
  final items = await search.load(ref, const [], isCurrent);
  if (items == null || !isCurrent()) return;
  if (!memory.userRefresh && memory.offset > 0 && memory.loadedFilters == filters) return;
  memory.loadedFilters = filters;
  ref.read(productsProvider.notifier).upsertAll(items);
  ref.read(catalogIdsProvider.notifier).state = mergeCatalogIds(const [], items.map((p) => p.id));
  ref.read(catalogPagerProvider.notifier)._reset(search);
  ref.read(catalogLoadedAtProvider.notifier).state = DateTime.now();
  memory.userRefresh = false;
}, retry: (count, error) => error is AppException && error.statusCode == 400
    ? null
    : ProviderContainer.defaultRetry(count, error));

/// Productos por página del catálogo (antes 50 completos: 20–60 s por el túnel).
const int kCatalogPageSize = 20;

/// Tiempo máximo por página del catálogo.
const Duration kCatalogTimeout = Duration(seconds: 30);

/// Ids del catálogo en el orden del back (API). Así la portada no mezcla
/// productos cargados en otras pantallas (favoritos, tiendas, portada) y
/// respeta `sort` y la relevancia de la búsqueda.
final catalogIdsProvider = StateProvider<List<String>>((ref) => const []);

class _CatalogSearch {
  _CatalogSearch(this.filters, this.phases) : _sort = filters.sort;

  final CatalogFilters filters;
  final List<HomeCatalogPhase> phases;
  CatalogSort _sort;
  int _phase = 0;
  int _nextPage = 1;
  String? _cursor;
  bool _firstPhaseHadItems = false;
  int page = 1;

  bool get hasMore => _phase < phases.length;
  bool get firstPhaseEmpty => _phase > 0 && !_firstPhaseHadItems;

  void _advancePhase() {
    _phase++;
    _nextPage = 1;
    _cursor = null;
  }

  Future<List<Product>?> load(
    Ref ref,
    List<String> ids,
    bool Function() isCurrent, {
    bool paginating = false,
  }) async {
    final repo = ref.read(catalogRepositoryProvider);
    final seen = ids.toSet();
    final items = <Product>[];
    while (hasMore) {
      final phase = phases[_phase];
      Future<ProductPage> request() => repo.search(
        q: filters.query.isEmpty ? null : filters.query,
        audience: filters.audience,
        categoryId: filters.categoryId,
        department: phase.department,
        city: phase.city,
        sort: _sort.name,
        page: _nextPage,
        limit: kCatalogPageSize,
        cursor: _cursor,
      ).timeout(kCatalogTimeout);

      ProductPage result;
      try {
        try {
          result = await request();
        } on AppException catch (error) {
          if (!isCurrent()) return null;
          if (_nextPage != 1 || _sort != CatalogSort.mix || error.statusCode != 400 ||
              (filters.audience != null && _isAudienceError(error))) {
            rethrow;
          }
          _sort = CatalogSort.recent;
          result = await request();
        }
      } catch (error) {
        if (!isCurrent()) return null;
        if (error is AppException && error.statusCode == 400) {
          if (filters.audience != null && (_cursor == null || _isAudienceError(error))) {
            _disableAudience(ref);
            return null;
          }
          if (phases.length == 1 && _cursor != null) _advancePhase();
        }
        if (seen.isEmpty && !paginating) rethrow;
        break;
      }
      if (!isCurrent()) return null;

      final previousCursor = _cursor;
      _cursor = result.nextCursor?.isEmpty == true ? null : result.nextCursor;
      final more = previousCursor == null
          ? _cursor != null || result.hasMore
          : _cursor != null && _cursor != previousCursor;
      page = _nextPage++;
      if (_phase == 0 && result.items.isNotEmpty) _firstPhaseHadItems = true;
      final count = items.length;
      items.addAll(result.items.where((p) => seen.add(p.id)));

      if (more && phases.length == 1 && page == 1) break;
      if (more && result.items.isNotEmpty) {
        if (items.length > count) break;
      } else {
        _advancePhase();
        if (items.length >= kCatalogPageSize) break;
      }
    }
    return items;
  }
}

typedef CatalogPagerState = ({int page, bool hasMore, bool loading, bool firstPhaseEmpty});

/// Paginación del catálogo de la portada (API): scroll infinito.
class CatalogPager extends StateNotifier<CatalogPagerState> {
  CatalogPager(this._ref)
      : super((page: 1, hasMore: false, loading: false, firstPhaseEmpty: false));

  final Ref _ref;
  _CatalogSearch? _search;
  int _generation = 0;

  void _updateState(_CatalogSearch search, {required bool loading}) {
    state = (
      page: search.page,
      hasMore: search.hasMore,
      loading: loading,
      firstPhaseEmpty: search.firstPhaseEmpty,
    );
  }

  void _reset(_CatalogSearch search) {
    _generation++;
    _search = search;
    _updateState(search, loading: false);
  }

  Future<void> loadMore() async {
    final search = _search;
    if (AppEnv.useMock || search == null || !state.hasMore || state.loading) return;
    final feed = _ref.read(catalogFeedProvider);
    if (feed.isLoading || feed.hasError ||
        _ref.read(homeLocationProvider).searchKey != search.filters.location) {
      return;
    }
    final generation = _generation;
    bool isCurrent() => mounted && generation == _generation &&
        _ref.read(homeLocationProvider).searchKey == search.filters.location;
    _updateState(search, loading: true);
    try {
      final ids = _ref.read(catalogIdsProvider);
      final items = await search.load(_ref, ids, isCurrent, paginating: true);
      if (items == null || !isCurrent()) return;
      _ref.read(productsProvider.notifier).upsertAll(items);
      if (items.isNotEmpty) {
        _ref.read(catalogIdsProvider.notifier).state = mergeCatalogIds(ids, items.map((p) => p.id));
      }
    } finally {
      if (isCurrent()) _updateState(search, loading: false);
    }
  }
}

final catalogPagerProvider = StateNotifierProvider<CatalogPager, CatalogPagerState>((ref) {
  final pager = CatalogPager(ref);
  ref.listen(homeLocationProvider.select((value) => value.searchKey), (_, _) {
    pager._generation++;
  });
  return pager;
});

/// Catálogo filtrado por categoría y búsqueda, envuelto en el estado de carga.
final filteredCatalogProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final feed = ref.watch(catalogFeedProvider);
  final products = ref.watch(catalogProvider);
  final categories = ref.watch(categoriesProvider);
  final selected = ref.watch(selectedCategoryProvider);
  final audience = ref.watch(catalogAudienceProvider);
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();

  String? categoryId;
  for (final c in categories) {
    if (c.name == selected) categoryId = c.id;
  }

  final sort = ref.watch(catalogSortProvider);

  // API: el back ya filtra, ordena (`sort`) y busca (`q`, por relevancia).
  // Se muestran sus ids en su orden; reordenar aquí lo desordenaba.
  if (AppEnv.useApi) {
    final ids = ref.watch(catalogIdsProvider);
    return feed.whenData((_) {
      final byId = {for (final p in products) p.id: p};
      return [for (final id in ids) if (byId[id] case final p?) p];
    });
  }

  final views = ref.watch(viewsProvider);
  int viewsOf(Product p) => p.viewCount + (views['product:${p.id}'] ?? 0);

  return feed.whenData((_) {
    final list = products.where((p) {
      final matchesCategory = selected == 'Todos' || p.categoryId == categoryId;
      // En modo API la búsqueda de texto la resuelve el backend (`q`).
      final matchesQuery = AppEnv.useApi ||
          query.isEmpty ||
          p.title.toLowerCase().contains(query) ||
          (CatalogMockData.sellerOf(p.sellerId)?.storeName.toLowerCase().contains(query) ?? false);
      return matchesCategory && matchesQuery && (audience == null || p.audience == audience);
    }).toList();
    // En demo, Para ti usa el orden de Recientes.
    if (sort == CatalogSort.popular) {
      list.sort((a, b) => viewsOf(b).compareTo(viewsOf(a)));
    } else {
      final epoch = DateTime.fromMillisecondsSinceEpoch(0);
      list.sort((a, b) => (b.publishedAt ?? epoch).compareTo(a.publishedAt ?? epoch));
    }
    return list;
  });
});

/// Página pública de una tienda: `GET /stores/:sellerId` + sus productos.
/// Devuelve la tienda (también queda en el directorio de tiendas).
final publicStoreProvider = FutureProvider.autoDispose.family<SellerData?, String>((ref, sellerId) async {
  if (AppEnv.useMock) return CatalogMockData.sellerOf(sellerId);
  final store = await ref.read(productsProvider.notifier).fetchStoreProfile(sellerId);
  if (!ref.mounted) return store;
  CatalogMockData.registerSeller(store);
  final hasMore = await ref.read(productsProvider.notifier).loadStore(sellerId);
  if (ref.mounted) ref.read(storeCatalogPagerProvider(sellerId).notifier).reset(hasMore: hasMore);
  return store;
});

/// Paginación de los productos de una tienda (API): página cargada, si hay
/// más y si se está pidiendo la siguiente.
class StoreCatalogPager extends StateNotifier<({int page, bool hasMore, bool loading})> {
  StoreCatalogPager(this._ref, this.sellerId) : super((page: 1, hasMore: false, loading: false));

  final Ref _ref;
  final String sellerId;

  void reset({required bool hasMore}) => state = (page: 1, hasMore: hasMore, loading: false);

  /// GET /products?sellerId=&page=N+1.
  Future<void> loadMore() async {
    if (!state.hasMore || state.loading) return;
    final next = state.page + 1;
    state = (page: state.page, hasMore: true, loading: true);
    try {
      final hasMore = await _ref.read(productsProvider.notifier).loadStore(sellerId, page: next);
      if (mounted) state = (page: next, hasMore: hasMore, loading: false);
    } catch (_) {
      if (mounted) state = (page: state.page, hasMore: true, loading: false);
    }
  }
}

final storeCatalogPagerProvider =
    StateNotifierProvider.family<StoreCatalogPager, ({int page, bool hasMore, bool loading}), String>((ref, sellerId) => StoreCatalogPager(ref, sellerId));
