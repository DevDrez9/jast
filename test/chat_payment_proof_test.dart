import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/features/chat/domain/models/chat_session_model.dart';
import 'package:jota_store/features/chat/payment_qr_widgets.dart';

void main() {
  const url = 'https://example.com/proof.jpg';
  final json = {
    'id': 'message-1',
    'chatSessionId': 'chat-1',
    'content': 'Comprobante de pago',
    'kind': 'PAYMENT_PROOF',
    'createdAt': '2026-12-09T17:00:00Z',
    'meta': {'imageUrl': url},
  };

  test('parsea PAYMENT_PROOF y conserva la imagen y la vista previa', () {
    final message = MessageEntity.fromJson(json);
    expect(message.kind, MessageKind.paymentProof);
    expect(message.meta?['imageUrl'], url);
    expect(message.toJson()['kind'], 'PAYMENT_PROOF');
    final last = ChatLastMessageDto.fromJson(json);
    expect(last.kind, MessageKind.paymentProof);
    final chat = ChatSessionModel(
      id: message.chatSessionId,
      counterpartName: 'Tienda',
      productTitle: 'Producto',
      lastMessage: last.content,
      lastMessageAt: last.createdAt,
      lastMessageKind: last.kind,
      lastMessageIsMine: true,
      unread: 0,
      stage: ChatStage.porConcretar,
    );
    expect(chat.preview, 'Comprobante de pago');
  });

  testWidgets('solo el comprador puede enviar comprobantes', (tester) async {
    for (final role in ChatRole.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StorePaymentActions(
              asStore: role == ChatRole.seller,
              stage: ChatStage.porConcretar,
              busy: false,
              onSendProof: () {},
              onSendQr: () {},
              onMarkPaid: () {},
            ),
          ),
        ),
      );
      expect(find.text('Enviar comprobante'), role == ChatRole.buyer ? findsOneWidget : findsNothing);
    }
  });

  testWidgets('muestra y amplía la imagen del comprobante', (tester) async {
    const pixel = 'data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///ywAAAAAAQABAAACAUwAOw==';
    final message = MessageEntity.fromJson({
      ...json,
      'meta': {'imageUrl': pixel},
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaymentProofMessage(
            imageUrl: message.meta?['imageUrl'] as String?,
            foreground: Colors.black,
          ),
        ),
      ),
    );
    expect(find.text('Comprobante de pago'), findsOneWidget);
    await tester.tap(find.byType(Image));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('Comprobante de pago'), findsOneWidget);
  });
}
