// API manual de lives. Lives no está en el OpenAPI.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/live_programming.dart';
import '../dto/lives.dart';
import '../json_utils.dart';

final livesApiProvider = Provider<LivesApi>(
  (ref) => LivesApi(ref.watch(apiClientProvider)),
);

class LivesApi {
  LivesApi(this._api);

  final ApiClient _api;

  Future<Json> participant(String liveId, String userId) async {
    final data = asJson(await _api.get('/lives/${Uri.encodeComponent(liveId)}/users/${Uri.encodeComponent(userId)}'));
    if (data['userId'] != userId) throw const FormatException('Perfil no disponible');
    return data;
  }

  Future<List<String>> blockedWords() async {
    final json = asJson(await _api.send(ApiEndpoints.getLiveWords));
    final words = json['words'];
    return words is List ? words.whereType<String>().toList() : [];
  }

  Future<void> saveBlockedWords(List<String> words) async {
    await _api.send(ApiEndpoints.putLiveWords, data: {'words': words});
  }

  /// `GET /lives` — público.
  Future<LiveListDto> list({
    ListLivesQueryDto? query,
    Options? options,
  }) async => LiveListDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.livesList,
        query: query?.toJson(),
        options: options,
      ),
    ),
  );

  /// `GET /lives/recommended` — público con sesión opcional.
  Future<RecommendedLivesDto> recommended({
    RecommendedLivesQueryDto? query,
    Options? options,
  }) async => RecommendedLivesDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.livesRecommended,
        query: query?.toJson(),
        options: options,
      ),
    ),
  );

  /// `GET /lives/gifts` — público.
  Future<GiftsCatalogDto> giftTypes({Options? options}) async =>
      GiftsCatalogDto.fromJson(
        asJson(await _api.send(ApiEndpoints.livesGiftTypes, options: options)),
      );

  /// `GET /lives/me` — requiere sesión y rol SELLER.
  Future<LiveListDto> mine({
    ListLivesQueryDto? query,
    Options? options,
  }) async => LiveListDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.livesMine,
        query: query?.toJson(),
        options: options,
      ),
    ),
  );

  /// `GET /lives/me/eligibility` — requiere sesión y rol SELLER.
  Future<LiveFollowerRequirementDto> eligibility() async =>
      LiveFollowerRequirementDto.fromJson(
        asJson(await _api.send(ApiEndpoints.livesEligibility)),
      );

  /// `GET /lives/me/earnings` — requiere sesión y rol SELLER.
  Future<LiveEarningsDto> earnings({Options? options}) async =>
      LiveEarningsDto.fromJson(
        asJson(await _api.send(ApiEndpoints.livesEarnings, options: options)),
      );

  /// Solicita un retiro de todo el saldo disponible.
  Future<GiftPayoutDto> withdrawEarnings() async => GiftPayoutDto.fromJson(
    asJson(await _api.send(ApiEndpoints.livesWithdrawEarnings)),
  );

  /// `POST /lives` — requiere sesión y rol SELLER.
  Future<LiveDetailDto> create(CreateLiveDto body, {Options? options}) async =>
      LiveDetailDto.fromJson(
        asJson(
          await _api.send(
            ApiEndpoints.livesCreate,
            data: body.toJson(),
            options: options,
          ),
        ),
      );

  /// `GET /lives/:id` — público con sesión opcional.
  Future<LiveDetailDto> detail(String id, {Options? options}) async {
    final json = asJson(
      await _api.send(ApiEndpoints.livesDetail(id), options: options),
    );
    final products = json['products'];
    // Avoid isolate startup and message copying for ordinary catalogs.
    if (!asBool(json['isOwner']) &&
        json['status'] == 'LIVE' &&
        products is List &&
        products.length >= 200) {
      return compute(LiveDetailDto.fromJson, json);
    }
    return LiveDetailDto.fromJson(json);
  }

  /// `PATCH /lives/:id` — requiere sesión y rol SELLER.
  Future<LiveDetailDto> update(
    String id,
    UpdateLiveDto body, {
    Options? options,
  }) async => LiveDetailDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.livesUpdate(id),
        data: body.toJson(),
        options: options,
      ),
    ),
  );

  /// `PUT /lives/:id/products` — requiere sesión y rol SELLER.
  Future<LiveDetailDto> setCatalog(
    String id,
    SetLiveCatalogDto body, {
    Options? options,
  }) async => LiveDetailDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.livesSetCatalog(id),
        data: body.toJson(),
        options: options,
      ),
    ),
  );

  /// `POST /lives/:id/pin` — requiere sesión y rol SELLER.
  Future<LiveDetailDto> pin(
    String id,
    PinLiveProductDto body, {
    Options? options,
  }) async => LiveDetailDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.livesPin(id),
        data: body.toJson(),
        options: options,
      ),
    ),
  );

  /// `POST /lives/:id/start` — requiere sesión y rol SELLER.
  Future<LiveStartDto> start(String id, {Options? options}) async =>
      LiveStartDto.fromJson(
        asJson(await _api.send(ApiEndpoints.livesStart(id), options: options)),
      );

  /// `POST /lives/:id/end` — requiere sesión y rol SELLER.
  Future<LiveDetailDto> end(
    String id, {
    EndLiveDto body = const EndLiveDto(),
    Options? options,
  }) async => LiveDetailDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.livesEnd(id),
        data: body.toJson(),
        options: options,
      ),
    ),
  );

  /// `POST /lives/:id/moderation` — requiere sesión y rol SELLER.
  Future<LiveOperationDto> moderate(
    String id,
    ModerateLiveDto body, {
    Options? options,
  }) async => LiveOperationDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.livesModerate(id),
        data: body.toJson(),
        options: options,
      ),
    ),
  );

  /// `GET /lives/:id/gifts/summary` — requiere sesión y rol SELLER.
  Future<GiftSummaryDto> giftSummary(String id, {Options? options}) async =>
      GiftSummaryDto.fromJson(
        asJson(
          await _api.send(ApiEndpoints.livesGiftSummary(id), options: options),
        ),
      );

  /// `POST /lives/:id/join` — público con sesión opcional.
  Future<LiveJoinDto> join(String id, {Options? options}) async =>
      LiveJoinDto.fromJson(
        asJson(await _api.send(ApiEndpoints.livesJoin(id), options: options)),
      );

  /// `POST /lives/:id/gifts` — requiere sesión.
  Future<SendGiftResponseDto> sendGift(
    String id,
    SendGiftDto body, {
    Options? options,
  }) async => SendGiftResponseDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.livesSendGift(id),
        data: body.toJson(),
        options: options,
      ),
    ),
  );
}
