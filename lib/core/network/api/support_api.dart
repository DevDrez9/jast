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

final supportApiProvider = Provider<SupportApi>((ref) => SupportApi(ref.watch(apiClientProvider)));

/// Admin & Support — support.
class SupportApi {
  SupportApi(this._api);
  final ApiClient _api;

  /// Crear ticket: disputar una orden, reportar una reseña o consulta general
  ///
  /// `POST /support` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `SupportTicketEntity`.
  Future<SupportTicketEntity> createTicket(CreateTicketDto body, {Options? options}) async => SupportTicketEntity.fromJson(asJson(await _api.send(ApiEndpoints.supportCreateTicket, data: body.toJson(), options: options)));

  Future<void> createReport(CreateReportDto body) async {
    await _api.send(ApiEndpoints.supportCreateTicket, data: body.toJson());
  }

  /// Mis tickets (disputas, reportes y consultas que abrí)
  ///
  /// `GET /support/my-tickets` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `SupportTicketPageDto`.
  Future<SupportTicketPageDto> getMyTickets({SupportTicketStatus? status, SupportEntityType? entityType, int? page, int? limit, Options? options}) async => SupportTicketPageDto.fromJson(asJson(await _api.send(ApiEndpoints.supportGetMyTickets, query: {'status': status?.api, 'entityType': entityType?.api, 'page': page, 'limit': limit}, options: options)));

  /// Listar tickets
  ///
  /// `GET /support/tickets` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminSupportTicketPageDto`.
  Future<AdminSupportTicketPageDto> getAllTickets({SupportTicketStatus? status, SupportEntityType? entityType, int? page, int? limit, Options? options}) async => AdminSupportTicketPageDto.fromJson(asJson(await _api.send(ApiEndpoints.supportGetAllTickets, query: {'status': status?.api, 'entityType': entityType?.api, 'page': page, 'limit': limit}, options: options)));

  /// Resolver ticket (y ejecutar la acción sobre la orden/reseña)
  ///
  /// `PATCH /support/ticket/{id}/resolve` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `SupportTicketEntity`.
  Future<SupportTicketEntity> resolveTicket(String id, ResolveTicketDto body, {Options? options}) async => SupportTicketEntity.fromJson(asJson(await _api.send(ApiEndpoints.supportResolveTicket(id), data: body.toJson(), options: options)));

  /// Estadísticas del dashboard
  ///
  /// `GET /support/stats` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminStatsDto`.
  Future<AdminStatsDto> getAdminStats({Options? options}) async => AdminStatsDto.fromJson(asJson(await _api.send(ApiEndpoints.supportGetAdminStats, options: options)));
}
