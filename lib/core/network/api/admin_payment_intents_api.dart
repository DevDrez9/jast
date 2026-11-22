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

final adminPaymentIntentsApiProvider = Provider<AdminPaymentIntentsApi>((ref) => AdminPaymentIntentsApi(ref.watch(apiClientProvider)));

/// Admin - Pagos — admin.
class AdminPaymentIntentsApi {
  AdminPaymentIntentsApi(this._api);
  final ApiClient _api;

  /// Detalle de un pago (QR) para verificarlo
  ///
  /// `GET /admin/payment-intents/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `AdminPaymentIntentDetailDto`.
  Future<AdminPaymentIntentDetailDto> detail(String id, {Options? options}) async => AdminPaymentIntentDetailDto.fromJson(asJson(await _api.send(ApiEndpoints.adminPaymentIntentsDetail(id), options: options)));

  /// Verificación manual: el pago SÍ entró en la pasarela
  ///
  /// `POST /admin/payment-intents/{id}/verify` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `VerifyPaymentResponseDto`.
  Future<VerifyPaymentResponseDto> verify(String id, VerifyPaymentDto body, {Options? options}) async => VerifyPaymentResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.adminPaymentIntentsVerify(id), data: body.toJson(), options: options)));

  /// Rechazar el reporte: el pago NO está en la pasarela
  ///
  /// `POST /admin/payment-intents/{id}/reject-report` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `RejectReportResponseDto`.
  Future<RejectReportResponseDto> reject(String id, RejectPaymentReportDto body, {Options? options}) async => RejectReportResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.adminPaymentIntentsReject(id), data: body.toJson(), options: options)));
}
