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

final homeApiProvider = Provider<HomeApi>((ref) => HomeApi(ref.watch(apiClientProvider)));

/// Home — home.
class HomeApi {
  HomeApi(this._api);
  final ApiClient _api;

  /// Destacados de la portada (productos o tiendas)
  ///
  /// `GET /home/featured` — acceso: público (sin token).
  /// Respuesta: `HomeFeaturedResponseDto`.
  Future<HomeFeaturedResponseDto> featured({String? type, BolivianDepartment? department, String? city, int? limit, Options? options}) async => HomeFeaturedResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.homeFeatured, query: {'type': type, 'department': department?.api, 'city': city, 'limit': limit}, options: options)));

  /// Productos en oferta para la ubicación del inicio.
  Future<HomeFeaturedResponseDto> offers({
    BolivianDepartment? department,
    String? city,
    int limit = 50,
  }) async {
    final json = await _api.send(
      ApiEndpoints.homeOffers,
      query: {'department': department?.api, 'city': city, 'limit': limit},
    );
    return HomeFeaturedResponseDto.fromJson(asJson(json));
  }
}
