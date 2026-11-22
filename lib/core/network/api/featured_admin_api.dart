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

final featuredAdminApiProvider = Provider<FeaturedAdminApi>((ref) => FeaturedAdminApi(ref.watch(apiClientProvider)));

/// Admin - Destacados — admin.
class FeaturedAdminApi {
  FeaturedAdminApi(this._api);
  final ApiClient _api;

  /// Premios de destacado de las tiendas (beneficio "cada N ventas")
  ///
  /// `GET /admin/featured/credits` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminFeaturedCreditDto[]`.
  Future<List<AdminFeaturedCreditDto>> creditsList({FeaturedCreditStatus? status, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.featuredAdminCreditsList, query: {'status': status?.api}, options: options))) AdminFeaturedCreditDto.fromJson(e)];

  /// Todas las tarifas de destacado
  ///
  /// `GET /admin/featured/rates` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `FeaturedRateEntity[]`.
  Future<List<FeaturedRateEntity>> rates({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.featuredAdminRates, options: options))) FeaturedRateEntity.fromJson(e)];

  /// Crear o actualizar tarifa diaria de destacado
  ///
  /// `POST /admin/featured/rates` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `FeaturedRateEntity`.
  Future<FeaturedRateEntity> upsertRate(UpsertFeaturedRateDto body, {Options? options}) async => FeaturedRateEntity.fromJson(asJson(await _api.send(ApiEndpoints.featuredAdminUpsertRate, data: body.toJson(), options: options)));

  /// Eliminar (o desactivar si tiene compras) una tarifa
  ///
  /// `DELETE /admin/featured/rates/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> deleteRate(String id, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.featuredAdminDeleteRate(id), options: options)));

  /// Listar destacados comprados
  ///
  /// `GET /admin/featured/placements` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `FeaturedPlacementEntity[]`.
  Future<List<FeaturedPlacementEntity>> placements({PlacementStatus? status, FeaturedTarget? target, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.featuredAdminPlacements, query: {'status': status?.api, 'target': target?.api}, options: options))) FeaturedPlacementEntity.fromJson(e)];

  /// Cancelar destacado (reembolso prorrateado opcional)
  ///
  /// `PATCH /admin/featured/placements/{id}/cancel` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `FeaturedCancelResponseDto`.
  Future<FeaturedCancelResponseDto> cancel(String id, CancelPlacementDto body, {Options? options}) async => FeaturedCancelResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.featuredAdminCancel(id), data: body.toJson(), options: options)));

  /// Ingresos por destacados por día
  ///
  /// `GET /admin/featured/revenue` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `FeaturedRevenueDto`.
  Future<FeaturedRevenueDto> revenue({required String from, required String to, Options? options}) async => FeaturedRevenueDto.fromJson(asJson(await _api.send(ApiEndpoints.featuredAdminRevenue, query: {'from': from, 'to': to}, options: options)));
}
