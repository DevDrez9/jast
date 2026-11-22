// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
//
// Los notifiers llaman a estos métodos cuando `AppEnv.useApi` es true
// (modo demo apagado en el menú ☰). En modo demo no se usan.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_enums.dart';
import '../../constants/enum_codec.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/dto.dart';
import '../json_utils.dart';

final deliveryZonesApiProvider = Provider<DeliveryZonesApi>((ref) => DeliveryZonesApi(ref.watch(apiClientProvider)));

/// Zonas de reparto — delivery-zones.
class DeliveryZonesApi {
  DeliveryZonesApi(this._api);
  final ApiClient _api;

  /// Zonas de reparto para elegir
  ///
  /// `GET /delivery-zones` — acceso: público (sin token).
  /// Respuesta: `DeliveryZoneDto[]`.
  Future<List<DeliveryZoneDto>> list({BolivianDepartment? department, String? city, Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.deliveryZonesList, query: {'department': department?.api, 'city': city}, options: options))) DeliveryZoneDto.fromJson(e)];
}
