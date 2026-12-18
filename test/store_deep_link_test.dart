import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/core/providers/share_provider.dart';
import 'package:jota_store/core/router/app_router.dart';
import 'package:jota_store/features/catalog/presentation/screens/public_store_profile_screen.dart';

class _SignedOutAuth extends AuthNotifier {
  _SignedOutAuth(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthUnauthenticated();
  }
}

void main() {
  test('comparte el live con un identificador codificado', () {
    final base = Uri.parse('https://api.buyjastsell.app/api/');
    expect(liveShareUrl(base, 'a/b c'), 'https://api.buyjastsell.app/l/a%2Fb%20c');
  });

  testWidgets('redirige /l/abc a /lives/abc sin sesión', (tester) async {
    final container = ProviderContainer(overrides: [
      authProvider.overrideWith(_SignedOutAuth.new),
      AppFeatures.sellerIdentityRequired.overrideWithValue(false),
    ]);
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    addTearDown(router.dispose);
    await tester.pumpWidget(const SizedBox.shrink());
    router.go('/l/abc');
    final match = await router.routeInformationParser.parseRouteInformationWithDependencies(
      router.routeInformationProvider.value,
      tester.element(find.byType(SizedBox)),
    );
    expect(match.uri.path, '/lives/abc');
  });

  for (final location in [
    '/t/abc',
    'jast://open/t/abc',
    'https://api.buyjastsell.app/t/abc',
  ]) {
    testWidgets('abre el perfil público sin sesión desde $location', (tester) async {
      tester.binding.platformDispatcher.defaultRouteNameTestValue = location;
      addTearDown(tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
      final container = ProviderContainer(overrides: [
        authProvider.overrideWith(_SignedOutAuth.new),
        publicStoreProvider('abc').overrideWith((ref) async => null),
      ]);
      addTearDown(container.dispose);
      final router = container.read(routerProvider);
      addTearDown(router.dispose);

      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();

      final profile = find.byType(PublicStoreProfileScreen);
      expect(profile, findsOneWidget);
      expect(tester.widget<PublicStoreProfileScreen>(profile).sellerId, 'abc');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
