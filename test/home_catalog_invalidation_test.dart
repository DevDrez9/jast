import 'package:flutter/material.dart';
import 'package:jota_store/core/widgets/product_card.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/catalog/presentation/screens/home_catalog_screen.dart';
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

class _Guest extends AuthNotifier {
  _Guest(super.ref);
  @override
  Future<void> checkAuthStatus() async {
    state = AuthUnauthenticated();
  }
}

void main() {
  testWidgets(
    'un producto antiguo pierde Nuevo y Más vistos muestra el recuento',
    (tester) async {
      final product = CatalogMockData.mockProducts.first.copyWith(
        imageUrls: [],
        isNew: true,
        publishedAt: DateTime.utc(2020),
        viewCount: 183,
        clearOffer: true,
        purchasable: true,
      );
      Widget card(bool popular) => ProviderScope(
        overrides: [authProvider.overrideWith(_Guest.new)],
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 180,
              height: 330,
              child: ProductCard(product: product, showViews: popular),
            ),
          ),
        ),
      );
      await tester.pumpWidget(card(false));
      expect(find.text('Nuevo'), findsNothing);
      await tester.pumpWidget(card(true));
      expect(find.text('183 vistas'), findsOneWidget);
    },
  );
  testWidgets(
    'Inicio conserva la segunda página y la posición después de 30 s hasta volver a tocar Inicio',
    (tester) async {
      final wasMock = AppEnv.useMock;
      SharedPreferences.setMockInitialValues({
        'app_demo_mode': false,
        'home_source': 'MANUAL',
      });
      final prefs = await SharedPreferences.getInstance();
      AppEnv.load(prefs);
      addTearDown(() async {
        SharedPreferences.setMockInitialValues({'app_demo_mode': wasMock});
        AppEnv.load(await SharedPreferences.getInstance());
      });
      final repo = _CatalogRepository()..paged = true;
      final container = ProviderContainer.test(
        overrides: [
          authProvider.overrideWith(_Guest.new),
          sharedPreferencesProvider.overrideWithValue(prefs),
          catalogRepositoryProvider.overrideWithValue(repo),
          homeFeaturedProductsProvider.overrideWith((ref) async => []),
          homeFeaturedStoresProvider.overrideWith((ref) async => []),
        ],
      );
      container.read(selectedCategoryProvider.notifier).state = 'Ropa';
      container.listen(filteredCatalogProvider, (_, _) {});
      await tester.pump();
      await container.read(catalogFeedProvider.future);
      await container.read(catalogPagerProvider.notifier).loadMore();
      expect(repo.cursors, [null, 'producto-19']);
      expect(
        container.read(catalogIdsProvider),
        List.generate(40, (i) => 'producto-$i'),
      );
      Widget home() => UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomeCatalogScreen()),
      );
      ScrollController scroll() => tester
          .widget<CustomScrollView>(find.byType(CustomScrollView).first)
          .controller!;
      await tester.pumpWidget(home());
      await tester.pump();
      scroll().jumpTo(2400);
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      container.read(catalogLoadedAtProvider.notifier).state = DateTime.now()
          .subtract(const Duration(minutes: 1));
      await tester.pumpWidget(home());
      await tester.pump();
      expect(scroll().offset, 2400);
      expect(container.read(catalogIdsProvider), hasLength(40));
      expect(repo.cursors, hasLength(2));
      container.read(homeReselectProvider.notifier).state++;
      await tester.pump();
      expect(scroll().offset, 0);
      expect(repo.cursors.last, isNull);
      expect(container.read(catalogIdsProvider), hasLength(20));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    },
  );
  test(
    'Un 400 con público repite la búsqueda sin ese filtro y lo oculta en la sesión',
    () async {
      final wasMock = AppEnv.useMock;
      SharedPreferences.setMockInitialValues({'app_demo_mode': false});
      AppEnv.load(await SharedPreferences.getInstance());
      addTearDown(() async {
        SharedPreferences.setMockInitialValues({'app_demo_mode': wasMock});
        AppEnv.load(await SharedPreferences.getInstance());
      });

      final repository = _CatalogRepository()..rejectAudience = true;
      final container = ProviderContainer.test(
        overrides: [catalogRepositoryProvider.overrideWithValue(repository)],
      );
      container.read(searchQueryProvider.notifier).state = 'bolso';
      container.read(catalogAudienceProvider.notifier).state = 'WOMEN';
      container.listen(
        catalogFeedProvider,
        (_, next) => expect(next.hasError, isFalse),
      );
      await container.read(catalogFeedProvider.future);
      await container.pump();
      await container.read(catalogFeedProvider.future);
      expect(repository.audiences, ['WOMEN', null]);
      expect(repository.queries, ['bolso', 'bolso']);
      expect(container.read(catalogAudienceProvider), isNull);
      expect(container.read(catalogAudienceSupportedProvider), isFalse);
    },
  );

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
  bool paged = false;
  final cursors = <String?>[];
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
    String? businessId,
    BolivianDepartment? department,
    String? city,
    int page = 1,
    int limit = 50,
    String? cursor,
    String? sort,
  }) async {
    queries.add(q);
    cursors.add(cursor);
    if (paged) {
      final first = cursor == null;
      final items = [
        for (var i = first ? 0 : 19; i < (first ? 20 : 40); i++)
          CatalogMockData.mockProducts.first.copyWith(
            id: 'producto-$i',
            imageUrls: [],
            status: ProductStatus.active,
          ),
      ];
      return ProductPage(
        items: items,
        total: 40,
        page: page,
        limit: limit,
        nextCursor: first ? 'producto-19' : null,
      );
    }
    audiences.add(audience);
    if (rejectAudience && audience != null)
      throw ValidationException('Datos inválidos');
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
