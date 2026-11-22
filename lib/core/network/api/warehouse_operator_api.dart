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

final warehouseOperatorApiProvider = Provider<WarehouseOperatorApi>((ref) => WarehouseOperatorApi(ref.watch(apiClientProvider)));

/// Depósito (operador) — warehouse.
class WarehouseOperatorApi {
  WarehouseOperatorApi(this._api);
  final ApiClient _api;

  /// Mi depósito
  ///
  /// `GET /warehouse/me` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `WAREHOUSE_OPERATOR` o `ADMIN`.
  /// Respuesta: `WarehouseEntity`.
  Future<WarehouseEntity> me({String? warehouseId, Options? options}) async => WarehouseEntity.fromJson(asJson(await _api.send(ApiEndpoints.warehouseOperatorMe, query: {'warehouseId': warehouseId}, options: options)));

  /// Inventario por estante (envío) y próximo paso
  ///
  /// `GET /warehouse/inventory` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `WAREHOUSE_OPERATOR` o `ADMIN`.
  /// Respuesta: `WarehouseInventoryDto`.
  Future<WarehouseInventoryDto> inventory({String? warehouseId, Options? options}) async => WarehouseInventoryDto.fromJson(asJson(await _api.send(ApiEndpoints.warehouseOperatorInventory, query: {'warehouseId': warehouseId}, options: options)));

  /// Faltantes: recogidos que no llegaron y transportes atrasados
  ///
  /// `GET /warehouse/discrepancies` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `WAREHOUSE_OPERATOR` o `ADMIN`.
  /// Respuesta: `WarehouseDiscrepanciesDto`.
  Future<WarehouseDiscrepanciesDto> discrepancies({String? warehouseId, Options? options}) async => WarehouseDiscrepanciesDto.fromJson(asJson(await _api.send(ApiEndpoints.warehouseOperatorDiscrepancies, query: {'warehouseId': warehouseId}, options: options)));

  /// Recepción manual de un paquete (sin QR)
  ///
  /// `POST /warehouse/receive` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `WAREHOUSE_OPERATOR` o `ADMIN`.
  /// Respuesta: `WarehouseReceiveResponseDto`.
  Future<WarehouseReceiveResponseDto> receive(ReceivePackageDto body, {String? warehouseId, Options? options}) async => WarehouseReceiveResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.warehouseOperatorReceive, data: body.toJson(), query: {'warehouseId': warehouseId}, options: options)));

  /// Despachar al transporte interciudad
  ///
  /// `POST /warehouse/shipments/{id}/dispatch` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `WAREHOUSE_OPERATOR` o `ADMIN`.
  /// Respuesta: `WarehouseDispatchResponseDto`.
  Future<WarehouseDispatchResponseDto> dispatch(String id, DispatchFromWarehouseDto body, {Options? options}) async => WarehouseDispatchResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.warehouseOperatorDispatch(id), data: body.toJson(), options: options)));

  /// Generar rutas ahora (por zona)
  ///
  /// `POST /warehouse/runs/generate` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `WAREHOUSE_OPERATOR` o `ADMIN`.
  /// Respuesta: `RunGenerationResultDto`.
  Future<RunGenerationResultDto> generate(GenerateRunsDto body, {bool? force, String? warehouseId, Options? options}) async => RunGenerationResultDto.fromJson(asJson(await _api.send(ApiEndpoints.warehouseOperatorGenerate, data: body.toJson(), query: {'force': force, 'warehouseId': warehouseId}, options: options)));

  /// Rutas del depósito
  ///
  /// `GET /warehouse/runs` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `WAREHOUSE_OPERATOR` o `ADMIN`.
  /// Respuesta: `RunPageDto`.
  Future<RunPageDto> runsOf({String? warehouseId, RunStatus? status, RunType? type, String? date, int? page, int? limit, Options? options}) async => RunPageDto.fromJson(asJson(await _api.send(ApiEndpoints.warehouseOperatorRunsOf, query: {'warehouseId': warehouseId, 'status': status?.api, 'type': type?.api, 'date': date, 'page': page, 'limit': limit}, options: options)));
}
