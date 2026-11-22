import '../../network/json_utils.dart';

Json pendingHandoffFixture(List<Json> rows, int page, int limit) => {
  'page': page,
  'limit': limit,
  'total': rows.length,
  'data': rows.skip((page - 1) * limit).take(limit).toList(),
};

Json handoffActionFixture(String id, String action, DateTime now) => {
  'orderId': id,
  if (action == 'mark-delivered') 'sellerDeliveredAt': now.toUtc().toIso8601String(),
  if (action == 'confirm-receipt') 'buyerConfirmedAt': now.toUtc().toIso8601String(),
  if (action == 'request-review') 'reviewRequestedAt': now.toUtc().toIso8601String(),
  if (action == 'mark-not-delivered') 'paymentStatus': 'REFUNDED',
  if (action == 'reject-receipt') 'status': 'DISPUTED',
};

Json chatLocationFixture(String chatId, double lat, double lng) => {
  'id': 'location-${DateTime.now().microsecondsSinceEpoch}',
  'chatSessionId': chatId,
  'createdAt': DateTime.now().toUtc().toIso8601String(),
  'kind': 'LOCATION',
  'content': 'Ubicación compartida',
  'meta': {'lat': lat, 'lng': lng},
  'flaggedByFilter': false,
  'showDisclaimer': false,
};
