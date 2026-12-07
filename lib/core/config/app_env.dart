import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

/// Configuración por entorno, elegida **en la app** (menú ☰ → «Modo demo»).
///
/// - **Modo demo** (por defecto solo en debug; las builds release van al servidor): la app imita el flujo completo con datos de
///   ejemplo y no hace ninguna petición al backend.
/// - **Modo servidor**: todos los providers llaman a la API real en
///   [apiUrl] (Auth, catálogo, tienda, carrito, checkout, pago, compras,
///   ventas, reparto, chat, notificaciones, reseñas, soporte, destacados,
///   ofertas, encargados y panel de admin) y escuchan Socket.IO.
///
/// El valor se guarda en el teléfono. Cambiarlo cierra la sesión y reinicia
/// la app ([AppRestart]) para que cada provider arranque con la fuente
/// correcta. Valores iniciales sin tocar el menú:
/// ```
/// flutter run --dart-define=USE_MOCK=false \
///   --dart-define=API_URL=https://82xmdjxm-4000.brs.devtunnels.ms
/// ```
class AppEnv {
  static const _kDemoMode = 'app_demo_mode';
  static const _kApiUrl = 'app_api_url';

  /// Valor por defecto si nunca se tocó el switch.
  static const bool _demoByDefault = bool.fromEnvironment('USE_MOCK', defaultValue: !kReleaseMode);

  /// `--dart-define=ALLOW_DEMO=false` (versión para testers o tiendas):
  /// la app usa **siempre** el servidor de `API_URL`, sin el switch «Modo
  /// demo» ni el editor de servidor en el menú. Ver `compilar_testers.bat`.
  static const bool allowDemo = bool.fromEnvironment('ALLOW_DEMO', defaultValue: !kReleaseMode);

  static bool _demo = _demoByDefault;
  static String _apiUrl = AppConstants.baseUrl;

  /// true: los providers usan datos de ejemplo. false: llaman a la API.
  static bool get useMock => _demo;

  static bool get useApi => !_demo;

  /// Modo demo activo (lo que muestra el switch del menú).
  static bool get isDemo => _demo;

  /// Servidor de la API (sin `/` final ni prefijo `/api`).
  static String get apiUrl => _apiUrl;

  /// Servidor de `--dart-define=API_URL` (o localhost).
  static String get defaultApiUrl => AppConstants.baseUrl;

  /// Lee la configuración guardada. Llamar en `main()` antes de `runApp`.
  static void load(SharedPreferences prefs) {
    if (!allowDemo) {
      _demo = false;
      _apiUrl = AppConstants.baseUrl;
      return;
    }
    _demo = prefs.getBool(_kDemoMode) ?? _demoByDefault;
    _apiUrl = normalizeUrl(prefs.getString(_kApiUrl)) ?? AppConstants.baseUrl;
  }

  /// Guarda el modo y el servidor. El cambio se aplica al reiniciar la app.
  static Future<void> save(SharedPreferences prefs, {required bool demo, String? apiUrl}) async {
    if (!allowDemo) return;
    _demo = demo;
    await prefs.setBool(_kDemoMode, demo);
    final url = normalizeUrl(apiUrl);
    if (url != null) {
      _apiUrl = url;
      await prefs.setString(_kApiUrl, url);
    }
  }

  /// `https://host:4000/` → `https://host:4000`. null si no es una URL http(s).
  static String? normalizeUrl(String? raw) {
    if (raw == null) return null;
    var url = raw.trim();
    if (url.isEmpty) return null;
    if (!url.startsWith('http://') && !url.startsWith('https://')) url = 'https://$url';
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return null;
    return url;
  }
}
