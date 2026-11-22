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

final riderRunsApiProvider = Provider<RiderRunsApi>((ref) => RiderRunsApi(ref.watch(apiClientProvider)));

/// Delivery - rutas (repartidor) — delivery.
class RiderRunsApi {
  RiderRunsApi(this._api);
  final ApiClient _api;

  /// Mis rutas (activas; ?all=true incluye terminadas). 05-11-2026: llegan
  /// asignadas por turno y puede haber varias ASSIGNED (se hacen de a una).
  ///
  /// `GET /delivery/runs` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `DeliveryRunDto[]`.
  Future<List<DeliveryRunDto>> mine({String? all, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.riderRunsMine, query: {'all': all}, options: options))) DeliveryRunDto.fromJson(e)];

  /// Detalle de mi ruta (paradas en orden, ETA, geometría)
  ///
  /// `GET /delivery/runs/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `DeliveryRunDto`.
  Future<DeliveryRunDto> detail(String id, {Options? options}) async => DeliveryRunDto.fromJson(asJson(await _api.send(ApiEndpoints.riderRunsDetail(id), options: options)));

  /// Iniciar la ruta
  ///
  /// `POST /delivery/runs/{id}/start` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `RunActionResponseDto`.
  Future<RunActionResponseDto> start(String id, {Options? options}) async => RunActionResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.riderRunsStart(id), options: options)));

  /// Botón "Llegué" (si el GPS falla): avisa a la tienda o al comprador
  ///
  /// `POST /delivery/runs/{id}/stops/{stopId}/arrived` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `RunActionResponseDto`.
  Future<RunActionResponseDto> arrived(String id, String stopId, {Options? options}) async => RunActionResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.riderRunsArrived(id, stopId), options: options)));

  /// Recojo fallido en una tienda
  ///
  /// `POST /delivery/runs/{id}/stops/{stopId}/fail` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `RunActionResponseDto`.
  Future<RunActionResponseDto> failStop(String id, String stopId, FailStopDto body, {Options? options}) async => RunActionResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.riderRunsFailStop(id, stopId), data: body.toJson(), options: options)));

  /// Enviar mi ubicación (respaldo HTTP / lote sin señal)
  ///
  /// `POST /delivery/location` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY`.
  /// Respuesta: `LocationIngestResponseDto`.
  Future<LocationIngestResponseDto> location(LocationBatchDto body, {Options? options}) async => LocationIngestResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.riderRunsLocation, data: body.toJson(), options: options)));
}
