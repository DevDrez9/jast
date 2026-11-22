import '../../models/zone_models.dart';
import '../../network/json_utils.dart';
import '../mock_clock.dart';

/// Datos v4 (2026-10-14) con la forma del backend: zonas de reparto
/// (`AdminDeliveryZoneDto`), depósitos (`WarehouseEntity`) y planes
/// (`PlanWithBenefitsDto`). Alineados con el seed de staging: zonas de La Paz
/// (Centro, Sopocachi, Zona Sur, Miraflores), El Alto (Ciudad Satélite) y
/// Santa Cruz (Centro, Equipetrol); depósitos LPZ y SCZ. El mock agrega
/// Cochabamba (zona y depósito) para que los productos de SportLine se
/// puedan comprar, y una zona desactivada (Obrajes) para probar el error del
/// checkout.
abstract final class V4Fixtures {
  // ── Zonas ──────────────────────────────────────────────────────────

  static Json _zone(String id, String dept, String city, String area, String name, String code, String color,
          {int sortOrder = 0, bool isActive = true}) =>
      {
        'id': id,
        'department': dept,
        'city': city,
        'area': area,
        'name': name,
        'code': code,
        'color': color,
        'textColor': readableTextColor(color),
        'sortOrder': sortOrder,
        'isActive': isActive,
        'createdAt': seedCreatedAt,
        'updatedAt': seedCreatedAt,
      };

  static const _lpzArea = 'LA_PAZ:la paz el alto';
  static const _sczArea = 'SANTA_CRUZ:santa cruz';
  static const _cbbArea = 'COCHABAMBA:cochabamba';

  /// `GET /admin/delivery-zones?includeInactive=true`.
  static final List<Json> zones = [
    _zone('zone_lpz_cen', 'LA_PAZ', 'La Paz', _lpzArea, 'Centro', 'CEN', '#1E88E5', sortOrder: 0),
    _zone('zone_lpz_sop', 'LA_PAZ', 'La Paz', _lpzArea, 'Sopocachi', 'SOP', '#E53935', sortOrder: 1),
    _zone('zone_lpz_sur', 'LA_PAZ', 'La Paz', _lpzArea, 'Zona Sur', 'SUR', '#43A047', sortOrder: 2),
    _zone('zone_lpz_mir', 'LA_PAZ', 'La Paz', _lpzArea, 'Miraflores', 'MIR', '#FDD835', sortOrder: 3),
    _zone('zone_lpz_obr', 'LA_PAZ', 'La Paz', _lpzArea, 'Obrajes', 'OBR', '#6D4C41', sortOrder: 4, isActive: false),
    _zone('zone_alt_sat', 'LA_PAZ', 'El Alto', _lpzArea, 'Ciudad Satélite', 'SAT', '#8E24AA', sortOrder: 0),
    _zone('zone_scz_cen', 'SANTA_CRUZ', 'Santa Cruz', _sczArea, 'Centro', 'CEN', '#1E88E5', sortOrder: 0),
    _zone('zone_scz_eqp', 'SANTA_CRUZ', 'Santa Cruz', _sczArea, 'Equipetrol', 'EQP', '#FB8C00', sortOrder: 1),
    _zone('zone_cbb_cen', 'COCHABAMBA', 'Cochabamba', _cbbArea, 'Centro', 'CEN', '#00897B', sortOrder: 0),
  ];

  /// Centro de cada zona (solo mock: abre el mapa del pin ahí).
  static const Map<String, GeoPoint> zoneCenters = {
    'zone_lpz_cen': GeoPoint(-16.4955, -68.1336),
    'zone_lpz_sop': GeoPoint(-16.5095, -68.1260),
    'zone_lpz_sur': GeoPoint(-16.5410, -68.0790),
    'zone_lpz_mir': GeoPoint(-16.4990, -68.1180),
    'zone_lpz_obr': GeoPoint(-16.5250, -68.1050),
    'zone_alt_sat': GeoPoint(-16.5285, -68.1590),
    'zone_scz_cen': GeoPoint(-17.7834, -63.1821),
    'zone_scz_eqp': GeoPoint(-17.7660, -63.1960),
    'zone_cbb_cen': GeoPoint(-17.3935, -66.1570),
  };

  static Json? zoneById(String? id) {
    if (id == null) return null;
    for (final z in zones) {
      if (z['id'] == id) return z;
    }
    return null;
  }

  /// `DeliveryZoneViewEntity` (lo que viene dentro de direcciones, envíos y paradas).
  static Json? zoneView(String? id) {
    final z = zoneById(id);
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

  /// Pin cerca del centro de la zona (desplazamiento fijo en metros aprox.).
  static GeoPoint pinIn(String zoneId, {double dLat = 0, double dLng = 0}) {
    final c = zoneCenters[zoneId] ?? const GeoPoint(-16.5, -68.13);
    return GeoPoint(c.lat + dLat, c.lng + dLng);
  }

  // ── Depósitos ──────────────────────────────────────────────────────

  static Json _warehouse(String id, String code, String name, String dept, String city, String area, String address,
          double lat, double lng, String phone) =>
      {
        'id': id,
        'code': code,
        'name': name,
        'department': dept,
        'city': city,
        'zone': area,
        'address': address,
        'lat': lat.toString(),
        'lng': lng.toString(),
        'phone': phone,
        'isActive': true,
        'routeWindowStart': '08:00',
        'routeCutoff': '13:00',
        'deliveryWindowStart': '14:00',
        'deliveryWindowEnd': '19:00',
        'workDays': [1, 2, 3, 4, 5, 6],
        'maxStopsPerRun': 12,
        'maxPackagesPerRun': 40,
        'lastAutoRoutedOn': null,
        'lastAutoDeliveryRoutedOn': null,
        'createdAt': seedCreatedAt,
        'updatedAt': seedCreatedAt,
      };

  /// `GET /admin/warehouses` (sin `staff`; el mock lo agrega).
  static final List<Json> warehouses = [
    _warehouse('wh_lpz', 'LPZ', 'Depósito La Paz', 'LA_PAZ', 'La Paz', _lpzArea, 'Av. Montes #1020, zona Challapampa',
        -16.4930, -68.1420, '+591 22450011'),
    _warehouse('wh_scz', 'SCZ', 'Depósito Santa Cruz', 'SANTA_CRUZ', 'Santa Cruz', _sczArea,
        'Av. Grigotá #2250, 3er anillo', -17.8010, -63.1880, '+591 33520022'),
    _warehouse('wh_cbb', 'CBB', 'Depósito Cochabamba', 'COCHABAMBA', 'Cochabamba', _cbbArea,
        'Av. Petrolera km 2', -17.4100, -66.1450, '+591 44330033'),
  ];

  /// Operadores de cada depósito (`WarehouseStaffDto`).
  static final Map<String, List<Json>> warehouseStaff = {
    'wh_lpz': [
      {
        'id': 'whs_1',
        'isActive': true,
        'user': {'id': 'user_56', 'email': 'deposito@jast.test', 'displayName': 'Óscar Limachi', 'phone': '+59170000009'},
      },
    ],
    'wh_scz': [],
    'wh_cbb': [],
  };

  // ── Planes ─────────────────────────────────────────────────────────

  static Json _option(String id, String planId, String period, String price, String commission) => {
        'id': id,
        'planId': planId,
        'billingPeriod': period,
        'price': price,
        'commissionPercentage': commission,
        'isActive': true,
        'createdAt': seedCreatedAt,
        'updatedAt': seedCreatedAt,
      };

  /// `GET /admin/plans` / `GET /plans` (sin `benefits`: los arma el mock).
  static final List<Json> plans = [
    {
      'id': 'plan_basico',
      'code': 'BASICO',
      'name': 'Particular',
      'description': 'Para vender de vez en cuando. Solo pagas comisión por venta.',
      'isActive': true,
      'isPublic': true,
      'isDefault': true,
      'salesLimitPerPeriod': 20,
      'activeProductsLimit': 5,
      'fallbackPlanId': null,
      'hasEarningsReport': false,
      'hasLivesWithoutVerification': false,
      'featuredEverySales': null,
      'featuredRewardDays': 7,
      'sortOrder': 0,
      'options': [_option('opt_basico_none', 'plan_basico', 'NONE', '0', '7')],
      'createdAt': seedCreatedAt,
      'updatedAt': seedCreatedAt,
      'deletedAt': null,
    },
    {
      'id': 'plan_pro',
      'code': 'PRO',
      'name': 'Segunda Mano Pro',
      'description': 'Más ventas al mes, menos comisión y reporte de ganancias.',
      'isActive': true,
      'isPublic': true,
      'isDefault': false,
      'salesLimitPerPeriod': 200,
      'activeProductsLimit': 50,
      'fallbackPlanId': 'plan_basico',
      'hasEarningsReport': true,
      'hasLivesWithoutVerification': false,
      'featuredEverySales': null,
      'featuredRewardDays': 7,
      'sortOrder': 1,
      'options': [
        _option('opt_pro_none', 'plan_pro', 'NONE', '0', '6'),
        _option('opt_pro_month', 'plan_pro', 'MONTHLY', '149', '4.5'),
        _option('opt_pro_year', 'plan_pro', 'ANNUAL', '1428', '4.5'),
      ],
      'createdAt': seedCreatedAt,
      'updatedAt': seedCreatedAt,
      'deletedAt': null,
    },
    {
      'id': 'plan_oficial',
      'code': 'OFICIAL',
      'name': 'Tienda Oficial',
      'description': 'Para tiendas formales: sin límites, la comisión más baja y destacados de premio.',
      'isActive': true,
      'isPublic': true,
      'isDefault': false,
      'salesLimitPerPeriod': null,
      'activeProductsLimit': null,
      'fallbackPlanId': 'plan_basico',
      'hasEarningsReport': true,
      'hasLivesWithoutVerification': true,
      // En el mock el premio llega cada 10 ventas para poder verlo.
      'featuredEverySales': 10,
      'featuredRewardDays': 7,
      'sortOrder': 2,
      'options': [
        _option('opt_oficial_month', 'plan_oficial', 'MONTHLY', '399', '2.8'),
        _option('opt_oficial_year', 'plan_oficial', 'ANNUAL', '3828', '2.5'),
      ],
      'createdAt': seedCreatedAt,
      'updatedAt': seedCreatedAt,
      'deletedAt': null,
    },
  ];

  /// `benefits[]` de un plan (`PlanBenefitDto`), como los arma el backend.
  static List<Json> benefitsOf(Json plan) => [
        if (plan['hasEarningsReport'] == true)
          {'code': 'EARNINGS_REPORT', 'label': 'Reporte de ganancias e ingresos', 'comingSoon': false},
        if (plan['featuredEverySales'] != null)
          {
            'code': 'FEATURED_EVERY_SALES',
            'label': '1 producto destacado gratis (${plan['featuredRewardDays']} días) cada ${plan['featuredEverySales']} ventas',
            'comingSoon': false,
          },
        if (plan['hasLivesWithoutVerification'] == true)
          {'code': 'LIVES_WITHOUT_VERIFICATION', 'label': 'Transmisiones en vivo sin verificación previa', 'comingSoon': true},
      ];

  static Json? planById(String id) {
    for (final p in plans) {
      if (p['id'] == id) return p;
    }
    return null;
  }

  // ── Fechas útiles ──────────────────────────────────────────────────

  static String inDays(int days) => ahead(days: days);
}
