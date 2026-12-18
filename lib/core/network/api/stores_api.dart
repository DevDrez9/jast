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

final storesApiProvider = Provider<StoresApi>((ref) => StoresApi(ref.watch(apiClientProvider)));

/// Stores — stores.
class StoresApi {
  StoresApi(this._api);
  final ApiClient _api;

  Future<({List<TopRatedStoreDto> data, String? nextCursor})> searchStores({
    required String q,
    String? categoryId,
    int? limit,
    String? cursor,
  }) async {
    final page = asJson(await _api.send(ApiEndpoints.storesSearchStores, query: {
      'q': q,
      if (categoryId != null) 'categoryId': categoryId,
      if (limit != null) 'limit': limit,
      if (cursor != null) 'cursor': cursor,
    }));
    return (
      data: asJsonList(page['data']).map(TopRatedStoreDto.fromJson).toList(),
      nextCursor: asStringOrNull(page['nextCursor']),
    );
  }

  /// Ingresos y ganancia real de mi tienda (solo el dueño)
  ///
  /// `GET /stores/me/earnings` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `EarningsResponseDto`.
  Future<EarningsResponseDto> getEarnings({String? from, String? to, String? groupBy, Options? options}) async => EarningsResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.storesGetEarnings, query: {'from': from, 'to': to, 'groupBy': groupBy}, options: options)));

  /// Ranking de tiendas mejor calificadas (por ciudad o nacional)
  ///
  /// `GET /stores/top-rated` — acceso: público (sin token).
  /// Respuesta: `TopRatedStoreDto[]`.
  Future<List<TopRatedStoreDto>> getTopRatedStores({String? city, BolivianDepartment? department, int? limit, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.storesGetTopRatedStores, query: {'city': city, 'department': department?.api, 'limit': limit}, options: options))) TopRatedStoreDto.fromJson(e)];

  /// Configurar / actualizar mi cuenta bancaria
  ///
  /// `PATCH /stores/bank-details` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `BankDetailsUpdatedDto`.
  Future<BankDetailsUpdatedDto> updateBankDetails(UpdateBankDetailsDto body, {Options? options}) async => BankDetailsUpdatedDto.fromJson(asJson(await _api.send(ApiEndpoints.storesUpdateBankDetails, data: body.toJson(), options: options)));

  /// Ver mi cuenta bancaria (enmascarada)
  ///
  /// `GET /stores/bank-details` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `BankDetailsMaskedDto`.
  Future<BankDetailsMaskedDto> getBankDetails({Options? options}) async => BankDetailsMaskedDto.fromJson(asJson(await _api.send(ApiEndpoints.storesGetBankDetails, options: options)));

  /// Planes de suscripción disponibles (alias de GET /plans)
  ///
  /// `GET /stores/subscription/plans` — acceso: público (sin token).
  /// Respuesta: `PublicSubscriptionPlanDto[]`.
  Future<List<PublicSubscriptionPlanDto>> getSubscriptionPlans({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.storesGetSubscriptionPlans, options: options))) PublicSubscriptionPlanDto.fromJson(e)];

  /// Editar el perfil público de mi tienda
  ///
  /// `PATCH /stores/profile` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `StoreProfileDto`.
  Future<StoreProfileDto> updateStoreProfile(UpdateStoreProfileDto body, {Options? options}) async => StoreProfileDto.fromJson(asJson(await _api.send(ApiEndpoints.storesUpdateStoreProfile, data: body.toJson(), options: options)));

  /// Catálogo de una tienda por fecha de publicación
  ///
  /// `GET /stores/{sellerId}/catalog` — acceso: público (sin token).
  /// Respuesta: `StoreCatalogResponseDto`.
  Future<StoreCatalogResponseDto> getCatalog(String sellerId, {String? cursor, int? limit, String? groupBy, Options? options}) async => StoreCatalogResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.storesGetCatalog(sellerId), query: {'cursor': cursor, 'limit': limit, 'groupBy': groupBy}, options: options)));

  /// Perfil público de una tienda
  ///
  /// `GET /stores/{sellerId}` — acceso: público (sin token).
  /// Respuesta: `PublicStoreDto`.
  Future<PublicStoreDto> getPublicStore(String sellerId, {Options? options}) async => PublicStoreDto.fromJson(asJson(await _api.send(ApiEndpoints.storesGetPublicStore(sellerId), options: options)));
}
