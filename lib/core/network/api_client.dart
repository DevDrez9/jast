import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../error/error_handler.dart';
import 'api_endpoints.dart';
import 'dio_provider.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(dioProvider)));

/// Envoltura de Dio: devuelve el JSON de la respuesta y convierte cualquier
/// error en [AppException] con el `message` del backend (03-guia-frontend §3).
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<dynamic> get(String path, {Map<String, dynamic>? query, Options? options}) =>
      _run(() => _dio.get<dynamic>(path, queryParameters: _clean(query), options: options));

  Future<dynamic> post(String path, {Object? data, Map<String, dynamic>? query, Options? options}) =>
      _run(() => _dio.post<dynamic>(path, data: data, queryParameters: _clean(query), options: options));

  Future<dynamic> patch(String path, {Object? data, Map<String, dynamic>? query, Options? options}) =>
      _run(() => _dio.patch<dynamic>(path, data: data, queryParameters: _clean(query), options: options));

  /// v4: subida de fotos de identidad (`PUT /identity/verifications/:id/documents/:kind`)
  /// y solicitud de repartidor (`PUT /delivery/application`).
  Future<dynamic> put(String path, {Object? data, Map<String, dynamic>? query, Options? options}) =>
      _run(() => _dio.put<dynamic>(path, data: data, queryParameters: _clean(query), options: options));

  Future<dynamic> delete(String path, {Object? data, Map<String, dynamic>? query, Options? options}) =>
      _run(() => _dio.delete<dynamic>(path, data: data, queryParameters: _clean(query), options: options));

  /// Ejecuta un [ApiEndpoint] del catálogo (`ApiEndpoints.*`).
  Future<dynamic> send(ApiEndpoint endpoint, {Object? data, Map<String, dynamic>? query, Options? options}) {
    switch (endpoint.method) {
      case HttpMethod.get:
        return get(endpoint.path, query: query, options: options);
      case HttpMethod.post:
        return post(endpoint.path, data: data, query: query, options: options);
      case HttpMethod.patch:
        return patch(endpoint.path, data: data, query: query, options: options);
      case HttpMethod.put:
        return put(endpoint.path, data: data, query: query, options: options);
      case HttpMethod.delete:
        return delete(endpoint.path, data: data, query: query, options: options);
    }
  }

  /// Headers con un Bearer distinto al de la sesión (p. ej. el tempToken
  /// de 2FA en `POST /auth/2fa/verify`).
  static Options bearer(String token) => Options(headers: {'Authorization': 'Bearer $token'});

  Future<dynamic> _run(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      return response.data;
    } on DioException catch (e) {
      throw ErrorHandler.handle(e);
    }
  }

  /// Quita los parámetros vacíos (el backend valida estricto).
  static Map<String, dynamic>? _clean(Map<String, dynamic>? query) {
    if (query == null) return null;
    return {
      for (final e in query.entries)
        if (e.value != null && e.value != '') e.key: e.value,
    };
  }
}
