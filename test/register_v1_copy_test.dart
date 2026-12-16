import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/features/auth/presentation/screens/register_screen.dart';

void main() {
  testWidgets(
    'el registro v1 muestra cómo coordinar por chat',
    (tester) async {
      expect(AppFeatures.paymentsEnabled, isFalse);
      expect(AppFeatures.deliveryAvailable, isFalse);
      expect(AppFeatures.liveGiftsEnabled, isFalse);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: RegisterScreen(inModal: true)),
        ),
      );

      expect(find.text('Tiendas de Bolivia'), findsOneWidget);
      expect(find.text('Vendedores verificados'), findsNothing);
      final chat = find.text('Coordina por chat');
      await tester.ensureVisible(chat);
      await tester.pumpAndSettle();
      expect(chat.hitTestable(), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'\bQR\b|custodia', caseSensitive: false)),
        findsNothing,
      );
    },
    skip:
        AppFeatures.paymentsEnabled ||
        AppFeatures.deliveryAvailable ||
        AppFeatures.liveGiftsEnabled,
  );
}
