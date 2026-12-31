import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/network/api_endpoints.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/core/providers/featured_provider.dart';
import 'package:jota_store/core/providers/home_banner_provider.dart';
import 'package:jota_store/core/providers/home_location_provider.dart';
import 'package:jota_store/core/providers/store_discovery_provider.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/core/theme/app_colors.dart';
import 'package:jota_store/core/widgets/app_network_image.dart';
import 'package:jota_store/features/catalog/presentation/home_catalog_refresh.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_mock_data.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_models.dart';
import 'package:jota_store/features/catalog/presentation/screens/home_catalog_screen.dart';
import 'package:jota_store/features/catalog/presentation/widgets/category_icon.dart';
import 'package:jota_store/features/catalog/presentation/widgets/home_featured_widget.dart';
import 'package:jota_store/features/lives/application/live_discovery.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _subcategoryImage = 'https://example.test/sub.png';
const _categoryImage = 'https://example.test/category.png';

class _Guest extends AuthNotifier {
  _Guest(super.ref);

  @override
  Future<void> checkAuthStatus() async => state = AuthUnauthenticated();
}

class _Categories extends CategoriesNotifier {
  _Categories(super.ref) {
    state = [
      Category(
        id: 'computers',
        name: 'Computación y accesorios',
        imageUrl: '',
        subcategories: const [
          Subcategory(id: 'parts', name: 'Componentes', categoryId: 'computers', imageUrl: _subcategoryImage),
        ],
      ),
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;

  setUp(() async {
    final wasMock = AppEnv.useMock;
    SharedPreferences.setMockInitialValues({'app_demo_mode': true, 'home_source': 'MANUAL'});
    prefs = await SharedPreferences.getInstance();
    AppEnv.load(prefs);
    addTearDown(() => AppEnv.save(prefs, demo: wasMock));
  });

  Future<ProviderContainer> mountHome(WidgetTester tester, {double textScale = 1}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authProvider.overrideWith(_Guest.new),
        categoriesProvider.overrideWith(_Categories.new),
        catalogProvider.overrideWithValue(const []),
        filteredCatalogProvider.overrideWithValue(const AsyncData([])),
        homeBannerProvider.overrideWith((ref) async => null),
        homeStoreWallProvider.overrideWith((ref) async => []),
        homeRankedStoresProvider(null).overrideWith((ref) async => []),
        recommendedLiveCardsProvider('').overrideWith((ref) async => []),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const HomeCatalogScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(HomeCatalogScreen)));
  }

  testWidgets('Categoría sin ícono usa su nombre y selecciona toda la bolita', (tester) async {
    final semantics = tester.ensureSemantics();
    final container = await mountHome(tester);
    const name = 'Computación y accesorios';
    final bubble = find.bySemanticsLabel(name);
    final icon = find.ancestor(of: find.byIcon(Icons.computer_outlined), matching: find.byType(CategoryIcon));
    expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
    expect(icon, findsOneWidget);
    expect(tester.getSize(icon), const Size(60, 60));
    expect(find.byWidgetPredicate((w) => w is AppNetworkImage && w.url == _subcategoryImage), findsNothing);
    expect(tester.getSemantics(bubble).flagsCollection.isButton, isTrue);
    expect(tester.getSemantics(bubble).flagsCollection.isSelected, isFalse);
    expect(tester.getSemantics(find.bySemanticsLabel('Todos')).flagsCollection.isSelected, isTrue);

    await tester.tap(icon);
    await tester.pumpAndSettle();
    expect(container.read(selectedCategoryProvider), name);
    expect(tester.getSemantics(bubble).flagsCollection.isSelected, isTrue);
    expect(tester.getSemantics(find.bySemanticsLabel('Todos')).flagsCollection.isSelected, isFalse);
    expect(tester.widget<Text>(find.text(name)).style?.color, AppColors.primary);
    final decoration = tester.widget<Container>(find.descendant(of: icon, matching: find.byType(Container))).decoration! as BoxDecoration;
    expect((decoration.border! as Border).top, const BorderSide(color: AppColors.primary, width: 2));
    semantics.dispose();
  });

  for (final scale in [1.5, 2.0]) {
    testWidgets('La fila crece a escala $scale sin overflow', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await mountHome(tester);
      final label = find.text('Computación y accesorios');
      final normalHeight = tester.getSize(label).height;

      await mountHome(tester, textScale: scale);
      expect(tester.getSize(label).height, greaterThan(normalHeight));
      expect(tester.widget<Text>(label).maxLines, 2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('El ícono guardado aparece en inicio y conserva el respaldo si falla', (tester) async {
    final container = await mountHome(tester);
    const image = NetworkImage(_categoryImage);
    final cache = PaintingBinding.instance.imageCache;
    final response = Completer<ImageInfo>();
    cache.evict(image);
    cache.putIfAbsent(image, () => OneFrameImageStreamCompleter(response.future));
    addTearDown(() => cache.evict(image));
    final before = container.read(categoriesProvider).single;
    await container.read(categoriesProvider.notifier).save(Category(
      id: before.id,
      name: before.name,
      imageUrl: _categoryImage,
      subcategories: before.subcategories,
    ));
    await tester.pump();
    final updated = find.byWidgetPredicate((w) => w is AppNetworkImage && w.url == _categoryImage);
    expect(tester.widget<AppNetworkImage>(updated).fit, BoxFit.contain);
    response.completeError(StateError('No se pudo descargar el ícono'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.computer_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final fails in [false, true]) {
    testWidgets('Ofertas ocupa cero espacio si ${fails ? 'falla' : 'está vacía'}', (tester) async {
      final response = Completer<List<Product>>();
      await tester.pumpWidget(ProviderScope(
        overrides: [homeOffersProvider.overrideWith((ref) => response.future)],
        child: const MaterialApp(home: Scaffold(body: HomeOffers())),
      ));
      if (fails) {
        response.completeError(StateError('Sin conexión'));
      } else {
        response.complete([]);
      }
      await tester.pumpAndSettle();
      expect(find.text('Ofertas'), findsNothing);
      expect(tester.getSize(find.byType(HomeOffers)).height, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Ofertas muestra ambos precios y se vuelve a pedir al refrescar', (tester) async {
    final product = CatalogMockData.mockProducts.first.copyWith(
      price: 200,
      imageUrls: const [],
      viewCount: 0,
      activeOffer: OfferDetails(offerPrice: 150),
    );
    var requests = 0;
    late WidgetRef homeRef;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authProvider.overrideWith(_Guest.new),
        homeOffersProvider.overrideWith((ref) async => ++requests == 1 ? [product] : []),
      ],
      child: MaterialApp(home: Scaffold(body: Consumer(builder: (_, ref, _) {
        homeRef = ref;
        return const HomeOffers();
      }))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Ofertas'), findsOneWidget);
    expect(find.text('Bs 150'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Bs 200')).style?.decoration, TextDecoration.lineThrough);
    expect(find.text('-25%'), findsOneWidget);
    expect(find.text('0 vistas'), findsNothing);

    refreshHomeCatalog(homeRef);
    await tester.pumpAndSettle();
    expect(requests, 2);
    expect(find.text('Ofertas'), findsNothing);
  });

  test('Ofertas pide el endpoint público para la ubicación actual y Todo Bolivia', () async {
    await AppEnv.save(prefs, demo: false);
    final requests = <Map<String, dynamic>>[];
    final dio = Dio()..interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      expect(request.method, 'GET');
      expect(request.path, '/home/offers');
      requests.add(request.queryParameters);
      handler.resolve(Response(requestOptions: request, data: {
        'type': 'products',
        'items': [{
          'id': 'p', 'title': 'Juego de herramientas', 'price': '200', 'stockAvailable': 5,
          'offers': [{'id': 'o', 'status': 'ACTIVE', 'discountType': 'PERCENTAGE', 'discountValue': '25'}],
        }],
      }));
    }));
    final container = ProviderContainer.test(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      apiClientProvider.overrideWithValue(ApiClient(dio)),
    ]);
    expect(ApiEndpoints.homeOffers.requiresAuth, isFalse);
    final location = container.read(homeLocationProvider.notifier);
    await location.choose(BolivianDepartment.laPaz, 'El Alto');
    final offers = await container.read(homeOffersProvider.future);
    expect(offers.single.finalPrice, 150);
    await location.choose(BolivianDepartment.laPaz, 'La Paz');
    await container.read(homeOffersProvider.future);
    await location.choose(null, '');
    await container.read(homeOffersProvider.future);
    expect(requests, [
      {'department': 'LA_PAZ', 'city': 'El Alto', 'limit': 50},
      {'department': 'LA_PAZ', 'city': 'La Paz', 'limit': 50},
      {'limit': 50},
    ]);
  });

  test('Guardar y quitar el ícono actualiza el árbol con la respuesta del PATCH', () async {
    await AppEnv.save(prefs, demo: false);
    addTearDown(CatalogMockData.resetSession);
    final patches = <Map<String, dynamic>>[];
    var gets = 0;
    const category = {'id': 'computers', 'name': 'Computación'};
    final dio = Dio()..interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      if (request.method == 'GET') {
        expect(request.path, '/categories');
        gets++;
        handler.resolve(Response(requestOptions: request, data: [{
          ...category,
          'subcategories': [{'id': 'parts', 'categoryId': 'computers', 'name': 'Componentes'}],
        }]));
        return;
      }
      expect(request.method, 'PATCH');
      expect(request.path, '/categories/computers');
      final update = request.data as Map<String, dynamic>;
      patches.add(update);
      handler.resolve(Response(requestOptions: request, data: {...category, ...update}));
    }));
    final container = ProviderContainer.test(overrides: [
      apiClientProvider.overrideWithValue(ApiClient(dio)),
    ]);
    final categories = container.read(categoriesProvider.notifier);
    await categories.load();

    Future<String?> saveIcon(String url) {
      final current = container.read(categoriesProvider).single;
      return categories.save(Category(
        id: current.id,
        name: current.name,
        imageUrl: url,
        subcategories: current.subcategories,
      ));
    }

    expect(await saveIcon(_categoryImage), isNull);
    expect(container.read(categoriesProvider).single.imageUrl, _categoryImage);
    expect(await saveIcon(''), isNull);
    final saved = container.read(categoriesProvider).single;
    expect(saved.imageUrl, isEmpty);
    expect(saved.subcategories.single.id, 'parts');
    expect(patches.first['imageUrl'], _categoryImage);
    expect(patches.last, containsPair('imageUrl', null));
    expect(gets, 1);
  });
}
