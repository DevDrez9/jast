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

final adminLogisticsApiProvider = Provider<AdminLogisticsApi>((ref) => AdminLogisticsApi(ref.watch(apiClientProvider)));

/// Admin - Depósitos y rutas — admin.
class AdminLogisticsApi {
  AdminLogisticsApi(this._api);
  final ApiClient _api;

  /// Depósitos
  ///
  /// `GET /admin/warehouses` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `WarehouseWithStaffDto[]`.
  Future<List<WarehouseWithStaffDto>> list({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.adminLogisticsList, options: options))) WarehouseWithStaffDto.fromJson(e)];

  /// Crear depósito
  ///
  /// `POST /admin/warehouses` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `WarehouseEntity`.
  Future<WarehouseEntity> create(CreateWarehouseDto body, {Options? options}) async => WarehouseEntity.fromJson(asJson(await _api.send(ApiEndpoints.adminLogisticsCreate, data: body.toJson(), options: options)));

  /// Detalle de un depósito
  ///
  /// `GET /admin/warehouses/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `WarehouseWithStaffDto`.
  Future<WarehouseWithStaffDto> get(String id, {Options? options}) async => WarehouseWithStaffDto.fromJson(asJson(await _api.send(ApiEndpoints.adminLogisticsGet(id), options: options)));

  /// Editar depósito (ventana de rutas, capacidad, ubicación)
  ///
  /// `PATCH /admin/warehouses/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `WarehouseEntity`.
  Future<WarehouseEntity> update(String id, UpdateWarehouseDto body, {Options? options}) async => WarehouseEntity.fromJson(asJson(await _api.send(ApiEndpoints.adminLogisticsUpdate(id), data: body.toJson(), options: options)));

  /// Agregar operador al depósito
  ///
  /// `POST /admin/warehouses/{id}/staff` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `WarehouseWithStaffDto`.
  Future<WarehouseWithStaffDto> addStaff(String id, AddWarehouseStaffDto body, {Options? options}) async => WarehouseWithStaffDto.fromJson(asJson(await _api.send(ApiEndpoints.adminLogisticsAddStaff(id), data: body.toJson(), options: options)));

  /// Quitar operador
  ///
  /// `DELETE /admin/warehouses/{id}/staff/{staffId}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `WarehouseWithStaffDto`.
  Future<WarehouseWithStaffDto> removeStaff(String id, String staffId, {Options? options}) async => WarehouseWithStaffDto.fromJson(asJson(await _api.send(ApiEndpoints.adminLogisticsRemoveStaff(id, staffId), options: options)));

  /// Rutas (filtros: depósito, estado, tipo, día)
  ///
  /// `GET /admin/delivery/runs` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `RunPageDto`.
  Future<RunPageDto> runsList({String? warehouseId, RunStatus? status, RunType? type, String? date, int? page, int? limit, Options? options}) async => RunPageDto.fromJson(asJson(await _api.send(ApiEndpoints.adminLogisticsRunsList, query: {'warehouseId': warehouseId, 'status': status?.api, 'type': type?.api, 'date': date, 'page': page, 'limit': limit}, options: options)));

  /// Detalle de una ruta
  ///
  /// `GET /admin/delivery/runs/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `DeliveryRunDto`.
  Future<DeliveryRunDto> runDetail(String id, {Options? options}) async => DeliveryRunDto.fromJson(asJson(await _api.send(ApiEndpoints.adminLogisticsRunDetail(id), options: options)));

  /// Reasignar (o liberar) una ruta que no salió
  ///
  /// `PATCH /admin/delivery/runs/{id}/rider` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `DeliveryRunDto`.
  Future<DeliveryRunDto> reassign(String id, ReassignRunDto body, {Options? options}) async => DeliveryRunDto.fromJson(asJson(await _api.send(ApiEndpoints.adminLogisticsReassign(id), data: body.toJson(), options: options)));

  /// Cancelar una ruta que no salió
  ///
  /// `POST /admin/delivery/runs/{id}/cancel` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> cancel(String id, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.adminLogisticsCancel(id), options: options)));

  /// Mapa: repartidores conectados, rutas abiertas y depósitos
  ///
  /// `GET /admin/delivery/map` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminDeliveryMapDto`.
  Future<AdminDeliveryMapDto> map({String? warehouseId, String? zone, Options? options}) async => AdminDeliveryMapDto.fromJson(asJson(await _api.send(ApiEndpoints.adminLogisticsMap, query: {'warehouseId': warehouseId, 'zone': zone}, options: options)));
}
