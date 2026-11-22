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

final addressesApiProvider = Provider<AddressesApi>((ref) => AddressesApi(ref.watch(apiClientProvider)));

/// Users - Direcciones — users.
class AddressesApi {
  AddressesApi(this._api);
  final ApiClient _api;

  /// Mis direcciones de entrega
  ///
  /// `GET /users/me/addresses` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `BuyerAddressEntity[]`.
  Future<List<BuyerAddressEntity>> list({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.addressesList, options: options))) BuyerAddressEntity.fromJson(e)];

  /// Agregar dirección de entrega
  ///
  /// `POST /users/me/addresses` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `BuyerAddressEntity`.
  Future<BuyerAddressEntity> create(CreateAddressDto body, {Options? options}) async => BuyerAddressEntity.fromJson(asJson(await _api.send(ApiEndpoints.addressesCreate, data: body.toJson(), options: options)));

  /// Editar dirección
  ///
  /// `PATCH /users/me/addresses/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `BuyerAddressEntity`.
  Future<BuyerAddressEntity> update(String id, UpdateAddressDto body, {Options? options}) async => BuyerAddressEntity.fromJson(asJson(await _api.send(ApiEndpoints.addressesUpdate(id), data: body.toJson(), options: options)));

  /// Eliminar dirección
  ///
  /// `DELETE /users/me/addresses/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> remove(String id, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.addressesRemove(id), options: options)));
}
