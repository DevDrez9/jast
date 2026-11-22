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

final handoffApiProvider = Provider<HandoffApi>((ref) => HandoffApi(ref.watch(apiClientProvider)));

/// Custodia QR — handoffs, orders, shipments.
class HandoffApi {
  HandoffApi(this._api);
  final ApiClient _api;

  /// Escanear un QR de custodia
  ///
  /// `POST /handoffs/scan` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `DELIVERY` o `WAREHOUSE_OPERATOR` o `ADMIN`.
  /// Respuesta: `HandoffScanResponseDto`.
  Future<HandoffScanResponseDto> scan(ScanDto body, {Options? options}) async => HandoffScanResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.handoffScan, data: body.toJson(), options: options)));

  /// Etiqueta QR del paquete (para imprimir)
  ///
  /// `GET /orders/{orderId}/label` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER` o `STORE_MANAGER`.
  /// Respuesta: `PackageLabelDto`.
  Future<PackageLabelDto> label(String orderId, {bool? reprint, Options? options}) async => PackageLabelDto.fromJson(asJson(await _api.send(ApiEndpoints.handoffLabel(orderId), query: {'reprint': reprint}, options: options)));

  /// Mi QR de entrega (comprador)
  ///
  /// `GET /orders/{orderId}/delivery-qr` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `DeliveryQrDto`.
  Future<DeliveryQrDto> deliveryQr(String orderId, {Options? options}) async => DeliveryQrDto.fromJson(asJson(await _api.send(ApiEndpoints.handoffDeliveryQr(orderId), options: options)));

  /// Rastreo de un envío
  ///
  /// `GET /shipments/{id}/tracking` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `ShipmentTrackingDto`.
  Future<ShipmentTrackingDto> trackingOf(String id, {Options? options}) async => ShipmentTrackingDto.fromJson(asJson(await _api.send(ApiEndpoints.handoffTrackingOf(id), options: options)));

  /// Historial de custodia del envío
  ///
  /// `GET /shipments/{id}/custody` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `CustodyEventDto[]`.
  Future<List<CustodyEventDto>> custodyOf(String id, {Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.handoffCustodyOf(id), options: options))) CustodyEventDto.fromJson(e)];
}
