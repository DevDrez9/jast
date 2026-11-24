import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'api_client.dart';
import 'json_utils.dart';

final storageRepositoryProvider = Provider<StorageRepository>((ref) => StorageRepository(ref.watch(apiClientProvider)));

/// Carpeta destino de `POST /storage/upload*` (`context`).
enum UploadContext { products, profiles, chat, documents, categories }

/// Subida de archivos en dos pasos (03-guia-frontend §5): subir → usar la URL.
/// Límites del backend: 5 MB por archivo, máx. 5 por envío, 10 subidas/min.
class StorageRepository {
  StorageRepository(this._api);
  final ApiClient _api;

  static Future<MultipartFile> _part(XFile file) async =>
      MultipartFile.fromBytes(await file.readAsBytes(), filename: file.name);

  /// POST /storage/upload → `{ url }`.
  Future<String> upload(XFile file, UploadContext context) async {
    final form = FormData.fromMap({'file': await _part(file), 'context': context.name});
    return asString(asJson(await _api.post('/storage/upload', data: form))['url']);
  }

  /// POST /storage/upload-multiple → `{ urls }` (máx. 5).
  Future<List<String>> uploadMany(List<XFile> files, UploadContext context) async {
    final form = FormData();
    for (final f in files.take(5)) {
      form.files.add(MapEntry('files', await _part(f)));
    }
    form.fields.add(MapEntry('context', context.name));
    return asStringList(asJson(await _api.post('/storage/upload-multiple', data: form))['urls']);
  }
}

/// Elegir una foto ya reducida (el backend acepta hasta 5 MB).
Future<XFile?> pickPhoto({ImageSource source = ImageSource.gallery, double? maxHeight}) =>
    ImagePicker().pickImage(source: source, maxWidth: 1600, maxHeight: maxHeight, imageQuality: 80);
