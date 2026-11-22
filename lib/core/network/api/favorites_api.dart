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

final favoritesApiProvider = Provider<FavoritesApi>((ref) => FavoritesApi(ref.watch(apiClientProvider)));

/// Users - Favoritos — users.
class FavoritesApi {
  FavoritesApi(this._api);
  final ApiClient _api;

  /// Mis favoritos
  ///
  /// `GET /users/me/favorites` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `FavoriteDto[]`.
  Future<List<FavoriteDto>> list({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.favoritesList, options: options))) FavoriteDto.fromJson(e)];

  /// Agregar un producto a favoritos
  ///
  /// `POST /users/me/favorites` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `FavoriteDto`.
  Future<FavoriteDto> add(AddFavoriteDto body, {Options? options}) async => FavoriteDto.fromJson(asJson(await _api.send(ApiEndpoints.favoritesAdd, data: body.toJson(), options: options)));

  /// Ids de mis productos favoritos (para pintar los corazones)
  ///
  /// `GET /users/me/favorites/ids` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `FavoriteIdsDto`.
  Future<FavoriteIdsDto> ids({Options? options}) async => FavoriteIdsDto.fromJson(asJson(await _api.send(ApiEndpoints.favoritesIds, options: options)));

  /// Subir los favoritos guardados en el teléfono
  ///
  /// `POST /users/me/favorites/sync` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `FavoriteIdsDto`.
  Future<FavoriteIdsDto> sync(SyncFavoritesDto body, {Options? options}) async => FavoriteIdsDto.fromJson(asJson(await _api.send(ApiEndpoints.favoritesSync, data: body.toJson(), options: options)));

  /// Quitar un producto de favoritos
  ///
  /// `DELETE /users/me/favorites/{productId}` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> remove(String productId, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.favoritesRemove(productId), options: options)));
}
