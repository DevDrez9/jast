import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_provider.dart';
import '../auth/account_restriction_provider.dart';
import '../storage/storage_provider.dart';
import '../storage/secure_storage_service.dart';
import 'dto/account_restriction.dart';

final authInterceptorProvider = Provider<AuthInterceptor>((ref) {
  return AuthInterceptor(
    ref.watch(secureStorageServiceProvider),
    // Se lee al momento del 401 (no al crear el interceptor) para no crear
    // una dependencia circular con authProvider.
    onRestricted: (restriction) => ref.read(accountRestrictionProvider.notifier).state = restriction,
    onSessionExpired: (message) => ref.read(authProvider.notifier).sessionExpired(message),
  );
});

class AuthInterceptor extends Interceptor {
  final SecureStorageService _secureStorageService;
  final Future<void> Function(String? message) onSessionExpired;
  final void Function(AccountRestriction)? onRestricted;

  /// Rutas con sesión que responden 401 sin que la sesión haya caído:
  /// «La contraseña actual no es correcta» al pedir el cambio de correo o
  /// celular (guía back 15-10-2026 §2).
  static const _no401Logout = ['/users/me/contact-change'];

  /// La comprobación de sesión maneja su propio 401 con el token que usó.
  static const sessionCheck = 'sessionCheck';

  AuthInterceptor(this._secureStorageService, {required this.onSessionExpired, this.onRestricted});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // POST /auth/2fa/verify ya trae su propio Bearer (tempToken).
    if (!options.headers.containsKey('Authorization')) {
      final token = await _secureStorageService.getToken();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    return handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // 401 fuera de /auth/*: token vencido (90 días según el servidor), cuenta
    // baneada o eliminada → cerrar sesión e ir a login (03-guia-frontend §1).
    // También el token revocado (cambio de correo/celular o contraseña
    // restablecida): «Tu sesión expiró. Inicia sesión de nuevo.».
    final restriction = AccountRestriction.fromResponse(err.response?.statusCode, err.response?.data);
    final sessionCheckIsCurrent = err.requestOptions.extra[sessionCheck] as bool Function()?;
    if (restriction != null) {
      if (sessionCheckIsCurrent != null) {
        final token = await _secureStorageService.getToken();
        if (!sessionCheckIsCurrent() || token == null ||
            err.requestOptions.headers['Authorization'] != 'Bearer $token') {
          return handler.next(err);
        }
      }
      onRestricted?.call(restriction);
      return handler.next(err);
    }
    final path = err.requestOptions.path;
    if (err.response?.statusCode == 401 &&
        sessionCheckIsCurrent == null &&
        !path.startsWith('/auth/') &&
        !_no401Logout.any(path.startsWith)) {
      final token = await _secureStorageService.getToken();
      if (token == null ||
          err.requestOptions.headers['Authorization'] != 'Bearer $token') {
        return handler.next(err);
      }
      final data = err.response?.data;
      final message = data is Map && data['message'] is String ? data['message'] as String : null;
      await onSessionExpired(message);
    }
    return handler.next(err);
  }
}
