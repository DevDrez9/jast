// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
//
// Los notifiers llaman a estos métodos cuando `AppEnv.useApi` es true
// (modo demo apagado en el menú ☰). En modo demo no se usan.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../json_utils.dart';

final healthApiProvider = Provider<HealthApi>((ref) => HealthApi(ref.watch(apiClientProvider)));

/// Health — health.
class HealthApi {
  HealthApi(this._api);
  final ApiClient _api;

  /// Health check (base de datos y Redis)
  ///
  /// `GET /health` — acceso: público (sin token).
  /// Respuesta: `JSON libre`.
  Future<Json> check({Options? options}) async => asJson(await _api.send(ApiEndpoints.healthCheck, options: options));
}
