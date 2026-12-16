/// Formatos únicos de JOTA. Toda la app muestra dinero y fechas con estos
/// helpers (skill jota-design-taste §2.2): nada de `'${price} Bs'` suelto.
library;

const _months = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

/// `Bs 11.500` / `Bs 1.387,50`. Convención boliviana: punto para miles,
/// coma para decimales. Solo muestra centavos si existen, salvo [forceDecimals].
String formatBs(num amount, {bool forceDecimals = false}) {
  final negative = amount < 0;
  final cents = (amount.abs() * 100).round();
  final whole = cents ~/ 100;
  final fraction = cents % 100;

  final digits = whole.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) buffer.write('.');
  }

  final showDecimals = forceDecimals || fraction != 0;
  final decimals = showDecimals ? ',${fraction.toString().padLeft(2, '0')}' : '';
  return '${negative ? '-' : ''}Bs $buffer$decimals';
}

/// `29 sep` si es de este año; `29 sep 2025` si es de otro año (o con
/// [withYear]).
String formatDate(DateTime date, {bool withYear = false, DateTime? now}) {
  final sameYear = date.year == (now ?? DateTime.now()).year;
  return withYear || !sameYear
      ? '${date.day} ${_months[date.month - 1]} ${date.year}'
      : '${date.day} ${_months[date.month - 1]}';
}

/// `29 sep, 14:05`
String formatDateTime(DateTime date) {
  final h = date.hour.toString().padLeft(2, '0');
  final m = date.minute.toString().padLeft(2, '0');
  return '${date.day} ${_months[date.month - 1]}, $h:$m';
}

/// `Hace 5 min`, `Hace 3 h`, `Ayer`, `12 sep`
String formatRelative(DateTime date, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final diff = reference.difference(date);
  if (diff.inMinutes < 1) return 'Ahora';
  if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
  if (diff.inDays == 1) return 'Ayer';
  if (diff.inDays < 7) return 'Hace ${diff.inDays} días';
  return '${date.day} ${_months[date.month - 1]}';
}

final _uuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-');

/// Código corto de la orden que ve el cliente.
/// - Id del back (UUID): `#JST-` + los **primeros 8 caracteres** del id
///   (`98440abc-…` → `#JST-98440ABC`). Así lo busca `GET /admin/orders?q=`.
/// - Ids del demo (`ORD-98402`): `#JST-98402`.
String formatOrderCode(String id) {
  if (_uuid.hasMatch(id)) return '#JST-${id.substring(0, 8).toUpperCase()}';
  final digits = id.replaceAll(RegExp(r'[^0-9]'), '');
  final padded = digits.isEmpty ? id.toUpperCase() : digits.padLeft(5, '0');
  return '#JST-$padded';
}

/// Id corto para mostrar (envíos, tickets): UUID → `#` + los primeros 8
/// caracteres (`97bf24ad-…` → `97BF24AD`); otros ids, tal cual. El UUID
/// completo desbordaba las tarjetas (prueba 29-10).
String formatShortId(String id) => _uuid.hasMatch(id) ? id.substring(0, 8).toUpperCase() : id;

final _uuidAnywhere = RegExp(r'#?\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b');

/// Acorta los UUID que el back mete en textos («Disputa del pedido
/// 06b14f02-…», «Recibimos tu consulta #17e40ca6-…»): después de «pedido» u
/// «orden» queda el código de la orden (`#JST-06B14F02`); el resto, `#17E40CA6`.
String shortenUuids(String text) => text.replaceAllMapped(_uuidAnywhere, (m) {
      final raw = m[0]!.replaceFirst('#', '');
      final before = text.substring(0, m.start).toLowerCase();
      final isOrder = RegExp(r'(pedido|orden)\s*$').hasMatch(before);
      return isOrder ? formatOrderCode(raw) : '#${raw.substring(0, 8).toUpperCase()}';
    });

/// Lo que escribe el admin en el buscador de órdenes → `q`: `#JST-98440ABC`
/// o `jst98440abc` → `98440abc` (los ids del back van en minúsculas). El
/// resto (correo, celular, tienda) va tal cual.
String orderSearchQuery(String raw) {
  final t = raw.trim();
  final m = RegExp(r'^#?\s*JST[-\s]?([0-9A-Za-z-]+)$', caseSensitive: false).firstMatch(t);
  if (m != null) return m.group(1)!.toLowerCase();
  return t;
}

/// `4,7`
String formatRating(double rating) =>
    rating.toStringAsFixed(1).replaceAll('.', ',');

/// `mm:ss`
String formatCountdown(int totalSeconds) {
  final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final s = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// Celular boliviano listo para el back: sin espacios, guiones ni
/// paréntesis y con `+591` (`'+591 7000 0002'` → `'+59170000002'`,
/// `'70000002'` → `'+59170000002'`). El back rechaza los espacios
/// («Teléfono inválido»).
String normalizeBoPhone(String raw) {
  final cleaned = raw.trim().replaceAll(RegExp(r'[\s\-().]'), '');
  if (cleaned.isEmpty) return cleaned;
  if (RegExp(r'^[567]\d{7}$').hasMatch(cleaned)) return '+591$cleaned';
  if (RegExp(r'^591\d{8}$').hasMatch(cleaned)) return '+$cleaned';
  return cleaned;
}

/// Celular boliviano para mostrar: `'+59170000002'` o `'70000002'` →
/// `'+591 7000 0002'`. Si no es un celular de 8 dígitos se deja como está.
String formatBoPhone(String? raw) {
  if (raw == null) return '';
  final n = normalizeBoPhone(raw);
  final m = RegExp(r'^\+591(\d{4})(\d{4})$').firstMatch(n);
  return m == null ? raw : '+591 ${m.group(1)} ${m.group(2)}';
}

/// Da formato a los celulares `+591XXXXXXXX` que vengan dentro de un texto
/// («correo · +59170000002» → «correo · +591 7000 0002»).
String formatPhonesIn(String text) =>
    text.replaceAllMapped(RegExp(r'\+591(\d{4})(\d{4})\b'), (m) => '+591 ${m.group(1)} ${m.group(2)}');
