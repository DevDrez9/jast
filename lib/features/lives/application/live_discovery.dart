import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/config/app_env.dart';
import '../../../core/mock/fixtures/live_programming_fixtures.dart';
import '../../../core/network/api/live_programming_api.dart';
import '../../../core/network/api/lives_api.dart';
import '../../../core/network/dto/live_programming.dart';
import '../../../core/network/dto/lives.dart';
import '../../catalog/presentation/models/catalog_mock_data.dart';
import 'live_programming.dart';
import 'seller_live_mock.dart';
import 'lives_providers.dart';

final demoFollowProvider = StateProvider<Map<String, FollowStatusDto>>((ref) {
  ref.watch(authProvider);
  return {};
});

final followStatusProvider = FutureProvider.autoDispose.family<FollowStatusDto, String>((ref, id) {
  ref.watch(sessionScopeProvider);
  if (ref.watch(authProvider) is! AuthAuthenticated) {
    return const FollowStatusDto(false, 0);
  }
  if (AppEnv.useMock) {
    return ref.watch(demoFollowProvider)[id] ??
        FollowStatusDto.fromJson(LiveProgrammingFixtures.follow);
  }
  return ref.watch(liveProgrammingApiProvider).followStatus(id);
});

final followUpdatesProvider = StateProvider<Map<String, ({FollowStatusDto status, bool pending})>>((ref) {
  ref.watch(authProvider);
  return {};
});

final followMutationProvider = Provider<Future<FollowStatusDto> Function(String, FollowStatusDto)>((ref) {
  return (id, next) async {
    if (AppEnv.useApi) return ref.read(liveProgrammingApiProvider).follow(id, next.isFollowing);
    final demo = ref.read(demoFollowProvider.notifier);
    demo.state = {...demo.state, id: next};
    return next;
  };
});

final followingStoresProvider = FutureProvider.autoDispose<List<LiveStoreDto>>((ref) {
  ref.watch(sessionScopeProvider);
  if (ref.watch(authProvider) is! AuthAuthenticated) return const [];
  if (AppEnv.useMock) {
    return [
      for (final entry in ref.watch(demoFollowProvider).entries)
        if (entry.value.isFollowing)
          LiveStoreDto.fromJson({...LiveProgrammingFixtures.store, 'id': entry.key,
            'followersCount': entry.value.followersCount}),
    ];
  }
  return ref.watch(liveProgrammingApiProvider).following();
});

typedef LiveSections = ({List<LiveDto> now, List<LiveDto> upcoming});
typedef LiveScope = ({bool following, String? storeId});

final liveSectionsProvider = FutureProvider.autoDispose.family<LiveSections, LiveScope>((ref, scope) async {
  ref.watch(sessionScopeProvider);
  if (scope.following && ref.watch(authProvider) is! AuthAuthenticated) {
    return (now: const <LiveDto>[], upcoming: const <LiveDto>[]);
  }
  if (AppEnv.useMock) {
    final followed = scope.following ? ref.watch(demoFollowProvider) : null;
    bool includes(String id) =>
        (scope.storeId == null || scope.storeId == id) &&
        (!scope.following || followed?[id]?.isFollowing == true);
    ref.watch(myLivesProvider);
    final demo = ref.watch(sellerLiveMockProvider);
    final feed = demo.liveFeed;
    return (
      now: <LiveDto>[for (final live in feed) if (includes(live.store.id)) live],
      upcoming: <LiveDto>[
        for (final live in demo.mine)
          if (live.status == 'SCHEDULED' && live.scheduledAt != null && includes(live.store.id)) live,
        for (final id in {scope.storeId ?? LiveProgrammingFixtures.store['id']! as String, ...?followed?.keys})
          if (includes(id)) LiveDto.fromJson(LiveProgrammingFixtures.scheduled(id)),
      ],
    );
  }

  final storeId = scope.storeId;
  final programming = ref.watch(liveProgrammingApiProvider);
  final lives = ref.watch(livesApiProvider);
  Future<LiveListDto> load(String status) => storeId != null
      ? programming.storeLives(storeId, status)
      : lives.list(query: ListLivesQueryDto(status: status, scope: scope.following ? 'following' : 'all'));
  final result = await Future.wait([load('LIVE'), load('SCHEDULED')]);
  return (now: result[0].data, upcoming: result[1].data);
});

final recommendedLiveCardsProvider = FutureProvider.autoDispose.family<List<LiveDto>, String>((ref, term) async {
  ref.watch(sessionScopeProvider);
  final lives = AppEnv.useMock
      ? [
          for (final live in ref.watch(sellerLiveMockProvider).liveFeed.take(3))
            LiveDto.fromJson({...live.toJson(), 'reason': LiveProgrammingFixtures.recommendation['reason']}),
        ]
      : (await ref.watch(livesApiProvider).recommended(
          query: RecommendedLivesQueryDto(section: 'live', interests: term),
        )).data;
  final words = term.toLowerCase().split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  return lives.where((live) {
    if (live.status != 'LIVE') return false;
    final searchable = [live.title, live.description, live.category?.name, ...live.tags]
        .whereType<String>().join(' ').toLowerCase();
    return words.every(searchable.contains);
  }).toList();
});

final storeLiveSchedulesProvider = FutureProvider.autoDispose.family<List<LiveScheduleDto>, String>((ref, id) {
  if (AppEnv.useApi) return ref.watch(liveProgrammingApiProvider).schedules(storeId: id);
  if (id == CatalogMockData.currentSellerId) {
    return ref.watch(sellerSchedulesProvider.future).then(
      (items) => items.where((item) => item.isActive).toList(),
    );
  }
  return [LiveScheduleDto.fromJson(LiveProgrammingFixtures.schedule(id))];
});

final liveReminderUpdatesProvider = StateProvider<Map<String, ({bool value, bool pending})>>((ref) {
  ref.watch(authProvider);
  return {};
});
