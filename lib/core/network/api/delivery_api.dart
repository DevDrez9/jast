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

final deliveryApiProvider = Provider<DeliveryApi>((ref) => DeliveryApi(ref.watch(apiClientProvider)));

/// Delivery (repartidores) — delivery.
class DeliveryApi {
  DeliveryApi(this._api);
  final ApiClient _api;

  /// Mis ganancias / actividad como repartidor
  ///
  /// `GET /delivery/me/earnings` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `RiderEarningsDto`.
  Future<RiderEarningsDto> myEarnings({String? from, String? to, String? groupBy, Options? options}) async => RiderEarningsDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryMyEarnings, query: {'from': from, 'to': to, 'groupBy': groupBy}, options: options)));

  /// Mis envíos asignados (05-11-2026: los prioritarios llegan asignados
  /// solos a la moto libre más cercana; ya no hay pool ni «Tomar»)
  ///
  /// `GET /delivery/shipments` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `RiderShipmentDto[]`.
  Future<List<RiderShipmentDto>> mine({DeliveryStatus? status, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.deliveryMine, query: {'status': status?.api}, options: options))) RiderShipmentDto.fromJson(e)];

  /// Detalle de un envío asignado
  ///
  /// `GET /delivery/shipments/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `RiderShipmentDto`.
  Future<RiderShipmentDto> detail(String id, {Options? options}) async => RiderShipmentDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryDetail(id), options: options)));

  /// Marcar una orden como recogida en su tienda
  ///
  /// `POST /delivery/orders/{orderId}/pickup` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `RiderShipmentActionDto`.
  Future<RiderShipmentActionDto> pickup(String orderId, {Options? options}) async => RiderShipmentActionDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryPickup(orderId), options: options)));

  /// Envío local: salir rumbo al comprador (PICKED_UP → IN_TRANSIT)
  ///
  /// `POST /delivery/shipments/{id}/start` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `RiderShipmentActionDto`.
  Future<RiderShipmentActionDto> start(String id, {Options? options}) async => RiderShipmentActionDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryStart(id), options: options)));

  /// Envío interciudad: entregar al transporte (PICKED_UP → WITH_CARRIER)
  ///
  /// `POST /delivery/shipments/{id}/dispatch` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `RiderShipmentActionDto`.
  Future<RiderShipmentActionDto> dispatch(String id, DispatchShipmentDto body, {Options? options}) async => RiderShipmentActionDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryDispatch(id), data: body.toJson(), options: options)));

  /// Confirmar la entrega con el PIN del comprador
  ///
  /// `POST /delivery/shipments/{id}/deliver` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `DeliverShipmentResponseDto`.
  Future<DeliverShipmentResponseDto> deliver(String id, DeliverShipmentDto body, {Options? options}) async => DeliverShipmentResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryDeliver(id), data: body.toJson(), options: options)));

  /// Reportar entrega fallida
  ///
  /// `POST /delivery/shipments/{id}/fail` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `RiderShipmentActionDto`.
  Future<RiderShipmentActionDto> fail(String id, FailShipmentDto body, {Options? options}) async => RiderShipmentActionDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryFail(id), data: body.toJson(), options: options)));
}
