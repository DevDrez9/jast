import '../json_utils.dart';

enum HandoffRole { buyer, seller }

enum CoordinatedAction {
  confirmReceipt('confirm-receipt'),
  rejectReceipt('reject-receipt'),
  markDelivered('mark-delivered'),
  markNotDelivered('mark-not-delivered'),
  requestReview('request-review');

  const CoordinatedAction(this.path);
  final String path;
}

class PendingHandoffDto {
  PendingHandoffDto.fromJson(Json json)
    : id = asString(json['id']),
      sellerDeliveredAt = asDate(json['sellerDeliveredAt']),
      buyerConfirmedAt = asDate(json['buyerConfirmedAt']),
      reviewRequestedAt = asDate(json['reviewRequestedAt']),
      missing = asString(json['missing']),
      canRequestReview = asBool(json['canRequestReview']),
      chatId = asStringOrNull(json['chatId']),
      product = asJson(json['product']),
      counterpart = asJson(json['counterpart']);

  final String id;
  final DateTime? sellerDeliveredAt;
  final DateTime? buyerConfirmedAt;
  final DateTime? reviewRequestedAt;
  final String missing;
  final bool canRequestReview;
  final String? chatId;
  final Json product;
  final Json counterpart;

  String get title => asString(product['title']);
  String get counterpartName => asString(counterpart['storeName'] ?? counterpart['displayName']);
}

class PendingHandoffPageDto {
  PendingHandoffPageDto.fromJson(Json json)
    : page = asInt(json['page']),
      limit = asInt(json['limit']),
      total = asInt(json['total']),
      data = asJsonList(json['data']).map(PendingHandoffDto.fromJson).toList();

  final int page;
  final int limit;
  final int total;
  final List<PendingHandoffDto> data;
}
