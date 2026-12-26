import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api/auth_api.dart';
import '../../../core/network/api/contact_change_api.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/network/dto/dto.dart';
import '../../../core/network/json_utils.dart';
import 'me_profile.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.watch(apiClientProvider)));

/// `POST /users/me/contact-change` → `{ changeId, channel, sentTo, expiresAt }`.
class ContactChangeRequest {
  const ContactChangeRequest({required this.changeId, required this.channel, required this.sentTo, required this.expiresAt});

  factory ContactChangeRequest.fromJson(Json json) => ContactChangeRequest(
        changeId: asString(json['changeId']),
        channel: asString(json['channel'], 'EMAIL'),
        sentTo: asString(json['sentTo']),
        expiresAt: asDate(json['expiresAt']) ?? DateTime.now().add(const Duration(minutes: 10)),
      );

  final String changeId;

  /// `EMAIL` (hoy siempre) o `SMS`.
  final String channel;

  /// Destino enmascarado: `nu***@correo.com`.
  final String sentTo;
  final DateTime expiresAt;

  bool get bySms => channel == 'SMS';
}

/// Resultado de `POST /auth/login`: sesión directa o 2FA pendiente.
class LoginResult {
  const LoginResult.session(String this.accessToken) : tempToken = null;
  const LoginResult.twoFactor(String this.tempToken) : accessToken = null;
  final String? accessToken;
  final String? tempToken;
}

/// Endpoints de `/auth/*` y `/users/*` (03-guia-frontend §2).
class AuthRepository {
  AuthRepository(this._api);
  final ApiClient _api;

  /// POST /auth/register → `{ accessToken, user }`.
  Future<String> register({
    required String email,
    required String phone,
    required String password,
    required bool acceptTerms,
    required bool acceptPrivacy,
    String? ci,
    String? displayName,
  }) async {
    final body = RegisterDto(
      email: email,
      displayName: displayName == null || displayName.isEmpty ? null : displayName,
      phone: phone,
      password: password,
      ci: ci == null || ci.isEmpty ? null : ci,
      acceptTerms: acceptTerms,
      acceptPrivacy: acceptPrivacy,
    );
    final data = asJson(await _api.send(ApiEndpoints.authRegister, data: body.toJson()));
    return asString(data['accessToken']);
  }

  /// POST /auth/login (celular + contraseña).
  Future<LoginResult> login({required String phone, required String password}) async {
    final data = asJson(await _api.post('/auth/login', data: {'phone': phone, 'password': password}));
    final temp = data['tempToken'];
    if (temp != null) return LoginResult.twoFactor(temp.toString());
    return LoginResult.session(asString(data['accessToken']));
  }

  /// POST /auth/2fa/verify con `Authorization: Bearer <tempToken>`.
  Future<String> verifyTwoFactor({required String tempToken, required String code}) async {
    final data = asJson(await _api.post('/auth/2fa/verify', data: {'token': code}, options: ApiClient.bearer(tempToken)));
    return asString(data['accessToken']);
  }

  Future<MeProfile> me({String? sessionCheckToken, bool Function()? isSessionCheckCurrent}) async {
    final options = sessionCheckToken == null ? null : ApiClient.bearer(sessionCheckToken);
    options?.extra = {AuthInterceptor.sessionCheck: isSessionCheckCurrent};
    return MeProfile.fromJson(asJson(await _api.get('/users/me', options: options)));
  }

  Future<void> upgradeToSeller({required String ci}) =>
      _api.post('/users/upgrade-to-seller', data: {'ci': ci});


  /// La respuesta es la misma aunque los datos no coincidan con una cuenta.
  Future<void> forgotPassword(String email, {String? phone}) async {
    await AuthApi(_api).forgotPassword(
      ForgotPasswordDto(email: email, phone: phone),
    );
  }

  Future<void> resetPassword({required String token, required String password}) =>
      _api.post('/auth/reset-password', data: {'token': token, 'password': password});

  /// POST /auth/reset-password `{ email, code, password }`: código de 6
  /// dígitos del correo de recuperación (15 min, 5 intentos). Cierra las
  /// sesiones de los otros dispositivos.
  Future<void> resetPasswordWithCode({required String email, required String code, required String password}) =>
      _api.post('/auth/reset-password', data: {'email': email, 'code': code, 'password': password});

  /// POST /users/me/contact-change: pide el código para cambiar el correo o
  /// el celular (solo uno). 401 = contraseña actual incorrecta (la sesión
  /// sigue válida).
  Future<ContactChangeRequest> requestContactChange({String? email, String? phone, required String currentPassword}) async {
    final data = asJson(await _api.post('/users/me/contact-change', data: {
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      'currentPassword': currentPassword,
    }));
    return ContactChangeRequest.fromJson(data);
  }

  Future<void> cancelContactChange() async {
    await ContactChangeApi(_api).cancel();
  }

  /// POST /users/me/contact-change/:changeId/confirm → el perfil (igual que
  /// `GET /users/me`) + `accessToken`. El back cierra todas las sesiones,
  /// incluida la actual: hay que guardar el token nuevo.
  Future<({MeProfile me, String accessToken})> confirmContactChange(String changeId, String code) async {
    final data = asJson(await _api.post('/users/me/contact-change/$changeId/confirm', data: {'code': code}));
    final profile = Map<String, dynamic>.of(data);
    final accessToken = asString(profile.remove('accessToken'));
    return (me: MeProfile.fromJson(profile), accessToken: accessToken);
  }

  /// POST /auth/2fa/generate → `{ secret, qrCode }` (qrCode es un data URL).
  /// Con 2FA ya activo responde 400.
  Future<({String secret, String qrCode})> generateTwoFactor() async {
    final data = asJson(await _api.post('/auth/2fa/generate'));
    return (secret: asString(data['secret']), qrCode: asString(data['qrCode']));
  }

  Future<void> enableTwoFactor(String code) => _api.post('/auth/2fa/enable', data: {'token': code});

  Future<void> disableTwoFactor(String code) => _api.post('/auth/2fa/disable', data: {'token': code});
}
