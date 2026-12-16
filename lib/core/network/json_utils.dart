/// Helpers de parseo para las respuestas del backend.
/// - Montos (`Decimal`) llegan como **string** ("5500.5").
/// - Campos opcionales llegan como `null`.
/// - Fechas en ISO-8601 UTC.
typedef Json = Map<String, dynamic>;

double asDouble(dynamic v, [double fallback = 0]) {
  if (v == null) return fallback;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? fallback;
}

int? asIntOrNull(dynamic v) => v is num ? v.toInt() : int.tryParse(v?.toString() ?? '');

int asInt(dynamic v, [int fallback = 0]) {
  if (v == null) return fallback;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? fallback;
}

String asString(dynamic v, [String fallback = '']) => v == null ? fallback : v.toString();

String? asStringOrNull(dynamic v) => v?.toString();

bool asBool(dynamic v, [bool fallback = false]) => v is bool ? v : fallback;

DateTime? asDate(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

/// Fecha de solo día (`2026-11-20`) como medianoche **local**. Antes el back
/// mandaba `2026-11-20T00:00:00.000Z`, que en Bolivia (UTC-4) caía el 19 a las
/// 20:00 y se mostraba un día antes: de cualquiera de las dos formas se toman
/// solo año, mes y día.
DateTime? asDay(dynamic v) {
  if (v == null) return null;
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(v.toString());
  if (m == null) return asDate(v);
  return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
}

Json asJson(dynamic v) => v is Map<String, dynamic> ? v : (v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{});

Json? asJsonOrNull(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : null;

List<Json> asJsonList(dynamic v) => v is List ? [for (final e in v) asJson(e)] : const [];

List<String> asStringList(dynamic v) => v is List ? [for (final e in v) e.toString()] : const [];
