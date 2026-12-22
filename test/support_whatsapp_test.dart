import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/network/dto/app_config.dart';
import 'package:jota_store/core/providers/support_provider.dart';
import 'package:jota_store/features/support/presentation/screens/support_hub_screen.dart';
import 'package:jota_store/features/support/presentation/support_whatsapp.dart';

void main() {
  const number = '+591 701 234 56';

  test('la configuración admite un WhatsApp presente, nulo u omitido', () {
    expect(AppConfigDto.fromJson({'supportWhatsapp': number}).supportWhatsapp, number);
    expect(AppConfigDto.fromJson({'supportWhatsapp': null}).supportWhatsapp, isNull);
    expect(AppConfigDto.fromJson({}).supportWhatsapp, isNull);
  });

  for (final configured in [null, ' ', number]) {
    testWidgets('Soporte muestra WhatsApp según la configuración: $configured', (tester) async {
      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWith(
            (ref) async => AppConfigDto.fromJson({'supportWhatsapp': configured}),
          ),
          myTicketsProvider.overrideWithValue(const []),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SupportHubScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final available = configured == number;
      expect(find.text('Escribir por WhatsApp'), available ? findsOneWidget : findsNothing);
      expect(
        container.read(supportWhatsappUriProvider),
        available ? Uri.parse('https://wa.me/59170123456') : isNull,
      );
    });
  }
}
