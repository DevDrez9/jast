import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/models/delivery_profit_requests.dart';
import 'package:jota_store/core/network/dto/account_restriction.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/dto/pending_handoff.dart';
import 'package:jota_store/core/network/json_utils.dart';
import 'package:jota_store/core/network/mappers/commerce_dto_mappers.dart';
import 'package:jota_store/core/network/mappers/social_dto_mappers.dart';

Json payload(String body) => asJson(jsonDecode(body));

void main() {
  test('B2 carrito coordinado omite los parámetros de entrega', () {
    expect(const CheckoutRequest().toCartDto().toJson(), isEmpty);
    expect(const QuoteOrderDto(productId: 'p', quantity: 1).toJson(), {
      'productId': 'p',
      'quantity': 1,
    });
  });

  test('B1 cotización de plataforma conserva desglose por tienda', () {
    final quote = CheckoutQuoteResponseDto.fromJson(
      payload('''
      {"itemsAmount":"5080.01","deliveryAmount":"15","serviceFeeAmount":"7","totalAmount":"5102.01",
      "stores":[{"sellerId":"seller-a","storeName":"Tienda A","itemsAmount":"5000.01","serviceFeeAmount":"5"},
      {"sellerId":"seller-b","storeName":"Tienda B","itemsAmount":"80","serviceFeeAmount":"2"}]}
    '''),
    ).toDomain();
    expect(quote.stores.last.itemsAmount, 80);
    expect(quote.totalAmount, closeTo(5102.01, 0.001));
  });

  test('B2 cotización coordinada habilitada sin items ni envíos', () {
    final dto = CheckoutQuoteResponseDto.fromJson(
      payload('''
      {"currency":"BOB","fulfillmentMode":"COORDINATED","deliveryType":null,"deliveryError":null,
      "deliveryOptions":[],"itemsAmount":"5100.01","deliveryAmount":"0","serviceFeeAmount":"7","totalAmount":"5107.01",
      "stores":[{"sellerId":"seller-a","storeName":"Tienda A","itemsAmount":"5000.01","serviceFeeAmount":"5"},
      {"sellerId":"seller-b","storeName":"Tienda B","itemsAmount":"100","serviceFeeAmount":"2"}],
      "dropoffZone":null,"reception":null,"shipments":[],"errors":[],"canCheckout":true}
    '''),
    );
    expect(dto.deliveryType, isNull);
    final quote = dto.toDomain();
    expect(quote.coordinated, isTrue);
    expect(quote.canCheckout, isTrue);
    expect(quote.shipments, isEmpty);
    expect(quote.stores.map((store) => store.serviceFeeAmount), [5, 2]);
    expect(quote.totalAmount, closeTo(5107.01, 0.001));
  });

  test('B2 checkout coordinado y TTL del QR', () {
    final dto = OrderWithQrDto.fromJson(
      payload('''
      {"fulfillmentMode":"COORDINATED",
      "paymentIntent":{"id":"qr-1","purpose":"CHECKOUT","status":"AWAITING_PAYMENT","itemsAmount":"100",
      "deliveryAmount":"0","serviceFeeAmount":"2","totalAmount":"102","qrExpiresAt":"2026-11-21T14:05:00.000Z"},
      "qrData":{"qrImageBase64":"data:image/png;base64,...","expirationDate":"2026-11-21T14:05:00.000Z"},
      "shipments":[],"orders":[{"id":"order-1","fulfillmentMode":"COORDINATED","shipmentId":null,
      "paymentStatus":"AWAITING_QR","totalAmount":"100","serviceFeeAmount":"2","sellerDeliveredAt":null,
      "buyerConfirmedAt":null,"sellerNotDeliveredAt":null,"reviewRequestedAt":null}]}
    '''),
    );
    final detail = dto.toDomain(buyerName: 'Ana');
    expect(dto.orders.single.shipmentId, isNull);
    expect(detail.orders.single.isCoordinated, isTrue);
    expect(detail.orders.single.serviceFeeAmount, 2);
    expect(detail.intent.qrExpiresAt.toUtc(), DateTime.utc(2026, 11, 21, 14, 5));
  });

  for (final (payment, delivery, seller, buyer, rejected) in [
    ('AWAITING_QR', 'AWAITING_HANDOFF', false, false, false),
    ('HELD_IN_ESCROW', 'AWAITING_HANDOFF', false, false, false),
    ('HELD_IN_ESCROW', 'AWAITING_HANDOFF', true, false, false),
    ('HELD_IN_ESCROW', 'AWAITING_HANDOFF', false, true, false),
    ('PROCESSING_PAYOUT', 'DELIVERED', true, true, false),
    ('RELEASED_TO_SELLER', 'DELIVERED', true, true, false),
    ('DISPUTED', 'AWAITING_HANDOFF', true, false, false),
    ('REFUNDED', 'AWAITING_HANDOFF', false, false, true),
  ]) {
    test('B2 orden $payment, vendedor $seller, comprador $buyer', () {
      final dto = OrderDetailDto.fromJson({
        'id': 'order-1',
        'fulfillmentMode': 'COORDINATED',
        'shipment': null,
        'shipmentId': null,
        'deliveryStatus': delivery,
        'paymentStatus': payment,
        'serviceFeeAmount': '2',
        'sellerDeliveredAt': seller ? '2026-11-21T16:00:00.000Z' : null,
        'buyerConfirmedAt': buyer ? '2026-11-21T16:05:00.000Z' : null,
        'sellerNotDeliveredAt': rejected ? '2026-11-21T16:10:00.000Z' : null,
      });
      final order = dto.toDomain();
      expect(dto.shipment, isNull);
      expect(order.isCoordinated, isTrue);
      expect(
        order.deliveryStatus,
        delivery == 'DELIVERED' ? DeliveryStatus.delivered : DeliveryStatus.awaitingHandoff,
      );
      expect(order.sellerDeliveredAt != null, seller);
      expect(order.buyerConfirmedAt != null, buyer);
      expect(order.sellerNotDeliveredAt != null, rejected);
    });
  }

  test('B2 entrega pendiente conserva contraparte, chat y revisión', () {
    final page = PendingHandoffPageDto.fromJson(
      payload('''
      {"page":1,"limit":20,"total":1,"data":[{"id":"order-1","sellerDeliveredAt":"2026-11-21T16:00:00.000Z",
      "buyerConfirmedAt":null,"reviewRequestedAt":null,"missing":"BUYER","canRequestReview":true,
      "chatId":"chat-1","product":{"id":"product-1","title":"Polera","imageUrls":[],"sellerId":"seller-a"},
      "counterpart":{"id":"buyer-1","displayName":"Ana"}}]}
    '''),
    );
    expect(page.total, 1);
    expect(page.data.single.chatId, 'chat-1');
    expect(page.data.single.missing, 'BUYER');
    expect(page.data.single.canRequestReview, isTrue);
    expect(page.data.single.counterpartName, 'Ana');
  });

  test('B2 ubicación y aviso del filtro se mantienen al mapear el chat', () {
    final location = MessageEntity.fromJson(
      payload('''
      {"id":"msg-1","chatSessionId":"chat-1","kind":"LOCATION","content":"Plaza Mayor",
      "meta":{"lat":-16.5,"lng":-68.15,"label":"Plaza Mayor"},"flaggedByFilter":false,"showDisclaimer":false}
    '''),
    ).toDomain(myUserId: 'me');
    expect(location.kind, MessageKind.location);
    expect(location.meta?['lat'], -16.5);
    expect(location.showDisclaimer, isFalse);
    final flagged = MessageEntity.fromJson(
      payload('''
      {"id":"msg-2","chatSessionId":"chat-1","kind":"BUYER","content":"Te cuento: •••",
      "meta":null,"flaggedByFilter":true,"showDisclaimer":true}
    '''),
    ).toDomain(myUserId: 'me');
    expect(flagged.showDisclaimer, isTrue);
    expect(flagged.text, 'Te cuento: •••');
  });

  test('B2 detecta el 403 de suspensión con fecha y distingue un 403 común', () {
    final restriction = AccountRestriction.fromResponse(
      403,
      payload('''
      {"statusCode":403,"message":"Cuenta suspendida","suspendedUntil":"2026-11-28T16:00:00.000Z"}
    '''),
    );
    expect(restriction?.suspendedUntil, DateTime.utc(2026, 11, 28, 16));
    expect(restriction?.banned, isFalse);
    expect(AccountRestriction.fromResponse(403, {'message': 'Sin permiso'}), isNull);
    expect(AccountRestriction.fromResponse(403, {'status': 'BANNED'})?.banned, isTrue);
  });
}
