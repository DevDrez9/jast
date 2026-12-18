import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/core/providers/featured_provider.dart';
import 'package:jota_store/features/catalog/data/catalog_repository.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_mock_data.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Un 400 con público repite la búsqueda sin ese filtro y lo oculta en la sesión', () async {
    final wasMock = AppEnv.useMock;
    SharedPreferences.setMockInitialValues({'app_demo_mode': false});
    AppEnv.load(await SharedPreferences.getInstance());
    addTearDown(() async {
      SharedPreferences.setMockInitialValues({'app_demo_mode': wasMock});
      AppEnv.load(await SharedPreferences.getInstance());
    });

    final repository = _CatalogRepository()..rejectAudience = true;
    final container = ProviderContainer.test(overrides: [
      catalogRepositoryProvider.overrideWithValue(repository),
    ]);
    container.read(searchQueryProvider.notifier).state = 'bolso';
    container.read(catalogAudienceProvider.notifier).state = 'WOMEN';
    container.listen(catalogFeedProvider, (_, next) => expect(next.hasError, isFalse));
    await container.read(catalogFeedProvider.future);
    await container.pump();
    await container.read(catalogFeedProvider.future);
    expect(repository.audiences, ['WOMEN', null]);
    expect(repository.queries, ['bolso', 'bolso']);
    expect(container.read(catalogAudienceProvider), isNull);
    expect(container.read(catalogAudienceSupportedProvider), isFalse);
  });

  test(
    'Crear un producto vuelve a consultar la búsqueda y los destacados',
    () async {
      final wasMock = AppEnv.useMock;
      SharedPreferences.setMockInitialValues({'app_demo_mode': false});
      AppEnv.load(await SharedPreferences.getInstance());
      addTearDown(() async {
        SharedPreferences.setMockInitialValues({'app_demo_mode': wasMock});
        AppEnv.load(await SharedPreferences.getInstance());
      });

      final repository = _CatalogRepository();
      var featuredLoads = 0;
      final container = ProviderContainer.test(
        overrides: [
          catalogRepositoryProvider.overrideWithValue(repository),
          homeFeaturedProductsProvider.overrideWith((ref) async {
            featuredLoads++;
            return [];
          }),
        ],
      );
      container.read(searchQueryProvider.notifier).state = 'bolso';
      container.listen(filteredCatalogProvider, (_, _) {});
      container.listen(homeFeaturedProductsProvider, (_, _) {});
      await container.read(catalogFeedProvider.future);
      expect(container.read(filteredCatalogProvider).requireValue, isEmpty);

      final product = CatalogMockData.mockProducts.first.copyWith(
        title: 'Bolso nuevo',
        status: ProductStatus.active,
      );
      expect(
        await container.read(productsProvider.notifier).create(product),
        isNull,
      );
      await container.read(catalogFeedProvider.future);
      await container.read(homeFeaturedProductsProvider.future);

      expect(repository.queries, ['bolso', 'bolso']);
      expect(featuredLoads, 2);
      expect(container.read(filteredCatalogProvider).requireValue, [product]);
    },
  );
}

class _CatalogRepository implements CatalogRepository {
  final queries = <String?>[];
  final audiences = <String?>[];
  bool rejectAudience = false;
  Product? _product;

  @override
  Future<List<Category>> categories() async => [];

  @override
  Future<Product> create(Product product) async => _product = product;

  @override
  Future<ProductPage> search({
    String? q,
    String? audience,
    String? categoryId,
    String? subcategoryId,
    String? sellerId,
    BolivianDepartment? department,
    String? city,
    int page = 1,
    int limit = 50,
    String? cursor,
    String? sort,
  }) async {
    queries.add(q);
    audiences.add(audience);
    if (rejectAudience && audience != null) throw ValidationException('Datos inválidos');
    final items = [?_product];
    return ProductPage(
      items: items,
      total: items.length,
      page: page,
      limit: limit,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
