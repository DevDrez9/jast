import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/features/account/account_data_screen.dart';
import 'package:jota_store/features/account/change_contact_screen.dart';
import 'package:jota_store/features/auth/data/auth_repository.dart';
import 'package:jota_store/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAuth extends AuthNotifier {
  _TestAuth(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(
      roles: ['BUYER'],
      name: 'Rosario Mamani',
      email: 'rosario@correo.com',
      phone: '+59160123456',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final wasDemo = AppEnv.isDemo;
    addTearDown(() => AppEnv.save(preferences, demo: wasDemo));
    await AppEnv.save(preferences, demo: false);
  });

  test('los clientes anteriores pueden pedir recuperación solo con correo', () async {
    final dio = Dio();
    final requests = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      handler.resolve(Response(requestOptions: request, data: {'message': 'OK'}));
    }));
    final repository = AuthRepository(ApiClient(dio));

    await repository.forgotPassword('rosario@correo.com');

    expect(requests.single.data, {'email': 'rosario@correo.com'});
  });

  testWidgets('recuperación exige celular y envía el número normalizado', (tester) async {
    final dio = Dio();
    final requests = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      handler.resolve(Response(requestOptions: request, data: {'message': 'OK'}));
    }));
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(
        path: '/auth/reset-password',
        builder: (_, state) => Scaffold(body: Text('Código para ${state.uri.queryParameters['email']}')),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_TestAuth.new),
          apiClientProvider.overrideWithValue(ApiClient(dio)),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'rosario@correo.com');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(find.text('Requerido'), findsOneWidget);
    expect(requests, isEmpty);

    await tester.enterText(fields.at(1), '40123456');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(find.text('Celular boliviano de 8 dígitos'), findsOneWidget);
    expect(requests, isEmpty);

    await tester.enterText(fields.at(1), '+591 601 234 56');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(requests.single.method, 'POST');
    expect(requests.single.path, '/auth/forgot-password');
    expect(requests.single.data, {'email': 'rosario@correo.com', 'phone': '+59160123456'});
    expect(find.text('Código para rosario@correo.com'), findsOneWidget);
    expect(
      find.text('Si los datos coinciden con una cuenta, te enviamos un código al correo.'),
      findsOneWidget,
    );
  });

  testWidgets('el correo no se cambia y el cambio de celular se retoma o cancela desde Mis datos', (tester) async {
    final dio = Dio();
    final requests = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      final data = request.path.endsWith('/cancel')
          ? {'cancelled': true}
          : {
              'changeId': 'change-1',
              'channel': 'EMAIL',
              'sentTo': 'ro***@otro.com',
              'expiresAt': DateTime.now().add(const Duration(minutes: 10)).toIso8601String(),
            };
      handler.resolve(Response(requestOptions: request, data: data));
    }));
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const AccountDataScreen()),
      GoRoute(
        path: '/account/contact',
        builder: (_, _) => const ChangeContactScreen(),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_TestAuth.new),
          apiClientProvider.overrideWithValue(ApiClient(dio)),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Correo'),
        matching: find.text('Cambiar'),
      ),
      findsNothing,
    );
    final changePhone = find.widgetWithText(ListTile, 'Celular');
    final changeButton = find.descendant(of: changePhone, matching: find.text('Cambiar'));
    await tester.ensureVisible(changeButton);
    await tester.pumpAndSettle();
    await tester.tap(changeButton);
    await tester.pumpAndSettle();
    expect(find.text('Cambiar celular'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '71234567');
    await tester.enterText(find.byType(TextFormField).at(1), 'Clave1234');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();
    expect(requests.single.path, '/users/me/contact-change');
    expect(requests.single.data, {'phone': '+59171234567', 'currentPassword': 'Clave1234'});
    expect(find.text('Código de 6 dígitos'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.textContaining('Cambio pendiente a'), findsOneWidget);

    await tester.tap(changeButton);
    await tester.pumpAndSettle();
    expect(find.text('Código de 6 dígitos'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    final cancel = find.text('Cancelar cambio');
    await tester.ensureVisible(cancel);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(requests.last.method, 'POST');
    expect(requests.last.path, '/users/me/contact-change/cancel');
    expect(find.textContaining('Cambio pendiente a'), findsNothing);
  });
}
