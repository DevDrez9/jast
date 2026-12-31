import 'dart:async';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/network/dto/home_banner.dart';
import 'package:jota_store/core/network/dto/store_discovery.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/core/providers/home_banner_provider.dart';
import 'package:jota_store/core/providers/store_discovery_provider.dart';
import 'package:jota_store/core/providers/store_provider.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/core/theme/app_spacing.dart';
import 'package:jota_store/features/admin/presentation/screens/admin_home_banner_screen.dart';
import 'package:jota_store/features/catalog/presentation/home_catalog_refresh.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_mock_data.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_models.dart';
import 'package:jota_store/features/catalog/presentation/screens/home_catalog_screen.dart';
import 'package:jota_store/features/catalog/presentation/widgets/home_banner_view.dart';
import 'package:jota_store/features/lives/application/live_discovery.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _url = 'https://example.test/banner.png';

class _Guest extends AuthNotifier {
  _Guest(super.ref);

  @override
  Future<void> checkAuthStatus() async => state = AuthUnauthenticated();
}

HomeBanner _banner({Duration left = const Duration(minutes: 2)}) => HomeBanner(
  id: 'banner',
  imageUrl: _url,
  endsAt: DateTime.now().add(left),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;

  setUp(() async {
    final previous = AppEnv.useMock;
    SharedPreferences.setMockInitialValues({
      'app_demo_mode': true,
      'home_source': 'MANUAL',
    });
    prefs = await SharedPreferences.getInstance();
    AppEnv.load(prefs);
    addTearDown(() => AppEnv.save(prefs, demo: previous));
  });

  Future<void> mountHome(
    WidgetTester tester,
    Future<HomeBanner?> Function() load, {
    List<Product> products = const [],
    List<StoreWallItemDto> stores = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authProvider.overrideWith(_Guest.new),
          catalogProvider.overrideWithValue(products),
          filteredCatalogProvider.overrideWithValue(const AsyncData([])),
          homeStoreWallProvider.overrideWith((ref) async => stores),
          topRatedStoresProvider(null).overrideWith((ref) async => []),
          recommendedLiveCardsProvider('').overrideWith((ref) async => []),
          recommendedLiveCardsProvider('zapatos').overrideWith((ref) async => []),
          homeBannerProvider.overrideWith((ref) => load()),
        ],
        child: const MaterialApp(home: HomeCatalogScreen()),
      ),
    );
    await tester.pump();
  }

  // Sin altura, el sliver queda fuera de escena para el buscador.
  final slot = find.byType(HomeBannerView, skipOffstage: false);
  Finder artwork() => find.bySemanticsLabel('Anuncio de Jast');

  testWidgets('Inicio ordena categorías, banner, ofertas, destacados y tiendas', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 2600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final semantics = tester.ensureSemantics();
    final image = await tester.runAsync(() => createTestImage(width: 3, height: 2));
    PaintingBinding.instance.imageCache.evict(const NetworkImage(_url));
    PaintingBinding.instance.imageCache.putIfAbsent(
      const NetworkImage(_url),
      () => OneFrameImageStreamCompleter(SynchronousFuture(ImageInfo(image: image!))),
    );
    addTearDown(() => PaintingBinding.instance.imageCache.evict(const NetworkImage(_url)));

    final request = Completer<HomeBanner?>();
    final product = CatalogMockData.mockProducts.first.copyWith(
      price: 200,
      publishedAt: DateTime.now(),
      viewCount: 0,
      purchasable: true,
      stockAvailable: 5,
      imageUrls: const [],
      activeOffer: OfferDetails(offerPrice: 150),
    );
    await mountHome(
      tester,
      () => request.future,
      products: [product],
      stores: [StoreWallItemDto.fromJson({'id': 'store', 'storeName': 'Tejidos Illimani'})],
    );
    expect(tester.getSize(slot).height, 0);
    request.complete(_banner());
    await tester.pumpAndSettle();
    final rect = tester.getRect(artwork());
    expect(rect.left, AppSpacing.margin);
    expect(rect.width, tester.getSize(slot).width - 2 * AppSpacing.margin);
    expect(rect.width / rect.height, closeTo(1.5, 0.001));
    expect(tester.getBottomLeft(find.text('Todos').first).dy, lessThan(rect.top));
    double top(String label) => tester.getTopLeft(find.text(label)).dy;
    expect(rect.bottom, lessThanOrEqualTo(top('Ofertas')));
    expect(top('Ofertas'), lessThan(top('Destacados y más vistos')));
    expect(top('Destacados y más vistos'), lessThan(top('Tiendas para ti')));
    expect(top('Tiendas para ti'), lessThan(top('Ordenar')));

    await tester.enterText(find.byType(TextField).first, 'zapatos');
    await tester.pump(const Duration(milliseconds: 300));
    expect(slot, findsNothing);
    expect(artwork(), findsNothing);
    expect(find.text('Ofertas'), findsNothing);
    expect(find.text('Destacados y más vistos'), findsNothing);
    expect(find.text('Tiendas para ti'), findsNothing);
    semantics.dispose();
  });

  testWidgets('Inicio deja el espacio en cero si no hay banner', (tester) async {
    await mountHome(tester, () async => null);
    expect(tester.getSize(slot).height, 0);
  });

  testWidgets('Inicio deja el espacio en cero si ya venció', (tester) async {
    await mountHome(tester, () async => _banner(left: const Duration(seconds: -1)));
    expect(tester.getSize(slot).height, 0);
  });

  testWidgets('Inicio deja el espacio en cero ante error de API', (tester) async {
    await mountHome(tester, () async => throw StateError('Sin conexión'));
    expect(tester.getSize(slot).height, 0);
  });

  testWidgets('Inicio deja el espacio en cero ante error de imagen', (tester) async {
    final image = Completer<ImageInfo>();
    addTearDown(() => PaintingBinding.instance.imageCache.evict(const NetworkImage(_url)));
    PaintingBinding.instance.imageCache.evict(const NetworkImage(_url));
    PaintingBinding.instance.imageCache.putIfAbsent(
      const NetworkImage(_url),
      () => OneFrameImageStreamCompleter(image.future),
    );
    await mountHome(tester, () async => _banner());
    image.completeError(StateError('No se pudo descargar la imagen'));
    await tester.pumpAndSettle();
    expect(tester.getSize(slot).height, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Inicio oculta el banner al vencer y lo vuelve a pedir al refrescar', (tester) async {
    final semantics = tester.ensureSemantics();
    final image = await tester.runAsync(() => createTestImage(width: 3, height: 2));
    PaintingBinding.instance.imageCache.evict(const NetworkImage(_url));
    PaintingBinding.instance.imageCache.putIfAbsent(
      const NetworkImage(_url),
      () => OneFrameImageStreamCompleter(SynchronousFuture(ImageInfo(image: image!))),
    );
    addTearDown(() => PaintingBinding.instance.imageCache.evict(const NetworkImage(_url)));

    var requests = 0;
    await mountHome(tester, () async {
      requests++;
      return requests == 1 ? _banner(left: const Duration(minutes: 1)) : null;
    });
    await tester.pumpAndSettle();
    expect(artwork(), findsOneWidget);
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    expect(artwork(), findsNothing);
    expect(tester.getSize(slot).height, 0);

    final home = tester.state<ConsumerState<HomeCatalogScreen>>(
      find.byType(HomeCatalogScreen),
    );
    refreshHomeCatalog(home.ref);
    await tester.pumpAndSettle();
    expect(requests, 2);
    expect(tester.getSize(slot).height, 0);
    semantics.dispose();
  });

  testWidgets('Admin publica, conserva el borrador si falla, cambia y quita', (tester) async {
    await AppEnv.save(prefs, demo: false);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1000);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final png = (await tester.runAsync(() async {
      final image = await createTestImage(width: 3, height: 2);
      try {
        final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        image.dispose();
      }
    }))!;
    final dio = Dio();
    Map<String, Object?>? banner;
    final posts = <Object?>[];
    final patches = <Object?>[];
    var uploads = 0;
    var deletes = 0;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      Object? body;
      if (request.path == '/storage/upload') {
        uploads++;
        final data = request.data as FormData;
        expect(data.fields.single.key, 'context');
        expect(data.fields.single.value, 'categories');
        expect(data.files.single.key, 'file');
        expect(data.files.single.value.filename, 'imagen.png');
        body = {'url': _url};
      } else {
        expect(request.path, '/admin/home-banner');
        switch (request.method) {
          case 'GET':
            body = {'banner': banner};
          case 'POST':
            posts.add(request.data);
            if (posts.length == 1) {
              handler.reject(DioException(requestOptions: request));
              return;
            }
            final data = request.data as Map<String, dynamic>;
            final now = DateTime.now().toUtc();
            banner = {
              'id': 'banner',
              'imageUrl': data['imageUrl'],
              'startsAt': now.toIso8601String(),
              'endsAt': now.add(Duration(hours: data['durationHours'] as int)).toIso8601String(),
              'isActive': true,
            };
          case 'PATCH':
            patches.add(request.data);
          case 'DELETE':
            deletes++;
            banner = null;
            body = {'deleted': true};
        }
      }
      handler.resolve(Response(requestOptions: request, data: body));
    }));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionScopeProvider.overrideWithValue('admin'),
          apiClientProvider.overrideWithValue(ApiClient(dio)),
          homeBannerImagePickerProvider.overrideWithValue((_) async => png),
        ],
        child: const MaterialApp(home: AdminHomeBannerScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aún no hay un banner'), findsOneWidget);

    Future<void> tap(String text) async {
      final target = find.text(text).last;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Elegir imagen');
    await tap('3 días');
    await tap('Publicar');
    expect(posts, [{'imageUrl': _url, 'durationHours': 72}]);
    expect(find.text('Cambiar imagen'), findsOneWidget);
    await tap('Publicar');
    expect(uploads, 1);
    expect(posts, List.filled(2, {'imageUrl': _url, 'durationHours': 72}));
    expect(find.textContaining('Tiempo restante'), findsOneWidget);
    await tap('Cambiar duración');
    await tap('Otra');
    await tester.enterText(find.byType(TextField), '91');
    await tester.pump();
    final save = find.widgetWithText(TextButton, 'Guardar duración');
    expect(tester.widget<TextButton>(save).onPressed, isNull);
    await tester.enterText(find.byType(TextField), '90');
    await tester.pump();
    await tap('Guardar duración');
    expect(patches, [{'durationHours': 2160}]);
    await tap('Quitar banner');
    await tap('Cancelar');
    expect(deletes, 0);
    await tap('Quitar banner');
    await tap('Quitar');
    expect(deletes, 1);
    expect(find.text('Aún no hay un banner'), findsOneWidget);
  });
}
