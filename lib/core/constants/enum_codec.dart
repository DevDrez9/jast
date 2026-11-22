/// Conversión entre los enums de la app (camelCase) y los del backend
/// (SCREAMING_SNAKE_CASE): `laPaz` ↔ `LA_PAZ`, `heldInEscrow` ↔
/// `HELD_IN_ESCROW`, `manualReview` ↔ `MANUAL_REVIEW`.
String enumToApi(Enum value) =>
    value.name.replaceAllMapped(RegExp(r'[A-Z]'), (m) => '_${m[0]}').toUpperCase();

T enumFromApi<T extends Enum>(List<T> values, Object? raw, T fallback) {
  if (raw == null) return fallback;
  final s = raw.toString();
  for (final v in values) {
    if (enumToApi(v) == s) return v;
  }
  return fallback;
}

T? enumFromApiOrNull<T extends Enum>(List<T> values, Object? raw) {
  if (raw == null) return null;
  final s = raw.toString();
  for (final v in values) {
    if (enumToApi(v) == s) return v;
  }
  return null;
}

extension EnumApiX on Enum {
  /// Valor que espera/devuelve el backend.
  String get api => enumToApi(this);
}
