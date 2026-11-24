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
    'title': 'título',
    'description': 'descripción',
    'measurements': 'medidas por talla',
    'imageUrls': 'fotos',
    'price': 'precio',
    'costPrice': 'valor de compra',
    'stock': 'stock',
    'stockAvailable': 'stock',
    'subcategoryId': 'subcategoría',
    'chatGreeting': 'mensaje automático',
    'variants.0.price': 'precio',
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

  test('localizes measurement service errors and removes field suffixes', () {
    expect(
      _badRequestMessage(
        'Las especificaciones de talla son obligatorias: indica las medidas de cada talla (measurements)',
      ),
      'Las especificaciones de talla son obligatorias: indica las medidas de cada talla',
    );
    expect(
      _badRequestMessage('measurements.notes debe ser texto de hasta 300 caracteres'),
      'notas de las medidas debe ser texto de hasta 300 caracteres',
    );
  });

  test('localizes a NestJS error list and preserves Spanish messages', () {
    expect(
      _badRequestMessage([
        'city should not be empty',
        'El nombre de la tienda ya existe.',
        'Bad request',
        'email must be an email',
        'each value in imageUrls must be a URL address',
        'property subcategoryId should not exist',
      ]),
      'Falta completar: ciudad, El nombre de la tienda ya existe., '
      'Hay datos inválidos en el formulario, Revisa el campo correo, '
      'Revisa el campo fotos, '
      'Hay datos inválidos en el formulario (subcategoría)',
    );
  });
}
