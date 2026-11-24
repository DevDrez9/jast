abstract class AppException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic errorDetails;

  AppException(this.message, {this.statusCode, this.errorDetails});

  String? get code {
    final details = errorDetails;
    return details is Map ? details['code']?.toString() : null;
  }

  static const storePausedSellerMessage =
      'Tu tienda está pausada. Activa tu plan desde "Mi plan" para usar esta función.';

  bool get isStorePaused => code == 'STORE_PAUSED';
  bool get isStorePausedNotFound => statusCode == 404 && isStorePaused;
  bool get isStorePausedForbidden => statusCode == 403 && isStorePaused;

  bool get isMarketplaceChatOnly => statusCode == 400 && code == 'MARKETPLACE_CHAT_ONLY';

  @override
  String toString() {
    return message;
  }
}

class ServerException extends AppException {
  ServerException(super.message, {super.statusCode, super.errorDetails});
}

class AuthException extends AppException {
  AuthException(super.message, {super.statusCode, super.errorDetails});
}

class NetworkException extends AppException {
  NetworkException(super.message);
}

class ValidationException extends AppException {
  ValidationException(super.message, {super.errorDetails}) : super(statusCode: 400);
}

class ThrottlingException extends AppException {
  ThrottlingException(super.message) : super(statusCode: 429);
}
