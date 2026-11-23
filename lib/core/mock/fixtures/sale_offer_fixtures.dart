import '../../network/json_utils.dart';
import 'catalog_fixtures.dart';

final saleOfferFixtures = [
  for (final (index, status) in ['PENDING', 'PAYING', 'PAID', 'CANCELLED', 'EXPIRED'].indexed)
    _saleOffer(index, status),
];

Json _saleOffer(int index, String status) {
  final product = CatalogFixtures.productById('p6')!;
  final now = DateTime.now().toUtc();
  return {
    'id': 'mock-sale-offer-$index', 'chatSessionId': 'chat_3', 'productId': 'p6',
    'product': {'id': 'p6', 'title': product['title']},
    'variant': {'id': 'mock-p6-m', 'label': 'M'}, 'variantId': 'mock-p6-m',
    'quantity': 1, 'unitPrice': '249.50', 'subtotal': '249.50',
    'serviceFeeAmount': '2.00', 'totalAmount': '251.50', 'status': status,
    'expiresAt': now.add(Duration(hours: status == 'EXPIRED' ? -1 : 23)).toIso8601String(),
    'createdAt': now.subtract(Duration(hours: index + 1)).toIso8601String(),
  };
}
