class AppConstants {
  // Configuración de red
  /// Backend NestJS: puerto 4000 y sin prefijo `/api`. Es el servidor por
  /// defecto del menú ☰ (se puede cambiar ahí sin recompilar) o con
  /// `flutter run --dart-define=API_URL=https://<tunel>`
  /// (emulador Android con el backend en la PC: `http://10.0.2.2:4000`).
  static const String baseUrl = String.fromEnvironment('API_URL', defaultValue: 'https://api.buyjastsell.app');
  static const int connectTimeoutInMs = 15000;
  static const int receiveTimeoutInMs = 15000;

  // Paginación
  static const int defaultPageSize = 20;

  // Claves de Storage
  static const String keyJwtToken = 'jwt_token';
  static const String keyCachedMe = 'cached_me';
  static const String keyTemp2faToken = 'temp_2fa_token';
  static const String keyIsFirstLaunch = 'is_first_launch';
  static const String keyThemeMode = 'theme_mode';
}
