import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/dto/pending_handoff.dart';
import 'package:jota_store/core/network/mappers/commerce_dto_mappers.dart';
import 'package:jota_store/features/cart_checkout/presentation/widgets/coordinated_handoff.dart';
import 'package:jota_store/features/cart_checkout/presentation/widgets/qr_countdown.dart';

void main() {
  Future<void> pumpHandoff(WidgetTester tester, HandoffRole role, {bool delivered = false}) async {
    final order = OrderDetailDto.fromJson({
      'id': 'order-1',
      'buyerId': 'buyer-1',
      'fulfillmentMode': 'COORDINATED',
      'paymentStatus': 'HELD_IN_ESCROW',
      'deliveryStatus': 'AWAITING_HANDOFF',
      if (delivered) 'sellerDeliveredAt': '2026-11-21T16:00:00.000Z',
      'canRequestReview': delivered,
    }).toDomain();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [handoffViewerRoleProvider((role, 'buyer-1', '')).overrideWithValue(role)],
        child: MaterialApp(
          home: Scaffold(
            body: CoordinatedHandoff(order: order, role: role),
          ),
        ),
      ),
    );
  }

  testWidgets('comprador ve los tres pasos y solo sus acciones', (tester) async {
    await pumpHandoff(tester, HandoffRole.buyer);
    expect(find.text('Pagado'), findsOneWidget);
    expect(find.text('Entregado por el vendedor'), findsOneWidget);
    expect(find.text('Recibido por el comprador'), findsOneWidget);
    expect(find.text('Confirmar que recibí'), findsOneWidget);
    expect(find.text('No lo recibí'), findsOneWidget);
    expect(find.text('Marcar como entregado'), findsNothing);
    await tester.tap(find.text('No lo recibí'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Enviar reclamo'))
          .onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), 'No me llegó');
    await tester.pump();
    expect(
      tester
          .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Enviar reclamo'))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('vendedor ve sus acciones y la revisión habilitada por el backend', (tester) async {
    await pumpHandoff(tester, HandoffRole.seller);
    expect(find.text('Marcar como entregado'), findsOneWidget);
    expect(find.text('No se hizo la entrega'), findsOneWidget);
    expect(find.text('Confirmar que recibí'), findsNothing);
    expect(find.text('Pedir revisión'), findsNothing);
    await pumpHandoff(tester, HandoffRole.seller, delivered: true);
    expect(find.text('Pedir revisión'), findsOneWidget);
    expect(find.text('Marcar como entregado'), findsNothing);
  });

  testWidgets('comprador puede volver antes de autorizar el pago', (tester) async {
    await pumpHandoff(tester, HandoffRole.buyer);
    await tester.tap(find.text('Confirmar que recibí'));
    await tester.pumpAndSettle();

    expect(find.text('¿Confirmar que recibiste el pedido?'), findsOneWidget);
    expect(find.textContaining('se libere el pago a la tienda'), findsOneWidget);
    expect(find.textContaining('no se puede deshacer'), findsOneWidget);
    expect(find.text('Confirmar recepción'), findsOneWidget);

    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Confirmar que recibí'), findsOneWidget);
  });

  testWidgets('cuenta regresiva usa la expiración absoluta y llega a cero', (tester) async {
    var now = DateTime.utc(2026, 11, 21, 14);
    final expiry = now.add(const Duration(minutes: 5));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QrCountdown(expiresAt: expiry, now: () => now),
        ),
      ),
    );
    expect(find.text('Válido por 05:00'), findsOneWidget);
    now = expiry.subtract(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Válido por 00:01'), findsOneWidget);
    now = expiry.add(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Válido por 00:00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
