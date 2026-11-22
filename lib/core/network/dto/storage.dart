// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Subida de archivos.

class UploadMultipleResponseDto {
  const UploadMultipleResponseDto({
    required this.urls,
  });

  factory UploadMultipleResponseDto.fromJson(Json json) => UploadMultipleResponseDto(
        urls: asStringList(json['urls']),
      );

  final List<String> urls;

  Json toJson() => {
        'urls': urls,
      };
}

class UploadResponseDto {
  const UploadResponseDto({
    required this.url,
  });

  factory UploadResponseDto.fromJson(Json json) => UploadResponseDto(
        url: asString(json['url']),
      );

  /// Ej.: `http://localhost:3003/uploads/products/uuid.webp`.
  final String url;

  Json toJson() => {
        'url': url,
      };
}
