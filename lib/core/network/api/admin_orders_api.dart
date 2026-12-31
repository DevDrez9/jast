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
import '../json_utils.dart';

final adminOrdersApiProvider = Provider<AdminOrdersApi>((ref) => AdminOrdersApi(ref.watch(apiClientProvider)));

/// Admin Panel — admin.
class AdminOrdersApi {
  AdminOrdersApi(this._api);
  final ApiClient _api;

  /// Buscar órdenes (soporte)
  ///
  /// `GET /admin/orders` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminOrderPageDto`.
  Future<AdminOrderPageDto> search({String? q, DeliveryStatus? status, PaymentStatus? paymentStatus, bool? payoutFailed, String? sellerId, String? buyerId, String? from, String? to, int? page, int? limit, Options? options}) async => AdminOrderPageDto.fromJson(asJson(await _api.send(ApiEndpoints.adminOrdersSearch, query: {'q': q, 'status': status?.api, 'paymentStatus': paymentStatus?.api, 'payoutFailed': payoutFailed, 'sellerId': sellerId, 'buyerId': buyerId, 'from': from, 'to': to, 'page': page, 'limit': limit}, options: options)));

  /// Detalle de una orden (soporte)
  ///
  /// `GET /admin/orders/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminOrderDetailDto`.
  Future<AdminOrderDetailDto> detail(String id, {Options? options}) async => AdminOrderDetailDto.fromJson(asJson(await _api.send(ApiEndpoints.adminOrdersDetail(id), options: options)));

  /// Reintentar el pago a la tienda de una orden con el pago fallido
  ///
  /// `POST /admin/orders/{id}/payout/retry` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> retryPayout(String id, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.adminOrdersRetryPayout(id), options: options)));

  Future<void> deleteProduct(String id, String reason) async {
    await _api.delete('/admin/products/$id', data: {'reason': reason});
  }

  /// Moderar una publicación: bajarla (BANNED) o restituirla (ACTIVE)
  ///
  /// `PATCH /admin/products/{id}/status` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminModeratedProductDto`.
  Future<AdminModeratedProductDto> moderateProduct(String id, AdminProductStatusDto body, {Options? options}) async => AdminModeratedProductDto.fromJson(asJson(await _api.send(ApiEndpoints.adminOrdersModerateProduct(id), data: body.toJson(), options: options)));
}
