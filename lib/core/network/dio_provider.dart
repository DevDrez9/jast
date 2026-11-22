import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_env.dart';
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
