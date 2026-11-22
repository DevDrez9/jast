// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Notificaciones.

class BatchCountDto {
  const BatchCountDto({
    required this.count,
  });

  factory BatchCountDto.fromJson(Json json) => BatchCountDto(
        count: asInt(json['count']),
      );

  /// Cantidad de filas afectadas. Ej.: `3`.
  final int count;

  Json toJson() => {
        'count': count,
      };
}

class NotificationPageDto {
  const NotificationPageDto({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  factory NotificationPageDto.fromJson(Json json) => NotificationPageDto(
        items: [for (final e in asJsonList(json['items'])) NotificationEntity.fromJson(e)],
        page: asInt(json['page']),
        limit: asInt(json['limit']),
        total: asInt(json['total']),
      );

  final List<NotificationEntity> items;
  /// Ej.: `1`.
  final int page;
  /// Ej.: `20`.
  final int limit;
  /// Ej.: `3`.
  final int total;

  Json toJson() => {
        'items': [for (final e in items) e.toJson()],
        'page': page,
        'limit': limit,
        'total': total,
      };
}
