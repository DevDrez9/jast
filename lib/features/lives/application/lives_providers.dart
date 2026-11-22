import '../../../core/mock/fixtures/lives_fixtures.dart';
import '../../../core/mock/fixtures/live_programming_fixtures.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/providers/store_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/config/app_env.dart';
import '../../../core/mock/mock_seeds.dart';
import '../../../core/network/api/coins_api.dart';
import '../../../core/network/api/lives_api.dart';
import '../../../core/network/dto/lives.dart';
import '../../../core/realtime/realtime_events.dart';
import 'seller_live_mock.dart';

final liveDetailProvider = FutureProvider.autoDispose
    .family<LiveDetailDto, String>((ref, id) async {
      ref.watch(sessionScopeProvider);
      return AppEnv.useMock
          ? ref.watch(sellerLiveMockProvider).detail(id)
          : ref.watch(livesApiProvider).detail(id);
    });

final livesFeedProvider = FutureProvider.autoDispose<List<LiveDto>>((ref) async {
  ref.watch(sessionScopeProvider);
  if (AppEnv.useMock) {
    ref.watch(myLivesProvider);
    return [
      for (final live in ref.watch(sellerLiveMockProvider).liveFeed)
        LiveDto.fromJson({
          ...live.toJson(),
          'reason': LiveProgrammingFixtures.recommendation['reason'],
        }),
    ];
  }

  final api = ref.watch(livesApiProvider);
  final recommended = await api.recommended(
    query: const RecommendedLivesQueryDto(section: 'live', limit: 20),
  );
  final onAir = recommended.data.where((live) => live.status == 'LIVE').toList();
  if (onAir.isNotEmpty) return onAir;

  final all = await api.list(
    query: const ListLivesQueryDto(scope: 'all', status: 'LIVE'),
  );
  return all.data.where((live) => live.status == 'LIVE').toList();
});

final giftsCatalogProvider = FutureProvider.autoDispose<GiftsCatalogDto>(
  (ref) async => AppEnv.useMock
      ? MockSeeds.liveGifts
      : ref.watch(livesApiProvider).giftTypes(),
);

final coinPackagesProvider = FutureProvider.autoDispose<List<CoinPackageDto>>(
  (ref) async => AppEnv.useMock
      ? MockSeeds.coinPackages
      : ref.watch(coinsApiProvider).packages(),
);

final coinHistoryProvider = FutureProvider.autoDispose
    .family<CoinHistoryDto, int>((ref, page) async {
      ref.watch(sessionScopeProvider);
      // El historial demo conserva los movimientos de esta sesión.
      if (AppEnv.useMock) {
        ref.watch(
          coinWalletProvider.select((value) => value.asData?.value.balance),
        );
        return ref.watch(coinWalletProvider.notifier).mockHistory;
      }
      ref.listen(realtimeEventsProvider, (_, next) {
        if (next.asData?.value is CoinBalanceEvent) ref.invalidateSelf();
      });
      return ref
          .watch(coinsApiProvider)
          .history(query: CoinHistoryQueryDto(page: page));
    });

final myLivesProvider = FutureProvider.autoDispose<List<LiveDto>>((ref) async {
  ref.watch(sessionScopeProvider);
  if (AppEnv.useMock) {
    return List.unmodifiable(
      ref.watch(sellerLiveMockProvider).mine.where(_visibleInSellerHistory),
    );
  }
  final api = ref.watch(livesApiProvider);
  final lives = <LiveDto>[];
  var page = 1;
  while (true) {
    final result = await api.mine(
      query: ListLivesQueryDto(page: page, limit: 50),
    );
    lives.addAll(result.data.where(_visibleInSellerHistory));
    if (page >= result.meta.totalPages || result.data.isEmpty) return lives;
    page++;
  }
});

bool _visibleInSellerHistory(LiveDto live) =>
    const {'LIVE', 'ENDED', 'CANCELLED'}.contains(live.status) ||
    (live.status == 'SCHEDULED' && live.scheduledAt != null);

final activeSellerLiveProvider = FutureProvider.autoDispose<LiveDto?>((
  ref,
) async {
  final lives = await ref.watch(myLivesProvider.future);
  return lives.where((live) => live.status == 'LIVE').firstOrNull;
});

final liveEarningsProvider = FutureProvider.autoDispose<LiveEarningsDto>((
  ref,
) async {
  ref.watch(sessionScopeProvider);
  return AppEnv.useMock
      ? ref.watch(_mockLiveEarningsProvider)
      : ref.watch(livesApiProvider).earnings();
});

final _mockLiveEarningsProvider = StateProvider<LiveEarningsDto>((ref) {
  ref.watch(sessionScopeProvider);
  return MockSeeds.liveEarnings;
});

final withdrawLiveEarningsProvider = Provider<Future<GiftPayoutDto> Function()>((ref) {
  return () async {
    if (AppEnv.useApi) {
      final payout = await ref.read(livesApiProvider).withdrawEarnings();
      if (ref.mounted) ref.invalidate(liveEarningsProvider);
      return payout;
    }
    final demo = ref.read(_mockLiveEarningsProvider.notifier);
    final current = demo.state;
    if (current.payouts.any((p) => p.status == 'PENDING' || p.status == 'PROCESSING')) {
      throw ValidationException('Ya tienes un retiro en curso.');
    }
    if (!current.canWithdraw) throw ValidationException('El saldo es menor al m?nimo.');
    if (ref.read(bankDetailsProvider).isEmpty) {
      throw ValidationException('Agrega una cuenta bancaria para retirar.');
    }
    final payout = GiftPayoutDto.fromJson({
      ...LivesFixtures.withdrawal.toJson(),
      'amount': current.available.toString(),
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
    demo.state = LiveEarningsDto.fromJson({
      ...current.toJson(),
      'available': '0',
      'canWithdraw': false,
      'missingBs': current.minimumBs.toString(),
      'payouts': [payout.toJson(), ...current.payouts.map((p) => p.toJson())],
    });
    return payout;
  };
});

final giftSummaryProvider = FutureProvider.autoDispose
    .family<GiftSummaryDto, String>((ref, liveId) async {
      ref.watch(sessionScopeProvider);
      return AppEnv.useMock
          ? ref.watch(sellerLiveMockProvider).summary(liveId)
          : ref.watch(livesApiProvider).giftSummary(liveId);
    });

final coinWalletProvider =
    StateNotifierProvider<CoinWalletController, AsyncValue<CoinWalletDto>>((
      ref,
    ) {
      final session = ref.watch(sessionScopeProvider);
      final wallet = CoinWalletController(
        AppEnv.useApi ? ref.watch(coinsApiProvider) : null,
      );
      if (AppEnv.useApi && session != null) {
        ref.listen(realtimeEventsProvider, (_, next) {
          if (next.asData?.value case final CoinBalanceEvent event) {
            wallet.applyEvent(event);
          }
        });
        wallet.load();
      }
      return wallet;
    });

class CoinWalletController extends StateNotifier<AsyncValue<CoinWalletDto>> {
  CoinWalletController(this._api)
    : super(
        _api == null ? AsyncData(MockSeeds.coinWallet) : const AsyncLoading(),
      );

  final CoinsApi? _api;
  final _mockMovements = <CoinHistoryItemDto>[];
  int _revision = 0;
  int? _lastBalance;
  final _creditedPayments = <String>{};
  bool _sending = false;
  bool get isSending => _sending;

  CoinHistoryDto get mockHistory {
    final items = [..._mockMovements.reversed, ...MockSeeds.coinHistory.data];
    return CoinHistoryDto(
      data: List.unmodifiable(items),
      meta: LivePageMetaDto(
        total: items.length,
        page: 1,
        limit: items.length,
        totalPages: 1,
      ),
    );
  }

  Future<void> load() async {
    final api = _api;
    if (api == null) return;
    final revision = _revision;
    final result = await AsyncValue.guard(api.wallet);
    if (!mounted) return;
    if (result.asData?.value case final CoinWalletDto value) {
      state = AsyncData(
        CoinWalletDto(
          balance: revision == _revision
              ? value.balance
              : _lastBalance ?? value.balance,
          pendingPurchases: List.unmodifiable(
            value.pendingPurchases.where(
              (purchase) => !_creditedPayments.contains(purchase.id),
            ),
          ),
        ),
      );
    } else if (revision == _revision) {
      state = result;
    }
  }

  void applyEvent(CoinBalanceEvent event) {
    final paymentId = event.paymentIntentId;
    if (paymentId != null) _creditedPayments.add(paymentId);
    _setBalance(event.balance);
  }

  void _setBalance(int balance) {
    _revision++;
    _lastBalance = balance;
    state = AsyncData(
      CoinWalletDto(
        balance: balance,
        pendingPurchases: List.unmodifiable(
          (state.asData?.value.pendingPurchases ??
                  const <PendingCoinPurchaseDto>[])
              .where((purchase) => !_creditedPayments.contains(purchase.id)),
        ),
      ),
    );
  }

  Future<void> send(Future<SendGiftResponseDto> Function() request) async {
    if (_sending) throw StateError('Ya se está enviando un regalo');
    _sending = true;
    final revision = _revision;
    try {
      final result = await request();
      if (!mounted) return;
      final balance = result.balance;
      if (balance != null && revision == _revision) {
        _setBalance(balance);
      } else {
        await load();
      }
    } finally {
      _sending = false;
    }
  }

  int creditMock(String id, int coins) {
    final current = state.requireValue.balance;
    if (!_creditedPayments.add(id)) return current;
    final balance = current + coins;
    _mockMovements.add(
      CoinHistoryItemDto(
        id: id,
        type: 'PURCHASE',
        coins: coins,
        balanceAfter: balance,
        createdAt: DateTime.now(),
      ),
    );
    _setBalance(balance);
    return balance;
  }

  bool spendMock(
    LiveDetailDto live,
    GiftTypeDto gift,
    int quantity,
    String id,
  ) {
    final balance = state.requireValue.balance - gift.coins * quantity;
    if (balance < 0) return false;
    _mockMovements.add(
      CoinHistoryItemDto(
        id: id,
        type: 'GIFT_SENT',
        coins: -gift.coins * quantity,
        balanceAfter: balance,
        createdAt: DateTime.now(),
        gift: CoinHistoryGiftDto(
          liveId: live.id,
          liveTitle: live.title,
          name: gift.name,
          imageUrl: gift.imageUrl,
          quantity: quantity,
        ),
      ),
    );
    _setBalance(balance);
    return true;
  }
}
