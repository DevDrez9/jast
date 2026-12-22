import '../../mock/fixtures/config_fixtures.dart';

class AppConfigDto {
  AppConfigDto.fromJson(Map<String, dynamic> json)
      : marketplaceDirectBuy = json['marketplaceDirectBuy'] as bool? ?? false,
        paymentsEnabled = json['paymentsEnabled'] as bool? ?? false,
        deliveryEnabled = json['deliveryEnabled'] as bool? ?? false,
        sellerIdentityRequired = json['sellerIdentityRequired'] as bool? ?? false,
        productMeasurementsRequired = json['productMeasurementsRequired'] as bool? ?? false,
        liveMinFollowers = json['liveMinFollowers'] as int? ?? 50,
        maxProductPrice = json['maxProductPrice'] as num? ?? 30000,
        serviceFeeTiers = List.unmodifiable(
          ((json['serviceFeeTiers'] ?? appConfigFixture['serviceFeeTiers']) as List)
              .map((tier) => (upTo: tier['upTo'] as num?, fee: tier['fee'] as num)),
        ),
        qrTtlMinutes = Map.unmodifiable({
          ...appConfigFixture['qrTtlMinutes'] as Map<String, int>,
          ...?((json['qrTtlMinutes'] as Map?)?.cast<String, int>()),
        }),
        giftPayoutMinBs = json['giftPayoutMinBs'] as num? ?? 1000,
        supportWhatsapp = json['supportWhatsapp'] as String?;

  static final defaults = AppConfigDto.fromJson(appConfigFixture);
  final bool marketplaceDirectBuy;
  final bool paymentsEnabled;
  final bool deliveryEnabled;
  final bool sellerIdentityRequired;
  final bool productMeasurementsRequired;
  final int liveMinFollowers;
  final num maxProductPrice;
  final List<({num? upTo, num fee})> serviceFeeTiers;
  final Map<String, int> qrTtlMinutes;
  final num giftPayoutMinBs;
  final String? supportWhatsapp;
}
