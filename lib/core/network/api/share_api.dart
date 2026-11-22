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

final shareApiProvider = Provider<ShareApi>((ref) => ShareApi(ref.watch(apiClientProvider)));

/// Compartir — config.
class ShareApi {
  ShareApi(this._api);
  final ApiClient _api;

  /// Configuración de los enlaces para compartir
  ///
  /// `GET /config/share` — acceso: público (sin token).
  /// Respuesta: `ShareConfigDto`.
  Future<ShareConfigDto> config({Options? options}) async => ShareConfigDto.fromJson(asJson(await _api.send(ApiEndpoints.shareConfig, options: options)));
}
