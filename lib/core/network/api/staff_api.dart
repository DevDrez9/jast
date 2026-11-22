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

final staffApiProvider = Provider<StaffApi>((ref) => StaffApi(ref.watch(apiClientProvider)));

/// Stores - Encargados — stores.
class StaffApi {
  StaffApi(this._api);
  final ApiClient _api;

  /// Mis métricas de respuesta (encargado)
  ///
  /// `GET /stores/staff/me/metrics` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `STORE_MANAGER`.
  /// Respuesta: `StaffMetricsResponseDto`.
  Future<StaffMetricsResponseDto> myMetrics({String? from, String? to, String? granularity, String? staffUserId, Options? options}) async => StaffMetricsResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.staffMyMetrics, query: {'from': from, 'to': to, 'granularity': granularity, 'staffUserId': staffUserId}, options: options)));

  /// Eficiencia de los encargados: mensajes respondidos por hora
  ///
  /// `GET /stores/staff/metrics` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `StaffMetricsResponseDto`.
  Future<StaffMetricsResponseDto> metrics({String? from, String? to, String? granularity, String? staffUserId, Options? options}) async => StaffMetricsResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.staffMetrics, query: {'from': from, 'to': to, 'granularity': granularity, 'staffUserId': staffUserId}, options: options)));

  /// Listar encargados de mi tienda
  ///
  /// `GET /stores/staff` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `StoreStaffEntity[]`.
  Future<List<StoreStaffEntity>> list({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.staffList, options: options))) StoreStaffEntity.fromJson(e)];

  /// Agregar encargado (máximo 4 activos)
  ///
  /// `POST /stores/staff` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `StoreStaffEntity`.
  Future<StoreStaffEntity> create(CreateStaffDto body, {Options? options}) async => StoreStaffEntity.fromJson(asJson(await _api.send(ApiEndpoints.staffCreate, data: body.toJson(), options: options)));

  /// Activar/desactivar encargado o cambiar permisos
  ///
  /// `PATCH /stores/staff/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `StoreStaffEntity`.
  Future<StoreStaffEntity> update(String id, UpdateStaffDto body, {Options? options}) async => StoreStaffEntity.fromJson(asJson(await _api.send(ApiEndpoints.staffUpdate(id), data: body.toJson(), options: options)));

  /// Quitar encargado
  ///
  /// `DELETE /stores/staff/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> remove(String id, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.staffRemove(id), options: options)));
}
