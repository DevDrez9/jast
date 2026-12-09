import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/dto/payment_qr.dart';
import 'package:jota_store/features/chat/payment_qr_widgets.dart';

void main() {
  test('parsea PAYMENT_QR y conserva sus metadatos', () {
    final json = {
      'id': 'message-1',
      'chatSessionId': 'chat-1',
      'content': 'QR de pago',
      'kind': 'PAYMENT_QR',
      'createdAt': '2026-12-09T17:00:00Z',
      'meta': {
        'imageUrl': 'https://example.com/qr.png',
        'expiresAt': '2026-12-10T23:59:59Z',
      },
    };

    final message = MessageEntity.fromJson(json);
    expect(message.kind, MessageKind.paymentQr);
    expect(message.meta, json['meta']);
    expect(message.toJson()['kind'], 'PAYMENT_QR');
    expect(
      ChatLastMessageDto.fromJson(json).kind,
      MessageKind.paymentQr,
    );
    expect(
      MessageEntity.fromJson({...json, 'kind': 'FUTURE_KIND'}).kind,
      MessageKind.buyer,
    );
  });

  test('formatea la fecha y considera vencido el QR desde el instante límite', () {
    final expiry = DateTime(2026, 12, 9, 23, 59);
    final qr = PaymentQrDto(expiresAt: expiry);
    expect(qr.formattedExpiry, '09/12/2026');
    expect(qr.isExpiredAt(expiry.subtract(const Duration(seconds: 1))), isFalse);
    expect(qr.isExpiredAt(expiry), isTrue);
    expect(
      const PaymentQrDto(expired: true).isExpiredAt(expiry),
      isTrue,
    );
  });

  test('envía el indicador solo en los mensajes originados en un live', () {
    expect(
      const SendMessageBodyDto(content: '¡Mío!', fromLiveClaim: true).toJson(),
      {'content': '¡Mío!', 'fromLiveClaim': true},
    );
    expect(const SendMessageBodyDto(content: 'Hola').toJson(), {'content': 'Hola'});
  });

  testWidgets('muestra el vencimiento en la burbuja', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PaymentQrMessage(
          qr: PaymentQrDto(expiresAt: DateTime(2020, 1, 2)),
          foreground: Colors.black,
        ),
      ),
    );
    expect(find.text('QR de pago · vence el 02/01/2020'), findsOneWidget);
    expect(find.text('QR vencido'), findsOneWidget);
  });

  testWidgets('muestra las acciones solo del lado tienda y en chats abiertos', (tester) async {
    for (final asStore in [false, true]) {
      for (final stage in [null, ...ChatStage.values]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StorePaymentActions(
                asStore: asStore,
                stage: stage,
                busy: false,
                onSendQr: () {},
                onMarkPaid: () {},
              ),
            ),
          ),
        );
        final visible = asStore &&
            (stage == ChatStage.consultaNueva || stage == ChatStage.porConcretar);
        final matcher = visible ? findsOneWidget : findsNothing;
        expect(find.text('Enviar QR'), matcher);
        expect(find.text('Marcar como pagado'), matcher);
      }
    }
  });
}
