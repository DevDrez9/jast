import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/mock/fixtures/lives_fixtures.dart';
import 'package:jota_store/core/network/api/admin_lives_api.dart';
import 'package:jota_store/core/network/dto/lives.dart';

final adminLivesDataProvider = Provider<AdminLivesData>(
  (ref) =>
      AdminLivesData(AppEnv.useMock ? null : ref.watch(adminLivesApiProvider)),
);

class AdminLivesData {
  AdminLivesData(this._api);

  final AdminLivesApi? _api;
  late final _lives = {
    for (final live in LivesFixtures.adminLives) live.id: live,
  };
  late final _gifts = {
    for (final gift in LivesFixtures.adminGifts) gift.id: gift,
  };
  late final _packages = {
    for (final package in LivesFixtures.packages) package.id: package,
  };
  late final _payouts = {
    for (final payout in LivesFixtures.adminPayouts) payout.id: payout,
  };
  final _balances = <String, int>{
    LivesFixtures.adminDemoUserId: LivesFixtures.wallet.balance,
  };
  double _coinValue = LivesFixtures.gifts.coinValueBs;
  int _sequence = 0;

  Future<LiveListDto> lives(String status, String search, int page) async {
    if (_api case final api?) {
      return api.list(
        query: ListLivesQueryDto(status: status, q: search, page: page),
      );
    }
    final q = search.toLowerCase();
    final matching = _lives.values
        .where(
          (live) =>
              live.status == status &&
              [
                live.title,
                live.store.storeName,
                ...live.tags,
                ...live.products.map((p) => p.title),
              ].any((text) => text.toLowerCase().contains(q)),
        )
        .toList();
    return LiveListDto(
      data: _page(matching, page),
      meta: _meta(matching.length, page),
    );
  }

  Future<void> end(String id, EndLiveDto body) async {
    if (_api case final api?) {
      await api.end(id, body: body);
      return;
    }
    final live = _lives[id]!;
    _lives[id] = LiveDetailDto.fromJson({
      ...live.toJson(),
      'status': 'ENDED',
      'endedAt': DateTime.now().toUtc().toIso8601String(),
      'viewerCount': 0,
      'endedReason': body.reason ?? 'Terminado por el administrador',
    });
  }

  Future<GiftsCatalogDto> gifts() async {
    if (_api case final api?) return api.giftTypes();
    final gifts = _gifts.values.toList()
      ..sort((a, b) {
        final order = (a.sortOrder ?? 0).compareTo(b.sortOrder ?? 0);
        return order == 0 ? a.coins.compareTo(b.coins) : order;
      });
    return GiftsCatalogDto(coinValueBs: _coinValue, data: gifts);
  }

  Future<void> saveGift(String? id, UpsertGiftTypeDto body) async {
    if (_api case final api?) {
      if (id == null) {
        await api.createGift(body);
      } else {
        await api.updateGift(
          id,
          UpdateGiftTypeDto.fromJson({
            ...body.toJson(),
            'animationUrl': body.animationUrl,
          }),
        );
      }
      return;
    }
    final key = id ?? 'regalo-demo-${++_sequence}';
    _gifts[key] = GiftTypeDto.fromJson({'id': key, ...body.toJson()});
  }

  Future<void> deleteGift(String id) async {
    if (_api case final api?) {
      await api.deleteGift(id);
    } else {
      _gifts.remove(id);
    }
  }

  Future<void> setCoinValue(CoinValueDto body) async {
    if (_api case final api?) {
      await api.coinValue(body);
    } else {
      _coinValue = body.coinValueBs;
    }
  }

  Future<List<CoinPackageDto>> packages() async {
    if (_api case final api?) return api.packages();
    return _packages.values.toList()..sort((a, b) {
      final order = a.sortOrder.compareTo(b.sortOrder);
      return order == 0 ? a.price.compareTo(b.price) : order;
    });
  }

  Future<void> savePackage(String? id, UpsertCoinPackageDto body) async {
    if (_api case final api?) {
      if (id == null) {
        await api.createPackage(body);
      } else {
        await api.updatePackage(
          id,
          UpdateCoinPackageDto.fromJson(body.toJson()),
        );
      }
      return;
    }
    final key = id ?? 'paquete-demo-${++_sequence}';
    _packages[key] = CoinPackageDto.fromJson({
      'id': key,
      ...body.toJson(),
      'totalCoins': body.coins + (body.bonusCoins ?? 0),
    });
  }

  Future<void> deletePackage(String id) async {
    if (_api case final api?) {
      await api.deletePackage(id);
    } else {
      _packages.remove(id);
    }
  }

  Future<AdjustCoinsResponseDto> adjust(AdjustCoinsDto body) async {
    if (_api case final api?) return api.adjust(body);
    final id = body.userId.toLowerCase();
    final current = _balances[id];
    if (current == null) {
      throw ServerException('Usuario no encontrado.', statusCode: 404);
    }
    final balance = current + body.coins;
    if (balance < 0) {
      throw ValidationException('El usuario no tiene suficientes monedas.');
    }
    _balances[id] = balance;
    return AdjustCoinsResponseDto(userId: id, balance: balance);
  }

  Future<GiftPayoutsDto> payouts(String? status, int page) async {
    if (_api case final api?) {
      return api.giftPayouts(
        query: GiftPayoutsQueryDto(status: status, page: page),
      );
    }
    final matching = _payouts.values
        .where((p) => status == null || p.status == status)
        .toList();
    return GiftPayoutsDto(
      data: _page(matching, page),
      meta: _meta(matching.length, page),
      totals: const GiftPayoutTotalsDto(
        giftsBs: 462.50,
        platformBs: 138.75,
        sellersBs: 323.75,
      ),
    );
  }

  Future<RetryGiftPayoutDto> retryPayout(String id) async {
    if (_api case final api?) return api.retryPayout(id);
    final payout = _payouts[id]!;
    if (payout.status != 'FAILED') {
      throw ValidationException('Solo se pueden reintentar pagos fallidos.');
    }
    _sendMockPayout(payout);
    return const RetryGiftPayoutDto(status: 'PROCESSING');
  }

  void _sendMockPayout(GiftPayoutDto payout) {
    _payouts[payout.id] = GiftPayoutDto.fromJson({
      ...payout.toJson(),
      'status': 'PROCESSING',
      'attempt': (payout.attempt ?? 0) + 1,
      'failureReason': null,
    });
  }

  static const _limit = 20;

  List<T> _page<T>(List<T> rows, int page) =>
      rows.skip((page - 1) * _limit).take(_limit).toList();

  LivePageMetaDto _meta(int total, int page) => LivePageMetaDto(
    total: total,
    page: page,
    limit: _limit,
    totalPages: (total / _limit).ceil(),
  );
}
