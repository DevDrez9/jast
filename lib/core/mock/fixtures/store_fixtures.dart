import '../../network/json_utils.dart';
import '../mock_clock.dart';
import 'account_fixtures.dart';
import 'catalog_fixtures.dart';

/// Tienda con la forma del backend v3: destacados (`FeaturedRateEntity`,
/// `FeaturedPlacementEntity` con su QR, producto y tienda) y encargados
/// (`StoreStaffEntity` con `user.displayName`).
abstract final class StoreFixtures {
  static String? whatsappPhone(String sellerId) => switch (sellerId) {
    'seller_1' => '+591 700 12 345',
    'seller_2' => '+591 701 24 683',
    _ => null,
  };

  static Json _rate(String id, String target, String price, {String? dept, int? maxSlots, int minDays = 1, int maxDays = 30}) => {
        'id': id,
        'target': target,
        'department': dept,
        'pricePerDay': price,
        'maxSlots': maxSlots,
        'minDays': minDays,
        'maxDays': maxDays,
        'isActive': true,
        'createdAt': seedCreatedAt,
        'updatedAt': seedCreatedAt,
      };

  /// `GET /admin/featured/rates` (`/featured/rates` solo devuelve las activas).
  static final List<Json> featuredRates = [
    _rate('fr_1', 'PRODUCT', '12', maxSlots: 8),
    _rate('fr_2', 'STORE', '25', maxSlots: 4, minDays: 3),
    _rate('fr_3', 'PRODUCT', '15', dept: 'SANTA_CRUZ', maxSlots: 6),
    _rate('fr_4', 'PRODUCT', '14', dept: 'LA_PAZ', maxSlots: 6),
  ];

  static Json _placement(String id, String sellerId, String target, String dept, int days, Duration startedAgo, String amount,
      {String? productId, required String rateId, required String intentId, String status = 'ACTIVE'}) {
    final starts = DateTime.now().subtract(startedAgo).toUtc();
    final product = productId == null ? null : CatalogFixtures.productById(productId);
    final store = CatalogFixtures.storeById(sellerId);
    final perDay = double.parse(amount) / days;
    final paidAt = starts.subtract(const Duration(hours: 1));
    return {
      'id': id,
      'sellerId': sellerId,
      'target': target,
      'productId': productId,
      'rateId': rateId,
      'department': dept,
      'pricePerDay': perDay == perDay.truncateToDouble() ? perDay.toInt().toString() : perDay.toStringAsFixed(2),
      'days': days,
      'startsAt': starts.toIso8601String(),
      'endsAt': starts.add(Duration(days: days)).toIso8601String(),
      'amount': amount,
      'status': status,
      'paymentIntentId': intentId,
      'refundedAmount': '0',
      'expiryNotifiedAt': null,
      'createdAt': paidAt.subtract(const Duration(minutes: 3)).toIso8601String(),
      'updatedAt': paidAt.toIso8601String(),
      'product': product == null ? null : {'id': productId, 'title': product['title'], 'imageUrls': product['imageUrls']},
      'seller': {'id': sellerId, 'storeName': store?['storeName'] ?? '', 'logoUrl': store?['logoUrl']},
      // `PlacementPaymentDto`: el QR del destacado (`qrCodeUrl` solo mientras se puede pagar).
      'paymentIntent': {
        'id': intentId,
        'status': 'PAID',
        'qrCodeUrl': null,
        'qrExpiresAt': paidAt.add(const Duration(minutes: 12)).toIso8601String(),
        'refundedAmount': '0',
        'paidAt': paidAt.toIso8601String(),
      },
    };
  }

  /// `GET /admin/featured/placements`.
  static final List<Json> featuredPlacements = [
    _placement('fp_1', 'seller_2', 'PRODUCT', 'LA_PAZ', 7, const Duration(days: 2), '98',
        productId: 'p2', rateId: 'fr_4', intentId: 'PI-F01'),
    _placement('fp_2', 'seller_4', 'STORE', 'LA_PAZ', 10, const Duration(days: 9, hours: 6), '250',
        rateId: 'fr_2', intentId: 'PI-F02'),
    _placement('fp_3', 'seller_1', 'PRODUCT', 'SANTA_CRUZ', 5, const Duration(days: 12), '75',
        productId: 'p3', rateId: 'fr_3', intentId: 'PI-F03'),
  ];

  static Json _staff(String id, String userId, {bool canPrepare = false, bool active = true, int daysAgo = 30}) {
    final user = AccountFixtures.userById(userId)!;
    return {
      'id': id,
      'sellerId': 'seller_1',
      'userId': userId,
      'isActive': active,
      'canPrepareOrders': canPrepare,
      'createdAt': ago(days: daysAgo),
      'user': {
        'id': userId,
        'email': user['email'],
        'displayName': user['displayName'],
        'phone': user['phone'],
        'profilePictureUrl': null,
        'status': user['status'],
      },
    };
  }

  /// `GET /stores/staff` de la tienda del usuario (seller_1).
  static final List<Json> staff = [
    _staff('staff_1', 'user_60', canPrepare: true, daysAgo: 40),
    _staff('staff_2', 'user_61', daysAgo: 12),
  ];
}
