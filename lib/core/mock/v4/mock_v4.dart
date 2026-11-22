import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../../../features/notifications/domain/models/notification_model.dart';
import '../../auth/auth_provider.dart';
import '../../auth/auth_state.dart';
import '../../constants/app_enums.dart';
import '../../constants/delivery_zones.dart';
import '../../constants/enum_codec.dart';
import '../../error/app_exception.dart';
import '../../network/json_utils.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/featured_provider.dart';
import '../../providers/logistics_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/orders_provider.dart';
import '../../realtime/realtime_events.dart';
import '../fixtures/account_fixtures.dart';
import '../fixtures/v4_fixtures.dart';
import '../mock_backend.dart';
import '../mock_clock.dart';
import '../mock_seeds.dart';

part 'mock_v4_plans.dart';
part 'mock_v4_identity.dart';
part 'mock_v4_logistics.dart';
part 'mock_v4_shifts.dart';

/// Backend simulado de las funciones v4 (2026-10-14): zonas, depósitos,
/// rutas, custodia QR, rastreo, planes y suscripciones, premios de
/// destacado, identidad y turnos de reparto (05-11-2026).
///
/// Cada método es un endpoint: devuelve el JSON **con la forma exacta del
/// backend** (montos como string, enums SCREAMING_SNAKE, fechas ISO UTC) o
/// lanza [AppException] con el mismo mensaje y código que el servidor. Los
/// repositorios (`core/v4/v4_repository.dart`) lo pasan por `XDto.fromJson`,
/// el mismo camino que la respuesta real.
///
/// Las compras (órdenes, envíos, QR) siguen viviendo en [ordersProvider];
/// este mock las mueve con los ganchos `mock…` de `OrdersNotifier`.
final mockV4Provider = Provider<MockV4>((ref) {
  final mock = MockV4(ref);
  ref.onDispose(mock.dispose);
  return mock;
});

class MockV4 {
  MockV4(this._ref) {
    _seedPlansState();
    _seedIdentityState();
    _seedLogisticsState();
    _seedShifts();
  }

  final Ref _ref;
  final _store = _MockV4Store();
  final _logistics = _MockV4Logistics();
  final _random = Random();
  int _seq = 100;
  Timer? _ticker;

  String _newId(String prefix) => '${prefix}_${_seq++}';

  void dispose() => _ticker?.cancel();

  // ── Errores con la forma del backend ────────────────────────────────

  Never _bad(String message) => throw ValidationException(message);
  Never _notFound(String message) => throw ServerException(message, statusCode: 404);
  Never _forbidden(String message) => throw ServerException(message, statusCode: 403);
  Never _conflict(String message) => throw ServerException(message, statusCode: 409);


  // ── Sesión del mock ─────────────────────────────────────────────────

  AuthAuthenticated? get _auth {
    final a = _ref.read(authProvider);
    return a is AuthAuthenticated ? a : null;
  }

  AppRole get _role => _auth?.activeRole ?? AppRole.buyer;

  /// `User.id` de quien llama (cuentas de prueba del mock).
  String get _userId {
    switch (_role) {
      case AppRole.delivery:
        return _ref.read(currentRiderProvider)?.userId ?? 'user_52';
      case AppRole.warehouseOperator:
        return 'user_56';
      case AppRole.storeManager:
        return 'user_60';
      default:
        return MockSeeds.currentUserId;
    }
  }

  String get _sellerId => CatalogMockData.currentSellerId;

  OrdersNotifier get _orders => _ref.read(ordersProvider.notifier);

  void _notify(String title, String body, {NotificationType type = NotificationType.delivery, String category = 'Reparto', String? link}) =>
      _ref.read(notificationsProvider.notifier).notify(title, body, type: type, category: category, link: link);

  RealtimeBus get _bus => _ref.read(realtimeBusProvider);

  // ══ Zonas (`/delivery-zones`, `/admin/delivery-zones`) ═══════════════

  final List<Json> _zones = [for (final z in V4Fixtures.zones) Map<String, dynamic>.of(z)];

  Json? _zone(String? id) {
    if (id == null) return null;
    for (final z in _zones) {
      if (z['id'] == id) return z;
    }
    return null;
  }

  bool isZoneActive(String id) => _zone(id)?['isActive'] == true;

  /// `DeliveryZoneViewEntity`.
  Json? zoneView(String? id) {
    final z = _zone(id);
    if (z == null) return null;
    return {
      'id': z['id'],
      'name': z['name'],
      'code': z['code'],
      'color': z['color'],
      'textColor': z['textColor'],
      'city': z['city'],
      'department': z['department'],
    };
  }

  /// Centro de una zona (para abrir el mapa del pin).
  GeoPoint zoneCenter(String zoneId) {
    final known = V4Fixtures.zoneCenters[zoneId];
    if (known != null) return known;
    final z = _zone(zoneId);
    return CityCenters.of(asString(z?['city']));
  }

  bool _zoneMatches(Json z, BolivianDepartment? department, String? city) {
    if (department != null && z['department'] != department.api) return false;
    if (city != null && city.trim().isNotEmpty && DeliveryZones.normalizeCity(city) != DeliveryZones.normalizeCity(asString(z['city']))) {
      return false;
    }
    return true;
  }

  List<Json> _sortedZones(Iterable<Json> list) => list.toList()
    ..sort((a, b) {
      final c = asString(a['city']).compareTo(asString(b['city']));
      return c != 0 ? c : asInt(a['sortOrder']).compareTo(asInt(b['sortOrder']));
    });

  /// `GET /delivery-zones?department=&city=` (activas, públicas).
  List<Json> zones({BolivianDepartment? department, String? city}) => [
        for (final z in _sortedZones(_zones.where((z) => z['isActive'] == true && _zoneMatches(z, department, city))))
          {
            'id': z['id'],
            'department': z['department'],
            'city': z['city'],
            'area': z['area'],
            'name': z['name'],
            'code': z['code'],
            'color': z['color'],
            'textColor': z['textColor'],
            'sortOrder': z['sortOrder'],
          },
      ];

  Json _adminZone(Json z) {
    final addresses = _ref.read(addressesProvider).where((a) => a.zone?.id == z['id']).length;
    final stores = _ref.read(storePickupsProvider).values.where((p) => p.pickupZone?.id == z['id']).length;
    return {...z, '_count': {'addresses': addresses, 'stores': stores}};
  }

  /// `GET /admin/delivery-zones`.
  List<Json> adminZones({BolivianDepartment? department, String? city, bool includeInactive = false}) => [
        for (final z in _sortedZones(_zones.where((z) => (includeInactive || z['isActive'] == true) && _zoneMatches(z, department, city))))
          _adminZone(z),
      ];

  Json adminZone(String id) => _adminZone(_zone(id) ?? _notFound('Zona no encontrada'));

  String _areaOf(String department, String city) {
    final metro = DeliveryZones.zoneOf(city);
    final cities = DeliveryZones.metropolitan[metro] ?? [metro];
    return '$department:${cities.map((c) => c.toLowerCase()).join(' ')}';
  }

  void _checkZoneUnique({required String id, required String area, required String city, required String color, required String code}) {
    for (final z in _zones) {
      if (z['id'] == id || z['isActive'] != true) continue;
      if (z['area'] == area && asString(z['color']).toUpperCase() == color.toUpperCase()) {
        _conflict('El color $color ya lo usa la zona ${z['name']}');
      }
      if (DeliveryZones.normalizeCity(asString(z['city'])) == DeliveryZones.normalizeCity(city) &&
          asString(z['code']).toUpperCase() == code.toUpperCase()) {
        _conflict('El código $code ya lo usa la zona ${z['name']}');
      }
    }
  }

  static final _hex = RegExp(r'^#[0-9A-Fa-f]{6}$');

  /// `POST /admin/delivery-zones`.
  Json createZone({required BolivianDepartment department, required String city, required String name, required String code, required String color, int? sortOrder}) {
    if (name.trim().length < 2) _bad('El nombre de la zona es obligatorio');
    if (!RegExp(r'^[A-Za-z0-9]{2,6}$').hasMatch(code.trim())) _bad('El código debe tener de 2 a 6 letras o números');
    if (!_hex.hasMatch(color)) _bad('El color debe tener el formato #RRGGBB');
    final normalizedCity = DeliveryZones.normalizeCity(city);
    final area = _areaOf(department.api, normalizedCity);
    final id = _newId('zone');
    _checkZoneUnique(id: id, area: area, city: normalizedCity, color: color, code: code);
    final z = {
      'id': id,
      'department': department.api,
      'city': normalizedCity,
      'area': area,
      'name': name.trim(),
      'code': code.trim().toUpperCase(),
      'color': color.toUpperCase(),
      'textColor': readableTextColor(color),
      'sortOrder': sortOrder ?? _zones.where((x) => x['city'] == normalizedCity).length,
      'isActive': true,
      'createdAt': _now(),
      'updatedAt': _now(),
    };
    _zones.add(z);
    return _adminZone(z);
  }

  /// `PATCH /admin/delivery-zones/:id`.
  Json updateZone(String id, {String? name, String? code, String? color, int? sortOrder, bool? isActive}) {
    final z = _zone(id) ?? _notFound('Zona no encontrada');
    if (color != null && !_hex.hasMatch(color)) _bad('El color debe tener el formato #RRGGBB');
    final nextColor = color ?? asString(z['color']);
    final nextCode = code ?? asString(z['code']);
    if ((isActive ?? z['isActive'] == true)) {
      _checkZoneUnique(id: id, area: asString(z['area']), city: asString(z['city']), color: nextColor, code: nextCode);
    }
    if (name != null) z['name'] = name.trim();
    z['code'] = nextCode.toUpperCase();
    z['color'] = nextColor.toUpperCase();
    z['textColor'] = readableTextColor(nextColor);
    if (sortOrder != null) z['sortOrder'] = sortOrder;
    if (isActive != null) z['isActive'] = isActive;
    z['updatedAt'] = _now();
    return _adminZone(z);
  }

  /// `DELETE /admin/delivery-zones/:id` (desactiva).
  Json deactivateZone(String id) {
    final z = _zone(id) ?? _notFound('Zona no encontrada');
    z['isActive'] = false;
    z['updatedAt'] = _now();
    return {'message': 'Zona ${z['name']} desactivada: las direcciones que la usan deberán elegir otra'};
  }

  /// `GET /config/maps`: todavía no hay token de Mapbox (proveedor LOCAL).
  Json mapsConfig() => {
        'provider': 'LOCAL',
        'mapboxPublicToken': null,
        'styleUrl': 'mapbox://styles/mapbox/streets-v12',
        'optimizationV2': false,
      };

  // ══ Depósitos ═══════════════════════════════════════════════════════

  final List<Json> _warehouses = [for (final w in V4Fixtures.warehouses) Map<String, dynamic>.of(w)];
  final Map<String, List<Json>> _staff = {
    for (final e in V4Fixtures.warehouseStaff.entries) e.key: [for (final s in e.value) Map<String, dynamic>.of(s)],
  };

  Json? _warehouse(String? id) {
    if (id == null) return null;
    for (final w in _warehouses) {
      if (w['id'] == id) return w;
    }
    return null;
  }

  GeoPoint _warehousePin(Json w) => GeoPoint(asDouble(w['lat']), asDouble(w['lng']));

  /// Área de reparto → depósito activo (el estándar pasa por él).
  Map<String, ({String id, GeoPoint pin})> warehouseAreas() => {
        for (final w in _warehouses)
          if (w['isActive'] == true) DeliveryZones.zoneOf(asString(w['city'])): (id: asString(w['id']), pin: _warehousePin(w)),
      };

  Json _withStaff(Json w) => {...w, 'staff': _staff[w['id']] ?? const []};

  /// `GET /admin/warehouses`.
  List<Json> adminWarehouses() => [for (final w in _warehouses) _withStaff(w)];

  Json adminWarehouse(String id) => _withStaff(_warehouse(id) ?? _notFound('Depósito no encontrado'));

  void _validateWarehouseHours(Json w) {
    int m(String key) => ReceptionWindow.minutesOf(asString(w[key]));
    final start = m('routeWindowStart'), cutoff = m('routeCutoff'), dStart = m('deliveryWindowStart'), dEnd = m('deliveryWindowEnd');
    if ([start, cutoff, dStart, dEnd].any((v) => v < 0)) _bad('Los horarios deben tener el formato HH:mm');
    if (!(start < cutoff && cutoff <= dStart && dStart < dEnd)) {
      _bad('Horarios inválidos: routeWindowStart < routeCutoff ≤ deliveryWindowStart < deliveryWindowEnd');
    }
    final days = w['workDays'] is List ? w['workDays'] as List : const [];
    if (days.isEmpty) _bad('Indica al menos un día hábil');
    for (final d in days) {
      final n = asInt(d);
      if (n < 1 || n > 7) _bad('workDays: días del 1 (lunes) al 7 (domingo)');
    }
  }

  /// `POST /admin/warehouses`.
  Json createWarehouse(Json body) {
    final code = asString(body['code']).trim().toUpperCase();
    if (code.length < 2) _bad('El código del depósito es obligatorio');
    if (_warehouses.any((w) => w['code'] == code)) _conflict('Ya existe un depósito con el código $code');
    final city = DeliveryZones.normalizeCity(asString(body['city']));
    final w = <String, dynamic>{
      'id': _newId('wh'),
      'code': code,
      'name': asString(body['name']).trim(),
      'department': body['department'],
      'city': city,
      'zone': _areaOf(asString(body['department']), city),
      'address': asString(body['address']),
      'lat': asDouble(body['lat']).toString(),
      'lng': asDouble(body['lng']).toString(),
      'phone': body['phone'],
      'isActive': true,
      'routeWindowStart': body['routeWindowStart'] ?? '08:00',
      'routeCutoff': body['routeCutoff'] ?? '13:00',
      'deliveryWindowStart': body['deliveryWindowStart'] ?? '14:00',
      'deliveryWindowEnd': body['deliveryWindowEnd'] ?? '19:00',
      'workDays': [for (final d in (body['workDays'] as List? ?? const [1, 2, 3, 4, 5, 6])) asInt(d)],
      'maxStopsPerRun': body['maxStopsPerRun'] ?? 12,
      'maxPackagesPerRun': body['maxPackagesPerRun'] ?? 40,
      'lastAutoRoutedOn': null,
      'lastAutoDeliveryRoutedOn': null,
      'createdAt': _now(),
      'updatedAt': _now(),
    };
    _validateWarehouseHours(w);
    _warehouses.add(w);
    _staff[w['id'] as String] = [];
    return w;
  }

  /// `PATCH /admin/warehouses/:id`.
  Json updateWarehouse(String id, Json body) {
    final w = _warehouse(id) ?? _notFound('Depósito no encontrado');
    final next = {...w};
    for (final e in body.entries) {
      if (e.value == null) continue;
      if (e.key == 'workDays') {
        next['workDays'] = [for (final d in e.value as List) asInt(d)];
      } else if (e.key == 'lat' || e.key == 'lng') {
        next[e.key] = asDouble(e.value).toString();
      } else {
        next[e.key] = e.value;
      }
    }
    _validateWarehouseHours(next);
    w
      ..clear()
      ..addAll(next)
      ..['updatedAt'] = _now();
    return w;
  }

  /// `POST /admin/warehouses/:id/staff` (usuario existente o nuevo).
  Json addWarehouseStaff(String id, Json body) {
    final w = _warehouse(id) ?? _notFound('Depósito no encontrado');
    final staff = _staff.putIfAbsent(id, () => []);
    String userId;
    String email;
    String? name;
    String? phone;
    if (body['userId'] != null) {
      userId = asString(body['userId']);
      final u = AccountFixtures.userById(userId);
      if (u == null) _notFound('Usuario no encontrado');
      email = asString(u['email']);
      name = asStringOrNull(u['displayName']);
      phone = asStringOrNull(u['phone']);
    } else {
      email = asString(body['email']).trim().toLowerCase();
      phone = asStringOrNull(body['phone']);
      if (!email.contains('@')) _bad('Indica el correo del operador');
      if (asString(body['password']).length < 8) _bad('La contraseña debe tener al menos 8 caracteres');
      userId = _newId('user');
      name = asStringOrNull(body['displayName']);
    }
    if (staff.any((s) => asJson(s['user'])['id'] == userId)) _conflict('Ese usuario ya es operador de ${w['name']}');
    staff.add({
      'id': _newId('whs'),
      'isActive': true,
      'user': {'id': userId, 'email': email, 'displayName': name, 'phone': phone},
    });
    return _withStaff(w);
  }

  /// `DELETE /admin/warehouses/:id/staff/:staffId`.
  Json removeWarehouseStaff(String id, String staffId) {
    final w = _warehouse(id) ?? _notFound('Depósito no encontrado');
    _staff[id]?.removeWhere((s) => s['id'] == staffId);
    return _withStaff(w);
  }

  /// Depósito del operador logueado (o el que elige el admin).
  Json _myWarehouse(String? warehouseId) {
    if (warehouseId != null) return _warehouse(warehouseId) ?? _notFound('Depósito no encontrado');
    if (_role == AppRole.warehouseOperator) {
      for (final e in _staff.entries) {
        if (e.value.any((s) => asJson(s['user'])['id'] == _userId)) return _warehouse(e.key)!;
      }
      _forbidden('No eres operador de ningún depósito');
    }
    return _warehouses.first;
  }

  /// `GET /warehouse/me`.
  Json myWarehouse({String? warehouseId}) => _myWarehouse(warehouseId);
}

// Ayudas de fecha y dinero del mock v4 (de librería: las usan las
// extensiones de los `part`, que no pueden llamar estáticos sin calificar).
String _now() => DateTime.now().toUtc().toIso8601String();
String? _iso(DateTime? d) => d?.toUtc().toIso8601String();
String _money(double v) => MockBackend.money(v);
