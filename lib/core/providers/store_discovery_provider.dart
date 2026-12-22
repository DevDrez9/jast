import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../mock/fixtures/store_discovery_fixtures.dart';
import '../network/api/store_discovery_api.dart';
import '../network/dto/store_discovery.dart';
import 'store_provider.dart';

typedef FetchStoreWallPage =
    Future<StoreWallPageDto> Function({
      required int cursor,
      required int limit,
    });

typedef StoreWallFilter = ({String city, BolivianDepartment? department});

final storeWallPageFetcherProvider = Provider<FetchStoreWallPage>((ref) {
  if (AppEnv.useMock) {
    return ({required cursor, required limit}) async =>
        StoreDiscoveryFixtures.wall(cursor: cursor, limit: limit);
  }
  return ref.watch(storeDiscoveryApiProvider).wall;
});

final homeStoreWallProvider =
    FutureProvider.autoDispose<List<StoreWallItemDto>>((ref) async {
      final page = await ref.watch(storeWallPageFetcherProvider)(
        cursor: 0,
        limit: 10,
      );
      return page.items.take(10).toList();
    }, retry: (count, _) => count < 3 ? Duration(seconds: 2 << count) : null);

final storeMapProvider = FutureProvider.autoDispose
    .family<StoreMapDto, StoreMapBounds>((ref, bounds) async {
      if (AppEnv.useMock) {
        final settings = ref.watch(
          storeProfileProvider.select((state) => state.mapSettings),
        );
        return StoreDiscoveryFixtures.map(bounds, settings);
      }
      return ref.watch(storeDiscoveryApiProvider).map(bounds);
    }, retry: (_, _) => null);

final storeWallProvider = StateNotifierProvider.autoDispose
    .family<StoreWallController, StoreWallState, StoreWallFilter?>(
      (ref, filter) =>
          StoreWallController(ref.watch(storeWallPageFetcherProvider), filter),
    );

class StoreWallState {
  const StoreWallState({
    this.items = const [],
    this.nextCursor,
    this.loading = false,
    this.error,
  });

  final List<StoreWallItemDto> items;
  final int? nextCursor;
  final bool loading;
  final Object? error;
}

class StoreWallController extends StateNotifier<StoreWallState> {
  StoreWallController(this._fetch, this._filter)
    : super(const StoreWallState()) {
    unawaited(refresh());
  }

  final FetchStoreWallPage _fetch;
  final StoreWallFilter? _filter;
  int _generation = 0;

  Future<void> refresh() => _load(cursor: 0, replace: true);

  Future<void> loadMore({bool retry = false}) async {
    final cursor = state.nextCursor;
    if (state.loading || cursor == null || (state.error != null && !retry)) {
      return;
    }
    await _load(cursor: cursor, replace: cursor == 0);
  }

  Future<void> _load({required int cursor, required bool replace}) async {
    final generation = ++_generation;
    final previous = state;
    state = StoreWallState(
      items: previous.items,
      nextCursor: previous.nextCursor,
      loading: true,
    );
    final items = <StoreWallItemDto>[if (!replace) ...previous.items];
    final seen = {for (final item in items) item.id};
    final initialLength = items.length;
    int? next = cursor;

    try {
      do {
        final current = next!;
        final page = await _fetch(cursor: current, limit: 20);
        if (!mounted || generation != _generation) return;
        for (final item in page.items) {
          if (_matches(item) && seen.add(item.id)) items.add(item);
        }
        final candidate = page.nextCursor;
        next = candidate != null && candidate > current ? candidate : null;
      } while (items.length == initialLength && next != null);

      state = StoreWallState(items: List.unmodifiable(items), nextCursor: next);
    } catch (error) {
      if (!mounted || generation != _generation) return;
      state = StoreWallState(
        items: previous.items,
        nextCursor: replace ? 0 : cursor,
        error: error,
      );
    }
  }

  bool _matches(StoreWallItemDto item) {
    final filter = _filter;
    return filter == null ||
        ((filter.department == null || filter.department == item.department) &&
            normalizeStoreName(filter.city) ==
                normalizeStoreName(item.city ?? ''));
  }
}
