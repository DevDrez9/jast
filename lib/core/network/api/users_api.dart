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

final usersApiProvider = Provider<UsersApi>((ref) => UsersApi(ref.watch(apiClientProvider)));

/// Users — users.
class UsersApi {
  UsersApi(this._api);
  final ApiClient _api;

  Future<List<BlockedUserDto>> getBlocks() async {
    final data = await _api.send(ApiEndpoints.usersGetBlocks);
    return asJsonList(data).map(BlockedUserDto.fromJson).toList();
  }

  Future<void> block(String id) async {
    await _api.send(ApiEndpoints.usersBlock(id));
  }

  Future<void> unblock(String id) async {
    await _api.send(ApiEndpoints.usersUnblock(id));
  }

  /// Mi perfil
  ///
  /// `GET /users/me` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `MeResponseDto`.
  Future<MeResponseDto> getMe({Options? options}) async => MeResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.usersGetMe, options: options)));

  /// Editar mi perfil (nombre, foto y preferencias)
  ///
  /// `PATCH /users/me` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `MeResponseDto`.
  Future<MeResponseDto> updateMe(UpdateMeDto body, {Options? options}) async => MeResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.usersUpdateMe, data: body.toJson(), options: options)));

  /// Convertirme en vendedor (crea mi tienda)
  ///
  /// `POST /users/upgrade-to-seller` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `SellerProfileEntity`.
  Future<SellerProfileEntity> upgradeToSeller({Options? options}) async => SellerProfileEntity.fromJson(asJson(await _api.send(ApiEndpoints.usersUpgradeToSeller, options: options)));

  /// Exportar mis datos personales (GDPR)
  ///
  /// `POST /users/export-data` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `UserExportDto`.
  Future<UserExportDto> exportData({Options? options}) async => UserExportDto.fromJson(asJson(await _api.send(ApiEndpoints.usersExportData, options: options)));

  /// Eliminar mi cuenta (soft delete, GDPR)
  ///
  /// `POST /users/delete-account` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> deleteAccount({Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.usersDeleteAccount, options: options)));
}

class BlockedUserDto {
  const BlockedUserDto({
    required this.id,
    required this.username,
    required this.name,
    this.avatarUrl,
  });

  factory BlockedUserDto.fromJson(Json json) => BlockedUserDto(
        id: asString(json['id']),
        username: asString(json['username']),
        name: asString(json['name'] ?? json['displayName']),
        avatarUrl: asStringOrNull(json['avatarUrl'] ?? json['profilePictureUrl']),
      );

  final String id;
  final String username;
  final String name;
  final String? avatarUrl;
}
