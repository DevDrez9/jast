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

final contactChangeApiProvider = Provider<ContactChangeApi>((ref) => ContactChangeApi(ref.watch(apiClientProvider)));

/// Users — users.
class ContactChangeApi {
  ContactChangeApi(this._api);
  final ApiClient _api;

  /// Pedir el cambio de correo o celular (envía un código de 6 dígitos)
  ///
  /// `POST /users/me/contact-change` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `ContactChangeRequestedDto`.
  Future<ContactChangeRequestedDto> request(RequestContactChangeDto body, {Options? options}) async => ContactChangeRequestedDto.fromJson(asJson(await _api.send(ApiEndpoints.contactChangeRequest, data: body.toJson(), options: options)));

  /// Cancela cualquier solicitud vigente del usuario.
  Future<bool> cancel({Options? options}) async {
    final data = asJson(await _api.send(
      ApiEndpoints.contactChangeCancel,
      options: options,
    ));
    return data['cancelled'] == true;
  }

  /// Confirmar el cambio de correo o celular con el código
  ///
  /// `POST /users/me/contact-change/{changeId}/confirm` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `ContactChangeConfirmedDto`.
  Future<ContactChangeConfirmedDto> confirm(String changeId, ConfirmContactChangeDto body, {Options? options}) async => ContactChangeConfirmedDto.fromJson(asJson(await _api.send(ApiEndpoints.contactChangeConfirm(changeId), data: body.toJson(), options: options)));
}
