import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/providers/share_provider.dart';
import 'package:jota_store/core/widgets/share_store_sheet.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  testWidgets('muestra el QR, el enlace y las acciones de la tienda', (tester) async {
    const link = 'https://api.buyjastsell.app/t/abc';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          shareConfigProvider.overrideWith((ref) async => const ShareConfigDto(
            enabled: true,
            storeUrlTemplate: 'https://api.buyjastsell.app/t/{sellerId}',
            iosAppIds: [],
          )),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                final config = ref.watch(shareConfigProvider);
                return TextButton(
                  onPressed: config.isLoading
                      ? null
                      : () => showShareStoreSheet(
                            context,
                            ref,
                            sellerId: 'abc',
                            storeName: 'Tienda ABC',
                          ),
                  child: const Text('Abrir hoja'),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir hoja'));
    await tester.pumpAndSettle();

    expect(find.text('Tienda ABC'), findsOneWidget);
    final qr = find.byType(QrImageView);
    expect(qr, findsOneWidget);
    final selectableLink = find.byType(SelectableText);
    expect(selectableLink, findsOneWidget);
    expect(tester.widget<SelectableText>(selectableLink).data, link);
    expect(find.text('Copiar enlace'), findsOneWidget);
    expect(find.text('Compartir'), findsOneWidget);
    expect(find.text('Guardar QR'), findsOneWidget);
  });
}
