import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/providers/store_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/features/account/account_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _url = 'https://cdn.jast.bo/profiles/foto.jpg';

class _Auth extends AuthNotifier {
  _Auth(super.ref);

  @override
  Future<void> checkAuthStatus() async => showPhoto(null);

  void showPhoto(String? url) {
    state = AuthAuthenticated(roles: ['BUYER'], name: 'Rosario Mamani', profilePictureUrl: url);
  }

  void showSeller({AppRole role = AppRole.buyer}) {
    state = AuthAuthenticated(roles: ['BUYER', 'SELLER'], activeRole: role, name: 'Rosario', profilePictureUrl: _url);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final demo = AppEnv.isDemo;
    addTearDown(() => AppEnv.save(prefs, demo: demo));
    await AppEnv.save(prefs, demo: false);
  });

  testWidgets('Mi perfil muestra la inicial y después la foto', (tester) async {
    final container = ProviderContainer(overrides: [authProvider.overrideWith(_Auth.new)]);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AccountScreen()),
      ),
    );
    final avatar = find.widgetWithText(CircleAvatar, 'R');
    expect(find.text('Cambiar foto'), findsOneWidget);
    expect(tester.widget<CircleAvatar>(avatar).foregroundImage, isNull);
    (container.read(authProvider.notifier) as _Auth).showPhoto(_url);
    await tester.pump();
    expect(tester.widget<CircleAvatar>(avatar).foregroundImage, const NetworkImage(_url));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('Vendedor conserva su foto y muestra el logo solo en modo tienda', (tester) async {
    final dio = Dio();
    final calls = <String>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      calls.add(request.path);
      handler.reject(DioException(requestOptions: request));
    }));
    final container = ProviderContainer(overrides: [
      authProvider.overrideWith(_Auth.new),
      apiClientProvider.overrideWithValue(ApiClient(dio)),
    ]);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier) as _Auth;
    auth.showSeller();
    final store = container.read(storeProfileProvider.notifier);
    store.setFromSession(storeName: 'Mercado');
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const AccountScreen()),
      GoRoute(path: '/store/profile', builder: (_, _) => const Text('Editor')),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    final personal = find.widgetWithText(CircleAvatar, 'R');
    expect(tester.widget<CircleAvatar>(personal).foregroundImage, const NetworkImage(_url));
    expect(find.text('Cambiar foto'), findsOneWidget);
    auth.showSeller(role: AppRole.seller);
    await tester.pump();
    final avatar = find.widgetWithText(CircleAvatar, 'M');
    expect(tester.widget<CircleAvatar>(avatar).foregroundImage, isNull);
    const logo = 'https://cdn.jast.bo/profiles/logo.jpg';
    store.setFromSession(storeName: 'Mercado', logoUrl: logo);
    await tester.pump();
    expect(tester.widget<CircleAvatar>(avatar).foregroundImage, const NetworkImage(logo));
    expect(find.text('Cambiar foto'), findsOneWidget);
    expect(tester.widget<CircleAvatar>(personal).foregroundImage, const NetworkImage(_url));
    expect(find.textContaining('cuando compras'), findsOneWidget);
    await tester.tap(find.text('Cambiar logo de la tienda'));
    await tester.pumpAndSettle();
    expect(find.text('Editor'), findsOneWidget);
    expect(calls.where((path) => path.contains('users/me') || path.contains('storage')), isEmpty);
  });

  test('sube a profiles, guarda la URL y permite quitarla sin otra subida', () async {
    final dio = Dio();
    final calls = <String>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          calls.add('${request.method} ${request.path}');
          if (request.method == 'POST') {
            final form = request.data as FormData;
            expect(form.fields.single.key, 'context');
            expect(form.fields.single.value, 'profiles');
            expect(form.files.single.key, 'file');
            expect(form.files.single.value.filename, 'perfil.jpg');
            handler.resolve(Response(requestOptions: request, data: {'url': _url}));
          } else {
            expect(request.data, {'profilePictureUrl': calls.length == 2 ? _url : null});
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'id': Session.userId,
                  'roles': ['BUYER', 'SELLER'],
                  'displayName': 'Rosario Mamani',
                  'profilePictureUrl': request.data['profilePictureUrl'],
                },
              ),
            );
          }
        },
      ),
    );
    final container = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(ApiClient(dio)), authProvider.overrideWith(_Auth.new)],
    );
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier) as _Auth;
    auth.showSeller();
    await auth.updateProfilePhoto(Uint8List.fromList([255, 216, 255, 217]));
    expect(calls, ['POST /storage/upload', 'PATCH /users/me']);
    expect((container.read(authProvider) as AuthAuthenticated).profilePictureUrl, _url);
    await auth.updateProfilePhoto(null);
    expect(calls, ['POST /storage/upload', 'PATCH /users/me', 'PATCH /users/me']);
    expect((container.read(authProvider) as AuthAuthenticated).profilePictureUrl, isNull);
  });
}
