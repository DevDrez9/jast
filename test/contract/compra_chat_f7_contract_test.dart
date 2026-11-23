import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/error/error_handler.dart';
import 'package:jota_store/core/network/dto/app_config.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/dto/sale_offer.dart';
import 'package:jota_store/features/catalog/data/catalog_mappers.dart';

const offerJson = '''
{
  "id": "uuid", "chatSessionId": "uuid", "productId": "uuid",
  "product": { "id": "uuid", "title": "Zapatillas", "imageUrl": "https://..." },
  "variantId": "uuid", "variant": { "id": "uuid", "label": "Talla 42 · Negro" },
  "quantity": 1, "unitPrice": "250.00", "subtotal": "250.00",
  "serviceFeeAmount": "2.00", "totalAmount": "252.00",
  "status": "PENDING", "expiresAt": "2026-11-24T15:00:00.000Z",
  "orderId": null, "createdAt": "2026-11-23T15:00:00.000Z"
}
''';

void main() {
  for (final status in SaleOfferStatus.values) {
    test('SaleOfferDto conserva ${status.name}', () {
      final json = jsonDecode(offerJson) as Map<String, dynamic>;
      json['status'] = status.name.toUpperCase();
      final offer = SaleOfferDto.fromJson(json);
      expect(offer.status, status);
      expect(offer.variantLabel, 'Talla 42 · Negro');
      expect(offer.quantity, 1);
      expect(offer.unitPrice, 250);
      expect(offer.serviceFeeAmount, 2);
      expect(offer.totalAmount, 252);
      expect(offer.toJson(), json);
    });
  }

  test('SALE_OFFER enlaza meta.offerId con la tarjeta incluida', () {
    final json = <String, dynamic>{
      'id': 'message', 'chatSessionId': 'uuid', 'kind': 'SALE_OFFER',
      'createdAt': '2026-11-23T15:00:00.000Z',
      'meta': {'offerId': 'uuid'}, 'offer': jsonDecode(offerJson),
    };
    final message = MessageEntity.fromJson(json);
    expect(message.kind, MessageKind.saleOffer);
    expect(message.meta?['offerId'], message.offer?.id);
    expect(message.toJson()['offer'], json['offer']);
    final session = ChatSessionListItemDto.fromJson({
      'isNew': true, 'activeOffer': json['offer'],
    });
    expect(session.isNew, isTrue);
    expect(session.activeOffer?.id, 'uuid');
  });

  test('HTTP 400 conserva el código MARKETPLACE_CHAT_ONLY y su mensaje', () {
    const body = {
      'message': 'Las compras del marketplace se coordinan por chat con la tienda',
      'code': 'MARKETPLACE_CHAT_ONLY',
    };
    final request = RequestOptions(path: '/orders/quote');
    final error = ErrorHandler.handle(DioException.badResponse(
      statusCode: 400, requestOptions: request,
      response: Response(requestOptions: request, statusCode: 400, data: body),
    ));
    expect(error.isMarketplaceChatOnly, isTrue);
    expect(error.message, body['message']);
    expect(ApiErrorResponseDto.fromJson(body).code, body['code']);
  });

  test('El pago de tarjeta adapta una orden y el QR del intento', () {
    final payment = OrderWithQrDto.fromSaleOfferJson({
      'order': {'id': 'orden-1', 'productId': 'producto-1', 'quantity': 1, 'paymentIntentId': 'qr-1'},
      'paymentIntent': {
        'id': 'qr-1', 'purpose': 'CHECKOUT', 'status': 'AWAITING_PAYMENT',
        'totalAmount': '252', 'qrCodeUrl': 'data:image/png;base64,AAAA',
        'qrExpiresAt': '2026-11-23T15:05:00.000Z',
      },
    });
    expect(payment.orders.single.id, 'orden-1');
    expect(payment.orders.single.fulfillmentMode, 'COORDINATED');
    expect(payment.paymentIntent.id, 'qr-1');
    expect(payment.qrData.qrImageBase64, 'data:image/png;base64,AAAA');
    expect(payment.paymentIntent.qrExpiresAt.toUtc(), DateTime.utc(2026, 11, 23, 15, 5));
  });

  test('config desactiva la compra directa y PATCH puede borrar chatGreeting', () {
    expect(AppConfigDto.fromJson({'marketplaceDirectBuy': false}).marketplaceDirectBuy, isFalse);
    const greeting = '¡Hola! Coordinemos la entrega.';
    final product = productFromJson({'chatGreeting': greeting});
    expect(ProductDetailDto.fromJson({'chatGreeting': greeting}).chatGreeting, greeting);
    expect(OwnProductDto.fromJson({'chatGreeting': greeting}).chatGreeting, greeting);
    expect(product.chatGreeting, greeting);
    expect(productToJson(product)['chatGreeting'], greeting);
    final patch = productToJson(productFromJson({}), clearChatGreeting: true);
    expect(patch, containsPair('chatGreeting', null));
  });
}
