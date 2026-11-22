import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Notificaciones push con Firebase Cloud Messaging.
///
/// Queda **apagado** mientras no exista la configuración de Firebase del
/// proyecto Jast:
/// - Android: `android/app/google-services.json`
/// - iOS: `ios/Runner/GoogleService-Info.plist`
///
/// Sin esos archivos `Firebase.initializeApp()` falla, [available] queda en
/// false y la app sigue como antes (avisos dentro de la app, cada 60 s y por
/// el socket). No hay que tocar código al agregarlos: basta con volver a
/// compilar.
class PushService {
  PushService._();

  /// Firebase quedó configurado en este teléfono.
  static bool available = false;

  /// Llamar en `main()` antes de `runApp`. Nunca lanza.
  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);
      available = true;
    } catch (e) {
      available = false;
      if (kDebugMode) debugPrint('Push desactivado (sin configuración de Firebase): $e');
    }
  }

  static FirebaseMessaging get _fm => FirebaseMessaging.instance;

  /// Pide permiso (Android 13+ e iOS) y devuelve el token, o null.
  static Future<String?> requestToken() async {
    if (!available) return null;
    try {
      final settings = await _fm.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return null;
      // iOS: muestra la notificación también con la app abierta.
      await _fm.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      return await _fm.getToken();
    } catch (_) {
      return null;
    }
  }

  static Stream<String> get onTokenRefresh => available ? _fm.onTokenRefresh : const Stream.empty();

  /// Mensajes con la app abierta (Android no los muestra solo).
  static Stream<RemoteMessage> get onMessage => available ? FirebaseMessaging.onMessage : const Stream.empty();

  /// El usuario tocó una notificación con la app en segundo plano.
  static Stream<RemoteMessage> get onMessageOpenedApp =>
      available ? FirebaseMessaging.onMessageOpenedApp : const Stream.empty();

  /// La notificación que abrió la app cerrada.
  static Future<RemoteMessage?> initialMessage() async {
    if (!available) return null;
    try {
      return await _fm.getInitialMessage();
    } catch (_) {
      return null;
    }
  }

  /// Al cerrar sesión: el token deja de servir para esta cuenta.
  static Future<void> deleteToken() async {
    if (!available) return;
    try {
      await _fm.deleteToken();
    } catch (_) {}
  }

  /// Los avisos SYSTEM de programación e inicio de live usan `/lives/:id`.
  /// `link` del back (`/orders/:id`, `/shipments/:id`…) que viene en `data`.
  static String? linkOf(RemoteMessage m) {
    final link = m.data['link'] ?? m.data['route'] ?? m.data['url'];
    return link is String && link.startsWith('/') ? link : null;
  }
}

/// Mensajes con la app cerrada: el sistema muestra la notificación; aquí no
/// hace falta hacer nada más.
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}
