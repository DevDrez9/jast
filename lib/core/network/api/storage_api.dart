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

final storageApiProvider = Provider<StorageApi>((ref) => StorageApi(ref.watch(apiClientProvider)));

/// Storage — storage.
class StorageApi {
  StorageApi(this._api);
  final ApiClient _api;

  /// Subir un archivo
  ///
  /// `POST /storage/upload` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `UploadResponseDto`.
  /// Multipart: `file`, `context`.
  Future<UploadResponseDto> uploadFile(FormData body, {Options? options}) async => UploadResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.storageUploadFile, data: body, options: options)));

  /// Subir hasta 5 archivos
  ///
  /// `POST /storage/upload-multiple` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `UploadMultipleResponseDto`.
  /// Multipart: `files`, `context`.
  Future<UploadMultipleResponseDto> uploadMultipleFiles(FormData body, {Options? options}) async => UploadMultipleResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.storageUploadMultipleFiles, data: body, options: options)));
}
