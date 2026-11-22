// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
//
// Los notifiers llaman a estos métodos cuando `AppEnv.useApi` es true
// (modo demo apagado en el menú ☰). En modo demo no se usan.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/dto.dart';
import '../json_utils.dart';

final mySubscriptionApiProvider = Provider<MySubscriptionApi>((ref) => MySubscriptionApi(ref.watch(apiClientProvider)));

/// Planes (tienda) — stores.
class MySubscriptionApi {
  MySubscriptionApi(this._api);
  final ApiClient _api;

  /// Mi plan
  ///
  /// `GET /stores/me/subscription` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `MySubscriptionDto`.
  Future<MySubscriptionDto> mine({Options? options}) async => MySubscriptionDto.fromJson(asJson(await _api.send(ApiEndpoints.mySubscriptionMine, options: options)));

  /// Elegir un plan
  ///
  /// `POST /stores/me/subscription` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `SubscribeResponseDto`.
  Future<SubscribeResponseDto> subscribe(SubscribeDto body, {Options? options}) async => SubscribeResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.mySubscriptionSubscribe, data: body.toJson(), options: options)));

  /// Renovación automática / cancelar al fin del período
  ///
  /// `PATCH /stores/me/subscription` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `SellerSubscriptionDto`.
  Future<SellerSubscriptionDto> update(UpdateMySubscriptionDto body, {Options? options}) async => SellerSubscriptionDto.fromJson(asJson(await _api.send(ApiEndpoints.mySubscriptionUpdate, data: body.toJson(), options: options)));

  /// Renovar mi plan
  ///
  /// `POST /stores/me/subscription/renew` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `RenewSubscriptionResponseDto`.
  Future<RenewSubscriptionResponseDto> renew({Options? options}) async => RenewSubscriptionResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.mySubscriptionRenew, options: options)));

  /// Cancelar el pago de plan pendiente
  ///
  /// `DELETE /stores/me/subscription/pending` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> cancelPending({Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.mySubscriptionCancelPending, options: options)));
}
