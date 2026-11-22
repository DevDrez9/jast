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

final offersApiProvider = Provider<OffersApi>((ref) => OffersApi(ref.watch(apiClientProvider)));

/// Offers — offers.
class OffersApi {
  OffersApi(this._api);
  final ApiClient _api;

  /// Crear oferta sobre mi producto
  ///
  /// `POST /offers` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `OfferEntity`.
  Future<OfferEntity> createOffer(CreateOfferDto body, {Options? options}) async => OfferEntity.fromJson(asJson(await _api.send(ApiEndpoints.offersCreateOffer, data: body.toJson(), options: options)));

  /// Oferta activa de un producto
  ///
  /// `GET /offers/product/{id}` — acceso: público (sin token).
  /// Respuesta: `OfferEntity`.
  Future<OfferEntity> getActiveOffer(String id, {Options? options}) async => OfferEntity.fromJson(asJson(await _api.send(ApiEndpoints.offersGetActiveOffer(id), options: options)));

  /// Listar mis ofertas (todas, cualquier estado)
  ///
  /// `GET /offers/mine` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `OfferEntity[]`.
  Future<List<OfferEntity>> getMyOffers({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.offersGetMyOffers, options: options))) OfferEntity.fromJson(e)];

  /// Cancelar mi oferta
  ///
  /// `PATCH /offers/{id}/cancel` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `OfferEntity`.
  Future<OfferEntity> cancelOffer(String id, {Options? options}) async => OfferEntity.fromJson(asJson(await _api.send(ApiEndpoints.offersCancelOffer(id), options: options)));
}
