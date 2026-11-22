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

final adminApiProvider = Provider<AdminApi>((ref) => AdminApi(ref.watch(apiClientProvider)));

/// Admin Panel — admin.
class AdminApi {
  AdminApi(this._api);
  final ApiClient _api;

  /// Listar usuarios
  ///
  /// `GET /admin/users` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminUserListItemDto[]`.
  Future<List<AdminUserListItemDto>> getUsers({int? limit, int? offset, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.adminGetUsers, query: {'limit': limit, 'offset': offset}, options: options))) AdminUserListItemDto.fromJson(e)];

  /// Vendedores con KYC por revisar (PENDING y MANUAL_REVIEW)
  ///
  /// `GET /admin/kyc-pending` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `PendingKycItemDto[]`.
  Future<List<PendingKycItemDto>> getPendingKyc({int? limit, int? offset, String? status, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.adminGetPendingKyc, query: {'limit': limit, 'offset': offset, 'status': status}, options: options))) PendingKycItemDto.fromJson(e)];

  /// Cambiar el estado KYC de un vendedor (aprobar / rechazar)
  ///
  /// `PATCH /admin/kyc/{sellerId}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `SellerProfileEntity`.
  Future<SellerProfileEntity> updateKycStatus(String sellerId, AdminKycStatusBody body, {Options? options}) async => SellerProfileEntity.fromJson(asJson(await _api.send(ApiEndpoints.adminUpdateKycStatus(sellerId), data: body.toJson(), options: options)));

  /// Cambiar el estado de cuenta de un usuario (banear / reactivar)
  ///
  /// `PATCH /admin/users/{userId}/status` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminUserListItemDto`.
  Future<AdminUserListItemDto> updateUserStatus(String userId, AdminUserStatusBody body, {Options? options}) async => AdminUserListItemDto.fromJson(asJson(await _api.send(ApiEndpoints.adminUpdateUserStatus(userId), data: body.toJson(), options: options)));

  /// Resetear strikes del chat a 0
  ///
  /// `PATCH /admin/users/{userId}/strikes/reset` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminUserListItemDto`.
  Future<AdminUserListItemDto> resetUserStrikes(String userId, {Options? options}) async => AdminUserListItemDto.fromJson(asJson(await _api.send(ApiEndpoints.adminResetUserStrikes(userId), options: options)));

  /// Registros de auditoría
  ///
  /// `GET /admin/audit-logs` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AuditLogEntity[]`.
  Future<List<AuditLogEntity>> getAuditLogs({int? limit, int? offset, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.adminGetAuditLogs, query: {'limit': limit, 'offset': offset}, options: options))) AuditLogEntity.fromJson(e)];

  /// Resolver la disputa de una orden
  ///
  /// `PATCH /admin/orders/{orderId}/resolve-dispute` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> resolveDispute(String orderId, AdminResolveDisputeBody body, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.adminResolveDispute(orderId), data: body.toJson(), options: options)));
}
