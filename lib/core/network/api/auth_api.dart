// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
//
// Los notifiers llaman a estos métodos cuando `AppEnv.useApi` es true
// (modo demo apagado en el menú ☰). En modo demo no se usan.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/dto.dart';
import '../json_utils.dart';

final authApiProvider = Provider<AuthApi>((ref) => AuthApi(ref.watch(apiClientProvider)));

/// Auth — auth.
class AuthApi {
  AuthApi(this._api);
  final ApiClient _api;

  /// Registrar usuario (comprador, o comprador + vendedor si envía ci)
  ///
  /// `POST /auth/register` — acceso: público (sin token).
  /// Respuesta: `AuthResponseDto`.
  Future<AuthResponseDto> register(RegisterDto body, {Options? options}) async => AuthResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.authRegister, data: body.toJson(), options: options)));

  /// Iniciar sesión con celular + contraseña
  ///
  /// `POST /auth/login` — acceso: público (sin token).
  /// Respuesta: `JSON libre`.
  /// Puede ser `AuthResponseDto` o `TwoFactorRequiredDto` (si tiene 2FA): ver si trae `tempToken`.
  Future<Json> login(LoginDto body, {Options? options}) async => asJson(await _api.send(ApiEndpoints.authLogin, data: body.toJson(), options: options));

  /// Subir foto del carnet para KYC (vendedor)
  ///
  /// `POST /auth/kyc/upload` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `KycUploadResponseDto`.
  /// Multipart: `file`, `ci`.
  Future<KycUploadResponseDto> uploadKyc(FormData body, {Options? options}) async => KycUploadResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.authUploadKyc, data: body, options: options)));

  /// Generar secreto 2FA y QR (vendedor)
  ///
  /// `POST /auth/2fa/generate` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `TwoFactorSecretDto`.
  Future<TwoFactorSecretDto> generate2FA({Options? options}) async => TwoFactorSecretDto.fromJson(asJson(await _api.send(ApiEndpoints.authGenerate2FA, options: options)));

  /// Activar 2FA confirmando un código (vendedor)
  ///
  /// `POST /auth/2fa/enable` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> enable2FA(TwoFactorTokenDto body, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.authEnable2FA, data: body.toJson(), options: options)));

  /// Desactivar 2FA (vendedor)
  ///
  /// `POST /auth/2fa/disable` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> disable2FA(TwoFactorTokenDto body, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.authDisable2FA, data: body.toJson(), options: options)));

  /// Completar el login con el código 2FA
  ///
  /// `POST /auth/2fa/verify` — acceso: `Authorization: Bearer <tempToken>` (el devuelto por /auth/login, válido 5 min) — NO el accessToken.
  /// Respuesta: `AuthResponseDto`.
  Future<AuthResponseDto> verify2FA(TwoFactorTokenDto body, {Options? options}) async => AuthResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.authVerify2FA, data: body.toJson(), options: options)));

  /// Solicitar email de recuperación de contraseña (enlace + código de 6 dígitos)
  ///
  /// `POST /auth/forgot-password` — acceso: público (sin token).
  /// El celular es opcional en [ForgotPasswordDto].
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> forgotPassword(
    ForgotPasswordDto body, {
    Options? options,
  }) async {
    final data = await _api.send(
      ApiEndpoints.authForgotPassword,
      data: body.toJson(),
      options: options,
    );
    return MessageResponseDto.fromJson(asJson(data));
  }

  /// Cambiar mi contraseña (con sesión iniciada)
  ///
  /// `POST /auth/change-password` — acceso: requiere `Authorization: Bearer <accessToken>` (cualquier rol).
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> changePassword(ChangePasswordDto body, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.authChangePassword, data: body.toJson(), options: options)));

  /// Restablecer contraseña (token del enlace o correo + código)
  ///
  /// `POST /auth/reset-password` — acceso: público (sin token).
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> resetPassword(ResetPasswordDto body, {Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.authResetPassword, data: body.toJson(), options: options)));
}
