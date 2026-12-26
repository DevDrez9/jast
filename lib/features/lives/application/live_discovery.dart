import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/config/app_env.dart';
import '../../../core/mock/fixtures/live_programming_fixtures.dart';
import '../../../core/network/api/live_programming_api.dart';
import '../../../core/network/api/lives_api.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dto/live_programming.dart';
import '../../../core/network/dto/lives.dart';
import '../../../core/network/json_utils.dart';
import '../../../core/widgets/user_block_actions.dart';
import '../../catalog/presentation/models/catalog_mock_data.dart';
import 'live_programming.dart';
import 'seller_live_mock.dart';
import 'lives_providers.dart';

String followerLabel(int count) => count == 1 ? '1 seguidor' : '$count seguidores';

typedef FollowUpdate = ({FollowStatusDto status, bool pending});

final personFollowUpdatesProvider = StateNotifierProvider<
    StateController<Map<String, FollowUpdate>>, Map<String, FollowUpdate>>((ref) {
  ref.watch(authProvider);
  final updates = StateController<Map<String, FollowUpdate>>({});
  ref.listen(localUserBlocksProvider, (previous, blocked) {
    final next = {...updates.state};
    for (final id in blocked.difference(previous ?? const <String>{})) {
      final status = next[id]?.status;
      next[id] = (
        status: status == null
            ? const FollowStatusDto(false, null)
            : status.isFollowing ? status.toggled() : status,
        pending: false,
      );
    }
    updates.state = next;
  });
  return updates;
});

final personFollowMutationProvider = Provider<Future<FollowStatusDto> Function(String, FollowStatusDto)>((ref) {
  return (id, next) async {
    if (AppEnv.useMock) return next;
    final result = await ref.read(apiClientProvider).send(
      ApiEndpoints.userFollow(id, next.isFollowing),
    );
    return FollowStatusDto.fromJson(asJson(result));
  };
});

final demoFollowProvider = StateProvider<Map<String, FollowStatusDto>>((ref) {
  ref.watch(authProvider);
  return {
    LiveProgrammingFixtures.followedStoreId:
        FollowStatusDto.fromJson(LiveProgrammingFixtures.followedStore),
  };
});

final followStatusProvider = FutureProvider.autoDispose.family<FollowStatusDto, String>((ref, id) {
  ref.watch(sessionScopeProvider);
  if (ref.watch(authProvider) is! AuthAuthenticated) {
    return const FollowStatusDto(false, null);
  }
  if (AppEnv.useMock) {
    if (id == CatalogMockData.currentSellerId) {
      return FollowStatusDto(false, LiveProgrammingFixtures.followers['total'] as int);
    }
    return ref.watch(demoFollowProvider)[id] ??
        FollowStatusDto.fromJson(LiveProgrammingFixtures.follow);
  }
  final api = ref.watch(liveProgrammingApiProvider);
  final previous = ref.read(followUpdatesProvider)[id];
  return api.followStatus(id).then((fresh) {
    // Una lectura anterior a una mutación no debe sobrescribirla.
    if (ref.mounted && previous != null && !previous.pending) {
      final updates = ref.read(followUpdatesProvider.notifier);
      if (updates.state[id] == previous) {
        updates.state = {...updates.state, id: (status: fresh, pending: false)};
      }
    }
    return fresh;
  });
});

final followUpdatesProvider = StateProvider<Map<String, FollowUpdate>>((ref) {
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
          LiveStoreDto.fromJson({...LiveProgrammingFixtures.storeFor(entry.key),
            'followersCount': entry.value.followersCount}),
    ];
  }
  return ref.watch(liveProgrammingApiProvider).following();
});

final followingLivesProvider = FutureProvider.autoDispose<List<LiveDto>>((ref) async {
  ref.watch(sessionScopeProvider);
  if (ref.watch(authProvider) is! AuthAuthenticated) return const [];
  if (AppEnv.useMock) {
    ref.watch(myLivesProvider);
    final followed = ref.watch(demoFollowProvider);
    return ref.watch(sellerLiveMockProvider).liveFeed
        .where((live) => followed[live.store.id]?.isFollowing == true)
        .toList();
  }
  final result = await ref.watch(livesApiProvider).list(
    query: const ListLivesQueryDto(scope: 'following', status: 'LIVE'),
  );
  return result.data.where((live) => live.status == 'LIVE').toList();
});

final storeLiveNowProvider = FutureProvider.autoDispose.family<List<LiveDto>, String>((ref, id) async {
  ref.watch(sessionScopeProvider);
  if (AppEnv.useMock) {
    ref.watch(myLivesProvider);
    return ref.watch(sellerLiveMockProvider).liveFeed
        .where((live) => live.store.id == id)
        .toList();
  }
  final result = await ref.watch(liveProgrammingApiProvider).storeLives(id, 'LIVE');
  return result.data.where((live) => live.status == 'LIVE').toList();
});

final storeUpcomingLivesProvider = FutureProvider.autoDispose.family<List<LiveDto>, String>((ref, id) async {
  ref.watch(sessionScopeProvider);
  final List<LiveDto> items;
  if (AppEnv.useMock) {
    ref.watch(myLivesProvider);
    items = [
      ...ref.watch(sellerLiveMockProvider).mine.where((live) => live.store.id == id),
      LiveDto.fromJson(LiveProgrammingFixtures.scheduled(id)),
    ];
  } else {
    items = (await ref.watch(liveProgrammingApiProvider).storeLives(id, 'SCHEDULED')).data;
  }
  return items.where((live) => live.status == 'SCHEDULED' && live.scheduledAt != null).toList()
    ..sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));
});

final recommendedLiveCardsProvider = FutureProvider.autoDispose.family<List<LiveDto>, String>((ref, term) async {
  ref.watch(sessionScopeProvider);
  if (term.isEmpty) {
    final feed = await ref.watch(livesFeedProvider.future);
    return feed.where((live) => live.status == 'LIVE').take(10).toList();
  }
  if (AppEnv.useMock) ref.watch(myLivesProvider);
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
