import 'package:flutter/material.dart';
import 'package:jota_store/core/widgets/product_card.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/catalog/presentation/screens/home_catalog_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/core/providers/chat_provider.dart';
import 'package:jota_store/core/providers/featured_provider.dart';
import 'package:jota_store/core/providers/store_provider.dart';
import 'package:jota_store/features/catalog/data/catalog_repository.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_mock_data.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_models.dart';
import 'package:jota_store/features/lives/application/lives_providers.dart';
import 'package:jota_store/features/navigation/main_scaffold.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Guest extends AuthNotifier {
  _Guest(super.ref);
  @override
  Future<void> checkAuthStatus() async {
    state = AuthUnauthenticated();
  }
}

class _Buyer extends AuthNotifier {
  _Buyer(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: ['BUYER']);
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
      expect(repo.cursors, [null, 'x:pagina-2']);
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
      expect(
        container.read(catalogIdsProvider),
        List.generate(40, (i) => 'producto-$i'),
      );
      expect(repo.cursors, hasLength(2));
      container.read(homeReselectProvider.notifier).state++;
      await tester.pump();
      expect(scroll().offset, 0);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(repo.cursors, [null, 'x:pagina-2', null]);
      expect(container.read(catalogIdsProvider), hasLength(20));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    },
  );

  test('Con la lista desplazada solo se aplica la recarga manual', () async {
    final wasMock = AppEnv.useMock;
    SharedPreferences.setMockInitialValues({'app_demo_mode': false});
    AppEnv.load(await SharedPreferences.getInstance());
    addTearDown(() async {
      SharedPreferences.setMockInitialValues({'app_demo_mode': wasMock});
      AppEnv.load(await SharedPreferences.getInstance());
    });
    final repo = _CatalogRepository()..paged = true;
    final container = ProviderContainer.test(
      overrides: [catalogRepositoryProvider.overrideWithValue(repo)],
    );
    container.listen(catalogFeedProvider, (_, _) {});
    await container.read(catalogFeedProvider.future);
    await container.read(catalogPagerProvider.notifier).loadMore();
    final memory = container.read(homeScrollProvider)..offset = 2400;

    container.invalidate(catalogFeedProvider);
    await container.read(catalogFeedProvider.future);
    expect(repo.cursors, [null, 'x:pagina-2', null]);
    expect(
      container.read(catalogIdsProvider),
      List.generate(40, (i) => 'producto-$i'),
    );

    memory.userRefresh = true;
    container.invalidate(catalogFeedProvider);
    await container.read(catalogFeedProvider.future);
    expect(repo.cursors, [null, 'x:pagina-2', null, null]);
    expect(
      container.read(catalogIdsProvider),
      List.generate(20, (i) => 'producto-$i'),
    );
    expect(memory.userRefresh, isFalse);
  });

  testWidgets('Tocar Inicio desde Guardados vuelve a pedir el catálogo', (
    tester,
  ) async {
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
    final repo = _CatalogRepository();
    var storeLoads = 0;
    var liveLoads = 0;
    final container = ProviderContainer.test(
      overrides: [
        authProvider.overrideWith(_Buyer.new),
        unreadChatsProvider.overrideWithValue(0),
        sharedPreferencesProvider.overrideWithValue(prefs),
        catalogRepositoryProvider.overrideWithValue(repo),
        topRatedStoresProvider(null).overrideWith((ref) async {
          storeLoads++;
          return [];
        }),
        livesFeedProvider.overrideWith((ref) async {
          liveLoads++;
          return [];
        }),
      ],
    );
    container.listen(topRatedStoresProvider(null), (_, _) {});
    container.listen(livesFeedProvider, (_, _) {});
    await container.read(catalogFeedProvider.future);
    final memory = container.read(homeScrollProvider)..offset = 2400;
    final router = GoRouter(
      initialLocation: '/saved',
      routes: [
        ShellRoute(
          builder: (_, _, child) => MainScaffold(child: child),
          routes: [
            GoRoute(
              path: '/saved',
              builder: (_, _) => const Text('Productos guardados'),
            ),
            GoRoute(
              path: '/home',
              builder: (_, _) => Consumer(
                builder: (_, ref, _) {
                  ref.watch(catalogFeedProvider);
                  return const Text('Catálogo');
                },
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Productos guardados'), findsOneWidget);
    expect(repo.cursors, [null]);

    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();

    expect(find.text('Catálogo'), findsOneWidget);
    expect(repo.cursors, [null, null]);
    expect(storeLoads, 2);
    expect(liveLoads, AppFeatures.livesEnabled ? 2 : 1);
    expect(memory.offset, 0);
    expect(memory.userRefresh, isFalse);
  });

  test('Para ti envía mix y pagina con el cursor opaco', () async {
    await _withApiCatalog();
    final repo = _CatalogRepository()..paged = true;
    final container = ProviderContainer.test(
      overrides: [catalogRepositoryProvider.overrideWithValue(repo)],
    );

    expect(container.read(catalogSortProvider), CatalogSort.mix);
    await container.read(catalogFeedProvider.future);
    await container.read(catalogPagerProvider.notifier).loadMore();

    expect(repo.sorts, ['mix', 'mix']);
    expect(repo.cursors, [null, 'x:pagina-2']);
  });

  test('Un 400 de mix reintenta una vez y pagina con recent', () async {
    await _withApiCatalog();
    final repo = _CatalogRepository()
      ..rejectMix = true
      ..paged = true;
    final container = ProviderContainer.test(
      overrides: [catalogRepositoryProvider.overrideWithValue(repo)],
    );
    container.read(catalogAudienceProvider.notifier).state = 'WOMEN';
    container.listen(catalogFeedProvider, (_, next) => expect(next.hasError, isFalse));

    await container.read(catalogFeedProvider.future);
    expect(repo.sorts, ['mix', 'recent']);
    await container.read(catalogPagerProvider.notifier).loadMore();

    expect(repo.sorts, ['mix', 'recent', 'recent']);
    expect(repo.cursors, [null, null, 'x:pagina-2']);
    expect(repo.audiences, ['WOMEN', 'WOMEN', 'WOMEN']);
    expect(container.read(catalogSortProvider), CatalogSort.mix);
    expect(container.read(catalogAudienceSupportedProvider), isTrue);
  });

  test('Un cursor rechazado detiene la paginación', () async {
    await _withApiCatalog();
    final repo = _CatalogRepository()
      ..paged = true
      ..rejectCursor = true;
    final container = ProviderContainer.test(
      overrides: [catalogRepositoryProvider.overrideWithValue(repo)],
    );

    await container.read(catalogFeedProvider.future);
    final pager = container.read(catalogPagerProvider.notifier);
    await pager.loadMore();
    await pager.loadMore();

    expect(repo.cursors, [null, 'x:pagina-2']);
    expect(container.read(catalogPagerProvider).hasMore, isFalse);
    expect(container.read(catalogPagerProvider).loading, isFalse);
  });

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

Future<void> _withApiCatalog() async {
  final wasMock = AppEnv.useMock;
  SharedPreferences.setMockInitialValues({'app_demo_mode': false});
  AppEnv.load(await SharedPreferences.getInstance());
  addTearDown(() async {
    SharedPreferences.setMockInitialValues({'app_demo_mode': wasMock});
    AppEnv.load(await SharedPreferences.getInstance());
  });
}

class _CatalogRepository implements CatalogRepository {
  final queries = <String?>[];
  final audiences = <String?>[];
  bool rejectAudience = false;
  bool rejectMix = false;
  bool rejectCursor = false;
  bool paged = false;
  final cursors = <String?>[];
  final sorts = <String?>[];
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
    sorts.add(sort);
    audiences.add(audience);
    if (rejectAudience && audience != null) {
      throw ValidationException('Revisa el campo audience');
    }
    if ((rejectMix && sort == 'mix') || (rejectCursor && cursor != null)) {
      throw ValidationException('Datos inválidos');
    }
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
        nextCursor: first ? 'x:pagina-2' : null,
      );
    }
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
