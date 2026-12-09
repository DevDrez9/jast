import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_env.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/payment_qr.dart';
import '../json_utils.dart';

final paymentQrApiProvider = Provider<PaymentQrApi>(
  (ref) => PaymentQrApi(ref.watch(apiClientProvider)),
);

class PaymentQrApi {
  PaymentQrApi(this._api);

  final ApiClient _api;
  PaymentQrDto _demoQr = const PaymentQrDto();

  Future<PaymentQrDto> load() async {
    if (AppEnv.useMock) return _demoQr;
    return PaymentQrDto.fromJson(
      asJson(await _api.send(ApiEndpoints.storePaymentQr)),
    );
  }

  Future<PaymentQrDto> save(String imageUrl, DateTime expiresAt) async {
    final qr = PaymentQrDto(imageUrl: imageUrl, expiresAt: expiresAt);
    if (AppEnv.useMock) return _demoQr = qr;
    return PaymentQrDto.fromJson(
      asJson(await _api.send(ApiEndpoints.updateStorePaymentQr, data: qr.toJson())),
    );
  }

  Future<void> delete() async {
    if (AppEnv.useMock) {
      _demoQr = const PaymentQrDto();
      return;
    }
    await _api.send(ApiEndpoints.deleteStorePaymentQr);
  }
}
