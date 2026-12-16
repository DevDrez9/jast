import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/network/api/app_config_api.dart';
import 'package:jota_store/core/network/dto/app_config.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/features/lives/application/lives_providers.dart';
import 'package:jota_store/features/lives/presentation/seller/live_earnings_screen.dart';

class _FailingConfigApi implements AppConfigApi {
  int calls = 0;

  @override
  Future<AppConfigDto> fetch() async {
    calls++;
    throw StateError('GET /config failed');
  }
}

const _earningsResponse = {
  'available': '1000.25',
  'minimumBs': 1000,
  'canWithdraw': true,
  'missingBs': '0',
  'byLive': [
    {
      'liveId': 'live-a',
      'title': 'Estreno de temporada',
      'grossBs': '2400',
      'platformBs': '1200',
      'netBs': '1200',
    },
  ],
};

void main() {
  test('Delivery redirects to root only when disabled', () {
    const paths = [
      '/rider',
      '/rider/shipments',
      '/rider/runs/run-a',
      '/rider/shipment/shipment-a',
      '/warehouse',
      '/warehouse/packages/package-a',
      '/scan',
      '/tracking/shipment-a',
      '/orders/order-a/label',
      '/admin/warehouses',
      '/admin/zones',
      '/admin/shifts/shift-a',
      '/admin/runs/run-a',
      '/admin/live-map',
      '/admin/shipments',
      '/admin/logistics',
      '/admin/delivery',
    ];
    for (final path in paths) {
      expect(deliveryRedirect(path, deliveryEnabled: false), '/', reason: path);
      expect(deliveryRedirect(path, deliveryEnabled: true), isNull, reason: path);
    }
    for (final path in [
      '/home',
      '/orders/order-a',
      '/admin/lives',
      '/auth/seller-courier-signup',
    ]) {
      expect(deliveryRedirect(path, deliveryEnabled: false), isNull, reason: path);
    }
  });

  test('Config parses server values and fills omitted defaults', () {
    final config = AppConfigDto.fromJson({
      'deliveryEnabled': true,
      'liveMinFollowers': 25,
      'sellerIdentityRequired': true,
      'productMeasurementsRequired': true,
      'maxProductPrice': 40000,
      'serviceFeeTiers': [
        {'upTo': 1000, 'fee': 2.5},
        {'upTo': null, 'fee': 40},
      ],
      'qrTtlMinutes': {'checkout': 7},
      'giftPayoutMinBs': 750.5,
    });
    expect(config.deliveryEnabled, isTrue);
    expect(config.liveMinFollowers, 25);
    expect(config.sellerIdentityRequired, isTrue);
    expect(config.productMeasurementsRequired, isTrue);
    expect(config.maxProductPrice, 40000);
    expect(config.serviceFeeTiers, [(upTo: 1000, fee: 2.5), (upTo: null, fee: 40)]);
    expect(config.qrTtlMinutes, {
      'checkout': 7, 'coins': 10, 'featured': 10, 'subscription': 10,
    });
    expect(config.giftPayoutMinBs, 750.5);

    final missing = AppConfigDto.fromJson({});
    expect(missing.deliveryEnabled, isFalse);
    expect(missing.liveMinFollowers, 50);
    expect(missing.sellerIdentityRequired, isFalse);
    expect(missing.productMeasurementsRequired, isFalse);
    expect(missing.maxProductPrice, 30000);
    expect(missing.serviceFeeTiers.last, (upTo: null, fee: 50));
    expect(missing.qrTtlMinutes['checkout'], 5);
    expect(missing.giftPayoutMinBs, 1000);
  });

  test('Config provider caches defaults after a failed request', () async {
    final api = _FailingConfigApi();
    final container = ProviderContainer(
      overrides: [appConfigApiProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);
    expect(await container.read(appConfigProvider.future), same(AppConfigDto.defaults));
    expect(await container.read(appConfigProvider.future), same(AppConfigDto.defaults));
    expect(api.calls, 1);
  });

  test('Earnings parses B1 amounts, breakdown and payout history', () {
    final earnings = LiveEarningsDto.fromJson({
      ..._earningsResponse,
      'payouts': [
        {
          'id': 'payout-a',
          'amount': '200.50',
          'status': 'PAID',
          'createdAt': '2026-11-20T12:00:00.000Z',
        },
      ],
    });
    expect(earnings.available, 1000.25);
    expect(earnings.minimumBs, 1000);
    expect(earnings.canWithdraw, isTrue);
    expect(earnings.missingBs, 0);
    final live = earnings.byLive.single;
    expect(live.liveId, 'live-a');
    expect(live.title, 'Estreno de temporada');
    expect(live.grossBs, 2400);
    expect(live.platformBs, 1200);
    expect(live.netBs, 1200);
    final payout = earnings.payouts.single;
    expect(payout.id, 'payout-a');
    expect(payout.amount, 200.50);
    expect(payout.status, 'PAID');
    expect(payout.createdAt?.toUtc(), DateTime.utc(2026, 11, 20, 12));
  });

  test('Earnings accepts missing payouts and a balance below the minimum', () {
    final earnings = LiveEarningsDto.fromJson({
      ..._earningsResponse,
      'available': '640',
      'canWithdraw': false,
      'missingBs': '360',
    });
    expect(earnings.payouts, isEmpty);
    expect(earnings.available, 640);
    expect(earnings.canWithdraw, isFalse);
    expect(earnings.missingBs, 360);
  });

  for (final canWithdraw in [false, true]) {
    testWidgets('Withdraw button follows canWithdraw=$canWithdraw', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            liveEarningsProvider.overrideWith((ref) async =>
                LiveEarningsDto.fromJson({
                  ..._earningsResponse,
                  'canWithdraw': canWithdraw,
                })),
          ],
          child: const MaterialApp(home: LiveEarningsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Retirar'),
      );
      expect(button.enabled, canWithdraw);
    });
  }
}
