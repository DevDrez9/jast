import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/network/dio_provider.dart';

void main() {
  test('Las rutas de regalos dependen del flag de lives', () {
    for (final path in [
      '/lives/coins',
      '/store/lives/earnings',
      '/admin/lives/coins',
      '/admin/lives/coins/packages',
      '/admin/lives/gifts',
      '/admin/lives/gift-payouts',
    ]) {
      expect(
        featureRedirect(path),
        AppFeatures.liveGiftsEnabled && AppFeatures.livesEnabled ? null : '/',
        reason: path,
      );
    }
    expect(featureRedirect('/checkout'), AppFeatures.paymentsEnabled ? null : '/');
    expect(featureRedirect('/lives/demo'), AppFeatures.livesEnabled ? null : '/');
  });

  test('Dio bloquea operaciones de regalos sin enviar la solicitud', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final dio = container.read(dioProvider);
    addTearDown(() => dio.close(force: true));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(
          Response<void>(requestOptions: options, statusCode: 204),
        ),
      ),
    );

    for (final (path, enabled) in [
      ('/lives/demo/gifts', AppFeatures.liveGiftsEnabled),
      ('/coins/purchase', AppFeatures.liveGiftsEnabled && AppFeatures.paymentsEnabled),
      ('/lives/me/earnings/withdraw', AppFeatures.liveGiftsEnabled),
      ('/lives/demo/likes', true),
      ('/cart/checkout', AppFeatures.paymentsEnabled),
    ]) {
      final request = dio.post<void>(
        path,
        options: Options(headers: {'Authorization': 'Bearer test'}),
      );
      if (enabled) {
        expect((await request).statusCode, 204, reason: path);
      } else {
        await expectLater(
          request,
          throwsA(isA<DioException>().having(
            (error) => error.type,
            'type',
            DioExceptionType.cancel,
          )),
          reason: path,
        );
      }
    }
  });
}
