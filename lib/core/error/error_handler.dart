import 'package:dio/dio.dart';
import 'app_exception.dart';

class ErrorHandler {
  static final _requiredField = RegExp(r'^([\w.]+) should not be empty$');
  static final _invalidField = RegExp(r'^(?:each value in )?([\w.]+) must be .+$');
  static final _otherInvalidField = RegExp(
    r'^(?:each value in |nested property |property )?([\w.]+) '
    r'(?:must |should |has failed |contains |is not (?:allowed|(?:a )?valid)\b)',
  );
  static const _invalidForm = 'Hay datos inválidos en el formulario';
  static const _fieldLabels = {
    'city': 'ciudad',
    'department': 'departamento',
    'storeName': 'nombre de la tienda',
    'phone': 'celular',
    'email': 'correo',
    'password': 'contraseña',
    'ci': 'carnet',
    'ciNumber': 'carnet',
    'imageUrls': 'fotos',
    'title': 'título',
    'description': 'descripción',
    'price': 'precio',
    'costPrice': 'valor de compra',
    'stock': 'stock',
    'stockAvailable': 'stock',
    'chatGreeting': 'mensaje automático',
    'measurements': 'medidas por talla',
    'measurements.notes': 'notas de las medidas',
    'measurements.sizes': 'tallas',
    'variants': 'variantes',
    'size': 'talla',
    'sku': 'código de la variante',
    'color': 'color',
    'id': 'identificador',
    'subcategoryId': 'subcategoría',
  };

  static String _fieldLabel(String field) =>
      _fieldLabels[field] ?? _fieldLabels[field.split('.').last] ?? field;

  static String _validationMessage(String message) {
    final requiredField = _requiredField.firstMatch(message)?.group(1);
    if (requiredField != null) {
      return 'Falta completar: ${_fieldLabel(requiredField)}';
    }
    final invalidField = _invalidField.firstMatch(message)?.group(1);
    if (invalidField != null) {
      return 'Revisa el campo ${_fieldLabel(invalidField)}';
    }
    final field = _otherInvalidField.firstMatch(message)?.group(1);
    if (field != null) {
      return '$_invalidForm (${_fieldLabel(field)})';
    }
    if (message.isEmpty ||
        message == 'Bad request' ||
        message == 'Bad Request' ||
        message.startsWith('An unknown value was passed')) {
      return _invalidForm;
    }
    final suffix = RegExp(r' \(([\w.]+)\)$').firstMatch(message);
    final localized = suffix != null && _fieldLabels.containsKey(suffix[1])
        ? message.substring(0, suffix.start)
        : message;
    return localized.replaceAllMapped(
      RegExp(r'\b(?:measurements(?:\.(?:notes|sizes))?|imageUrls|subcategoryId|stockAvailable|costPrice|chatGreeting)\b'),
      (match) => _fieldLabel(match[0]!),
    );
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
              ? (apiMessage.isEmpty
                  ? _invalidForm
                  : apiMessage.map((item) => _validationMessage(item.toString())).join(', '))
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
