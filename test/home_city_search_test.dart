import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/constants/enum_codec.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/core/providers/home_location_provider.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/catalog/data/catalog_repository.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_mock_data.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_models.dart';
import 'package:jota_store/features/catalog/presentation/screens/home_catalog_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final withFilters in [false, true]) {
    test('Tarija consulta el departamento ${withFilters ? 'con filtros' : 'al explorar'}', () async {
      final repo = _CatalogRepository((query) => _page(query, [_tarija]));
      final container = await _catalog(repo, BolivianDepartment.tarija, 'Tarija');
      if (withFilters) {
        container.read(searchQueryProvider.notifier).state = ' bolso ';
        container.read(selectedCategoryProvider.notifier).state = 'Ropa';
        container.read(catalogAudienceProvider.notifier).state = 'WOMEN';
        await container.read(categoriesProvider.notifier).load();
      }
      await container.read(catalogFeedProvider.future);

      final query = repo.queries.first;
      expect(query.department, 'TARIJA');
      expect(query.city, isNull);
      expect(query.q, withFilters ? 'bolso' : null);
      expect(query.categoryId, withFilters ? 'ropa' : null);
      expect(query.audience, withFilters ? 'WOMEN' : null);
    });
  }

  for (final (first, second) in [('El Alto', 'La Paz'), ('La Paz', 'El Alto')]) {
    testWidgets('$first muestra primero su ciudad, luego $second y el resto', (tester) async {
      final repo = _CatalogRepository((query) => _page(query, switch (query.city) {
        'El Alto' => [_elAlto],
        'La Paz' => [_laPaz],
        _ => [_tarija, _laPaz, _elAlto],
      }));
      final container = await _catalog(repo, BolivianDepartment.laPaz, first);
      container.read(catalogAudienceProvider.notifier).state = 'WOMEN';
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 1800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomeCatalogScreen()),
      ));
      await tester.pumpAndSettle();

      expect(repo.queries.map((q) => (q.department, q.city, q.audience)), [
        ('LA_PAZ', first, 'WOMEN'),
        ('LA_PAZ', second, 'WOMEN'),
        (null, null, 'WOMEN'),
      ]);
      expect(container.read(catalogIdsProvider), [first, second, _tarija.id]);
      final firstHeading = tester.getTopLeft(find.text('En $first')).dy;
      final secondHeading = tester.getTopLeft(find.text('En $second')).dy;
      final restHeading = tester.getTopLeft(find.text('Del resto de Bolivia')).dy;
      expect(firstHeading, lessThan(secondHeading));
      expect(secondHeading, lessThan(restHeading));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  test('Todo Bolivia consulta una sola fase sin ubicación', () async {
    final repo = _CatalogRepository((query) => _page(query, [_tarija]));
    final container = await _catalog(repo, null, '');
    await container.read(catalogFeedProvider.future);
    expect(repo.queries.single.department, isNull);
    expect(repo.queries.single.city, isNull);
  });

  test('Cambiar de ciudad reinicia e ignora la respuesta anterior', () async {
    final pending = Completer<ProductPage>();
    final repo = _CatalogRepository((query) {
      if (query.department == 'TARIJA') return pending.future;
      return _page(query, [_montero], cursor: 'santa-cruz-2');
    });
    final container = await _catalog(repo, BolivianDepartment.tarija, 'Tarija');
    container.listen(catalogFeedProvider, (_, _) {});
    final previousLoad = container.read(catalogFeedProvider.future);
    expect(repo.queries.single.department, 'TARIJA');
    await container.read(homeLocationProvider.notifier).choose(BolivianDepartment.santaCruz, 'Santa Cruz');
    await container.read(catalogFeedProvider.future);
    pending.complete(_page(repo.queries.first, [_tarija]));
    await previousLoad;
    await container.pump();

    expect(repo.queries.map((q) => (q.department, q.city, q.page, q.cursor)), [
      ('TARIJA', null, 1, null),
      ('SANTA_CRUZ', null, 1, null),
    ]);
    expect(container.read(catalogIdsProvider), [_montero.id]);
    expect(container.read(productByIdProvider(_tarija.id)), isNull);
    expect(container.read(homeScrollProvider).loadedFilters?.location,
        (BolivianDepartment.santaCruz, 'santa cruz'));
    expect(container.read(homeLocationProvider).catalogPhases.first.matches(_montero), isTrue);
  });

  test('Cero resultados locales encadena la fase nacional', () async {
    final repo = _CatalogRepository((query) => _page(query, query.department == null ? [_montero] : []));
    final container = await _catalog(repo, BolivianDepartment.tarija, 'Tarija');
    await container.read(catalogFeedProvider.future);

    expect(repo.queries.map((q) => q.department), ['TARIJA', null]);
    expect(container.read(catalogIdsProvider), [_montero.id]);
    expect(container.read(catalogPagerProvider).firstPhaseEmpty, isTrue);
  });

  test('La paginación por página se descarta al cambiar de ciudad', () async {
    final pending = Completer<ProductPage>();
    final repo = _CatalogRepository((query) {
      if (query.department != 'TARIJA') return _page(query, [_montero], cursor: 'santa-cruz-2');
      if (query.page == 2) return pending.future;
      return ProductPage(items: [_tarija], total: 21, page: 1, limit: query.limit);
    });
    final container = await _catalog(repo, BolivianDepartment.tarija, 'Tarija');
    await container.read(catalogFeedProvider.future);
    container.read(homeScrollProvider).offset = 1000;
    final previousPage = container.read(catalogPagerProvider.notifier).loadMore();
    expect(repo.queries.last.page, 2);
    expect(repo.queries.last.cursor, isNull);

    await container.read(homeLocationProvider.notifier).choose(BolivianDepartment.santaCruz, 'Santa Cruz');
    await container.read(catalogFeedProvider.future);
    pending.complete(_page(repo.queries[1], [_elAlto]));
    await previousPage;

    expect(repo.queries.last.page, 1);
    expect(container.read(catalogIdsProvider), [_montero.id]);
    expect(container.read(productByIdProvider(_elAlto.id)), isNull);
    expect(container.read(catalogPagerProvider).loading, isFalse);
  });

  test('La fase nacional empieza en página uno, deduplica y usa su cursor', () async {
    final localSecond = _tarija.copyWith(id: 'tarija-2');
    final repo = _CatalogRepository((query) {
      if (query.department != null) {
        return query.cursor == null
            ? _page(query, [_tarija], cursor: 'local-2')
            : _page(query, [localSecond]);
      }
      if (query.cursor == null) return _page(query, [_tarija, _montero], cursor: 'nacional-2');
      return _page(query, [_elAlto]);
    });
    final container = await _catalog(repo, BolivianDepartment.tarija, 'Tarija');
    await container.read(catalogFeedProvider.future);
    final pager = container.read(catalogPagerProvider.notifier);
    await pager.loadMore();
    await pager.loadMore();

    expect(repo.queries.map((q) => (q.department, q.page, q.cursor)), [
      ('TARIJA', 1, null),
      ('TARIJA', 2, 'local-2'),
      (null, 1, null),
      (null, 2, 'nacional-2'),
    ]);
    expect(container.read(catalogIdsProvider), [_tarija.id, localSecond.id, _montero.id, _elAlto.id]);
  });

  test('Un fallo nacional conserva los locales y permite reintentar', () async {
    var fail = true;
    final repo = _CatalogRepository((query) {
      if (query.department != null) return _page(query, [_tarija]);
      if (fail) throw TimeoutException('Se agotó el tiempo de espera');
      return _page(query, [_montero]);
    });
    final container = await _catalog(repo, BolivianDepartment.tarija, 'Tarija');
    await container.read(catalogFeedProvider.future);
    expect(container.read(filteredCatalogProvider).requireValue, [_tarija]);
    expect(container.read(catalogPagerProvider).hasMore, isTrue);

    fail = false;
    await container.read(catalogPagerProvider.notifier).loadMore();
    expect(container.read(filteredCatalogProvider).requireValue, [_tarija, _montero]);
    expect(repo.queries.map((q) => (q.department, q.page)), [('TARIJA', 1), (null, 1), (null, 1)]);
  });

  test('Detectar por GPS la misma ciudad conserva la consulta', () async {
    const channel = MethodChannel('flutter.baseflow.com/geolocator');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async => switch (call.method) {
      'isLocationServiceEnabled' => true,
      'checkPermission' => 2,
      'getCurrentPosition' => {
        'latitude': -21.5355,
        'longitude': -64.7296,
        'timestamp': 0,
        'accuracy': 1.0,
      },
      _ => throw MissingPluginException(),
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final repo = _CatalogRepository((query) => _page(query, [_tarija], cursor: 'local-2'));
    final container = await _catalog(repo, BolivianDepartment.tarija, ' tarija ');
    await container.read(catalogFeedProvider.future);
    expect(await container.read(homeLocationProvider.notifier).detect(), isNull);
    await container.pump();
    await container.read(catalogFeedProvider.future);

    expect(container.read(homeLocationProvider).source, HomeLocationSource.gps);
    expect(repo.queries, hasLength(1));
  });
}

Future<ProviderContainer> _catalog(_CatalogRepository repo, BolivianDepartment? department, String city) async {
  final wasMock = AppEnv.useMock;
  SharedPreferences.setMockInitialValues({
    'app_demo_mode': false,
    'home_source': 'MANUAL',
    'home_city': city,
    if (department != null) 'home_department': department.api,
  });
  final prefs = await SharedPreferences.getInstance();
  AppEnv.load(prefs);
  addTearDown(() async {
    SharedPreferences.setMockInitialValues({'app_demo_mode': wasMock});
    AppEnv.load(await SharedPreferences.getInstance());
  });
  return ProviderContainer.test(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    catalogRepositoryProvider.overrideWithValue(repo),
    authProvider.overrideWith(_Guest.new),
  ]);
}

class _Guest extends AuthNotifier {
  _Guest(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthUnauthenticated();
  }
}

final _tarija = _product('Tarija', 'Tarija');
final _elAlto = _product('El Alto', 'La Paz', city: '  EL ALTO ');
final _laPaz = _product('La Paz', 'La Paz');
final _montero = _product('Montero', 'Santa Cruz');

Product _product(String id, String department, {String? city}) => CatalogMockData.mockProducts.first.copyWith(
  id: id,
  title: id,
  department: department,
  city: city ?? id,
  imageUrls: [],
  status: ProductStatus.active,
);

typedef _Query = ({String? department, String? city, String? q, String? categoryId,
  String? audience, int page, int limit, String? cursor});

ProductPage _page(_Query q, List<Product> items, {String? cursor}) => ProductPage(
  items: items,
  total: items.length,
  page: q.page,
  limit: q.limit,
  nextCursor: cursor,
);

class _CatalogRepository implements CatalogRepository {
  _CatalogRepository(this.respond);

  final FutureOr<ProductPage> Function(_Query) respond;
  final queries = <_Query>[];

  @override
  Future<List<Category>> categories() async => [
    Category(id: 'ropa', name: 'Ropa', imageUrl: '', subcategories: []),
  ];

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
    final query = (department: department?.api, city: city, q: q, categoryId: categoryId,
      audience: audience, page: page, limit: limit, cursor: cursor);
    queries.add(query);
    return respond(query);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
