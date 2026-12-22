import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/constants/enum_codec.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_utils.dart';
import '../presentation/models/catalog_models.dart';
import 'catalog_mappers.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) => CatalogRepository(ref.watch(apiClientProvider)));

/// Una página de `GET /products` o `GET /products/mine`.
class ProductPage {
  const ProductPage({required this.items, required this.total, required this.page, required this.limit, this.nextCursor});
  final List<Product> items;
  final int total;
  final int page;
  final int limit;

  /// Cursor de la página siguiente (`nextCursor`). En búsquedas de
  /// MeiliSearch es `m:<offset>`; en el resto, el id del último producto.
  final String? nextCursor;

  bool get hasMore => page * limit < total;
}

/// Endpoints de catálogo: `/categories` y `/products`.
class CatalogRepository {
  CatalogRepository(this._api);
  final ApiClient _api;

  // ── Categorías (árbol público; CRUD solo ADMIN) ──────────────────────
  Future<List<Category>> categories() async =>
      [for (final c in asJsonList(await _api.get('/categories'))) categoryFromJson(c)];

  Future<Category> createCategory({required String name, String? imageUrl}) async => categoryFromJson(asJson(
      await _api.post('/categories', data: {'name': name, if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl})));

  Future<Category> updateCategory(String id, {required String name, String? imageUrl}) async => categoryFromJson(asJson(
      await _api.patch('/categories/$id', data: {'name': name, if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl})));

  Future<void> deleteCategory(String id) => _api.delete('/categories/$id');

  // ── Productos ─────────────────────────────────────────────────────────
  /// GET /products: solo ACTIVE, destacados primero. Paginación por `page`
  /// o por `cursor` (id del último recibido, scroll infinito).
  Future<ProductPage> search({
    String? q,
    String? audience,
    String? categoryId,
    String? subcategoryId,
    String? sellerId,
    String? businessId,
    BolivianDepartment? department,
    String? city,
    int page = 1,
    int limit = 50,
    String? cursor,
    String? sort,
  }) async {
    final data = asJson(await _api.get('/products', query: {
      'q': q,
      if (audience != null) 'audience': audience,
      'categoryId': categoryId,
      'subcategoryId': subcategoryId,
      'sellerId': sellerId,
      if (businessId != null) 'businessId': businessId,
      'department': department?.api,
      'city': city,
      'page': cursor == null ? page : null,
      'limit': limit,
      'cursor': cursor,
      'sort': sort,
    }));
    return ProductPage(
      items: [for (final p in asJsonList(data['data'])) productFromJson(p)],
      total: asInt(data['total']),
      page: asInt(data['page'], page),
      limit: asInt(data['limit'], limit),
      nextCursor: asStringOrNull(data['nextCursor']),
    );
  }

  Future<Product> product(String id) async => productFromJson(asJson(await _api.get('/products/$id')));

  /// GET /products/mine: todas las publicaciones del vendedor (cualquier estado).
  Future<ProductPage> mine({ProductStatus? status, int page = 1, int limit = 50}) async {
    final data = asJson(await _api.get('/products/mine', query: {'status': status?.api, 'page': page, 'limit': limit}));
    return ProductPage(
      items: [for (final p in asJsonList(data['data'])) productFromJson(p)],
      total: asInt(data['total']),
      page: asInt(data['page'], page),
      limit: asInt(data['limit'], limit),
    );
  }

  /// POST /products (requiere KYC aprobado, cuenta bancaria y cupo del plan).
  Future<Product> create(Product p) async => productFromJson(asJson(await _api.post('/products', data: productToJson(p, includeVariantIds: false))));

  /// PATCH /products/:id (solo campos editables).
  /// [clearCostPrice]: el dueño borró el valor de compra (`costPrice: null`).
  /// Cambiarlo no altera las ventas ya hechas.
  Future<Product> update(Product p, {bool clearCostPrice = false, bool clearAudience = false}) async => productFromJson(
      asJson(await _api.patch('/products/${p.id}', data: productToJson(
        p,
        clearCostPrice: clearCostPrice,
        clearAudience: clearAudience,
        clearChatGreeting: p.chatGreeting == null,
        clearMeasurements: p.measurements == null,
      ))));

  /// PATCH /products/:id/status (ACTIVE/PAUSED). Reactivar valida KYC,
  /// banco y cupo del plan.
  Future<void> setStatus(String id, ProductStatus status) =>
      _api.patch('/products/$id/status', data: {'status': status.api});

  /// DELETE /products/:id: baja definitiva (cancela ofertas y lo quita de carritos).
  Future<void> delete(String id) => _api.delete('/products/$id');
}
