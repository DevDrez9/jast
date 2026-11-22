import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_provider.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/mock/mock_seeds.dart';
import '../../../core/mock/fixtures/live_programming_fixtures.dart';
import '../../../core/network/dto/lives.dart';
import '../domain/live_room_event.dart';

final sellerLiveMockProvider = Provider<SellerLiveMock>((ref) {
  ref.watch(
    authProvider.select(
      (auth) => auth is AuthAuthenticated ? auth.email : null,
    ),
  );
  return SellerLiveMock();
});

class SellerLiveMock {
  final _changed = <String, LiveDetailDto>{};
  int _nextId = 0;
  final _gifts = <String, List<LiveGift>>{};

  void recordGift(String liveId, LiveGift gift) =>
      _gifts.putIfAbsent(liveId, () => []).add(gift);

  GiftSummaryDto summary(String liveId) {
    final gifts = _gifts[liveId] ?? const [];
    final types = MockSeeds.liveGifts.data;
    final senders = <String, GiftSummarySenderDto>{};
    var coins = 0;
    var amount = 0.0;
    for (final gift in gifts) {
      coins += gift.coinsTotal;
      final type = types.where((type) => type.id == gift.typeId).firstOrNull;
      if (type != null) {
        amount +=
            (type.sellerBs ??
                gift.coinsTotal /
                    gift.quantity *
                    MockSeeds.liveGifts.coinValueBs *
                    (1 - (type.platformPercentage ?? 0) / 100)) *
            gift.quantity;
      }
      final key = gift.userId.isEmpty ? gift.senderName : gift.userId;
      senders[key] = GiftSummarySenderDto(
        userId: gift.userId,
        displayName: gift.senderName,
        avatarUrl: gift.avatarUrl,
        coins: (senders[key]?.coins ?? 0) + gift.coinsTotal,
      );
    }
    final fixture =
        !_changed.containsKey(liveId) && (detail(liveId).giftsCoins ?? 0) > 0
        ? MockSeeds.liveGiftSummary
        : null;
    final top = [...senders.values]..sort((a, b) => b.coins.compareTo(a.coins));
    return GiftSummaryDto(
      gifts: gifts.length + (fixture?.gifts ?? 0),
      coins: coins + (fixture?.coins ?? 0),
      sellerAmount: amount + (fixture?.sellerAmount ?? 0),
      topSenders: [...top, ...?fixture?.topSenders].take(10).toList(),
    );
  }

  String newId() => 'live-tienda-${++_nextId}';

  Iterable<LiveDetailDto> get mine => [
    ..._changed.values,
    ...MockSeeds.lives.where(
      (live) => MockSeeds.ownsLive(live) && !_changed.containsKey(live.id),
    ),
  ];

  Iterable<LiveDetailDto> get liveFeed => [
    ...mine,
    ...MockSeeds.lives.where((live) => !MockSeeds.ownsLive(live)),
  ].where((live) => live.status == 'LIVE');

  LiveDetailDto detail(String id) =>
      _changed[id] ?? (id.startsWith('scheduled-')
          ? LiveDetailDto.fromJson(LiveProgrammingFixtures.scheduled(id.substring('scheduled-'.length)))
          : MockSeeds.lives.firstWhere((live) => live.id == id));

  void save(LiveDetailDto live) => _changed[live.id] = live;

  bool owns(LiveDetailDto live) =>
      _changed.containsKey(live.id) || MockSeeds.ownsLive(live);
}
