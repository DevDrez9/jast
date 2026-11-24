import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/v4/v4_providers.dart';
import 'package:jota_store/features/subscriptions/presentation/screens/my_subscription_screen.dart';

Future<void> _pumpSubscription(WidgetTester tester, {required bool canSell}) async {
  final date = DateTime.utc(2026, 11, 24);
  final plan = PlanWithBenefitsDto(
    id: 'tienda',
    code: 'TIENDA',
    name: 'Tienda',
    isActive: true,
    isPublic: true,
    isDefault: false,
    hasEarningsReport: false,
    hasLivesWithoutVerification: false,
    featuredRewardDays: 0,
    sortOrder: 0,
    options: [
      PlanOptionEntity(
        id: 'tienda-monthly',
        planId: 'tienda',
        billingPeriod: BillingPeriod.monthly,
        price: 60,
        commissionPercentage: 0,
        isActive: true,
        createdAt: date,
        updatedAt: date,
      ),
    ],
    createdAt: date,
    updatedAt: date,
    benefits: const [],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        plansProvider.overrideWith((ref) async => [plan]),
        mySubscriptionProvider.overrideWith(
          (ref) async => MySubscriptionDto(
            terms: SellerTermsDto(
              planId: canSell ? plan.id : '',
              planCode: canSell ? plan.code : '',
              planName: canSell ? plan.name : 'Sin suscripción',
              commissionPercentage: 0,
              billingPeriod: canSell ? BillingPeriod.monthly : BillingPeriod.none,
              canSell: canSell,
            ),
            benefits: const [],
          ),
        ),
      ],
      child: const MaterialApp(home: MySubscriptionScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ofrece el plan mensual cuando la tienda está pausada', (tester) async {
    await _pumpSubscription(tester, canSell: false);

    expect(find.text('Tu tienda está pausada'), findsOneWidget);
    expect(find.text('Tienda'), findsOneWidget);
    expect(find.text('60 Bs/mes'), findsOneWidget);
    expect(find.text('Sin comisión por venta'), findsOneWidget);
    expect(find.text('Pagar 60 Bs con QR'), findsOneWidget);
    expect(find.text('Ventas por período'), findsNothing);
  });

  testWidgets('muestra los términos cuando la tienda puede vender', (tester) async {
    await _pumpSubscription(tester, canSell: true);

    expect(find.text('Tienda'), findsOneWidget);
    expect(find.text('Ventas por período'), findsOneWidget);
    expect(find.text('Tu tienda está pausada'), findsNothing);
    expect(find.text('Pagar 60 Bs con QR'), findsNothing);
  });
}
