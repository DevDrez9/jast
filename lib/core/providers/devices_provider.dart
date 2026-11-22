import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../auth/auth_provider.dart';
import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../network/api/devices_api.dart';
import '../network/api_call.dart';
import '../network/mappers/social_dto_mappers.dart';

export '../constants/app_enums.dart' show DevicePlatform;

// Dispositivos para notificaciones push (`/users/me/devices`, backend v3).
// El backend por ahora solo guarda los tokens: el envío con FCM llega
// después y el badge sigue por polling. En mock el token es simulado. Con la
// API se listan los dispositivos (`GET /users/me/devices`); el registro
// espera el token real de firebase_messaging ([DevicesNotifier.setPushToken]).

extension DevicePlatformX on DevicePlatform {
  String get label => switch (this) {
        DevicePlatform.android => 'Android',
        DevicePlatform.ios => 'iPhone',
        DevicePlatform.web => 'Navegador',
      };
}

/// `UserDeviceEntity`.
class UserDevice {
  const UserDevice({required this.token, required this.platform, required this.createdAt});
  final String token;
  final DevicePlatform platform;
  final DateTime createdAt;
}

DevicePlatform currentDevicePlatform() {
  if (kIsWeb) return DevicePlatform.web;
  return defaultTargetPlatform == TargetPlatform.iOS ? DevicePlatform.ios : DevicePlatform.android;
}

class DevicesNotifier extends StateNotifier<List<UserDevice>> {
  DevicesNotifier(this._ref, {bool loggedIn = false}) : super(const []) {
    if (AppEnv.useApi && loggedIn) load();
  }

  final Ref _ref;

  DevicesApi get _api => _ref.read(devicesApiProvider);

  /// GET /users/me/devices.
  Future<void> load() async {
    if (AppEnv.useMock) return;
    try {
      final list = [for (final d in await _api.list()) d.toDomain()];
      if (mounted) state = list;
    } catch (_) {}
  }

  /// Token FCM real (cuando se integre firebase_messaging): se registra al
  /// instante si hay sesión.
  void setPushToken(String token) {
    _thisToken = token;
    registerThisDevice();
  }

  /// Token de este teléfono (FCM). Se renueva solo; al cambiar hay que
  /// volver a registrarlo.
  /// Estático: el logout lo lee sin crear [devicesProvider] (que depende de
  /// la sesión y causaba CircularDependencyError desde [AuthNotifier]).
  static String? _thisToken;

  static String? get thisDeviceToken => _thisToken;

  /// POST /users/me/devices { token, platform }: al iniciar sesión y cada
  /// vez que FCM renueve el token. Si ya existe, el backend lo actualiza.
  void registerThisDevice() {
    if (AppEnv.useApi) {
      // Sin firebase_messaging todavía no hay token real que registrar.
      final token = _thisToken;
      if (token == null) return;
      apiTry(() => _api.register(registerDeviceDtoFrom(UserDevice(token: token, platform: currentDevicePlatform(), createdAt: DateTime.now()))))
          .then((_) => load());
      return;
    }
    final token = _thisToken ??= 'mock-fcm-${DateTime.now().millisecondsSinceEpoch}';
    if (state.any((d) => d.token == token)) return;
    state = [...state, UserDevice(token: token, platform: currentDevicePlatform(), createdAt: DateTime.now())];
  }

  /// DELETE /users/me/devices/:token al cerrar sesión.
  void unregisterThisDevice() {
    final token = _thisToken;
    if (token == null) return;
    if (AppEnv.useApi) apiTry(() => _api.remove(token));
    state = state.where((d) => d.token != token).toList();
  }
}

/// GET /users/me/devices.
final devicesProvider = StateNotifierProvider<DevicesNotifier, List<UserDevice>>((ref) {
  final scope = ref.watch(sessionScopeProvider);
  return DevicesNotifier(ref, loggedIn: scope != null);
});
