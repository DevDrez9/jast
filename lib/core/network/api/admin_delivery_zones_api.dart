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

final adminDeliveryZonesApiProvider = Provider<AdminDeliveryZonesApi>((ref) => AdminDeliveryZonesApi(ref.watch(apiClientProvider)));

/// Admin · Zonas de reparto — admin.
class AdminDeliveryZonesApi {
  AdminDeliveryZonesApi(this._api);
  final ApiClient _api;

  /// Zonas de reparto (con cantidad de direcciones y tiendas)
  ///
  /// `GET /admin/delivery-zones` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminDeliveryZoneDto[]`.
  Future<List<AdminDeliveryZoneDto>> list({BolivianDepartment? department, String? city, bool? includeInactive, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.adminDeliveryZonesList, query: {'department': department?.api, 'city': city, 'includeInactive': includeInactive}, options: options))) AdminDeliveryZoneDto.fromJson(e)];

  /// Crear zona de reparto
  ///
  /// `POST /admin/delivery-zones` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminDeliveryZoneDto`.
  Future<AdminDeliveryZoneDto> create(CreateDeliveryZoneDto body, {Options? options}) async => AdminDeliveryZoneDto.fromJson(asJson(await _api.send(ApiEndpoints.adminDeliveryZonesCreate, data: body.toJson(), options: options)));

  /// Detalle de una zona
  ///
  /// `GET /admin/delivery-zones/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminDeliveryZoneDto`.
  Future<AdminDeliveryZoneDto> get(String id, {Options? options}) async => AdminDeliveryZoneDto.fromJson(asJson(await _api.send(ApiEndpoints.adminDeliveryZonesGet(id), options: options)));

  /// Editar zona (nombre, código, color, orden, activa)
  ///
  /// `PATCH /admin/delivery-zones/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminDeliveryZoneDto`.
  Future<AdminDeliveryZoneDto> update(String id, UpdateDeliveryZoneDto body, {Options? options}) async => AdminDeliveryZoneDto.fromJson(asJson(await _api.send(ApiEndpoints.adminDeliveryZonesUpdate(id), data: body.toJson(), options: options)));

  /// Desactivar zona
  ///
  /// `DELETE /admin/delivery-zones/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> remove(String id, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.adminDeliveryZonesRemove(id), options: options)));
}
