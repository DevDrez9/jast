import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_env.dart';
import '../config/app_features.dart';
import '../constants/app_constants.dart';
import 'auth_interceptor.dart';

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppEnv.apiUrl,
      connectTimeout: const Duration(milliseconds: AppConstants.connectTimeoutInMs),
      receiveTimeout: const Duration(milliseconds: AppConstants.receiveTimeoutInMs),
      sendTimeout: const Duration(milliseconds: AppConstants.receiveTimeoutInMs),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        // Los túneles de VS Code (devtunnels) muestran una página de aviso a
        // los navegadores; este header la omite (Flutter web).
        'X-Tunnel-Skip-AntiPhishing-Page': 'true',
      },
    ),
  );

  if (!AppFeatures.paymentsEnabled || !AppFeatures.liveGiftsEnabled) {
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final path = options.uri.path;
      final startsPayment = !AppFeatures.paymentsEnabled &&
          options.method != 'GET' &&
          (const {
            '/orders', '/orders/quote', '/cart/quote', '/cart/checkout',
            '/coins/purchase', '/featured/placements',
            '/stores/me/subscription', '/stores/me/subscription/renew',
          }.contains(path) ||
          RegExp(r'^/chat/offers/[^/]+/pay$').hasMatch(path) ||
          path.startsWith('/dev/payments/'));
      final sendsGiftOrMovesCoins = !AppFeatures.liveGiftsEnabled &&
          options.method == 'POST' &&
          (path.endsWith('/coins/purchase') ||
              path.endsWith('/lives/me/earnings/withdraw') ||
              RegExp(r'/lives/[^/]+/gifts$').hasMatch(path));
      if (startsPayment || sendsGiftOrMovesCoins) {
        handler.reject(DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
          message: sendsGiftOrMovesCoins
              ? 'Los regalos en lives están desactivados.'
              : 'Los pagos en Jast están desactivados.',
        ));
        return;
      }
      handler.next(options);
    }));
  }

  // Agregar interceptores
  dio.interceptors.add(ref.watch(authInterceptorProvider));
  
  // Log solo en debug y sin headers (no imprimir el Bearer token).
  if (kDebugMode) {
    dio.interceptors.add(LogInterceptor(
      request: true,
      requestHeader: false,
      requestBody: false,
      responseHeader: false,
      responseBody: false,
      error: true,
      // Respuestas largas recortadas: imprimir 50 productos enteros frenaba la app.
      logPrint: (o) {
        final text = o.toString();
        debugPrint(text.length > 1500 ? '${text.substring(0, 1500)}… (${text.length} caracteres)' : text);
      },
    ));
  }

  return dio;
});
