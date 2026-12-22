// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Auth: registro, login, 2FA, KYC.

class AuthResponseDto {
  const AuthResponseDto({
    required this.accessToken,
    required this.user,
  });

  factory AuthResponseDto.fromJson(Json json) => AuthResponseDto(
        accessToken: asString(json['accessToken']),
        user: AuthUserDto.fromJson(asJson(json['user'])),
      );

  /// JWT de sesión. Mandarlo como `Authorization: Bearer <accessToken>`. Ej.: `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...`.
  final String accessToken;
  final AuthUserDto user;

  Json toJson() => {
        'accessToken': accessToken,
        'user': user.toJson(),
      };
}

class AuthUserDto {
  const AuthUserDto({
    required this.id,
    required this.email,
    required this.displayName,
    required this.roles,
  });

  factory AuthUserDto.fromJson(Json json) => AuthUserDto(
        id: asString(json['id']),
        email: asString(json['email']),
        displayName: asString(json['displayName']),
        roles: asStringList(json['roles']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `user@market.com`.
  final String email;
  /// Nombre visible (si no se indicó, derivado del correo) Ej.: `Daniela Rojas`.
  final String displayName;
  final List<String> roles;

  Json toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'roles': roles,
      };
}

class KycUploadResponseDto {
  const KycUploadResponseDto({
    required this.message,
    required this.url,
    required this.userId,
  });

  factory KycUploadResponseDto.fromJson(Json json) => KycUploadResponseDto(
        message: asString(json['message']),
        url: asString(json['url']),
        userId: asString(json['userId']),
      );

  /// Ej.: `KYC en proceso de verificación (Pendiente)`.
  final String message;
  /// Ej.: `http://localhost:3003/uploads/kyc/uuid.webp`.
  final String url;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;

  Json toJson() => {
        'message': message,
        'url': url,
        'userId': userId,
      };
}

class TwoFactorSecretDto {
  const TwoFactorSecretDto({
    required this.secret,
    required this.qrCode,
  });

  factory TwoFactorSecretDto.fromJson(Json json) => TwoFactorSecretDto(
        secret: asString(json['secret']),
        qrCode: asString(json['qrCode']),
      );

  /// Secreto base32 (para ingreso manual en la app autenticadora) Ej.: `JBSWY3DPEHPK3PXP`.
  final String secret;
  /// QR como data URL, se puede poner directo en el src de una imagen. Ej.: `data:image/png;base64,iVBORw0KGgo...`.
  final String qrCode;

  Json toJson() => {
        'secret': secret,
        'qrCode': qrCode,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class ChangePasswordDto {
  const ChangePasswordDto({
    required this.currentPassword,
    required this.newPassword,
  });

  /// Contraseña actual. Ej.: `Password123!`.
  final String currentPassword;
  /// Mismas reglas que en el registro. Ej.: `NuevaPassword123!`.
  final String newPassword;

  Json toJson() => {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class ForgotPasswordDto {
  const ForgotPasswordDto({
    required this.email,
    this.phone,
  });

  /// Ej.: `user@market.com`.
  final String email;
  final String? phone;

  Json toJson() => {
        'email': email,
        if (phone != null) 'phone': phone,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class LoginDto {
  const LoginDto({
    required this.phone,
    required this.password,
  });

  /// El login es por celular, no por email. Ej.: `+59177777777`.
  final String phone;
  /// Ej.: `Password123!`.
  final String password;

  Json toJson() => {
        'phone': phone,
        'password': password,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class RegisterDto {
  const RegisterDto({
    required this.email,
    this.displayName,
    required this.phone,
    required this.password,
    required this.acceptTerms,
    required this.acceptPrivacy,
    this.ci,
  });

  /// Ej.: `user@market.com`.
  final String email;
  /// Nombre visible (chat, reseñas, órdenes). Opcional: si no se envía se deriva del correo y se puede editar con PATCH /users/me. Ej.: `Daniela Rojas`.
  final String? displayName;
  /// Celular en formato internacional (+591...). Es el usuario para el login. Ej.: `+59177777777`.
  final String phone;
  /// Mínimo 8 caracteres, con mayúscula, minúscula y al menos un número o símbolo. Ej.: `Password123!`.
  final String password;
  /// Carnet de identidad. Si se envía, la cuenta se crea con roles BUYER + SELLER y una tienda con nombre provisional. Ej.: `1234567`.
  final String? ci;
  final bool acceptTerms;
  final bool acceptPrivacy;

  Json toJson() => {
        'email': email,
        if (displayName != null) 'displayName': displayName,
        'phone': phone,
        'password': password,
        if (ci != null) 'ci': ci,
        'acceptTerms': acceptTerms,
        'acceptPrivacy': acceptPrivacy,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class ResetPasswordDto {
  const ResetPasswordDto({
    this.token,
    this.email,
    this.code,
    required this.password,
  });

  /// Token recibido en el link del email (?token=...). Vence en 15 min. Alternativa: `email` + `code`. Ej.: `eyJhbGciOi...`.
  final String? token;
  /// Correo de la cuenta (junto con `code`, sin `token`) Ej.: `user@market.com`.
  final String? email;
  /// Código de 6 dígitos del correo de recuperación (junto con `email`, sin `token`). Vence en 15 min, 5 intentos. Ej.: `123456`.
  final String? code;
  /// Mismas reglas que en el registro. Ej.: `NuevaPassword123!`.
  final String password;

  Json toJson() => {
        if (token != null) 'token': token,
        if (email != null) 'email': email,
        if (code != null) 'code': code,
        'password': password,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class TwoFactorTokenDto {
  const TwoFactorTokenDto({
    required this.token,
  });

  /// Código de 6 dígitos de la app autenticadora (Google Authenticator, Authy…) Ej.: `123456`.
  final String token;

  Json toJson() => {
        'token': token,
      };
}
