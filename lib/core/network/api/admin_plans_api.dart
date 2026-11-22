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

final adminPlansApiProvider = Provider<AdminPlansApi>((ref) => AdminPlansApi(ref.watch(apiClientProvider)));

/// Admin - Planes — admin.
class AdminPlansApi {
  AdminPlansApi(this._api);
  final ApiClient _api;

  /// Todos los planes (incluye opciones inactivas)
  ///
  /// `GET /admin/plans` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminPlanDto[]`.
  Future<List<AdminPlanDto>> list({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.adminPlansList, options: options))) AdminPlanDto.fromJson(e)];

  /// Crear plan
  ///
  /// `POST /admin/plans` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `SubscriptionPlanEntity`.
  Future<SubscriptionPlanEntity> create(CreatePlanDto body, {Options? options}) async => SubscriptionPlanEntity.fromJson(asJson(await _api.send(ApiEndpoints.adminPlansCreate, data: body.toJson(), options: options)));

  /// Suscripciones de las tiendas (filtros: estado, vencen antes de, tienda)
  ///
  /// `GET /admin/plans/subscriptions` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminSubscriptionPageDto`.
  Future<AdminSubscriptionPageDto> subscriptions({SellerSubscriptionStatus? status, String? expiringBefore, String? sellerId, int? page, int? limit, Options? options}) async => AdminSubscriptionPageDto.fromJson(asJson(await _api.send(ApiEndpoints.adminPlansSubscriptions, query: {'status': status?.api, 'expiringBefore': expiringBefore, 'sellerId': sellerId, 'page': page, 'limit': limit}, options: options)));

  /// Ingresos por suscripciones por plan
  ///
  /// `GET /admin/plans/revenue` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `PlanRevenueDto`.
  Future<PlanRevenueDto> revenue({required String from, required String to, Options? options}) async => PlanRevenueDto.fromJson(asJson(await _api.send(ApiEndpoints.adminPlansRevenue, query: {'from': from, 'to': to}, options: options)));

  /// Asignar un plan a una tienda
  ///
  /// `POST /admin/plans/sellers/{sellerId}/assign` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `SubscribeResponseDto`.
  Future<SubscribeResponseDto> assign(String sellerId, AssignPlanDto body, {Options? options}) async => SubscribeResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.adminPlansAssign(sellerId), data: body.toJson(), options: options)));

  /// Detalle de un plan
  ///
  /// `GET /admin/plans/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminPlanDetailDto`.
  Future<AdminPlanDetailDto> get(String id, {Options? options}) async => AdminPlanDetailDto.fromJson(asJson(await _api.send(ApiEndpoints.adminPlansGet(id), options: options)));

  /// Editar plan (límites, visibilidad, respaldo, por defecto)
  ///
  /// `PATCH /admin/plans/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `SubscriptionPlanEntity`.
  Future<SubscriptionPlanEntity> update(String id, UpdatePlanDto body, {Options? options}) async => SubscriptionPlanEntity.fromJson(asJson(await _api.send(ApiEndpoints.adminPlansUpdate(id), data: body.toJson(), options: options)));

  /// Eliminar plan (baja lógica)
  ///
  /// `DELETE /admin/plans/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> remove(String id, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.adminPlansRemove(id), options: options)));

  /// Agregar o cambiar la opción de un período
  ///
  /// `POST /admin/plans/{id}/options` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `SubscriptionPlanEntity`.
  Future<SubscriptionPlanEntity> upsertOption(String id, PlanOptionInputDto body, {Options? options}) async => SubscriptionPlanEntity.fromJson(asJson(await _api.send(ApiEndpoints.adminPlansUpsertOption(id), data: body.toJson(), options: options)));

  /// Desactivar una opción
  ///
  /// `DELETE /admin/plans/{id}/options/{optionId}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminPlanDetailDto`.
  Future<AdminPlanDetailDto> deactivateOption(String id, String optionId, {Options? options}) async => AdminPlanDetailDto.fromJson(asJson(await _api.send(ApiEndpoints.adminPlansDeactivateOption(id, optionId), options: options)));
}
