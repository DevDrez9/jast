// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
//
// Los notifiers llaman a estos métodos cuando `AppEnv.useApi` es true
// (modo demo apagado en el menú ☰). En modo demo no se usan.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/dto.dart';
import '../json_utils.dart';

final analyticsApiProvider = Provider<AnalyticsApi>((ref) => AnalyticsApi(ref.watch(apiClientProvider)));

/// Analytics — analytics.
class AnalyticsApi {
  AnalyticsApi(this._api);
  final ApiClient _api;

  /// Registrar una vista (clic) de producto o tienda
  ///
  /// `POST /analytics/views` — acceso: público (sin token).
  /// Respuesta: `RecordViewResponseDto`.
  Future<RecordViewResponseDto> record(RecordViewDto body, {Options? options}) async => RecordViewResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.analyticsRecord, data: body.toJson(), options: options)));
}
