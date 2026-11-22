/// Fechas relativas para los fixtures: el mock siempre «ocurrió hace poco».
/// Devuelven ISO-8601 UTC, igual que el backend.
library;

String ago({int days = 0, int hours = 0, int minutes = 0}) =>
    DateTime.now().subtract(Duration(days: days, hours: hours, minutes: minutes)).toUtc().toIso8601String();

String ahead({int days = 0, int hours = 0, int minutes = 0}) =>
    DateTime.now().add(Duration(days: days, hours: hours, minutes: minutes)).toUtc().toIso8601String();

/// Fecha fija de alta de los registros semilla.
final String seedCreatedAt = DateTime.utc(2026, 6, 1, 14).toIso8601String();
