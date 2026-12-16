import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/providers/seller_onboarding_provider.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/core/widgets/sell_on_jast.dart';
import 'package:jota_store/features/account/account_screen.dart';
import 'package:jota_store/features/auth/presentation/screens/seller_courier_signup_screen.dart';
import 'package:jota_store/features/catalog/presentation/widgets/seller_onboarding_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Session extends AuthNotifier {
  _Session(super.ref, this.roles);

  final List<String> roles;

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: roles);
  }

  @override
  Future<String?> upgradeToSeller({required String ci}) async {
    expect(ci, '8492041');
    final user = state as AuthAuthenticated;
    state = user.copyWith(roles: [...user.roles, 'SELLER']);
    return null;
  }
}

void main() {
  for (final required in [false, true]) {
    test('Publicación sin verificar con sellerIdentityRequired=$required', () {
      final readiness = SellerReadiness(
        sellerIdentityRequired: required,
        profileDone: true,
        kycStatus: KycStatus.unverified,
        hasBankAccount: true,
      );
      expect(readiness.canPublish, !required);
      expect(readiness.doneSteps, AppFeatures.paymentsEnabled ? 2 : 1);
      expect(readiness.totalSteps, readiness.doneSteps + (required ? 1 : 0));
    });
  }

  for (final roles in [
    ['BUYER'],
    ['BUYER', 'SELLER'],
    ['BUYER', 'SUPPORT'],
  ]) {
    testWidgets('Perfil y menú con roles $roles', (tester) async {
      final eligible = roles.length == 1;
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const AccountScreen()),
          GoRoute(
            path: sellerSignupRoute,
            builder: (_, _) => const Scaffold(body: Text('Alta de vendedor')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith((ref) => _Session(ref, roles)),
            AppFeatures.deliveryEnabled.overrideWithValue(false),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final profileButton = find.text('Empezar a vender');
      expect(profileButton, eligible ? findsOneWidget : findsNothing);
      if (eligible) {
        expect(
          tester.getTopLeft(profileButton).dy,
          lessThan(tester.getTopLeft(find.text('Tiendas que sigo')).dy),
        );
        await tester.tap(profileButton);
        await tester.pumpAndSettle();
        expect(find.text('Alta de vendedor'), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      final drawerEntry = find.text('Vender en Jast');
      expect(drawerEntry, eligible ? findsOneWidget : findsNothing);
      if (eligible) {
        await tester.tap(drawerEntry);
        await tester.pumpAndSettle();
        expect(find.text('Alta de vendedor'), findsOneWidget);
      }
    });
  }

  testWidgets('El alta cambia a modo tienda y abre el perfil', (tester) async {
    final router = GoRouter(
      initialLocation: sellerSignupRoute,
      routes: [
        GoRoute(
          path: sellerSignupRoute,
          builder: (_, _) => const SellerCourierSignupScreen(),
        ),
        GoRoute(
          path: '/store/profile',
          builder: (_, _) => const Scaffold(body: Text('Editar tienda')),
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        authProvider.overrideWith((ref) => _Session(ref, ['BUYER'])),
        AppFeatures.deliveryEnabled.overrideWithValue(false),
        sellerReadinessProvider.overrideWithValue(
          const SellerReadiness(
            profileDone: false,
            kycStatus: KycStatus.unverified,
            hasBankAccount: false,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Perfil de la tienda'), findsOneWidget);
    expect(find.text('Verificar identidad'), findsNothing);
    expect(find.textContaining('recojo'), findsNothing);

    final start = find.text('Empezar a vender');
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.text('Requerido para vender'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), ' 8492041 ');
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.text('Editar tienda'), findsOneWidget);
    expect(
      (container.read(authProvider) as AuthAuthenticated).activeRole,
      AppRole.seller,
    );
  });

  testWidgets('Sin delivery, el perfil cuenta como completo sin recojo', (
    tester,
  ) async {
    const readiness = SellerReadiness(
      sellerIdentityRequired: true,
      profileDone: true,
      kycStatus: KycStatus.unverified,
      hasBankAccount: true,
      hasPickupAddress: false,
      deliveryEnabled: false,
    );
    expect(readiness.doneSteps, AppFeatures.paymentsEnabled ? 2 : 1);
    expect(readiness.checkoutBlocker, isNull);
    expect(
      const SellerReadiness(
        profileDone: true,
        kycStatus: KycStatus.approved,
        hasBankAccount: true,
        hasPickupAddress: false,
        deliveryEnabled: false,
      ).isComplete,
      isTrue,
    );

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: SellerOnboardingCard()),
        ),
        GoRoute(
          path: '/auth/kyc',
          builder: (_, _) => const Scaffold(body: Text('Didit')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sellerReadinessProvider.overrideWithValue(readiness)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    expect(find.text('1. Perfil de la tienda'), findsOneWidget);
    expect(find.text('2. Verificar identidad'), findsOneWidget);
    expect(find.textContaining('recojo'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Verificar identidad'));
    await tester.pumpAndSettle();
    expect(find.text('Didit'), findsOneWidget);
  });

  testWidgets('La invitación de Inicio recuerda que fue ocultada', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final app = ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const MaterialApp(home: Scaffold(body: SellOnJastBanner())),
    );
    await tester.pumpWidget(app);
    expect(find.text('Vende en Jast'), findsOneWidget);
    await tester.tap(find.byTooltip('Ocultar invitación para vender'));
    await tester.pumpAndSettle();
    expect(find.text('Vende en Jast'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app);
    expect(find.text('Vende en Jast'), findsNothing);
  });
}
