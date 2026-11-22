/// El backend no guarda nombres de personas (solo correo y celular). La app
/// muestra un nombre derivado del correo: `daniela.rojas@gmail.com` →
/// «Daniela Rojas». Si no hay correo, usa el celular o [fallback].
String displayNameFromEmail(String? email, {String? phone, String fallback = 'Usuario'}) {
  final local = (email ?? '').split('@').first.trim();
  if (local.isEmpty) return (phone == null || phone.isEmpty) ? fallback : phone;
  final words = local
      .split(RegExp(r'[._\-+]+'))
      .where((w) => w.isNotEmpty && !RegExp(r'^\d+$').hasMatch(w))
      .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
      .toList();
  return words.isEmpty ? local : words.join(' ');
}
