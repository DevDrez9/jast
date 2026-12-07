import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/dto/live_programming.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/core/providers/seller_onboarding_provider.dart';
import 'package:jota_store/core/v4/store_paused_widgets.dart';
import 'package:jota_store/core/v4/v4_providers.dart';
import 'package:jota_store/features/catalog/presentation/screens/my_products_screen.dart';
import 'package:jota_store/features/catalog/presentation/screens/product_form_screen.dart';
import 'package:jota_store/features/lives/application/live_programming.dart';
import 'package:jota_store/features/lives/application/lives_providers.dart';

class _SellerAuth extends AuthNotifier {
  _SellerAuth(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: ['SELLER'], activeRole: AppRole.seller);
  }
}

Future<void> _pumpSellerHome(WidgetTester tester, {required bool canSell}) async {
  final router = GoRouter(
    initialLocation: '/store',
    routes: [
      GoRoute(path: '/store', builder: (_, _) => const MyProductsScreen()),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(_SellerAuth.new),
        myProductsProvider.overrideWithValue(const []),
        activeSellerLiveProvider.overrideWith((ref) async => null),
        sellerLiveEligibilityProvider.overrideWith(
          (ref) async => LiveFollowerRequirementDto.fromJson({'canSell': canSell}),
        ),
        sellerReadinessProvider.overrideWithValue(const SellerReadiness(
          profileDone: true,
          kycStatus: KycStatus.approved,
          hasBankAccount: true,
        )),
        mySubscriptionProvider.overrideWith((ref) async => MySubscriptionDto(
          terms: SellerTermsDto(
            planId: canSell ? 'tienda' : '',
            planCode: canSell ? 'TIENDA' : '',
            planName: canSell ? 'Tienda' : 'Sin suscripción',
            commissionPercentage: 0,
            billingPeriod: canSell ? BillingPeriod.monthly : BillingPeriod.none,
            canSell: canSell,
          ),
          benefits: const [],
        )),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Mi tienda muestra el aviso cuando canSell es false', (tester) async {
    if (!AppFeatures.paymentsEnabled) return; // Solo aplica con PAYMENTS_ENABLED=true
    await _pumpSellerHome(tester, canSell: false);

    expect(find.byType(StorePausedBanner), findsOneWidget);
    expect(find.text('Pagar mi plan'), findsOneWidget);
  });

  testWidgets('Mi tienda permite publicar cuando canSell es true', (tester) async {
    await _pumpSellerHome(tester, canSell: true);

    expect(find.byType(StorePausedBanner), findsNothing);
    expect(tester.widget<FloatingActionButton>(find.byType(FloatingActionButton)).onPressed, isNotNull);
  });

  testWidgets('Publicar queda deshabilitado mientras la tienda está pausada', (tester) async {
    await _pumpSellerHome(tester, canSell: false);

    final publish = find.widgetWithText(FloatingActionButton, 'Publicar');
    expect(tester.widget<FloatingActionButton>(publish).onPressed, isNull);
    expect(find.text('Publicar mi primer producto'), findsNothing);

    await tester.tap(publish, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.byType(ProductFormScreen), findsNothing);
    expect(find.byType(StorePausedBanner), findsOneWidget);
  });
}
