import '../../../../core/mock/mock_seeds.dart';
import '../../../../core/network/mappers/catalog_dto_mappers.dart' show measurementField;
import 'catalog_models.dart';

/// Datos de prueba del catálogo. Salen de los fixtures con la forma del
/// backend (`core/mock/fixtures`) → DTOs → mappers: lo mismo que devolverá
/// la API (`GET /categories`, `GET /products`, `GET /stores/:id`…).
class CatalogMockData {
  /// Id del vendedor que representa al usuario logueado en modo vendedor.
  /// `sellerProfile.id` del usuario logueado. En modo API se actualiza con
  /// `GET /users/me`.
  static String currentSellerId = 'seller_1';

  /// Vuelve a los datos del modo demo (al cambiar de modo o de usuario):
  /// tienda propia, directorio de tiendas, categorías y medidas.
  static void resetSession() {
    currentSellerId = 'seller_1';
    mockSellers
      ..clear()
      ..addAll(MockSeeds.sellers());
    categories
      ..clear()
      ..addAll(MockSeeds.categories());
    measurementFields
      ..clear()
      ..addAll(MockSeeds.measurementFields());
  }

  /// Directorio de tiendas conocidas (mock + las que llegan de la API).
  static void registerSeller(SellerData seller) => mockSellers[seller.sellerId] = seller;

  /// `GET /categories` (Ropa y Calzado con las medidas reales del backend).
  static final List<Category> categories = MockSeeds.categories();

  /// `GET /stores/:sellerId` (`PublicStoreDto`) + dirección de recojo.
  static final Map<String, SellerData> mockSellers = MockSeeds.sellers();

  /// `GET /products` (`ProductListItemDto`).
  static final List<Product> mockProducts = MockSeeds.products();

  static SellerData? sellerOf(String sellerId) => mockSellers[sellerId];

  /// Medidas exigidas por subcategoría (`measurementFields`).
  static final Map<String, List<MeasurementField>> measurementFields = MockSeeds.measurementFields();

  /// Campos de medida de una subcategoría; si no se conoce, los de la
  /// primera subcategoría con medidas de la categoría.
  static List<MeasurementField> fieldsFor(String? subcategoryId, String categoryId) {
    final bySub = subcategoryId == null ? null : measurementFields[subcategoryId];
    if (bySub != null) return bySub;
    for (final c in categories) {
      if (c.id != categoryId) continue;
      for (final s in c.subcategories) {
        final f = measurementFields[s.id];
        if (f != null) return f;
      }
    }
    return const [];
  }

  /// Con la API: el árbol real de `GET /categories` reemplaza al de demo,
  /// así [fieldsFor] usa las medidas que exige el backend
  /// (`subcategory.measurementFields`).
  static void registerCategories(List<Category> list) {
    if (list.isEmpty) return;
    categories
      ..clear()
      ..addAll(list);
    for (final c in list) {
      for (final s in c.subcategories) {
        measurementFields[s.id] = [for (final k in s.measurementFields) measurementField(k)];
      }
    }
  }

  /// Etiqueta legible de un campo de medida.
  static String measurementLabel(String key) => measurementField(key).label;

  static List<Product> getPaginatedProducts(int page, int pageSize) {
    final expandedList = <Product>[];
    for (int i = 0; i < 20; i++) {
      expandedList.addAll(mockProducts.map((p) => p.copyWith(id: '${p.id}_$i')));
    }

    final startIndex = page * pageSize;
    if (startIndex >= expandedList.length) return [];
    var endIndex = startIndex + pageSize;
    if (endIndex > expandedList.length) endIndex = expandedList.length;
    return expandedList.sublist(startIndex, endIndex);
  }

  /// `GET /stores/bank-details` (enmascarada).
  static final List<BankDetail> mockBankDetails = MockSeeds.bankDetails();
}
