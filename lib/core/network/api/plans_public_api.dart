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

final plansPublicApiProvider = Provider<PlansPublicApi>((ref) => PlansPublicApi(ref.watch(apiClientProvider)));

/// Planes — plans.
class PlansPublicApi {
  PlansPublicApi(this._api);
  final ApiClient _api;

  /// Planes disponibles para las tiendas
  ///
  /// `GET /plans` — acceso: público (sin token).
  /// Respuesta: `PlanWithBenefitsDto[]`.
  Future<List<PlanWithBenefitsDto>> list({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.plansPublicList, options: options))) PlanWithBenefitsDto.fromJson(e)];
}
