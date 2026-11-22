// API manual de administración de lives. Lives no está en el OpenAPI.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/lives.dart';
import '../json_utils.dart';

final adminLivesApiProvider = Provider<AdminLivesApi>(
  (ref) => AdminLivesApi(ref.watch(apiClientProvider)),
);

class AdminLivesApi {
  AdminLivesApi(this._api);

  final ApiClient _api;

  /// `GET /admin/lives` — requiere sesión y rol ADMIN.
  Future<LiveListDto> list({
    ListLivesQueryDto? query,
    Options? options,
  }) async => LiveListDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.adminLivesList,
        query: query?.toJson(),
        options: options,
      ),
    ),
  );

  /// `POST /admin/lives/:id/end` — requiere sesión y rol ADMIN.
  Future<LiveDetailDto> end(
    String id, {
    EndLiveDto body = const EndLiveDto(),
    Options? options,
  }) async => LiveDetailDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.adminLivesEnd(id),
        data: body.toJson(),
        options: options,
      ),
    ),
  );

  /// `GET /admin/lives/gifts` — requiere sesión y rol ADMIN.
  Future<GiftsCatalogDto> giftTypes({Options? options}) async =>
      GiftsCatalogDto.fromJson(
        asJson(
          await _api.send(ApiEndpoints.adminLivesGiftTypes, options: options),
        ),
      );

  /// `POST /admin/lives/gifts` — requiere sesión y rol ADMIN.
  Future<GiftTypeDto> createGift(
    UpsertGiftTypeDto body, {
    Options? options,
  }) async => GiftTypeDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.adminLivesCreateGift,
        data: body.toJson(),
        options: options,
      ),
    ),
  );

  /// `PATCH /admin/lives/gifts/:id` — requiere sesión y rol ADMIN.
  Future<GiftTypeDto> updateGift(
    String id,
    UpdateGiftTypeDto body, {
    Options? options,
  }) async => GiftTypeDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.adminLivesUpdateGift(id),
        data: body.toJson(),
        options: options,
      ),
    ),
  );

  /// `DELETE /admin/lives/gifts/:id` — requiere sesión y rol ADMIN.
  Future<LiveMessageDto> deleteGift(String id, {Options? options}) async =>
      LiveMessageDto.fromJson(
        asJson(
          await _api.send(
            ApiEndpoints.adminLivesDeleteGift(id),
            options: options,
          ),
        ),
      );

  /// `PUT /admin/lives/coin-value` — requiere sesión y rol ADMIN.
  Future<CoinValueDto> coinValue(CoinValueDto body, {Options? options}) async =>
      CoinValueDto.fromJson(
        asJson(
          await _api.send(
            ApiEndpoints.adminLivesCoinValue,
            data: body.toJson(),
            options: options,
          ),
        ),
      );

  /// `GET /admin/lives/coin-packages` — requiere sesión y rol ADMIN.
  Future<List<CoinPackageDto>> packages({Options? options}) async => asJsonList(
    await _api.send(ApiEndpoints.adminLivesPackages, options: options),
  ).map(CoinPackageDto.fromJson).toList();

  /// `POST /admin/lives/coin-packages` — requiere sesión y rol ADMIN.
  Future<CoinPackageDto> createPackage(
    UpsertCoinPackageDto body, {
    Options? options,
  }) async => CoinPackageDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.adminLivesCreatePackage,
        data: body.toJson(),
        options: options,
      ),
    ),
  );

  /// `PATCH /admin/lives/coin-packages/:id` — requiere sesión y rol ADMIN.
  Future<CoinPackageDto> updatePackage(
    String id,
    UpdateCoinPackageDto body, {
    Options? options,
  }) async => CoinPackageDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.adminLivesUpdatePackage(id),
        data: body.toJson(),
        options: options,
      ),
    ),
  );

  /// `DELETE /admin/lives/coin-packages/:id` — requiere sesión y rol ADMIN.
  Future<LiveMessageDto> deletePackage(String id, {Options? options}) async =>
      LiveMessageDto.fromJson(
        asJson(
          await _api.send(
            ApiEndpoints.adminLivesDeletePackage(id),
            options: options,
          ),
        ),
      );

  /// `POST /admin/lives/coins/adjust` — requiere sesión y rol ADMIN.
  Future<AdjustCoinsResponseDto> adjust(
    AdjustCoinsDto body, {
    Options? options,
  }) async => AdjustCoinsResponseDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.adminLivesAdjust,
        data: body.toJson(),
        options: options,
      ),
    ),
  );

  /// `GET /admin/lives/gift-payouts` — requiere sesión y rol ADMIN.
  Future<GiftPayoutsDto> giftPayouts({
    GiftPayoutsQueryDto? query,
    Options? options,
  }) async => GiftPayoutsDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.adminLivesGiftPayouts,
        query: query?.toJson(),
        options: options,
      ),
    ),
  );

  /// `POST /admin/lives/gift-payouts/:id/retry` — requiere sesión y rol ADMIN.
  Future<RetryGiftPayoutDto> retryPayout(String id, {Options? options}) async =>
      RetryGiftPayoutDto.fromJson(
        asJson(
          await _api.send(
            ApiEndpoints.adminLivesRetryPayout(id),
            options: options,
          ),
        ),
      );
}
