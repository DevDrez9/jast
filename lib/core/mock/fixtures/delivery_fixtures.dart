import '../../network/json_utils.dart';
import '../mock_clock.dart';
import 'account_fixtures.dart';

/// Reparto con la forma del backend v3: `AdminRiderDto` (DeliveryProfile +
/// usuario con `displayName`), `RiderContactDto`, `DeliveryRateEntity` e
/// `IntercityRateEntity`.
abstract final class DeliveryFixtures {
  static Json _rider(String id, String userId, String dept, String city,
      {String? vehicle, String? plate, int daysAgo = 60, String riderType = 'PRIORITY', String employmentType = 'STAFF'}) {
    final user = AccountFixtures.userById(userId)!;
    return {
      'id': id,
      'userId': userId,
      'isVerified': true,
      'isActive': true,
      'department': dept,
      'city': city,
      'vehicleType': vehicle,
      'licensePlate': plate,
      'riderType': riderType,
      'employmentType': employmentType,
      'createdAt': ago(days: daysAgo),
      'user': {
        'id': userId,
        'email': user['email'],
        'displayName': user['displayName'],
        'phone': user['phone'],
        'status': user['status'],
      },
    };
  }

  /// `GET /admin/delivery/riders`.
  static final List<Json> riders = [
    // v4: STANDARD trabaja por rutas desde el depósito; PRIORITY (moto)
    // recibe los prioritarios asignados en su turno (05-11-2026).
    _rider('rider_1', 'user_52', 'LA_PAZ', 'El Alto', vehicle: 'Moto Honda XR150', plate: '4521-KTD', riderType: 'STANDARD'),
    _rider('rider_2', 'user_53', 'COCHABAMBA', 'Cochabamba', vehicle: 'Bicicleta de carga', daysAgo: 45, employmentType: 'ASSOCIATE'),
    _rider('rider_3', 'user_51', 'SANTA_CRUZ', 'Santa Cruz', vehicle: 'Moto Yamaha YBR125', plate: '3189-PLM', riderType: 'STANDARD'),
    _rider('rider_4', 'user_54', 'LA_PAZ', 'La Paz', vehicle: 'Moto Suzuki GN125', plate: '5530-LBN', daysAgo: 30),
  ];

  /// `RiderContactDto` (`shipment.pickupRider` / `dropoffRider`).
  static Json? riderContact(String? riderId) {
    if (riderId == null) return null;
    for (final r in riders) {
      if (r['id'] == riderId) {
        final user = r['user'] as Json;
        return {
          'id': riderId,
          'displayName': user['displayName'],
          'phone': user['phone'],
          'vehicleType': r['vehicleType'],
          'licensePlate': r['licensePlate'],
        };
      }
    }
    return null;
  }

  static Json _rate(String id, String fee, {String? dept, String? city, String? priorityFee}) => {
        'id': id,
        'department': dept,
        'city': city,
        'fee': fee,
        'priorityFee': priorityFee,
        'isActive': true,
        'createdAt': seedCreatedAt,
        'updatedAt': seedCreatedAt,
      };

  /// `GET /admin/delivery/rates`: por ciudad → por departamento → general.
  /// `priorityFee` activa el prioritario; Cochabamba y la general no lo
  /// tienen (para probar «no está disponible en esta ciudad»).
  static final List<Json> rates = [
    _rate('rate_general', '20'),
    _rate('rate_lpz', '15', dept: 'LA_PAZ', priorityFee: '25'),
    _rate('rate_alto', '12', dept: 'LA_PAZ', city: 'El Alto', priorityFee: '20'),
    _rate('rate_scz', '18', dept: 'SANTA_CRUZ', priorityFee: '28'),
    _rate('rate_cbba', '15', dept: 'COCHABAMBA'),
  ];

  /// `GET /admin/delivery/intercity-rates` (una por sentido).
  static final List<Json> intercityRates = () {
    const pairs = [
      ('LA_PAZ', 'SANTA_CRUZ', '35', '15', 2),
      ('LA_PAZ', 'COCHABAMBA', '25', '12', 1),
      ('SANTA_CRUZ', 'COCHABAMBA', '30', '15', 2),
      ('LA_PAZ', 'ORURO', '18', '10', 1),
    ];
    var i = 0;
    Json rate(String o, String d, String ship, String extra, int days) => {
          'id': 'ic_${i++}',
          'originDepartment': o,
          'destDepartment': d,
          'shippingFee': ship,
          'extraDeliveryFee': extra,
          'estimatedDays': days,
          'isActive': true,
          'createdAt': seedCreatedAt,
          'updatedAt': seedCreatedAt,
        };
    return [
      for (final p in pairs) ...[
        rate(p.$1, p.$2, p.$3, p.$4, p.$5),
        rate(p.$2, p.$1, p.$3, p.$4, p.$5),
      ],
    ];
  }();
}
