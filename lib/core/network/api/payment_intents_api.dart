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

final paymentIntentsApiProvider = Provider<PaymentIntentsApi>((ref) => PaymentIntentsApi(ref.watch(apiClientProvider)));

/// Payments - QR vencidos — payment-intents.
class PaymentIntentsApi {
  PaymentIntentsApi(this._api);
  final ApiClient _api;

  /// Mi último QR vencido (compra o destacado)
  ///
  /// `GET /payment-intents/me/last-expired` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `LastExpiredIntentDto`.
  Future<LastExpiredIntentDto> lastExpired({Options? options}) async => LastExpiredIntentDto.fromJson(asJson(await _api.send(ApiEndpoints.paymentIntentsLastExpired, options: options)));

  /// Ver un checkout completo por su QR (pago, envíos y órdenes)
  ///
  /// `GET /payment-intents/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `PaymentIntentDetailDto`.
  Future<PaymentIntentDetailDto> detail(String id, {Options? options}) async => PaymentIntentDetailDto.fromJson(asJson(await _api.send(ApiEndpoints.paymentIntentsDetail(id), options: options)));

  /// Reportar que pagué un QR que ya venció
  ///
  /// `POST /payment-intents/{id}/report-payment` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `ReportPaymentResponseDto`.
  Future<ReportPaymentResponseDto> report(String id, ReportPaymentDto body, {Options? options}) async => ReportPaymentResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.paymentIntentsReport(id), data: body.toJson(), options: options)));
}
