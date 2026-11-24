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

final identityApiProvider = Provider<IdentityApi>((ref) => IdentityApi(ref.watch(apiClientProvider)));

/// Identidad (rostro + carnet) — identity.
class IdentityApi {
  IdentityApi(this._api);
  final ApiClient _api;

  /// Mis verificaciones de identidad (la última por propósito)
  ///
  /// `GET /identity/verifications/me` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `IdentityVerificationDto[]`.
  Future<List<IdentityVerificationDto>> mine({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.identityMine, options: options))) IdentityVerificationDto.fromJson(e)];

  /// Iniciar verificación (vendedor o repartidor)
  ///
  /// `POST /identity/verifications` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `IdentityActionResponseDto`.
  Future<IdentityActionResponseDto> start(StartIdentityDto body, {Options? options}) async => IdentityActionResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.identityStart, data: body.toJson(), options: options)));

  // Métodos de Didit añadidos a mano hasta volver a ejecutar el generador.
  /// Iniciar o continuar una sesión alojada en Didit
  ///
  /// `POST /identity/verifications/didit-session` — acceso: requiere `Authorization: Bearer <accessToken>`.
  /// Respuesta: `IdentityActionResponseDto` con `sessionUrl`.
  Future<IdentityActionResponseDto> startDiditSession(Json body, {Options? options}) async => IdentityActionResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.identityDiditSession, data: body, options: options)));

  /// Actualizar el estado desde Didit
  ///
  /// `POST /identity/verifications/{id}/didit-sync` — acceso: requiere `Authorization: Bearer <accessToken>`.
  /// Respuesta: `IdentityVerificationDto`.
  Future<IdentityVerificationDto> syncDidit(String id, {Options? options}) async => IdentityVerificationDto.fromJson(asJson(await _api.send(ApiEndpoints.identityDiditSync(id), options: options)));

  /// Subir foto: CI_FRONT, CI_BACK o SELFIE
  ///
  /// `PUT /identity/verifications/{id}/documents/{kind}` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `IdentityVerificationDto`.
  /// Multipart: `file`.
  Future<IdentityVerificationDto> upload(String id, String kind, FormData body, {Options? options}) async => IdentityVerificationDto.fromJson(asJson(await _api.send(ApiEndpoints.identityUpload(id, kind), data: body, options: options)));

  /// Enviar a verificar
  ///
  /// `POST /identity/verifications/{id}/submit` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `IdentityActionResponseDto`.
  Future<IdentityActionResponseDto> submit(String id, {Options? options}) async => IdentityActionResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.identitySubmit(id), options: options)));
}
