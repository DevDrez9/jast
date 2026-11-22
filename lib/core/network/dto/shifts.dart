// Turnos de reparto (back 05-11-2026, «turnos-delivery»). Escrito a mano a
// partir de la guía del back: agregar a `tool/gen` cuando se regenere el
// openapi.
part of 'dto.dart';

// El admin arma el horario por ciudad y zona (turnos de recojo, entrega y
// motos prioritarias) y pone a los repartidores en cada turno. El back
// genera las rutas 15 min antes del turno y las asigna solo.

/// Zona de un turno (`DeliveryShiftDto.zone`). Sin `textColor`: se calcula
/// con `readableTextColor(color)`.
class ShiftZoneDto {
  const ShiftZoneDto({
    required this.id,
    required this.name,
    required this.code,
    required this.color,
    required this.city,
    this.department,
  });

  factory ShiftZoneDto.fromJson(Json json) => ShiftZoneDto(
        id: asString(json['id']),
        name: asString(json['name']),
        code: asString(json['code']),
        color: asString(json['color'], '#9E9E9E'),
        city: asString(json['city']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
      );

  final String id;
  /// Ej.: `Sopocachi`.
  final String name;
  /// Ej.: `SOP`.
  final String code;
  /// Ej.: `#1E88E5`.
  final String color;
  final String city;
  final BolivianDepartment? department;

  Json toJson() => {
        'id': id,
        'name': name,
        'code': code,
        'color': color,
        'city': city,
        'department': department?.api,
      };
}

/// Repartidor de un turno (`DeliveryShiftDto.riders[]`).
class ShiftRiderDto {
  const ShiftRiderDto({
    required this.id,
    required this.displayName,
    this.phone,
    required this.riderType,
    required this.employmentType,
    this.vehicleType,
    this.licensePlate,
    required this.available,
  });

  factory ShiftRiderDto.fromJson(Json json) => ShiftRiderDto(
        id: asString(json['id']),
        displayName: asString(json['displayName'], 'Repartidor'),
        phone: asStringOrNull(json['phone']),
        riderType: enumFromApi(RiderType.values, json['riderType'], RiderType.standard),
        employmentType: enumFromApi(EmploymentType.values, json['employmentType'], EmploymentType.staff),
        vehicleType: asStringOrNull(json['vehicleType']),
        licensePlate: asStringOrNull(json['licensePlate']),
        available: json['available'] is bool ? json['available'] as bool : true,
      );

  /// DeliveryProfile.id.
  final String id;
  final String displayName;
  final String? phone;
  final RiderType riderType;
  final EmploymentType employmentType;
  final String? vehicleType;
  final String? licensePlate;
  /// false: inactivo o sin verificar. Sigue en el turno pero **no recibe
  /// trabajo** (se muestra tachado).
  final bool available;

  Json toJson() => {
        'id': id,
        'displayName': displayName,
        'phone': phone,
        'riderType': riderType.api,
        'employmentType': employmentType.api,
        'vehicleType': vehicleType,
        'licensePlate': licensePlate,
        'available': available,
      };
}

/// Próxima fecha de un turno (`DeliveryShiftDto.next[]`, 7 días).
class ShiftOccurrenceDto {
  const ShiftOccurrenceDto({required this.date, required this.startAt, required this.endAt});

  factory ShiftOccurrenceDto.fromJson(Json json) => ShiftOccurrenceDto(
        date: asString(json['date']),
        startAt: _date(json['startAt']),
        endAt: _date(json['endAt']),
      );

  /// Día en Bolivia. Ej.: `2026-11-06`.
  final String date;
  final DateTime startAt;
  final DateTime endAt;

  Json toJson() => {'date': date, 'startAt': _dateOut(startAt), 'endAt': _dateOut(endAt)};
}

/// `DeliveryShiftDto` (igual en lista y detalle).
class DeliveryShiftDto {
  const DeliveryShiftDto({
    required this.id,
    required this.type,
    this.name,
    required this.department,
    required this.city,
    this.area,
    this.zoneId,
    this.zone,
    required this.weekdays,
    required this.startTime,
    required this.endTime,
    required this.isActive,
    required this.onNow,
    this.lastGeneratedOn,
    required this.riders,
    required this.next,
    this.createdAt,
    this.updatedAt,
    this.generatesAt,
    this.generationToday,
  });

  factory DeliveryShiftDto.fromJson(Json json) => DeliveryShiftDto(
        id: asString(json['id']),
        type: enumFromApi(ShiftType.values, json['type'], ShiftType.pickup),
        name: asStringOrNull(json['name']),
        department: enumFromApi(BolivianDepartment.values, json['department'], BolivianDepartment.laPaz),
        city: asString(json['city']),
        area: asStringOrNull(json['area']),
        zoneId: asStringOrNull(json['zoneId']),
        zone: json['zone'] is Map ? ShiftZoneDto.fromJson(asJson(json['zone'])) : null,
        weekdays: [for (final d in _list(json['weekdays'])) asInt(d)]..sort(),
        startTime: asString(json['startTime'], '00:00'),
        endTime: asString(json['endTime'], '00:00'),
        isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
        onNow: asBool(json['onNow']),
        lastGeneratedOn: asStringOrNull(json['lastGeneratedOn']),
        riders: [for (final e in asJsonList(json['riders'])) ShiftRiderDto.fromJson(e)],
        next: [for (final e in asJsonList(json['next'])) ShiftOccurrenceDto.fromJson(e)],
        createdAt: asDate(json['createdAt']),
        updatedAt: asDate(json['updatedAt']),
        generatesAt: asStringOrNull(json['generatesAt']),
        generationToday: enumFromApiOrNull(ShiftGeneration.values, json['generationToday']),
      );

  final String id;
  final ShiftType type;
  /// Ej.: `Recojo mañana Sopocachi`.
  final String? name;
  final BolivianDepartment department;
  final String city;
  /// Área de reparto (La Paz y El Alto cuentan como una). Ej.: `LA_PAZ:la paz el alto`.
  final String? area;
  /// null = todas las zonas de la ciudad.
  final String? zoneId;
  final ShiftZoneDto? zone;
  /// 1 = lunes … 7 = domingo.
  final List<int> weekdays;
  /// Hora de Bolivia `HH:mm`. Ej.: `09:00`.
  final String startTime;
  /// Hora de Bolivia `HH:mm` (no cruza la medianoche). Ej.: `11:00`.
  final String endTime;
  final bool isActive;
  /// El turno está en curso ahora.
  final bool onNow;
  /// Último día en que se generaron sus rutas (PICKUP/DELIVERY). Ej.: `2026-11-05`.
  final String? lastGeneratedOn;
  final List<ShiftRiderDto> riders;
  /// Próximas fechas de los 7 días siguientes.
  final List<ShiftOccurrenceDto> next;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  /// Hora en que se arman sus rutas (15 min antes). Ej.: `08:45`.
  final String? generatesAt;
  /// Rutas de hoy: DONE / PENDING / MISSED; null en prioritarios, inactivos
  /// o si hoy no le toca.
  final ShiftGeneration? generationToday;

  /// Nombre para mostrar: el del admin o «Recojo · Sopocachi».
  String get title {
    final n = name?.trim();
    if (n != null && n.isNotEmpty) return n;
    final kind = switch (type) {
      ShiftType.pickup => 'Recojo',
      ShiftType.delivery => 'Entrega',
      ShiftType.priority => 'Motos prioritarias',
    };
    return '$kind · ${zone?.name ?? city}';
  }

  /// `09:00–11:00`.
  String get hours => '$startTime–$endTime';

  Json toJson() => {
        'id': id,
        'type': type.api,
        'name': name,
        'department': department.api,
        'city': city,
        'area': area,
        'zoneId': zoneId,
        'zone': zone?.toJson(),
        'weekdays': weekdays,
        'startTime': startTime,
        'endTime': endTime,
        'isActive': isActive,
        'onNow': onNow,
        'lastGeneratedOn': lastGeneratedOn,
        'riders': [for (final e in riders) e.toJson()],
        'next': [for (final e in next) e.toJson()],
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'generatesAt': generatesAt,
        'generationToday': generationToday?.api,
      };
}

/// `GET /delivery/me/shifts`.
class MyShiftsDto {
  const MyShiftsDto({required this.onDuty, this.current, required this.shifts});

  factory MyShiftsDto.fromJson(Json json) => MyShiftsDto(
        onDuty: asBool(json['onDuty']),
        current: json['current'] is Map ? DeliveryShiftDto.fromJson(asJson(json['current'])) : null,
        shifts: [for (final e in asJsonList(json['shifts'])) DeliveryShiftDto.fromJson(e)],
      );

  /// En turno ahora: mandar la ubicación cada 15–30 s.
  final bool onDuty;
  /// El turno en curso (null fuera de turno).
  final DeliveryShiftDto? current;
  /// Todos mis turnos activos.
  final List<DeliveryShiftDto> shifts;

  /// Próximo inicio de turno (de `shifts[].next`), sin contar el actual.
  ({DeliveryShiftDto shift, ShiftOccurrenceDto at})? get upcoming {
    ({DeliveryShiftDto shift, ShiftOccurrenceDto at})? best;
    final now = DateTime.now();
    for (final s in shifts) {
      for (final o in s.next) {
        if (!o.startAt.isAfter(now)) continue;
        if (best == null || o.startAt.isBefore(best.at.startAt)) best = (shift: s, at: o);
      }
    }
    return best;
  }

  Json toJson() => {
        'onDuty': onDuty,
        'current': current?.toJson(),
        'shifts': [for (final e in shifts) e.toJson()],
      };
}

/// `POST /admin/delivery/shifts/:id/generate`.
class ShiftGenerateResultDto {
  const ShiftGenerateResultDto({required this.message, required this.runs, required this.assigned, required this.runIds});

  factory ShiftGenerateResultDto.fromJson(Json json) => ShiftGenerateResultDto(
        message: asString(json['message']),
        runs: asInt(json['runs']),
        assigned: asInt(json['assigned']),
        runIds: asStringList(json['runIds']),
      );

  /// Ej.: `Se generaron 2 ruta(s) de recojo y 0 de entrega en 1 zona(s)`.
  final String message;
  final int runs;
  final int assigned;
  final List<String> runIds;

  Json toJson() => {'message': message, 'runs': runs, 'assigned': assigned, 'runIds': runIds};
}

/// Body de request: `POST /admin/delivery/shifts`.
class CreateShiftDto {
  const CreateShiftDto({
    required this.type,
    required this.department,
    required this.city,
    this.zoneId,
    this.name,
    required this.weekdays,
    required this.startTime,
    required this.endTime,
    this.riderIds,
  });

  final ShiftType type;
  final BolivianDepartment department;
  final String city;
  /// null = todas las zonas de la ciudad.
  final String? zoneId;
  final String? name;
  /// 1 = lunes … 7 = domingo.
  final List<int> weekdays;
  /// `HH:mm` (hora de Bolivia).
  final String startTime;
  final String endTime;
  /// DeliveryProfile.id (opcional al crear).
  final List<String>? riderIds;

  Json toJson() => {
        'type': type.api,
        'department': department.api,
        'city': city,
        'zoneId': zoneId,
        if (name != null && name!.trim().isNotEmpty) 'name': name!.trim(),
        'weekdays': weekdays,
        'startTime': startTime,
        'endTime': endTime,
        if (riderIds != null) 'riderIds': riderIds,
      };
}

/// Body de request: `PATCH /admin/delivery/shifts/:id` (días, horas, zona,
/// nombre o activar/desactivar). `toJson` omite los campos nulos salvo
/// `zoneId` cuando [clearZone] (pasa a «toda la ciudad»).
class UpdateShiftDto {
  const UpdateShiftDto({
    this.zoneId,
    this.clearZone = false,
    this.name,
    this.weekdays,
    this.startTime,
    this.endTime,
    this.isActive,
  });

  final String? zoneId;
  final bool clearZone;
  final String? name;
  final List<int>? weekdays;
  final String? startTime;
  final String? endTime;
  final bool? isActive;

  Json toJson() => {
        if (zoneId != null || clearZone) 'zoneId': clearZone ? null : zoneId,
        if (name != null) 'name': name!.trim(),
        if (weekdays != null) 'weekdays': weekdays,
        if (startTime != null) 'startTime': startTime,
        if (endTime != null) 'endTime': endTime,
        if (isActive != null) 'isActive': isActive,
      };
}

/// Body de request: `PUT /admin/delivery/shifts/:id/riders` (reemplaza la lista).
class SetShiftRidersDto {
  const SetShiftRidersDto({required this.riderIds});

  final List<String> riderIds;

  Json toJson() => {'riderIds': riderIds};
}
