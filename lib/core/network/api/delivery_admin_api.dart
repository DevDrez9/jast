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

final deliveryAdminApiProvider = Provider<DeliveryAdminApi>((ref) => DeliveryAdminApi(ref.watch(apiClientProvider)));

/// Admin - Delivery — admin.
class DeliveryAdminApi {
  DeliveryAdminApi(this._api);
  final ApiClient _api;

  /// Crear cuenta de repartidor (verificada)
  ///
  /// `POST /admin/delivery/riders` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminRiderDto`.
  Future<AdminRiderDto> createRider(CreateRiderDto body, {Options? options}) async => AdminRiderDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminCreateRider, data: body.toJson(), options: options)));

  /// Listar repartidores
  ///
  /// `GET /admin/delivery/riders` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminRiderDto[]`.
  Future<List<AdminRiderDto>> listRiders({bool? pending, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.deliveryAdminListRiders, query: {'pending': pending}, options: options))) AdminRiderDto.fromJson(e)];

  /// Verificar / activar / editar repartidor
  ///
  /// `PATCH /admin/delivery/riders/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminRiderDto`.
  Future<AdminRiderDto> updateRider(String id, UpdateRiderDto body, {Options? options}) async => AdminRiderDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminUpdateRider(id), data: body.toJson(), options: options)));

  /// Tarifas fijas de delivery
  ///
  /// `GET /admin/delivery/rates` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `DeliveryRateEntity[]`.
  Future<List<DeliveryRateEntity>> listRates({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.deliveryAdminListRates, options: options))) DeliveryRateEntity.fromJson(e)];

  /// Crear o actualizar tarifa fija de delivery
  ///
  /// `POST /admin/delivery/rates` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `DeliveryRateEntity`.
  Future<DeliveryRateEntity> upsertRate(UpsertDeliveryRateDto body, {Options? options}) async => DeliveryRateEntity.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminUpsertRate, data: body.toJson(), options: options)));

  /// Eliminar tarifa de delivery
  ///
  /// `DELETE /admin/delivery/rates/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> deleteRate(String id, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminDeleteRate(id), options: options)));

  /// Recargos interciudad
  ///
  /// `GET /admin/delivery/intercity-rates` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `IntercityRateEntity[]`.
  Future<List<IntercityRateEntity>> listIntercity({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.deliveryAdminListIntercity, options: options))) IntercityRateEntity.fromJson(e)];

  /// Crear o actualizar recargo interciudad (envío + delivery extra)
  ///
  /// `POST /admin/delivery/intercity-rates` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `IntercityRateEntity`.
  Future<IntercityRateEntity> upsertIntercity(UpsertIntercityRateDto body, {Options? options}) async => IntercityRateEntity.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminUpsertIntercity, data: body.toJson(), options: options)));

  /// Eliminar recargo interciudad
  ///
  /// `DELETE /admin/delivery/intercity-rates/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> deleteIntercity(String id, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminDeleteIntercity(id), options: options)));

  /// Listar envíos
  ///
  /// `GET /admin/delivery/shipments` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminShipmentListDto`.
  Future<AdminShipmentListDto> listShipments({DeliveryStatus? status, String? city, DeliveryType? deliveryType, int? page, int? limit, Options? options}) async => AdminShipmentListDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminListShipments, query: {'status': status?.api, 'city': city, 'deliveryType': deliveryType?.api, 'page': page, 'limit': limit}, options: options)));

  /// Asignar / reasignar repartidor
  ///
  /// `PATCH /admin/delivery/shipments/{id}/assign` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminShipmentActionDto`.
  Future<AdminShipmentActionDto> assign(String id, AssignShipmentDto body, {Options? options}) async => AdminShipmentActionDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminAssign(id), data: body.toJson(), options: options)));

  /// Interciudad: llegó a la ciudad destino (WITH_CARRIER → AT_DEST_CITY)
  ///
  /// `POST /admin/delivery/shipments/{id}/arrived` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminShipmentActionDto`.
  Future<AdminShipmentActionDto> arrived(String id, {Options? options}) async => AdminShipmentActionDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminArrived(id), options: options)));

  /// Marcar envío como fallido
  ///
  /// `POST /admin/delivery/shipments/{id}/fail` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminShipmentActionDto`.
  Future<AdminShipmentActionDto> fail(String id, AdminFailShipmentDto body, {Options? options}) async => AdminShipmentActionDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminFail(id), data: body.toJson(), options: options)));

  /// Reintentar entrega tras una falla
  ///
  /// `POST /admin/delivery/shipments/{id}/retry` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminShipmentActionDto`.
  Future<AdminShipmentActionDto> retry(String id, {Options? options}) async => AdminShipmentActionDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminRetry(id), options: options)));

  /// Devolver envío a la tienda tras una falla
  ///
  /// `POST /admin/delivery/shipments/{id}/return` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminShipmentActionDto`.
  Future<AdminShipmentActionDto> returnToStore(String id, {Options? options}) async => AdminShipmentActionDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminReturnToStore(id), options: options)));

  /// Reporte de entregas por repartidor (para liquidar fuera de la app)
  ///
  /// `GET /admin/delivery/report` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `DeliveryReportDto`.
  Future<DeliveryReportDto> report({required String from, required String to, Options? options}) async => DeliveryReportDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryAdminReport, query: {'from': from, 'to': to}, options: options)));
}
