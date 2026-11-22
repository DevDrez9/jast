// API manual de monedas. Lives no está en el OpenAPI.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/lives.dart';
import '../json_utils.dart';

final coinsApiProvider = Provider<CoinsApi>(
  (ref) => CoinsApi(ref.watch(apiClientProvider)),
);

class CoinsApi {
  CoinsApi(this._api);

  final ApiClient _api;

  /// `GET /coins/packages` — público.
  Future<List<CoinPackageDto>> packages({Options? options}) async => asJsonList(
    await _api.send(ApiEndpoints.coinsPackages, options: options),
  ).map(CoinPackageDto.fromJson).toList();

  /// `GET /coins/wallet` — requiere sesión.
  Future<CoinWalletDto> wallet({Options? options}) async =>
      CoinWalletDto.fromJson(
        asJson(await _api.send(ApiEndpoints.coinsWallet, options: options)),
      );

  /// `GET /coins/history` — requiere sesión.
  Future<CoinHistoryDto> history({
    CoinHistoryQueryDto? query,
    Options? options,
  }) async => CoinHistoryDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.coinsHistory,
        query: query?.toJson(),
        options: options,
      ),
    ),
  );

  /// `POST /coins/purchase` — requiere sesión.
  Future<CoinPurchaseResponseDto> purchase(
    PurchaseCoinsDto body, {
    Options? options,
  }) async => CoinPurchaseResponseDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.coinsPurchase,
        data: body.toJson(),
        options: options,
      ),
    ),
  );
}
