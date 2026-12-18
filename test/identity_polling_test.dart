import 'package:jota_store/core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/v4/v4_providers.dart';
import 'package:jota_store/features/identity/identity_screen.dart';

void main() {
  testWidgets('sin requisito ni un enlace directo inicia Didit', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        AppFeatures.sellerIdentityRequired.overrideWithValue(false),
        myVerificationsProvider.overrideWith((ref) async => fail('No debe consultar identidad')),
      ],
      child: const MaterialApp(home: IdentityScreen(fromStoreSetup: true)),
    ));
    await tester.pump();
    expect(find.text('Verifica tu identidad'), findsNothing);
    expect(find.text('Verificar con Didit'), findsNothing);
    expect(find.text('Volver al inicio'), findsOneWidget);
  });

  testWidgets('seller starts Didit with consent and an optional CI', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          AppFeatures.sellerIdentityRequired.overrideWithValue(true),
          myVerificationsProvider.overrideWith((ref) async => <IdentityVerificationDto>[]),
        ],
        child: const MaterialApp(home: IdentityScreen()),
      ),
    );
    await tester.pump();

    final button = find.widgetWithText(ElevatedButton, 'Verificar con Didit');
    expect(button, findsOneWidget);
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
    expect(find.text('Número de carnet (opcional)'), findsOneWidget);
    expect(find.text('Carnet (anverso)'), findsNothing);
    expect(find.text('Carnet (reverso)'), findsNothing);
    expect(find.text('Selfie con el gesto'), findsNothing);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();

    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(tester.widget<ElevatedButton>(button).onPressed, isNotNull);
  });

  for (final decision in ['REJECTED', 'MANUAL_REVIEW']) {
    testWidgets('identity polling stops on $decision', (tester) async {
      var status = 'PROCESSING';
      var requests = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            AppFeatures.sellerIdentityRequired.overrideWithValue(true),
          myVerificationsProvider.overrideWith((ref) async {
              requests++;
              return [
                IdentityVerificationDto.fromJson({
                  'id': 'verification-1',
                  'purpose': 'SELLER',
                  'provider': 'didit',
                  'status': status,
                }),
              ];
            }),
          ],
          child: const MaterialApp(home: IdentityScreen()),
        ),
      );
      await tester.pump();

      expect(requests, 1);
      expect(find.text('Estamos verificando tu carnet y tu selfie. Suele tardar menos de un minuto.'), findsOneWidget);

      status = decision;
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(requests, 2);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      if (decision == 'MANUAL_REVIEW') {
        expect(find.text('Didit está revisando tu verificación. Te avisamos por notificación.'), findsOneWidget);
      }

      await tester.pump(const Duration(seconds: 12));
      expect(requests, 2);
    });
  }
}
