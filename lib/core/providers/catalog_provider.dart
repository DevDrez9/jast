import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'analytics_provider.dart';
import 'featured_provider.dart';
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

/// Fuente única de productos. En mock arranca con los datos de ejemplo; en
/// modo API se llena con `GET /products` (catálogo) y `GET /products/mine`
/// (mis publicaciones). Lo que el vendedor crea, edita o pausa se refleja en
/// el catálogo del comprador.
class ProductsNotifier extends StateNotifier<List<Product>> {
  ProductsNotifier(this._ref) : super(AppEnv.useMock ? List.of(CatalogMockData.mockProducts) : const []);

  final Ref _ref;

  CatalogRepository get _repo => _ref.read(catalogRepositoryProvider);

  /// Inserta o reemplaza por id (no toca el resto).
  void upsertAll(List<Product> products) {
    if (products.isEmpty) return;
    final current = {for (final p in state) p.id: p};
    final byId = {for (final p in products) p.id: _keepDetail(p, current[p.id])};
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
    try {
      final product = await _repo.product(id);
      if (mounted) upsertAll([product]);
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
    final fresh = [for (final p in products) if (!known.contains(p.id) && p.id.isNotEmpty) p];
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
    remove(productId);
    _refreshHomeProducts();
    return null;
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
  bool _loading = false;

  Future<void> load({int attempt = 0}) async {
    if (_loading) return;
    _loading = true;
    try {
      state = await _repo.categories();
      CatalogMockData.registerCategories(state);
    } catch (_) {
      // El catálogo muestra su propio estado de error; aquí no bloquea.
      if (state.isEmpty && attempt < _retryDelays.length) {
        Future<void>.delayed(_retryDelays[attempt], () {
          if (mounted && state.isEmpty) load(attempt: attempt + 1);
        });
      }
    } finally {
      _loading = false;
    }
  }

  /// Refrescar la portada o «Reintentar»: vuelve a pedirlas si faltan.
  void reloadIfEmpty() {
    if (AppEnv.useApi && state.isEmpty) load();
  }

  CategoriesApi get _api => _ref.read(categoriesApiProvider);

  /// POST/PATCH /categories (ADMIN). Devuelve el error o null.
  Future<String?> save(Category category) async {
    final exists = state.any((c) => c.id == category.id);
    if (AppEnv.useApi) {
      final image = category.imageUrl.trim().isEmpty ? null : category.imageUrl.trim();
      final error = await apiTry(() async {
        if (exists) {
          await _api.updateCategory(
            category.id,
            UpdateCategoryDto(name: category.name, imageUrl: image, requiresMeasurements: category.requiresMeasurements),
          );
        } else {
          await _api.createCategory(
            CreateCategoryDto(name: category.name, imageUrl: image, requiresMeasurements: category.requiresMeasurements),
          );
        }
      });
      if (error == null) await load();
      return error;
    }
    state = exists ? [for (final c in state) c.id == category.id ? category : c] : [...state, category];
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

class HomeScrollMemory {
  double offset = 0;
  bool userRefresh = false;
  (String, String, String?, CatalogSort, String?)? loadedFilters;
}
final homeScrollProvider = Provider((ref) => HomeScrollMemory());
final homeReselectProvider = StateProvider<int>((ref) => 0);

List<String> mergeCatalogIds(List<String> ids, Iterable<String> incoming) =>
    {...ids, ...incoming}.toList();

final catalogLoadedAtProvider = StateProvider<DateTime?>((ref) => null);

/// Carga del catálogo. Mock: simula la latencia. API: `GET /products` con
/// la búsqueda (`q`, con debounce) y la categoría elegida.
final catalogFeedProvider = FutureProvider<void>((ref) async {
  if (AppEnv.useMock) {
    await Future<void>.delayed(const Duration(milliseconds: 650));
    return;
  }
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
  final filters = (q, selected, audience, sort, categoryId);
  if (q.isNotEmpty) {
    await Future<void>.delayed(const Duration(milliseconds: 350)); // debounce
    if (!ref.mounted) return;
  }
  // Si el servidor no responde, error con «Reintentar» (no esqueleto eterno).
  final repo = ref.read(catalogRepositoryProvider);
  Future<ProductPage> search(CatalogSort effectiveSort) => repo.search(
        q: q.isEmpty ? null : q,
        audience: audience,
        categoryId: categoryId,
        sort: effectiveSort.name,
        limit: kCatalogPageSize,
      ).timeout(kCatalogTimeout);

  var effectiveSort = sort;
  ProductPage result;
  try {
    try {
      result = await search(sort);
    } on AppException catch (error) {
      if (sort != CatalogSort.mix || error.statusCode != 400 ||
          (audience != null && _isAudienceError(error))) {
        rethrow;
      }
      if (!ref.mounted) return;
      // Mantener el público permite distinguir un 400 genérico de sort.
      effectiveSort = CatalogSort.recent;
      result = await search(effectiveSort);
    }
  } on AppException catch (error) {
    if (audience == null || error.statusCode != 400) rethrow;
    if (ref.mounted) _disableAudience(ref);
    return;
  }
  if (!ref.mounted) return;
  if (!memory.userRefresh && memory.offset > 0 && memory.loadedFilters == filters) return;
  memory.loadedFilters = filters;
  ref.read(productsProvider.notifier).upsertAll(result.items);
  ref.read(catalogIdsProvider.notifier).state = mergeCatalogIds(const [], result.items.map((p) => p.id));
  ref.read(catalogPagerProvider.notifier).reset(
    hasMore: result.hasMore,
    cursor: result.nextCursor,
    sort: effectiveSort,
  );
  ref.read(catalogLoadedAtProvider.notifier).state = DateTime.now();
  memory.userRefresh = false;
}, retry: (count, error) => error is AppException && error.statusCode == 400
    ? null
    : ProviderContainer.defaultRetry(count, error));

/// Productos por página del catálogo (antes 50 completos: 20–60 s por el túnel).
const int kCatalogPageSize = 20;

/// Tiempo máximo para la primera página del catálogo.
const Duration kCatalogTimeout = Duration(seconds: 30);

/// Ids del catálogo en el orden del back (API). Así la portada no mezcla
/// productos cargados en otras pantallas (favoritos, tiendas, portada) y
/// respeta `sort` y la relevancia de la búsqueda.
final catalogIdsProvider = StateProvider<List<String>>((ref) => const []);

/// Paginación del catálogo de la portada (API): scroll infinito.
class CatalogPager extends StateNotifier<({int page, bool hasMore, bool loading})> {
  CatalogPager(this._ref) : super((page: 1, hasMore: false, loading: false));

  final Ref _ref;
  int _generation = 0;

  String? _cursor;
  CatalogSort _sort = CatalogSort.mix;

  void reset({required bool hasMore, String? cursor, required CatalogSort sort}) {
    _generation++;
    _cursor = cursor?.isEmpty == true ? null : cursor;
    _sort = sort;
    state = (page: 1, hasMore: hasMore || _cursor != null, loading: false);
  }

  /// GET /products con los mismos filtros, página siguiente.
  Future<void> loadMore() async {
    if (AppEnv.useMock || _ref.read(catalogFeedProvider).isLoading || !state.hasMore || state.loading) return;
    final generation = _generation;
    final next = state.page + 1;
    state = (page: state.page, hasMore: true, loading: true);
    final q = _ref.read(searchQueryProvider).trim();
    final selected = _ref.read(selectedCategoryProvider);
    final audience = _ref.read(catalogAudienceProvider);
    String? categoryId;
    for (final c in _ref.read(categoriesProvider)) {
      if (c.name == selected) categoryId = c.id;
    }
    try {
      final result = await _ref
          .read(catalogRepositoryProvider)
          .search(
            q: q.isEmpty ? null : q,
            categoryId: categoryId,
            audience: audience,
            sort: _sort.name,
            page: next,
            limit: kCatalogPageSize,
            cursor: _cursor,
          )
          .timeout(kCatalogTimeout);
      if (!mounted || generation != _generation) return; // cambiaron los filtros
      _ref.read(productsProvider.notifier).upsertAll(result.items);
      final ids = _ref.read(catalogIdsProvider);
      final merged = mergeCatalogIds(ids, result.items.map((p) => p.id));
      _ref.read(catalogIdsProvider.notifier).state = merged;
      final previous = _cursor;
      _cursor = result.nextCursor?.isEmpty == true ? null : result.nextCursor;
      final more = previous == null ? _cursor != null || result.hasMore :
          _cursor != null && _cursor != previous;
      state = (page: next, hasMore: more && result.items.isNotEmpty, loading: false);
      if (merged.length == ids.length && state.hasMore) await loadMore();
    } catch (error) {
      if (!mounted || generation != _generation) return;
      final badRequest = error is AppException && error.statusCode == 400;
      state = (page: state.page, hasMore: !badRequest || _cursor == null, loading: false);
      if (audience != null && error is AppException && badRequest &&
          (_cursor == null || _isAudienceError(error))) {
        _disableAudience(_ref);
      }
    }
  }
}

final catalogPagerProvider =
    StateNotifierProvider<CatalogPager, ({int page, bool hasMore, bool loading})>((ref) => CatalogPager(ref));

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
