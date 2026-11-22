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

final mapsConfigApiProvider = Provider<MapsConfigApi>((ref) => MapsConfigApi(ref.watch(apiClientProvider)));

/// Mapas — config.
class MapsConfigApi {
  MapsConfigApi(this._api);
  final ApiClient _api;

  /// Configuración de mapas para el front
  ///
  /// `GET /config/maps` — acceso: público (sin token).
  /// Respuesta: `MapsConfigDto`.
  Future<MapsConfigDto> maps({Options? options}) async => MapsConfigDto.fromJson(asJson(await _api.send(ApiEndpoints.mapsConfigMaps, options: options)));
}
