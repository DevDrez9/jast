import 'package:intl/intl.dart';

import '../json_utils.dart';

class PaymentQrDto {
  const PaymentQrDto({this.imageUrl, this.expiresAt, this.expired = false});

  factory PaymentQrDto.fromJson(Json json) => PaymentQrDto(
    imageUrl: asStringOrNull(json['imageUrl']),
    expiresAt: asDate(json['expiresAt']),
    expired: asBool(json['expired']),
  );

  final String? imageUrl;
  final DateTime? expiresAt;
  final bool expired;

  bool get hasImage => imageUrl?.isNotEmpty ?? false;

  bool isExpiredAt(DateTime now) =>
      expired || (expiresAt != null && !expiresAt!.isAfter(now));

  String? get formattedExpiry {
    final date = expiresAt;
    return date == null ? null : DateFormat('dd/MM/yyyy').format(date.toLocal());
  }

  Json toJson() => {
    'imageUrl': imageUrl,
    'expiresAt': expiresAt?.toUtc().toIso8601String(),
  };
}
