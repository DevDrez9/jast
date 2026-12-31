import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/core/providers/chat_provider.dart';
import 'package:jota_store/core/providers/store_provider.dart';
import 'package:jota_store/core/widgets/v4/jota_map.dart';
import 'package:jota_store/features/catalog/data/catalog_mappers.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_mock_data.dart';
import 'package:jota_store/features/catalog/presentation/screens/product_detail_screen.dart';
import 'package:jota_store/features/catalog/presentation/screens/public_store_profile_screen.dart';
import 'package:jota_store/features/catalog/presentation/screens/store_profile_screen.dart';
import 'package:jota_store/features/catalog/presentation/widgets/purchase_coordination.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Session extends AuthNotifier {
  _Session(super.ref, this.role);
  final String? role;

  @override
  Future<void> checkAuthStatus() async {
    state = role == null ? AuthUnauthenticated() : AuthAuthenticated(roles: [role!]);
  }
}

class _FailingProfile extends StoreProfileNotifier {
  _FailingProfile(super.ref, this.response);
  final Completer<String?> response;
  bool? requested;

  @override
  Future<String?> setWhatsappVisibility(bool showWhatsapp) {
    requested = showWhatsapp;
    return response.future;
  }
}

void main() {
  late SharedPreferences preferences;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'app_demo_mode': true});
    preferences = await SharedPreferences.getInstance();
    AppEnv.load(preferences);
    CatalogMockData.resetSession();
  });
  tearDown(() async {
    await preferences.setBool('app_demo_mode', true);
    AppEnv.load(preferences);
    CatalogMockData.resetSession();
  });

  void tall(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1600);
    addTearDown(tester.view.reset);
  }

  List<Uri> captureLaunches(WidgetTester tester) {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    final launched = <Uri>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      launched.add(Uri.parse(call.arguments['url'] as String));
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    return launched;
  }

  test('lee los indicadores del servidor y admite respuestas anteriores', () {
    expect(PublicStoreDto.fromJson({}).hasWhatsapp, isFalse);
    expect(SellerLocationDto.fromJson({}).hasWhatsapp, isFalse);
    expect(MeSellerProfileDto.fromJson({}).showWhatsapp, isTrue);
    expect(MeSellerProfileDto.fromJson({'showWhatsapp': false}).showWhatsapp, isFalse);
    expect(productFromJson({'seller': {'hasWhatsapp': true}}, registerSeller: false).hasWhatsapp, isTrue);
    expect(const UpdateStoreProfileDto(showWhatsapp: false).toJson(), {'showWhatsapp': false});
  });

  test('el filtro local permite teléfonos y enlaces de WhatsApp', () {
    expect(ChatFilter.reason('Llámame al +591 701 24 683'), isNull);
    expect(ChatFilter.reason('https://wa.me/59170124683'), isNull);
    expect(ChatFilter.reason('chat.whatsapp.com/ABC123'), isNull);
    expect(ChatFilter.reason('wa.me.ejemplo.com/59170124683'), isNotNull);
    expect(ChatFilter.reason('wa.me/59170124683 y ejemplo.xyz'), isNotNull);
    expect(ChatFilter.reason('wa.me/59170124683 idiota'), isNotNull);
  });

  testWidgets('Comprar ofrece ambos canales y comparte el producto por WhatsApp', (tester) async {
    tall(tester);
    final launches = captureLaunches(tester);
    final product = CatalogMockData.mockProducts.firstWhere((p) => p.sellerId == 'seller_2' && p.canBuy);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(ProviderScope(
        overrides: [authProvider.overrideWith((ref) => _Session(ref, 'BUYER'))],
        child: MaterialApp(home: ProductDetailScreen(productId: product.id)),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comprar'));
      // El botón gira mientras la hoja está abierta: pumpAndSettle no terminaría.
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('¿Cómo quieres coordinar?'), findsOneWidget);
      expect(find.text('Por el chat de Jast'), findsOneWidget);
      expect(launches, isEmpty);
      await tester.tap(find.text('Por WhatsApp'));
      await tester.pumpAndSettle();
      expect(launches.single.host, 'wa.me');
      expect(launches.single.path, '/59170124683');
      expect(launches.single.queryParameters['text'],
        'Hola, vi *${product.title}* en Jast y quiero comprarlo. https://api.buyjastsell.app/p/${product.id}');
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('Comprar pide sesión antes de mostrar los canales', (tester) async {
    tall(tester);
    final product = CatalogMockData.mockProducts.firstWhere((p) => p.sellerId == 'seller_2' && p.canBuy);
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith((ref) => _Session(ref, null))],
      child: MaterialApp(home: ProductDetailScreen(productId: product.id)),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comprar'));
    // El botón gira mientras la hoja está abierta: pumpAndSettle no terminaría.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Ingresa a tu cuenta'), findsOneWidget);
    expect(find.text('¿Cómo quieres coordinar?'), findsNothing);
  });

  testWidgets('el perfil pide iniciar sesión antes de contactar por WhatsApp', (tester) async {
    tall(tester);
    final launches = captureLaunches(tester);
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith((ref) => _Session(ref, null))],
      child: const MaterialApp(home: PublicStoreProfileScreen(sellerId: 'seller_2', initialTab: 3)),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa a tu cuenta'), findsOneWidget);
    expect(launches, isEmpty);
  });

  testWidgets('el contacto desde el perfil abre el saludo de la tienda', (tester) async {
    tall(tester);
    final launches = captureLaunches(tester);
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith((ref) => _Session(ref, 'BUYER'))],
      child: const MaterialApp(home: PublicStoreProfileScreen(sellerId: 'seller_2')),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    expect(launches.single.queryParameters['text'], 'Hola, vi tu tienda en Jast.');
  });

  testWidgets('un 404 de WhatsApp informa que la tienda dejó de mostrarlo', (tester) async {
    tall(tester);
    final launches = captureLaunches(tester);
    await preferences.setBool('app_demo_mode', false);
    AppEnv.load(preferences);
    final requests = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://jast.test'));
    addTearDown(() => dio.close());
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      handler.reject(DioException.badResponse(
        statusCode: 404,
        requestOptions: request,
        response: Response<void>(requestOptions: request, statusCode: 404),
      ));
    }));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => _Session(ref, 'BUYER')),
        apiClientProvider.overrideWithValue(ApiClient(dio)),
      ],
      child: MaterialApp(home: Scaffold(body: Consumer(
        builder: (context, ref, _) => TextButton(
          onPressed: () => contactStoreOnWhatsapp(context, ref, sellerId: 'tienda'),
          child: const Text('WhatsApp'),
        ),
      ))),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    expect(requests.single.method, 'GET');
    expect(requests.single.path, '/stores/tienda/whatsapp');
    expect(find.text('Esta tienda no muestra su WhatsApp.'), findsOneWidget);
    expect(launches, isEmpty);
  });

  test('el ajuste se guarda con PATCH /stores/profile', () async {
    await preferences.setBool('app_demo_mode', false);
    AppEnv.load(preferences);
    final dio = Dio(BaseOptions(baseUrl: 'https://jast.test'));
    addTearDown(() => dio.close());
    late RequestOptions request;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      request = options;
      handler.resolve(Response<Map<String, Object?>>(
        requestOptions: options,
        statusCode: 200,
        data: {'showWhatsapp': false},
      ));
    }));
    final container = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(ApiClient(dio)),
    ]);
    addTearDown(container.dispose);
    expect(await container.read(storeProfileProvider.notifier).setWhatsappVisibility(false), isNull);
    expect(request.method, 'PATCH');
    expect(request.path, '/stores/profile');
    expect(request.data, {'showWhatsapp': false});
    expect(container.read(storeProfileProvider).showWhatsapp, isFalse);
  });

  testWidgets('el interruptor vuelve a su valor anterior cuando falla el PATCH', (tester) async {
    tall(tester);
    final response = Completer<String?>();
    late _FailingProfile profile;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => _Session(ref, 'SELLER')),
        storeProfileProvider.overrideWith((ref) => profile = _FailingProfile(ref, response)),
      ],
      child: const MaterialApp(home: StoreProfileScreen()),
    ));
    await tester.pumpAndSettle();
    final tile = find.widgetWithText(SwitchListTile, 'Mostrar mi WhatsApp');
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    await tester.tap(tile);
    await tester.pump();
    expect(profile.requested, isFalse);
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
    expect(tester.widget<SwitchListTile>(tile).onChanged, isNull);
    response.complete('No se pudo guardar');
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    expect(find.text('No se pudo guardar'), findsOneWidget);
  });

  for (final scenario in ['con ubicación', 'sin ubicación', 'propia']) {
    testWidgets('Acerca de muestra la ubicación correspondiente: $scenario', (tester) async {
      tall(tester);
      final launches = captureLaunches(tester);
      final own = scenario == 'propia';
      final located = scenario == 'con ubicación';
      final id = own ? CatalogMockData.currentSellerId : 'ubicacion';
      await tester.pumpWidget(ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _Session(ref, own ? 'SELLER' : 'BUYER')),
          publicStoreProvider(id).overrideWith((ref) async => sellerFromPublicStore({
            'id': id,
            'storeName': 'Librería Illimani',
            'hasWhatsapp': own,
            if (located) ...{
              'publicLat': '-16.5113',
              'publicLng': -68.1242,
              'publicAddress': 'Av. 6 de Agosto, Sopocachi',
            },
          })),
        ],
        child: MaterialApp(home: PublicStoreProfileScreen(sellerId: id, initialTab: 3)),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Agrega tu ubicación para que te encuentren'), own ? findsOneWidget : findsNothing);
      expect(find.text('WhatsApp'), findsNothing);
      expect(find.byType(JotaMap), located ? findsOneWidget : findsNothing);
      expect(find.text('Av. 6 de Agosto, Sopocachi'), located ? findsOneWidget : findsNothing);
      final directions = find.text('Cómo llegar');
      expect(directions, located ? findsOneWidget : findsNothing);
      if (located) {
        final map = tester.widget<JotaMap>(find.byType(JotaMap));
        expect(map.interactive, isFalse);
        expect(map.marks.single.point, map.center);
        await tester.tap(directions);
        await tester.pumpAndSettle();
        expect(launches.single.queryParameters['destination'], '-16.5113,-68.1242');
      }
    });
  }
}
