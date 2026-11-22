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

final featuredApiProvider = Provider<FeaturedApi>((ref) => FeaturedApi(ref.watch(apiClientProvider)));

/// Featured (destacados pagados) — featured.
class FeaturedApi {
  FeaturedApi(this._api);
  final ApiClient _api;

  /// Mis premios de destacado (beneficio del plan) y avance
  ///
  /// `GET /featured/credits` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `FeaturedCreditsMineDto`.
  Future<FeaturedCreditsMineDto> myCredits({Options? options}) async => FeaturedCreditsMineDto.fromJson(asJson(await _api.send(ApiEndpoints.featuredMyCredits, options: options)));

  /// Canjear un premio por días de destacado de un producto
  ///
  /// `POST /featured/credits/{id}/redeem` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `RedeemCreditResponseDto`.
  Future<RedeemCreditResponseDto> redeem(String id, RedeemCreditDto body, {Options? options}) async => RedeemCreditResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.featuredRedeem(id), data: body.toJson(), options: options)));

  /// Tarifas diarias de destacado vigentes
  ///
  /// `GET /featured/rates` — acceso: público (sin token).
  /// Respuesta: `FeaturedRateEntity[]`.
  Future<List<FeaturedRateEntity>> rates({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.featuredRates, options: options))) FeaturedRateEntity.fromJson(e)];

  /// Precio y cupos disponibles para un rango
  ///
  /// `GET /featured/availability` — acceso: público (sin token).
  /// Respuesta: `FeaturedAvailabilityDto`.
  Future<FeaturedAvailabilityDto> availability({required FeaturedTarget target, BolivianDepartment? department, String? from, required int days, Options? options}) async => FeaturedAvailabilityDto.fromJson(asJson(await _api.send(ApiEndpoints.featuredAvailability, query: {'target': target.api, 'department': department?.api, 'from': from, 'days': days}, options: options)));

  /// Comprar días de destacado (genera QR)
  ///
  /// `POST /featured/placements` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `FeaturedPurchaseResponseDto`.
  Future<FeaturedPurchaseResponseDto> create(CreatePlacementDto body, {Options? options}) async => FeaturedPurchaseResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.featuredCreate, data: body.toJson(), options: options)));

  /// Mis destacados
  ///
  /// `GET /featured/placements/mine` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `FeaturedPlacementEntity[]`.
  Future<List<FeaturedPlacementEntity>> mine({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.featuredMine, options: options))) FeaturedPlacementEntity.fromJson(e)];
}
