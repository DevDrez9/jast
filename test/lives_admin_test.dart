import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/features/admin/presentation/screens/lives/admin_gift_payouts_screen.dart';
import 'package:jota_store/features/admin/presentation/screens/lives/admin_gifts_screen.dart';
import 'package:jota_store/features/admin/presentation/screens/lives/admin_lives_hub_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('El hub abre regalos y pagos en demo a 390 × 844', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'app_demo_mode': true});
    AppEnv.load(await SharedPreferences.getInstance());
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/admin/lives',
      routes: [
        GoRoute(
          path: '/admin/lives',
          builder: (_, _) => const AdminLivesHubScreen(),
          routes: [
            GoRoute(path: 'gifts', builder: (_, _) => const AdminGiftsScreen()),
            GoRoute(
              path: 'gift-payouts',
              builder: (_, _) => const AdminGiftPayoutsScreen(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lives'), findsOneWidget);
    final giftRows = AppFeatures.liveGiftsEnabled ? findsOneWidget : findsNothing;
    expect(find.text('Monedas'), giftRows);
    expect(find.text('Regalos'), giftRows);
    expect(find.text('Pagos de regalos'), giftRows);
    expect(find.text('Transmisiones'), findsOneWidget);
    expect(tester.takeException(), isNull);
    if (!AppFeatures.liveGiftsEnabled) return;

    await tester.tap(find.text('Regalos'));
    await tester.pumpAndSettle();
    expect(find.text('Crear regalo'), findsOneWidget);
    expect(find.text('Rosa'), findsOneWidget);
    expect(tester.takeException(), isNull);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pagos de regalos'));
    await tester.pumpAndSettle();
    expect(find.text('Ejecutar pagos ahora'), findsNothing);
    expect(find.text('Brilla Bolivia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
