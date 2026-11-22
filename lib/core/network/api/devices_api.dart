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

final devicesApiProvider = Provider<DevicesApi>((ref) => DevicesApi(ref.watch(apiClientProvider)));

/// Users - Dispositivos (push) — users.
class DevicesApi {
  DevicesApi(this._api);
  final ApiClient _api;

  /// Registrar el token push (FCM) de este dispositivo
  ///
  /// `POST /users/me/devices` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `UserDeviceEntity`.
  Future<UserDeviceEntity> register(RegisterDeviceDto body, {Options? options}) async => UserDeviceEntity.fromJson(asJson(await _api.send(ApiEndpoints.devicesRegister, data: body.toJson(), options: options)));

  /// Mis dispositivos registrados para push
  ///
  /// `GET /users/me/devices` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `UserDeviceEntity[]`.
  Future<List<UserDeviceEntity>> list({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.devicesList, options: options))) UserDeviceEntity.fromJson(e)];

  /// Quitar el token push de este dispositivo (cerrar sesión)
  ///
  /// `DELETE /users/me/devices/{token}` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> remove(String token, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.devicesRemove(token), options: options)));
}
