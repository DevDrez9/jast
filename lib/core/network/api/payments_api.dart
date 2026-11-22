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

final paymentsApiProvider = Provider<PaymentsApi>((ref) => PaymentsApi(ref.watch(apiClientProvider)));

/// Payments — payments.
class PaymentsApi {
  PaymentsApi(this._api);
  final ApiClient _api;

  /// Mis liquidaciones (payouts)
  ///
  /// `GET /payments/my-payouts` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `PayoutLogDto[]`.
  Future<List<PayoutLogDto>> getSellerPayouts({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.paymentsGetSellerPayouts, options: options))) PayoutLogDto.fromJson(e)];
}
