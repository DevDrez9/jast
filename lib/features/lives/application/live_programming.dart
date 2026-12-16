import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/config/app_env.dart';
import '../../../core/config/app_features.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/mock/fixtures/live_programming_fixtures.dart';
import '../../../core/network/api/live_programming_api.dart';
import '../../../core/network/api/lives_api.dart';
import '../../../core/network/api/stores_api.dart';
import '../../../core/network/dto/live_programming.dart';
import '../../../core/network/dto/lives.dart';
import '../../../core/network/json_utils.dart';
import '../../../core/v4/v4_providers.dart';
import '../../catalog/presentation/models/catalog_mock_data.dart';
import 'seller_live_mock.dart';

final _rejectedEligibilityProvider = StateProvider<LiveFollowerRequirementDto?>((ref) {
  ref.watch(sessionScopeProvider);
  return null;
});

final sellerLiveEligibilityProvider = FutureProvider.autoDispose<LiveFollowerRequirementDto>((ref) async {
  ref.watch(sessionScopeProvider);
  final rejected = ref.watch(_rejectedEligibilityProvider);
  if (rejected != null) return rejected;
  if (AppEnv.useApi) {
    try {
      return await ref.watch(livesApiProvider).eligibility();
    } on AppException catch (error) {
      if (error.statusCode != 404 || !ref.mounted) rethrow;
    }
  }
  final config = ref.watch(appConfigProvider.future);
  final canSell = AppEnv.useMock
      ? Future.value(true)
      : ref.watch(mySubscriptionProvider.future).then((mine) => mine.terms.canSell);
  final storesApi = AppEnv.useApi ? ref.watch(storesApiProvider) : null;
  final followApi = AppEnv.useApi ? ref.watch(liveProgrammingApiProvider) : null;
  final (settings, sellingAllowed) = await (config, canSell).wait;
  // Una tienda pausada ya no tiene un perfil público para consultar sus seguidores.
  if (!sellingAllowed) {
    return LiveFollowerRequirementDto.fromJson({'canSell': false});
  }
  final followersCount = storesApi == null
      ? asInt(LiveProgrammingFixtures.store['followersCount'])
      : (await storesApi.getPublicStore(CatalogMockData.currentSellerId)).followersCount ??
          (await followApi!.followStatus(CatalogMockData.currentSellerId)).followersCount;
  return LiveFollowerRequirementDto.fromJson({
    'followersCount': followersCount,
    'required': settings.liveMinFollowers,
    'canSell': sellingAllowed,
  });
});

final captureLiveEligibilityProvider = Provider<bool Function(Object)>((ref) {
  return (error) {
    if (error is! AppException || error.statusCode != 403 || error.errorDetails is! Map) return false;
    final data = asJson(error.errorDetails);
    final needsPlan = error.code == 'SUBSCRIPTION_REQUIRED';
    final hasFollowerCounts = data['followersCount'] is num && data['required'] is num;
    if (!needsPlan && !hasFollowerCounts) return false;
    ref.read(_rejectedEligibilityProvider.notifier).state =
        LiveFollowerRequirementDto.fromJson({
          ...data,
          if (needsPlan) 'canSell': asBool(data['canSell'], false),
        });
    return true;
  };
});

final resetLiveEligibilityProvider = Provider<void Function()>((ref) => () {
  ref.read(_rejectedEligibilityProvider.notifier).state = null;
  ref.invalidate(mySubscriptionProvider);
  ref.invalidate(sellerLiveEligibilityProvider);
});

final _demoSchedules = StateProvider<Map<String, Json>>((ref) {
  ref.watch(sessionScopeProvider);
  final id = CatalogMockData.currentSellerId;
  return {'schedule-$id': LiveProgrammingFixtures.schedule(id)};
});

final sellerSchedulesProvider = FutureProvider.autoDispose<List<LiveScheduleDto>>((ref) {
  ref.watch(sessionScopeProvider);
  return AppEnv.useMock
      ? ref.watch(_demoSchedules).values.map(LiveScheduleDto.fromJson).toList()
      : ref.watch(liveProgrammingApiProvider).schedules();
});

final saveLiveScheduleProvider = Provider<Future<void> Function(Json, {String? id})>((ref) {
  return (data, {id}) async {
    if (AppEnv.useMock) {
      final demo = ref.read(_demoSchedules.notifier);
      final key = id ?? 'schedule-${DateTime.now().microsecondsSinceEpoch}';
      demo.state = {
        ...demo.state,
        key: {'id': key, 'isActive': true, ...?demo.state[key], ...data},
      };
    } else {
      await ref.read(liveProgrammingApiProvider).saveSchedule(data, id: id);
    }
    if (ref.mounted) ref.invalidate(sellerSchedulesProvider);
  };
});

final deleteLiveScheduleProvider = Provider<Future<void> Function(String)>((ref) {
  return (id) async {
    if (AppEnv.useMock) {
      final demo = ref.read(_demoSchedules.notifier);
      demo.state = {...demo.state}..remove(id);
    } else {
      await ref.read(liveProgrammingApiProvider).deleteSchedule(id);
    }
    if (ref.mounted) ref.invalidate(sellerSchedulesProvider);
  };
});

final cancelScheduledLiveProvider = Provider<Future<void> Function(String)>((ref) {
  return (id) async {
    if (AppEnv.useMock) {
      final demo = ref.read(sellerLiveMockProvider);
      final live = demo.detail(id);
      demo.save(LiveDetailDto.fromJson({...live.toJson(), 'status': 'CANCELLED'}));
    } else {
      await ref.read(liveProgrammingApiProvider).cancel(id);
    }
  };
});
