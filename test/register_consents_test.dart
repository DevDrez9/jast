import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/network/dio_provider.dart';
import 'package:jota_store/features/auth/presentation/screens/register_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SignedOutAuth extends AuthNotifier {
  _SignedOutAuth(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthUnauthenticated();
  }
}

void main() {
  testWidgets('exige términos y privacidad para enviar el registro', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final originalMode = AppEnv.useMock;
    addTearDown(() => AppEnv.save(prefs, demo: originalMode));
    await AppEnv.save(prefs, demo: false);

    final requests = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    addTearDown(() => dio.close());
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      if (options.path == '/auth/register') requests.add(options);
      handler.reject(DioException(
        requestOptions: options,
        type: DioExceptionType.cancel,
      ));
    }));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_SignedOutAuth.new),
          dioProvider.overrideWithValue(dio),
        ],
        child: const MaterialApp(home: RegisterScreen(inModal: true)),
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), 'daniela@example.com');
    await tester.enterText(fields.at(2), '70123456');
    await tester.enterText(fields.at(3), 'Password123!');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    Future<void> tapVisible(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    final terms = find.byKey(const ValueKey('register-terms-checkbox'));
    final privacy = find.byKey(const ValueKey('register-privacy-checkbox'));
    final submit = find.text('Crear mi cuenta');
    await tapVisible(privacy);
    await tapVisible(submit);
    expect(
      find.text('Debes aceptar los términos y condiciones'),
      findsOneWidget,
    );
    expect(requests, isEmpty);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tapVisible(privacy);
    await tapVisible(terms);
    await tapVisible(submit);
    expect(
      find.text('Debes aceptar la política de privacidad'),
      findsOneWidget,
    );
    expect(requests, isEmpty);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tapVisible(privacy);
    await tapVisible(submit);
    expect(requests, hasLength(1));
    expect(requests.single.method, 'POST');
    expect(requests.single.path, '/auth/register');
    expect(requests.single.data, {
      'email': 'daniela@example.com',
      'phone': '+59170123456',
      'password': 'Password123!',
      'acceptTerms': true,
      'acceptPrivacy': true,
    });
  });
}
