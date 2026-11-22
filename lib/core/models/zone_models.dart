import 'dart:math' as math;

import '../constants/app_enums.dart';

// v4 (2026-10-14): la dirección escrita desapareció. Una ubicación es
// **zona de reparto** (la escribe el admin, con color) + **pin en el mapa** +
// referencia corta. Ver 08-cambios-desde-v3 §1.1 y 05-estados-y-reglas
// («Zonas»).

/// Zona de reparto del admin (`DeliveryZoneDto` / `DeliveryZoneViewEntity`):
/// barrio o sector de una ciudad, con su color para la etiqueta, el estante
/// y el chip.
class DeliveryZone {
  const DeliveryZone({
    required this.id,
    required this.name,
    required this.code,
    required this.color,
    required this.textColor,
    required this.city,
    required this.department,
    this.area = '',
    this.sortOrder = 0,
    this.isActive = true,
  });

  final String id;

  /// «Sopocachi».
  final String name;

  /// «SOP»: va en la etiqueta y en el estante (`LPZ-SOP-1A2B3C`).
  final String code;

  /// `#RRGGBB` de fondo.
  final String color;

  /// `#000000` o `#FFFFFF`: el que se lee sobre [color].
  final String textColor;
  final String city;
  final BolivianDepartment department;

  /// Área de reparto (`LA_PAZ:la paz el alto`). Solo en el listado.
  final String area;
  final int sortOrder;
  final bool isActive;

  /// `#E53935` → `0xFFE53935` (para `Color(...)`).
  int get colorValue => hexToArgb(color);
  int get textColorValue => hexToArgb(textColor, fallback: 0xFFFFFFFF);

  DeliveryZone copyWith({String? name, String? code, String? color, String? textColor, int? sortOrder, bool? isActive}) => DeliveryZone(
        id: id,
        name: name ?? this.name,
        code: code ?? this.code,
        color: color ?? this.color,
        textColor: textColor ?? this.textColor,
        city: city,
        department: department,
        area: area,
        sortOrder: sortOrder ?? this.sortOrder,
        isActive: isActive ?? this.isActive,
      );

  @override
  bool operator ==(Object other) => other is DeliveryZone && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// `#RRGGBB` (o `RRGGBB`) → ARGB opaco.
int hexToArgb(String hex, {int fallback = 0xFF9E9E9E}) {
  final h = hex.replaceAll('#', '').trim();
  if (h.length != 6) return fallback;
  final v = int.tryParse(h, radix: 16);
  return v == null ? fallback : 0xFF000000 | v;
}

/// Texto legible (negro o blanco) sobre un color, como el backend.
String readableTextColor(String hex) {
  final v = hexToArgb(hex);
  final r = (v >> 16) & 0xFF, g = (v >> 8) & 0xFF, b = v & 0xFF;
  final luminance = (0.299 * r + 0.587 * g + 0.114 * b) / 255;
  return luminance > 0.6 ? '#000000' : '#FFFFFF';
}

/// Horario de recepción del comprador (`receptionFrom`/`receptionTo`, hora
/// de Bolivia `HH:mm`). Ambos o ninguno; mínimo 60 min.
class ReceptionWindow {
  const ReceptionWindow(this.from, this.to);
  final String from;
  final String to;

  /// Minutos desde las 00:00 (`"15:30"` → 930). -1 si no es válido.
  static int minutesOf(String hhmm) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(hhmm.trim());
    if (m == null) return -1;
    final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
    if (h > 23 || min > 59) return -1;
    return h * 60 + min;
  }

  static String format(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

  int get fromMinutes => minutesOf(from);
  int get toMinutes => minutesOf(to);

  /// Error de validación (mismos textos que el backend) o null.
  String? get error {
    if (fromMinutes < 0 || toMinutes < 0) return 'Usa el formato HH:mm (por ejemplo 15:00)';
    if (toMinutes <= fromMinutes) return 'La hora final debe ser posterior a la inicial';
    if (toMinutes - fromMinutes < 60) return 'El horario de recepción debe ser de al menos 60 minutos';
    return null;
  }

  /// Intersección con otra franja; null si se cruzan menos de [minOverlap] minutos.
  ReceptionWindow? intersect(ReceptionWindow other, {int minOverlap = 60}) {
    final start = math.max(fromMinutes, other.fromMinutes);
    final end = math.min(toMinutes, other.toMinutes);
    if (end - start < minOverlap) return null;
    return ReceptionWindow(format(start), format(end));
  }

  String get label => '$from–$to';

  /// Desde `receptionFrom`/`receptionTo` (null si falta alguno).
  static ReceptionWindow? of(String? from, String? to) =>
      from == null || to == null || from.isEmpty || to.isEmpty ? null : ReceptionWindow(from, to);

  @override
  bool operator ==(Object other) => other is ReceptionWindow && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

/// Pin en el mapa.
class GeoPoint {
  const GeoPoint(this.lat, this.lng);
  final double lat;
  final double lng;

  /// Distancia en metros (haversine).
  double distanceTo(GeoPoint o) {
    const r = 6371000.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(o.lat - lat), dLng = rad(o.lng - lng);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rad(lat)) * math.cos(rad(o.lat)) * math.sin(dLng / 2) * math.sin(dLng / 2);
    return 2 * r * math.asin(math.min(1, math.sqrt(a)));
  }

  /// Punto a una fracción [t] (0..1) del camino recto hacia [o].
  GeoPoint lerp(GeoPoint o, double t) => GeoPoint(lat + (o.lat - lat) * t, lng + (o.lng - lng) * t);

  String get label => '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';

  @override
  bool operator ==(Object other) => other is GeoPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);
}

/// Centro aproximado de las ciudades principales (para abrir el mapa del
/// selector de pin cuando todavía no hay pin).
abstract final class CityCenters {
  static const Map<String, GeoPoint> _centers = {
    'La Paz': GeoPoint(-16.5000, -68.1300),
    'El Alto': GeoPoint(-16.5040, -68.1630),
    'Santa Cruz': GeoPoint(-17.7833, -63.1821),
    'Cochabamba': GeoPoint(-17.3895, -66.1568),
    'Sucre': GeoPoint(-19.0333, -65.2627),
    'Tarija': GeoPoint(-21.5355, -64.7296),
    'Oruro': GeoPoint(-17.9667, -67.1167),
    'Potosí': GeoPoint(-19.5836, -65.7531),
    'Trinidad': GeoPoint(-14.8333, -64.9000),
    'Cobija': GeoPoint(-11.0267, -68.7692),
  };

  static GeoPoint of(String city) => _centers[city] ?? const GeoPoint(-16.5000, -68.1300);

  /// Todas las ciudades con su centro (para ubicar al usuario por GPS).
  static Map<String, GeoPoint> get all => _centers;
}

/// Centro aproximado de las zonas conocidas, por ciudad y nombre (el back no
/// manda coordenadas de la zona). Sirve para abrir el mapa del pin en la
/// zona elegida y avisar si el pin queda lejos. Si la zona no está aquí se
/// usa el centro de la ciudad.
abstract final class ZoneCenters {
  static const Map<String, GeoPoint> _centers = {
    // La Paz
    'la paz|centro': GeoPoint(-16.4955, -68.1336),
    'la paz|casco viejo': GeoPoint(-16.4960, -68.1350),
    'la paz|san pedro': GeoPoint(-16.5030, -68.1390),
    'la paz|sopocachi': GeoPoint(-16.5095, -68.1260),
    'la paz|miraflores': GeoPoint(-16.4990, -68.1180),
    'la paz|villa fatima': GeoPoint(-16.4830, -68.1170),
    'la paz|obrajes': GeoPoint(-16.5250, -68.1050),
    'la paz|alto obrajes': GeoPoint(-16.5200, -68.0980),
    'la paz|villa san antonio': GeoPoint(-16.5050, -68.1060),
    'la paz|zona sur': GeoPoint(-16.5410, -68.0790),
    'la paz|calacoto': GeoPoint(-16.5420, -68.0780),
    'la paz|achumani': GeoPoint(-16.5300, -68.0700),
    'la paz|irpavi': GeoPoint(-16.5300, -68.0870),
    'la paz|cota cota': GeoPoint(-16.5420, -68.0650),
    'la paz|seguencoma': GeoPoint(-16.5360, -68.0960),
    'la paz|llojeta': GeoPoint(-16.5200, -68.1400),
    // El Alto
    'el alto|ciudad satelite': GeoPoint(-16.5285, -68.1590),
    'el alto|satelite': GeoPoint(-16.5285, -68.1590),
    'el alto|la ceja': GeoPoint(-16.5050, -68.1630),
    'el alto|ceja': GeoPoint(-16.5050, -68.1630),
    'el alto|villa adela': GeoPoint(-16.5200, -68.1950),
    'el alto|rio seco': GeoPoint(-16.4870, -68.1870),
    // Santa Cruz
    'santa cruz|centro': GeoPoint(-17.7834, -63.1821),
    'santa cruz|equipetrol': GeoPoint(-17.7660, -63.1960),
    'santa cruz|urbari': GeoPoint(-17.7930, -63.1950),
    'santa cruz|plan 3000': GeoPoint(-17.8150, -63.1300),
    // Cochabamba
    'cochabamba|centro': GeoPoint(-17.3935, -66.1570),
    'cochabamba|queru queru': GeoPoint(-17.3720, -66.1530),
    'cochabamba|cala cala': GeoPoint(-17.3770, -66.1660),
    'cochabamba|sarco': GeoPoint(-17.3800, -66.1780),
  };

  static String _norm(String s) => s
      .toLowerCase()
      .trim()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll(RegExp(r'\s+'), ' ');

  /// Centro de la zona si se conoce; null si no.
  static GeoPoint? known(DeliveryZone zone) => _centers['${_norm(zone.city)}|${_norm(zone.name)}'];

  /// Centro de la zona o, si no se conoce, el de su ciudad.
  static GeoPoint of(DeliveryZone zone) => known(zone) ?? CityCenters.of(zone.city);
}
