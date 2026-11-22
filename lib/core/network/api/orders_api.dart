// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
//
// Los notifiers llaman a estos métodos cuando `AppEnv.useApi` es true
// (modo demo apagado en el menú ☰). En modo demo no se usan.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_enums.dart';
import '../../constants/enum_codec.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/dto.dart';
import '../dto/pending_handoff.dart';
import '../json_utils.dart';

final ordersApiProvider = Provider<OrdersApi>((ref) => OrdersApi(ref.watch(apiClientProvider)));

/// Orders — orders.
class OrdersApi {
  OrdersApi(this._api);
  final ApiClient _api;

  Future<PendingHandoffPageDto> pendingHandoff(HandoffRole role, {int page = 1}) async =>
      PendingHandoffPageDto.fromJson(asJson(await _api.get(
        '/orders/pending-handoff', query: {'role': role.name, 'page': page, 'limit': 20},
      )));

  Future<void> updateHandoff(String id, CoordinatedAction action, {String? reason}) async {
    await _api.post('/orders/$id/${action.path}', data: reason == null ? null : {'reason': reason});
  }


  /// Comprar ahora: crear orden + QR de pago (producto + envío)
  ///
  /// `POST /orders` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `OrderWithQrDto`.
  Future<OrderWithQrDto> createOrder(CreateOrderDto body, {Options? options}) async => OrderWithQrDto.fromJson(asJson(await _api.send(ApiEndpoints.ordersCreateOrder, data: body.toJson(), options: options)));

  /// Cotizar "comprar ahora" (producto + envío) antes de generar el QR
  ///
  /// `POST /orders/quote` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `CheckoutQuoteResponseDto`.
  Future<CheckoutQuoteResponseDto> quoteOrder(
    QuoteOrderDto body, {
    String? liveId,
    Options? options,
  }) async => CheckoutQuoteResponseDto.fromJson(asJson(await _api.send(
    ApiEndpoints.ordersQuoteOrder,
    data: {
      ...body.toJson(),
      if (liveId != null) 'liveId': liveId,
    },
    options: options,
  )));

  /// Mis compras
  ///
  /// `GET /orders/my-purchases` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `PurchaseListResponseDto`.
  Future<PurchaseListResponseDto> getPurchases({int? page, int? limit, Options? options}) async => PurchaseListResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.ordersGetPurchases, query: {'page': page, 'limit': limit}, options: options)));

  /// Mis ventas
  ///
  /// `GET /orders/my-sales` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER` o `STORE_MANAGER`.
  /// Respuesta: `SalesListResponseDto`.
  Future<SalesListResponseDto> getSales({int? page, int? limit, DeliveryType? deliveryType, Options? options}) async => SalesListResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.ordersGetSales, query: {'page': page, 'limit': limit, 'deliveryType': deliveryType?.api}, options: options)));

  /// Detalle de una orden
  ///
  /// `GET /orders/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `OrderDetailDto`.
  Future<OrderDetailDto> getOrderById(String id, {Options? options}) async => OrderDetailDto.fromJson(asJson(await _api.send(ApiEndpoints.ordersGetOrderById(id), options: options)));

  /// [Server-to-server] Webhook de la pasarela de pagos
  ///
  /// `POST /orders/webhook/payment` — acceso: header `X-Signature` (HMAC), sin JWT.
  /// Respuesta: `WebhookAckDto`.
  Future<WebhookAckDto> handlePaymentWebhook(WebhookPaymentDto body, {required String xSignature, Options? options}) async {
    final opts = options ?? Options();
    opts.headers = {...?opts.headers, 'x-signature': xSignature};
    return WebhookAckDto.fromJson(asJson(await _api.send(ApiEndpoints.ordersHandlePaymentWebhook, data: body.toJson(), options: opts)));
  }

  /// Marcar pedido como listo para que el repartidor lo recoja
  ///
  /// `PATCH /orders/{id}/ready` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER` o `STORE_MANAGER`.
  /// Respuesta: `MarkReadyResponseDto`.
  Future<MarkReadyResponseDto> markReady(String id, {Options? options}) async => MarkReadyResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.ordersMarkReady(id), options: options)));

  /// PIN de entrega (comprador)
  ///
  /// `GET /orders/{id}/delivery-code` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `DeliveryCodeDto`.
  Future<DeliveryCodeDto> getDeliveryCode(String id, {Options? options}) async => DeliveryCodeDto.fromJson(asJson(await _api.send(ApiEndpoints.ordersGetDeliveryCode(id), options: options)));

  /// Cancelar una orden que todavía no pagué
  ///
  /// `POST /orders/{id}/cancel` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `OrderTicketEntity[]`.
  Future<List<OrderTicketEntity>> cancelOrder(String id, {Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.ordersCancelOrder(id), options: options))) OrderTicketEntity.fromJson(e)];

  /// Confirmar que recibí el pedido (comprador)
  ///
  /// `POST /orders/{id}/confirm-receipt` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `OrderTicketEntity`.
  Future<OrderTicketEntity> confirmReceipt(String id, {Options? options}) async => OrderTicketEntity.fromJson(asJson(await _api.send(ApiEndpoints.ordersConfirmReceipt(id), options: options)));

  /// Abrir disputa sobre mi compra
  ///
  /// `POST /orders/{id}/dispute` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `DisputeResponseDto`.
  Future<DisputeResponseDto> disputeOrder(String id, DisputeOrderDto body, {Options? options}) async => DisputeResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.ordersDisputeOrder(id), data: body.toJson(), options: options)));
}
