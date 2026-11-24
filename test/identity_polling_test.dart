import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/v4/v4_providers.dart';
import 'package:jota_store/features/identity/identity_screen.dart';

void main() {
  for (final decision in ['REJECTED', 'MANUAL_REVIEW']) {
    testWidgets('identity polling stops on $decision', (tester) async {
      var status = 'PROCESSING';
      var requests = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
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

      await tester.pump(const Duration(seconds: 12));
      expect(requests, 2);
    });
  }
}
