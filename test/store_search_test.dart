import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/providers/featured_provider.dart';
import 'package:jota_store/core/providers/store_provider.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/catalog/data/catalog_mappers.dart';
import 'package:jota_store/features/catalog/data/store_repository.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_mock_data.dart';
import 'package:jota_store/features/offers_ranking/presentation/widgets/featured_stores_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

const remote = {
  'sellerId': 'test-tarija',
  'storeName': 'Café Peña',
  'city': 'Tarija',
  'averageRating': 4.5,
  'totalReviews': 7,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'home_source': 'MANUAL',
      'home_city': 'La Paz',
      'home_department': 'LA_PAZ',
    });
    prefs = await SharedPreferences.getInstance();
    AppEnv.load(prefs);
  });
  tearDown(() {
    CatalogMockData.mockSellers.remove('test-tarija');
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'maps national results, preserves the cursor and registers sellers',
    () async {
      await AppEnv.save(prefs, demo: false);
      addTearDown(() => AppEnv.save(prefs, demo: true));
      final dio = Dio();
      final requests = <RequestOptions>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests.add(request);
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'data': [remote],
                  'nextCursor': 'next',
                },
              ),
            );
          },
        ),
      );
      final container = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(ApiClient(dio))],
      );
      addTearDown(container.dispose);
      final provider = storeSearchProvider('Café');
      container.listen(provider, (_, _) {});
      final seller = (await container.read(provider.future)).single;
      expect(requests.single.path, '/stores/search');
      expect(requests.single.queryParameters, {'q': 'Café', 'limit': 20});
      expect(seller.city, 'Tarija');
      expect(seller.rating, 4.5);
      expect(seller.reviewsCount, 7);
      expect(CatalogMockData.sellerOf(seller.sellerId), same(seller));
      final page = await container
          .read(storeRepositoryProvider)
          .searchStores(q: 'Café', cursor: 'first');
      expect(page.nextCursor, 'next');
      expect(requests.last.queryParameters['cursor'], 'first');
    },
  );

  test('mock search ignores accents but distinguishes ñ', () async {
    CatalogMockData.registerSeller(sellerFromTopRated(remote));
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final matches = await container.read(
      storeSearchProvider('CAFE PEÑA').future,
    );
    expect(matches.map((s) => s.sellerId), contains('test-tarija'));
    expect(normalizeStoreName('Peña'), isNot(normalizeStoreName('Pena')));
  });

  testWidgets('La Paz shows featured stores until a national search', (
    tester,
  ) async {
    final local = sellerFromTopRated({
      'sellerId': 'local',
      'storeName': 'Local',
      'city': 'La Paz',
    });
    final seller = sellerFromTopRated(remote);
    CatalogMockData.registerSeller(seller);
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sponsoredStoreIdsProvider.overrideWithValue(const []),
        topRatedStoresProvider('La Paz').overrideWith((ref) async => [local]),
        storeSearchProvider('cafe').overrideWith((ref) async => [seller]),
      ],
    );
    addTearDown(container.dispose);
    Widget screen(String term) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(body: FeaturedStoresWidget(query: term)),
      ),
    );
    await tester.pumpWidget(screen(''));
    await tester.pumpAndSettle();
    expect(find.text('Tiendas destacadas'), findsOneWidget);
    expect(find.text('Local'), findsOneWidget);
    expect(find.text('Café Peña'), findsNothing);
    await tester.pumpWidget(screen('cafe'));
    await tester.pumpAndSettle();
    expect(find.text('Café Peña'), findsOneWidget);
    expect(find.text('Local'), findsNothing);
  });

  testWidgets('La portada rota las tiendas y conserva primero la pagada', (tester) async {
    final paid = sellerFromTopRated({'sellerId': 'paid', 'storeName': 'Pagada'});
    final first = sellerFromTopRated({'sellerId': 'first', 'storeName': 'Primera'});
    final second = sellerFromTopRated({'sellerId': 'second', 'storeName': 'Segunda'});
    CatalogMockData.registerSeller(paid);
    addTearDown(() => CatalogMockData.mockSellers.remove(paid.sellerId));
    final ranking = topRatedStoresProvider('La Paz');
    final container = ProviderContainer.test(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      sponsoredStoreIdsProvider.overrideWithValue([paid.sellerId]),
      ranking.overrideWith((ref) async => [first, second, paid]),
    ]);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: FeaturedStoresWidget())),
      ),
    );
    await tester.pumpAndSettle();

    double x(String name) => tester.getTopLeft(find.text(name)).dx;
    expect(x('Pagada'), lessThan(x('Primera')));
    expect(x('Pagada'), lessThan(x('Segunda')));
    final firstWasAhead = x('Primera') < x('Segunda');

    container.invalidate(ranking);
    await tester.pumpAndSettle();
    expect(x('Pagada'), lessThan(x('Primera')));
    expect(x('Pagada'), lessThan(x('Segunda')));
    expect(x('Primera') < x('Segunda'), isNot(firstWasAhead));
  });
}
