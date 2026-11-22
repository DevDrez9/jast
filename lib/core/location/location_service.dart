import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/zone_models.dart';

/// GPS del teléfono (geolocator). Pide permiso solo cuando hace falta y
/// nunca lanza: si no hay permiso o servicio, devuelve null / no emite.
abstract final class LocationService {
  /// Permiso concedido (lo pide si todavía no se decidió).
  static Future<bool> ensurePermission() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      return p == LocationPermission.always || p == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  /// Posición actual o null.
  static Future<GeoPoint?> current() async {
    if (!await ensurePermission()) return null;
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      );
      return GeoPoint(pos.latitude, pos.longitude);
    } catch (_) {
      return null;
    }
  }

  /// Posiciones mientras se escucha (cada [distanceFilter] metros).
  ///
  /// [background]: el repartidor con ruta o envío en curso. Sigue mandando
  /// la ubicación con la pantalla apagada o la app en segundo plano:
  /// - Android: servicio en primer plano con la notificación fija
  ///   «Compartiendo tu ubicación» (permisos `FOREGROUND_SERVICE_LOCATION`).
  /// - iOS: `UIBackgroundModes: location` con el indicador azul.
  static Stream<LocationFix> watch({int distanceFilter = 15, bool background = false}) async* {
    if (!await ensurePermission()) return;
    yield* Geolocator.getPositionStream(
      locationSettings: _settings(distanceFilter, background),
    ).map(
      (p) => LocationFix(
        point: GeoPoint(p.latitude, p.longitude),
        at: p.timestamp,
        accuracy: p.accuracy,
        speed: p.speed,
        heading: p.heading,
      ),
    ).handleError((_) {});
  }
}

LocationSettings _settings(int distanceFilter, bool background) {
  if (!background || kIsWeb) {
    return LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: distanceFilter);
  }
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilter,
        intervalDuration: const Duration(seconds: 5),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Jast: compartiendo tu ubicación',
          notificationText: 'El cliente ve dónde estás mientras tienes una ruta o un envío en curso.',
          notificationChannelName: 'Ubicación del repartidor',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    case TargetPlatform.iOS:
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilter,
        activityType: ActivityType.automotiveNavigation,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      );
    default:
      return LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: distanceFilter);
  }
}

/// Una lectura del GPS (para `POST /rider/location`).
class LocationFix {
  const LocationFix({required this.point, required this.at, this.accuracy, this.speed, this.heading});
  final GeoPoint point;
  final DateTime at;
  final double? accuracy;
  final double? speed;
  final double? heading;
}
