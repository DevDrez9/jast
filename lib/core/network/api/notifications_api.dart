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

final notificationsApiProvider = Provider<NotificationsApi>((ref) => NotificationsApi(ref.watch(apiClientProvider)));

/// Notifications — notifications.
class NotificationsApi {
  NotificationsApi(this._api);
  final ApiClient _api;

  /// Mis notificaciones NO leídas (paginado)
  ///
  /// `GET /notifications` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `NotificationPageDto`.
  Future<NotificationPageDto> getUnread({int? page, int? limit, Options? options}) async => NotificationPageDto.fromJson(asJson(await _api.send(ApiEndpoints.notificationsGetUnread, query: {'page': page, 'limit': limit}, options: options)));

  /// Historial completo de notificaciones (leídas y no leídas)
  ///
  /// `GET /notifications/history` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `NotificationPageDto`.
  Future<NotificationPageDto> getHistory({int? page, int? limit, Options? options}) async => NotificationPageDto.fromJson(asJson(await _api.send(ApiEndpoints.notificationsGetHistory, query: {'page': page, 'limit': limit}, options: options)));

  /// Marcar todas como leídas
  ///
  /// `PATCH /notifications/read-all` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `BatchCountDto`.
  Future<BatchCountDto> markAllAsRead({Options? options}) async => BatchCountDto.fromJson(asJson(await _api.send(ApiEndpoints.notificationsMarkAllAsRead, options: options)));

  /// Marcar una notificación como leída
  ///
  /// `PATCH /notifications/{id}/read` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `NotificationEntity`.
  Future<NotificationEntity> markAsRead(String id, {Options? options}) async => NotificationEntity.fromJson(asJson(await _api.send(ApiEndpoints.notificationsMarkAsRead(id), options: options)));
}
