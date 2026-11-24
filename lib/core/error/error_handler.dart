import 'package:dio/dio.dart';
import 'app_exception.dart';

class ErrorHandler {
  static final _requiredField = RegExp(r'^([\w.]+) should not be empty$');
  static final _invalidField = RegExp(r'^([\w.]+) must be .+$');
  static const _fieldLabels = {
    'city': 'ciudad',
    'department': 'departamento',
    'storeName': 'nombre de la tienda',
    'phone': 'celular',
    'email': 'correo',
    'password': 'contraseña',
    'ci': 'carnet',
    'ciNumber': 'carnet',
  };

  static String _validationMessage(String message) {
    final requiredField = _requiredField.firstMatch(message)?.group(1);
    if (requiredField != null) {
      return 'Falta completar: ${_fieldLabels[requiredField] ?? requiredField}';
    }
    final invalidField = _invalidField.firstMatch(message)?.group(1);
    if (invalidField != null) {
      return 'Revisa el campo ${_fieldLabels[invalidField] ?? invalidField}';
    }
    return message;
  }

  static AppException handle(dynamic error) {
    if (error is DioException) {
      return _handleDioError(error);
    }
    return ServerException('Ocurrió un error inesperado');
  }

  static AppException _handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return NetworkException('Error de conexión con el servidor. Revisa tu internet.');
      case DioExceptionType.badResponse:
        return _handleStatusCodeError(error.response);
      case DioExceptionType.cancel:
        return NetworkException('La petición fue cancelada.');
      default:
        return ServerException('Error desconocido al contactar al servidor.');
    }
  }

  static AppException _handleStatusCodeError(Response? response) {
    if (response == null) {
      return ServerException('Sin respuesta del servidor.');
    }

    final statusCode = response.statusCode;
    final data = response.data;
    
    // Parsear mensaje de la API de NestJS { statusCode, message, error }
    String message = 'Ocurrió un error en el servidor.';
    dynamic errorDetails;

    if (data is Map<String, dynamic>) {
      if (data.containsKey('message')) {
        final apiMessage = data['message'];
        if (apiMessage is List) {
          message = statusCode == 400
              ? apiMessage.map((item) => _validationMessage(item.toString())).join(', ')
              : apiMessage.join(', ');
        } else {
          message = apiMessage.toString();
          if (statusCode == 400) message = _validationMessage(message);
        }
      }
      errorDetails = data.containsKey('code') || data.containsKey('availableAt') ||
          (statusCode == 403 && data.containsKey('followersCount') && data.containsKey('required'))
          ? data : data['error'];
    }

    switch (statusCode) {
      case 400:
        return ValidationException(message, errorDetails: errorDetails);
      case 401:
      case 403:
        return AuthException(message, statusCode: statusCode, errorDetails: errorDetails);
      case 404:
        return ServerException(message, statusCode: statusCode, errorDetails: errorDetails);
      case 429:
        // Algunos 429 traen su propio texto (p. ej. «Demasiadas solicitudes
        // de cambio. Intenta de nuevo en una hora.»): se muestra tal cual.
        final generic = message == 'Ocurrió un error en el servidor.' || message.toLowerCase().contains('throttl') || message.contains('Too Many');
        return ThrottlingException(generic ? 'Has realizado demasiadas peticiones. Por favor, espera un momento.' : message);
      case 500:
        return ServerException('Error interno del servidor. Intenta de nuevo más tarde.', statusCode: statusCode);
      default:
        return ServerException(message, statusCode: statusCode, errorDetails: errorDetails);
    }
  }
}
