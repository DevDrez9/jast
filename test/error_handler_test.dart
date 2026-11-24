import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/error/error_handler.dart';

String _badRequestMessage(Object message) {
  final request = RequestOptions(path: '/stores/profile');
  final error = DioException.badResponse(
    statusCode: 400,
    requestOptions: request,
    response: Response(
      requestOptions: request,
      statusCode: 400,
      data: {'message': message},
    ),
  );
  return ErrorHandler.handle(error).message;
}

void main() {
  const labels = {
    'city': 'ciudad',
    'department': 'departamento',
    'storeName': 'nombre de la tienda',
    'phone': 'celular',
    'email': 'correo',
    'password': 'contraseña',
    'ci': 'carnet',
    'ciNumber': 'carnet',
    'unknownField': 'unknownField',
  };

  for (final entry in labels.entries) {
    test('localizes validation errors for ${entry.key}', () {
      expect(
        _badRequestMessage('${entry.key} should not be empty'),
        'Falta completar: ${entry.value}',
      );
      expect(
        _badRequestMessage('${entry.key} must be a string'),
        'Revisa el campo ${entry.value}',
      );
    });
  }

  test('keeps unmatched messages when translating a NestJS error list', () {
    expect(
      _badRequestMessage([
        'city should not be empty',
        'El nombre de la tienda ya existe.',
        'Bad request',
        'email must be an email',
      ]),
      'Falta completar: ciudad, El nombre de la tienda ya existe., '
      'Bad request, Revisa el campo correo',
    );
  });
}
