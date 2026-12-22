/// Nombre visible (`displayName`): opcional en el registro, editable en
/// `PATCH /users/me`. Si queda vacío el backend lo deriva del correo.
String? validateDisplayName(String? val, {bool required = false}) {
  final v = (val ?? '').trim();
  if (v.isEmpty) return required ? 'Escribe tu nombre' : null;
  if (v.length < 2) return 'Mínimo 2 caracteres';
  if (v.length > 60) return 'Máximo 60 caracteres';
  return null;
}

/// Misma regla que el backend (RegisterDto / ResetPasswordDto): 8+
/// caracteres, mayúsculas, minúsculas y al menos un número o símbolo.
String? validateStrongPassword(String? val) {
  final v = val ?? '';
  if (v.length < 8) return 'Mínimo 8 caracteres';
  final hasUpper = v.contains(RegExp(r'[A-Z]'));
  final hasLower = v.contains(RegExp(r'[a-z]'));
  final hasDigitOrSymbol = v.contains(RegExp(r'[0-9\W_]'));
  if (!hasUpper || !hasLower || !hasDigitOrSymbol) {
    return 'Usa mayúsculas, minúsculas y al menos un número o símbolo';
  }
  return null;
}

/// Celular boliviano en formato local, sin el prefijo +591.
String? validateBolivianPhone(String? value) {
  final phone = (value ?? '').trim();
  if (phone.isEmpty) return 'Requerido';
  return RegExp(r'^[567]\d{7}$').hasMatch(phone)
      ? null
      : 'Celular boliviano de 8 dígitos';
}
