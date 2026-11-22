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

final adminIdentityApiProvider = Provider<AdminIdentityApi>((ref) => AdminIdentityApi(ref.watch(apiClientProvider)));

/// Admin - Identidad y repartidores — admin.
class AdminIdentityApi {
  AdminIdentityApi(this._api);
  final ApiClient _api;

  /// Verificaciones para revisar (por defecto MANUAL_REVIEW)
  ///
  /// `GET /admin/identity/verifications` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN` o `SUPPORT`.
  /// Respuesta: `IdentityReviewPageDto`.
  Future<IdentityReviewPageDto> list({IdentityStatus? status, IdentityPurpose? purpose, int? page, int? limit, Options? options}) async => IdentityReviewPageDto.fromJson(asJson(await _api.send(ApiEndpoints.adminIdentityList, query: {'status': status?.api, 'purpose': purpose?.api, 'page': page, 'limit': limit}, options: options)));

  /// Detalle para revisar: fotos, CI declarado, OCR, puntajes y el mismo CI en otras cuentas
  ///
  /// `GET /admin/identity/verifications/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN` o `SUPPORT`.
  /// Respuesta: `IdentityAdminDetailDto`.
  Future<IdentityAdminDetailDto> get(String id, {Options? options}) async => IdentityAdminDetailDto.fromJson(asJson(await _api.send(ApiEndpoints.adminIdentityGet(id), options: options)));

  /// Aprobar o rechazar una verificación
  ///
  /// `POST /admin/identity/verifications/{id}/decision` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `IdentityAdminDetailDto`.
  Future<IdentityAdminDetailDto> decide(String id, IdentityDecisionDto body, {Options? options}) async => IdentityAdminDetailDto.fromJson(asJson(await _api.send(ApiEndpoints.adminIdentityDecide(id), data: body.toJson(), options: options)));
}
