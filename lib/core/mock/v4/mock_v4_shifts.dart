part of 'mock_v4.dart';

// Turnos de reparto (back 05-11-2026): `/admin/delivery/shifts*` y
// `/delivery/me/shifts`, y la asignación automática:
// - Rutas de recojo/entrega → repartidores del turno en curso (el que tiene
//   menos rutas abiertas primero). El back las arma 15 min antes del turno;
//   el demo las asigna al instante si el turno está en curso, o con
//   «Generar ahora».
// - Prioritario listo → la moto libre de un turno PRIORITY en curso.
// Las horas son las del teléfono (en Bolivia, la hora de Bolivia).

const _kShiftTypes = {'PICKUP', 'DELIVERY', 'PRIORITY'};
const _kDayNames = ['', 'lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

extension MockV4Shifts on MockV4 {
  List<Json> get _shifts => _logistics.shifts;

  Json _shiftOr404(String id) => _shifts.where((s) => s['id'] == id).firstOrNull ?? _notFound('Turno no encontrado');

  int _minutesOf(String hhmm) => ReceptionWindow.minutesOf(hhmm);

  List<int> _weekdays(Json s) => [for (final d in s['weekdays'] as List) asInt(d)];

  List<String> _riderIdsOf(Json s) => [for (final r in s['riderIds'] as List) asString(r)];

  bool _shiftOnNow(Json s) {
    if (s['isActive'] != true) return false;
    final now = DateTime.now();
    if (!_weekdays(s).contains(now.weekday)) return false;
    final m = now.hour * 60 + now.minute;
    return m >= _minutesOf(asString(s['startTime'])) && m < _minutesOf(asString(s['endTime']));
  }

  /// `generatesAt` (15 min antes del inicio) y `generationToday`: DONE /
  /// PENDING / MISSED, null si es prioritario, está desactivado o hoy no le
  /// toca (back 05-11 noche, BT10).
  Json _generationOf(Json s) {
    final start = _minutesOf(asString(s['startTime']));
    final at = (start - 15).clamp(0, 24 * 60 - 1);
    final generatesAt = '${(at ~/ 60).toString().padLeft(2, '0')}:${(at % 60).toString().padLeft(2, '0')}';
    final now = DateTime.now();
    String? today;
    if (s['type'] != 'PRIORITY' && s['isActive'] == true && _weekdays(s).contains(now.weekday)) {
      final m = now.hour * 60 + now.minute;
      if (s['lastGeneratedOn'] == isoDay(now)) {
        today = 'DONE';
      } else if (m < _minutesOf(asString(s['endTime']))) {
        today = 'PENDING';
      } else {
        today = 'MISSED';
      }
    }
    return {'generatesAt': generatesAt, 'generationToday': today};
  }

  /// Próximas fechas de los 7 días siguientes (desde hoy, sin las que ya
  /// terminaron).
  List<Json> _nextOf(Json s) {
    if (s['isActive'] != true) return const [];
    final now = DateTime.now();
    final start = _minutesOf(asString(s['startTime']));
    final end = _minutesOf(asString(s['endTime']));
    final out = <Json>[];
    for (var i = 0; i < 8 && out.length < 7; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      if (!_weekdays(s).contains(day.weekday)) continue;
      final endAt = DateTime(day.year, day.month, day.day, end ~/ 60, end % 60);
      if (!endAt.isAfter(now)) continue;
      out.add({
        'date': isoDay(day),
        'startAt': _iso(DateTime(day.year, day.month, day.day, start ~/ 60, start % 60)),
        'endAt': _iso(endAt),
      });
    }
    return out;
  }

  String _cityArea(String city) => DeliveryZones.zoneOf(city);

  /// Próximo turno de recojo que todavía va a generar rutas para la zona de
  /// la tienda (15 min antes del inicio), como en el mensaje del back
  /// (BT3): «hoy 14:00», «mañana 11:00» o «el lun 9 nov 09:00». null sin turnos.
  String? nextPickupLabel({required String city, String? zoneId}) {
    final now = DateTime.now();
    DateTime? best;
    for (final s in _shifts) {
      if (s['type'] != 'PICKUP' || _cityArea(asString(s['city'])) != _cityArea(city)) continue;
      if (s['zoneId'] != null && s['zoneId'] != zoneId) continue;
      for (final o in _nextOf(s)) {
        final at = DateTime.parse(asString(o['startAt'])).toLocal();
        if (!at.subtract(const Duration(minutes: 15)).isAfter(now)) continue;
        if (best == null || at.isBefore(best)) best = at;
      }
    }
    if (best == null) return null;
    final days = DateTime(best.year, best.month, best.day).difference(DateTime(now.year, now.month, now.day)).inDays;
    final time = '${best.hour.toString().padLeft(2, '0')}:${best.minute.toString().padLeft(2, '0')}';
    if (days == 0) return 'hoy $time';
    if (days == 1) return 'mañana $time';
    const months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    return 'el ${_kDayNames[best.weekday]} ${best.day} ${months[best.month - 1]} $time';
  }

  List<Rider> get _allRiders => _ref.read(ridersProvider);

  Rider? _riderById(String id) => _allRiders.where((r) => r.id == id).firstOrNull;

  bool _riderAvailable(Rider r) => r.isActive && r.isVerified;

  Json _shiftRiderJson(Rider r) => {
        'id': r.id,
        'displayName': r.name,
        'phone': r.phone,
        'riderType': r.riderType.api,
        'employmentType': r.employmentType.api,
        'vehicleType': r.vehicleType,
        'licensePlate': r.licensePlate,
        'available': _riderAvailable(r),
      };

  /// `DeliveryShiftDto`.
  Json _shiftJson(Json s) {
    final zone = _zone(asStringOrNull(s['zoneId']));
    return {
      'id': s['id'],
      'type': s['type'],
      'name': s['name'],
      'department': s['department'],
      'city': s['city'],
      'area': zone?['area'] ?? '${s['department']}:${asString(s['city']).toLowerCase()}',
      'zoneId': s['zoneId'],
      'zone': zone == null
          ? null
          : {'id': zone['id'], 'name': zone['name'], 'code': zone['code'], 'color': zone['color'], 'city': zone['city'], 'department': zone['department']},
      'weekdays': _weekdays(s),
      'startTime': s['startTime'],
      'endTime': s['endTime'],
      'isActive': s['isActive'],
      'onNow': _shiftOnNow(s),
      'lastGeneratedOn': s['lastGeneratedOn'],
      ..._generationOf(s),
      'riders': [
        for (final id in _riderIdsOf(s))
          if (_riderById(id) case final r?) _shiftRiderJson(r),
      ],
      'next': _nextOf(s),
      'createdAt': s['createdAt'],
      'updatedAt': s['updatedAt'],
    };
  }

  // ── Validaciones (mismos textos que el back) ────────────────────────

  void _validateTimes(List<int> weekdays, String start, String end) {
    if (weekdays.isEmpty) _bad('Elige al menos un día de la semana');
    if (weekdays.any((d) => d < 1 || d > 7)) _bad('Los días van de 1 (lunes) a 7 (domingo)');
    final re = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
    if (!re.hasMatch(start) || !re.hasMatch(end)) _bad('Usa el formato HH:mm para las horas');
    final a = _minutesOf(start), b = _minutesOf(end);
    if (b <= a) _bad('La hora de fin debe ser posterior a la de inicio (los turnos no cruzan la medianoche)');
    if (b - a < 30) _bad('Un turno dura al menos 30 minutos');
  }

  void _validateZone(String? zoneId, String city) {
    if (zoneId == null) return;
    final z = _zone(zoneId);
    if (z == null || z['isActive'] != true) _bad('Zona de reparto no encontrada o inactiva');
    if (_cityArea(asString(z['city'])) != _cityArea(city)) _bad('La zona no pertenece a la ciudad del turno');
  }

  void _validateWarehouse(String type, String city) {
    if (type == 'PRIORITY') return;
    if (warehouseAreas()[_cityArea(city)] == null) {
      _bad('No hay un depósito activo en esta ciudad: créalo antes de armar turnos de recojo o entrega');
    }
  }

  List<String> _validateRiders(String type, String city, List<String> ids) {
    final out = <String>[];
    for (final id in ids.toSet()) {
      final r = _riderById(id) ?? _notFound('Repartidor no encontrado');
      if (_cityArea(r.city) != _cityArea(city)) _bad('${r.name} no opera en la ciudad del turno');
      if (!_riderAvailable(r)) _bad('${r.name} no está verificado o está inactivo');
      if (type == 'PRIORITY' && r.riderType != RiderType.priority) {
        _bad('${r.name} no es repartidor prioritario (moto): los turnos prioritarios son para riderType PRIORITY');
      }
      if (type != 'PRIORITY' && r.riderType == RiderType.priority) {
        _bad('${r.name} es repartidor prioritario: los turnos de recojo y entrega son para riderType STANDARD');
      }
      out.add(id);
    }
    return out;
  }

  // ══ Admin ════════════════════════════════════════════════════════════

  /// `GET /admin/delivery/shifts?type&department&city&zoneId&riderId&includeInactive`.
  List<Json> adminShifts({ShiftType? type, BolivianDepartment? department, String? city, String? zoneId, String? riderId, bool includeInactive = true}) {
    _runShiftCron();
    final list = [
      for (final s in _shifts)
        if ((type == null || s['type'] == type.api) &&
            (department == null || s['department'] == department.api) &&
            (city == null || _cityArea(asString(s['city'])) == _cityArea(city)) &&
            (zoneId == null || s['zoneId'] == zoneId) &&
            (riderId == null || _riderIdsOf(s).contains(riderId)) &&
            (includeInactive || s['isActive'] == true))
          s,
    ]..sort((a, b) {
        final c = asString(a['city']).compareTo(asString(b['city']));
        if (c != 0) return c;
        return asString(a['startTime']).compareTo(asString(b['startTime']));
      });
    return [for (final s in list) _shiftJson(s)];
  }

  /// `GET /admin/delivery/shifts/:id`.
  Json adminShift(String id) => _shiftJson(_shiftOr404(id));

  /// `POST /admin/delivery/shifts`.
  Json createShift(Json body) {
    final type = asString(body['type']);
    if (!_kShiftTypes.contains(type)) _bad('Tipo de turno inválido');
    final city = DeliveryZones.normalizeCity(asString(body['city']));
    if (city.isEmpty) _bad('Elige la ciudad del turno');
    final weekdays = {for (final d in _weekdaysIn(body['weekdays'])) d}.toList()..sort();
    final start = asString(body['startTime']);
    final end = asString(body['endTime']);
    _validateTimes(weekdays, start, end);
    final zoneId = asStringOrNull(body['zoneId']);
    _validateZone(zoneId, city);
    _validateWarehouse(type, city);
    final riders = _validateRiders(type, city, asStringList(body['riderIds']));
    final s = <String, dynamic>{
      'id': _newId('shift'),
      'type': type,
      'name': asStringOrNull(body['name']),
      'department': asString(body['department'], 'LA_PAZ'),
      'city': city,
      'zoneId': zoneId,
      'weekdays': weekdays,
      'startTime': start,
      'endTime': end,
      'isActive': true,
      'lastGeneratedOn': null,
      'riderIds': riders,
      'createdAt': _now(),
      'updatedAt': _now(),
    };
    _shifts.add(s);
    _notifyRidersAdded(s, riders);
    _assignOpenWork();
    return _shiftJson(s);
  }

  /// `PATCH /admin/delivery/shifts/:id`.
  Json updateShift(String id, Json body) {
    final s = _shiftOr404(id);
    final weekdays = body.containsKey('weekdays') ? ({for (final d in _weekdaysIn(body['weekdays'])) d}.toList()..sort()) : _weekdays(s);
    final start = asString(body['startTime'] ?? s['startTime']);
    final end = asString(body['endTime'] ?? s['endTime']);
    _validateTimes(weekdays, start, end);
    if (body.containsKey('zoneId')) {
      final zoneId = asStringOrNull(body['zoneId']);
      _validateZone(zoneId, asString(s['city']));
      s['zoneId'] = zoneId;
    }
    final scheduleChanged = start != s['startTime'] || end != s['endTime'] || weekdays.join(',') != _weekdays(s).join(',');
    s
      ..['weekdays'] = weekdays
      ..['startTime'] = start
      ..['endTime'] = end
      ..['updatedAt'] = _now();
    if (body.containsKey('name')) s['name'] = asStringOrNull(body['name']);
    if (body['isActive'] is bool) s['isActive'] = body['isActive'];
    if (scheduleChanged && _riderIn(s)) {
      _notify('Tu turno cambió de horario', '${_shiftTitle(s)}: ahora ${_daysText(weekdays)} de $start a $end.', link: '/delivery/me/shifts');
    }
    _assignOpenWork();
    return _shiftJson(s);
  }

  /// `PUT /admin/delivery/shifts/:id/riders { riderIds }` (reemplaza la lista).
  Json setShiftRiders(String id, List<String> riderIds) {
    final s = _shiftOr404(id);
    final riders = _validateRiders(asString(s['type']), asString(s['city']), riderIds);
    final before = _riderIdsOf(s).toSet();
    s
      ..['riderIds'] = riders
      ..['updatedAt'] = _now();
    _notifyRidersAdded(s, riders.where((r) => !before.contains(r)));
    _assignOpenWork();
    return _shiftJson(s);
  }

  /// `DELETE /admin/delivery/shifts/:id` (las rutas ya generadas siguen).
  Json deleteShift(String id) {
    final s = _shiftOr404(id);
    _shifts.remove(s);
    return {'message': 'Turno eliminado'};
  }

  /// `POST /admin/delivery/shifts/:id/generate`: «Generar ahora».
  Json generateShift(String id) {
    final s = _shiftOr404(id);
    final type = asString(s['type']);
    if (type == 'PRIORITY') _bad('Los turnos prioritarios no generan rutas: los envíos prioritarios se asignan solos a las motos en turno');
    final w = warehouseAreas()[_cityArea(asString(s['city']))];
    if (w == null) _bad('No hay un depósito activo en esta ciudad: créalo antes de armar turnos de recojo o entrega');
    // Arma las rutas pendientes del depósito (como el back al iniciar el turno).
    generateRuns(types: [type == 'PICKUP' ? RunType.pickup : RunType.delivery], force: true, warehouseId: w.id, assign: false);
    final runs = [
      for (final r in _runs)
        if (r['status'] == 'PLANNED' && r['riderId'] == null && r['type'] == type && r['warehouseId'] == w.id && _shiftCovers(s, r) && _stops(r).isNotEmpty) r,
    ];
    var assigned = 0;
    for (final r in runs) {
      if (_assignRunToShift(r, s, notify: false)) assigned++;
    }
    // 05-11 noche (BT6): un solo aviso por repartidor y, si quedan muchas
    // rutas por persona, un aviso al admin.
    _notifyRunsAssigned(s, runs);
    final riderCount = {for (final r in runs) r['riderId']}.whereType<String>().length;
    if (_role == AppRole.admin && riderCount > 0 && assigned / riderCount > 4) {
      _notify('Turno con pocos repartidores',
          '${_shiftTitle(s)}: se armaron $assigned rutas para $riderCount repartidor(es) (${(assigned / riderCount).ceil()} cada uno). Agrega repartidores al turno.',
          link: '/admin/delivery/shifts/${s['id']}');
    }
    s['lastGeneratedOn'] = isoDay(DateTime.now());
    final zones = {for (final r in runs) r['zoneId']}.length;
    final pickups = type == 'PICKUP' ? runs.length : 0;
    final deliveries = type == 'DELIVERY' ? runs.length : 0;
    return {
      'message': 'Se generaron $pickups ruta(s) de recojo y $deliveries de entrega en $zones zona(s)',
      'runs': runs.length,
      'assigned': assigned,
      'runIds': [for (final r in runs) r['id']],
    };
  }

  /// Demo del cron del back: 15 min antes de cada turno de recojo o entrega
  /// (una vez por día) arma las rutas pendientes de su zona y las asigna. Se
  /// corre al pedir rutas o turnos.
  void _runShiftCron() {
    final now = DateTime.now();
    final today = isoDay(now);
    final m = now.hour * 60 + now.minute;
    for (final s in [..._shifts]) {
      if (s['isActive'] != true || s['type'] == 'PRIORITY' || s['lastGeneratedOn'] == today) continue;
      if (!_weekdays(s).contains(now.weekday)) continue;
      final start = _minutesOf(asString(s['startTime']));
      final end = _minutesOf(asString(s['endTime']));
      if (m < start - 15 || m >= end) continue;
      try {
        generateShift(asString(s['id']));
      } on AppException catch (e) {
        s['lastGeneratedOn'] = today;
        if (_role == AppRole.admin) {
          _notify('No se generaron las rutas de un turno', '${_shiftTitle(s)}: ${e.message}', link: '/admin/delivery/shifts/${s['id']}');
        }
      }
    }
  }

  // ══ Repartidor ═══════════════════════════════════════════════════════

  /// `GET /delivery/me/shifts`.
  Json myShifts() {
    final rider = _requireRider();
    _runShiftCron();
    final mine = [
      for (final s in _shifts)
        if (s['isActive'] == true && _riderIdsOf(s).contains(rider.id)) s,
    ]..sort((a, b) => asString(a['startTime']).compareTo(asString(b['startTime'])));
    final current = mine.where(_shiftOnNow).firstOrNull;
    return {
      'onDuty': current != null,
      'current': current == null ? null : _shiftJson(current),
      'shifts': [for (final s in mine) _shiftJson(s)],
    };
  }

  /// `PATCH /admin/delivery/riders/:id`: si cambió `riderType`, `department`
  /// o `city`, el repartidor sale solo de los turnos que ya no le corresponden.
  void onRiderUpdated(Rider r) {
    for (final s in _shifts) {
      final ids = _riderIdsOf(s);
      if (!ids.contains(r.id)) continue;
      final typeOk = (s['type'] == 'PRIORITY') == (r.riderType == RiderType.priority);
      final cityOk = _cityArea(r.city) == _cityArea(asString(s['city']));
      if (typeOk && cityOk) continue;
      s
        ..['riderIds'] = [for (final id in ids) if (id != r.id) id]
        ..['updatedAt'] = _now();
    }
  }

  /// ¿El repartidor está en un turno ahora?
  bool riderOnDuty(String riderId) => _shifts.any((s) => _shiftOnNow(s) && _riderIdsOf(s).contains(riderId));

  // ══ Asignación automática ════════════════════════════════════════════

  String _shiftTitle(Json s) {
    final name = asStringOrNull(s['name']);
    if (name != null && name.trim().isNotEmpty) return name;
    final kind = switch (s['type']) {
      'PICKUP' => 'Recojo',
      'DELIVERY' => 'Entrega',
      _ => 'Motos prioritarias',
    };
    return '$kind · ${_zone(asStringOrNull(s['zoneId']))?['name'] ?? s['city']}';
  }

  String _daysText(List<int> days) => days.map((d) => _kDayNames[d.clamp(1, 7)]).join(', ');

  /// El repartidor del demo (el que está logueado) está en el turno.
  bool _riderIn(Json s) {
    final me = _rider;
    return _role == AppRole.delivery && me != null && _riderIdsOf(s).contains(me.id);
  }

  void _notifyRidersAdded(Json s, Iterable<String> riderIds) {
    final me = _rider;
    if (_role != AppRole.delivery || me == null || !riderIds.contains(me.id)) return;
    _notify('Nuevo turno asignado', '${_shiftTitle(s)}: ${_daysText(_weekdays(s))} de ${s['startTime']} a ${s['endTime']}.', link: '/delivery/me/shifts');
  }

  /// La ruta cae en el turno: misma ciudad y (turno sin zona o misma zona
  /// que la ruta o que alguna de sus paradas).
  bool _shiftCovers(Json shift, Json run) {
    final w = _warehouse(asStringOrNull(run['warehouseId']));
    if (w == null || _cityArea(asString(w['city'])) != _cityArea(asString(shift['city']))) return false;
    final zoneId = shift['zoneId'];
    if (zoneId == null) return true;
    if (run['zoneId'] == zoneId) return true;
    return _stops(run).any((st) => st['zoneId'] == zoneId);
  }

  int _openRunsOf(String riderId) => _runs.where((r) => r['riderId'] == riderId && _open(r)).length;

  /// Asigna una ruta PLANNED al repartidor del turno con menos rutas
  /// abiertas. Devuelve si quedó asignada.
  bool _assignRunToShift(Json run, Json shift, {bool notify = true}) {
    final riders = <Rider>[
      for (final id in _riderIdsOf(shift))
        if (_riderById(id) case final r? when _riderAvailable(r) && r.isStandard) r,
    ]..sort((a, b) => _openRunsOf(a.id).compareTo(_openRunsOf(b.id)));
    if (riders.isEmpty) {
      if (_role == AppRole.admin) {
        _notify('Turno sin repartidores', '${_shiftTitle(shift)}: se armaron rutas pero el turno no tiene repartidores disponibles. Quedan sin asignar.',
            link: '/admin/delivery/shifts/${shift['id']}');
      }
      return false;
    }
    final rider = riders.first;
    run
      ..['riderId'] = rider.id
      ..['status'] = 'ASSIGNED'
      ..['assignedAt'] = _now()
      ..['shiftId'] = shift['id']
      ..['updatedAt'] = _now();
    if (notify) _notifyRunsAssigned(shift, [run]);
    return true;
  }

  /// «Ruta asignada» (una) o «Rutas asignadas · Entregas La Paz: tienes 9
  /// rutas de entrega (55 paquetes)» (varias) al repartidor de la sesión.
  void _notifyRunsAssigned(Json shift, List<Json> runs) {
    final me = _rider?.id;
    if (_role != AppRole.delivery || me == null) return;
    final mine = runs.where((r) => r['riderId'] == me).toList();
    if (mine.isEmpty) return;
    final kind = mine.first['type'] == 'PICKUP' ? 'recojo' : 'entrega';
    final packages = mine.fold<int>(0, (n, r) => n + _packages(r));
    final pk = '$packages ${packages == 1 ? 'paquete' : 'paquetes'}';
    if (mine.length == 1) {
      _notify('Ruta asignada', '${_shiftTitle(shift)}: tienes una ruta de $kind ($pk).', link: '/delivery/runs/${mine.first['id']}');
    } else {
      _notify('Rutas asignadas', '${_shiftTitle(shift)}: tienes ${mine.length} rutas de $kind ($pk). Ábrelas en Mis rutas.', link: '/delivery/runs');
    }
  }

  /// Demo: una ruta PLANNED se asigna al instante si hay un turno de su tipo
  /// en curso que la cubra (el back lo hace 15 min antes del turno).
  void _autoAssignRun(Json run) {
    if (run['status'] != 'PLANNED' || run['riderId'] != null || _stops(run).isEmpty) return;
    final shift = _shifts.where((s) => s['type'] == run['type'] && _shiftOnNow(s) && _shiftCovers(s, run)).firstOrNull;
    if (shift != null) _assignRunToShift(run, shift);
  }

  /// Rutas de recojo/entrega generadas a mano (`POST /warehouse/runs/generate`):
  /// van a los repartidores del turno de ese tipo en curso. Devuelve cuántas
  /// quedaron asignadas.
  int _assignPlannedRuns(String warehouseId) {
    var n = 0;
    for (final r in [..._runs]) {
      if (r['warehouseId'] != warehouseId || r['status'] != 'PLANNED') continue;
      _autoAssignRun(r);
      if (r['status'] == 'ASSIGNED') n++;
    }
    return n;
  }

  /// Después de cambiar turnos: corre el cron (turnos que empiezan ya) y
  /// asigna los prioritarios en cola que ahora tienen moto en turno.
  void _assignOpenWork() {
    _runShiftCron();
    assignQueuedPriority();
  }

  // ── Prioritario: la moto libre más cercana ──────────────────────────

  /// Turnos PRIORITY en curso que cubren la tienda (ciudad + zona).
  Iterable<Json> _priorityShiftsNow(String city, String? zoneId) => _shifts.where((s) =>
      s['type'] == 'PRIORITY' && _shiftOnNow(s) && _cityArea(asString(s['city'])) == _cityArea(city) && (s['zoneId'] == null || s['zoneId'] == zoneId));

  /// Motos activas de los turnos prioritarios en curso que cubren la tienda.
  List<Rider> _motosOnShift(String city, String? zoneId) {
    final ids = <String>{for (final s in _priorityShiftsNow(city, zoneId)) ..._riderIdsOf(s)};
    return [
      for (final id in ids)
        if (_riderById(id) case final r? when _riderAvailable(r) && r.riderType == RiderType.priority) r,
    ];
  }

  /// Cotización: el prioritario solo se ofrece si **ahora** hay al menos una
  /// moto activa en turno para la zona de la tienda.
  bool priorityRidersOnShift({required String city, String? zoneId}) => _motosOnShift(city, zoneId).isNotEmpty;

  /// Moto «libre» = sin prioritario en ASSIGNED, PICKED_UP o IN_TRANSIT con
  /// actividad en las últimas 3 h (back 05-11 noche, BT1: uno «en camino»
  /// desde ayer ya no la deja ocupada para siempre).
  bool _motoFree(Rider r) {
    final limit = DateTime.now().subtract(const Duration(hours: 3));
    return !_ref.read(shipmentsProvider).any((s) {
      if (!s.isPriority || s.pickupRiderId != r.id) return false;
      if (s.status != DeliveryStatus.assigned && s.status != DeliveryStatus.pickedUp && s.status != DeliveryStatus.inTransit) return false;
      final last = [s.assignedAt, s.pickedUpAt, s.dispatchedAt, s.arrivedAt].whereType<DateTime>().fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
      return last == null || last.isAfter(limit);
    });
  }

  /// Cotización (BT2): hay al menos una moto **libre** en turno.
  bool priorityFreeRiderOnShift({required String city, String? zoneId}) => _motosOnShift(city, zoneId).any(_motoFree);

  /// La tienda marcó lista una orden prioritaria: se asigna a la moto libre
  /// más cercana (última ubicación de los últimos 10 min; si ninguna mandó,
  /// la que lleva más tiempo sin un prioritario). Devuelve el mensaje para
  /// la tienda.
  String assignPriority(String shipmentId) {
    const waiting = 'Orden lista. Se asignará a la primera moto libre en turno. Pega la etiqueta QR al paquete.';
    final s = _shipmentOf(shipmentId);
    if (s == null || !s.isPriority || s.status != DeliveryStatus.readyForPickup) return 'Orden lista.';
    final sellerId = _orders.ordersOfShipment(shipmentId).firstOrNull?.sellerId;
    final pickup = sellerId == null ? null : _ref.read(storePickupProvider(sellerId));
    final city = pickup?.city ?? s.originCity;
    final free = _motosOnShift(city, pickup?.pickupZone?.id).where(_motoFree).toList();
    if (free.isEmpty) return waiting;
    final storePin = pickup?.pin;
    double distance(Rider r) {
      final p = _logistics.lastPositions[r.id];
      if (p == null || storePin == null) return double.infinity;
      final ts = asInt(p['ts']);
      if (DateTime.now().millisecondsSinceEpoch - ts > 10 * 60 * 1000) return double.infinity;
      return GeoPoint(asDouble(p['lat']), asDouble(p['lng'])).distanceTo(storePin);
    }

    int lastPriority(Rider r) => _logistics.lastPriorityAt[r.id] ?? 0;
    free.sort((a, b) {
      final c = distance(a).compareTo(distance(b));
      return c != 0 ? c : lastPriority(a).compareTo(lastPriority(b));
    });
    final moto = free.first;
    final error = _orders.mockAssignPriority(shipmentId, moto.id);
    if (error != null) return waiting;
    _logistics.lastPriorityAt[moto.id] = DateTime.now().millisecondsSinceEpoch;
    if (_role == AppRole.delivery && _rider?.id == moto.id) {
      _notify('Nuevo envío prioritario', 'Recoge el pedido en ${_sellerName(sellerId)} y llévalo al comprador.', link: '/delivery/shipments/$shipmentId');
    }
    return 'Orden lista. Una moto ya va en camino a recogerla. Pega la etiqueta QR al paquete.';
  }

  /// Prioritarios listos que esperaban moto (el back reintenta cada minuto;
  /// el demo, cuando una moto se libera o cambia un turno).
  void assignQueuedPriority() {
    final queued = _ref.read(shipmentsProvider).where((s) => s.isPriority && s.status == DeliveryStatus.readyForPickup && s.pickupRiderId == null).toList();
    for (final s in queued) {
      assignPriority(s.id);
    }
  }

  // ── Datos de ejemplo (los mismos turnos que el seed del back) ───────

  void _seedShifts() {
    Json shift(String id, String type, String dept, String city, String? zoneId, String name, List<int> days, String start, String end, List<String> riders) => {
          'id': id,
          'type': type,
          'name': name,
          'department': dept,
          'city': city,
          'zoneId': zoneId,
          'weekdays': days,
          'startTime': start,
          'endTime': end,
          'isActive': true,
          'lastGeneratedOn': null,
          'riderIds': riders,
          'createdAt': _now(),
          'updatedAt': _now(),
        };
    const week = [1, 2, 3, 4, 5, 6, 7];
    const monSat = [1, 2, 3, 4, 5, 6];
    _shifts.addAll([
      shift('shift_lpz_moto', 'PRIORITY', 'LA_PAZ', 'La Paz', null, 'Motos prioritarias La Paz', week, '08:00', '22:00', ['rider_4']),
      shift('shift_lpz_sop', 'PICKUP', 'LA_PAZ', 'La Paz', 'zone_lpz_sop', 'Recojo Sopocachi', monSat, '09:00', '11:00', ['rider_1']),
      shift('shift_lpz_pick', 'PICKUP', 'LA_PAZ', 'La Paz', null, 'Recojo La Paz (resto de zonas)', monSat, '11:00', '13:00', ['rider_1']),
      shift('shift_lpz_del', 'DELIVERY', 'LA_PAZ', 'La Paz', null, 'Entregas La Paz', monSat, '14:00', '19:00', ['rider_1']),
      shift('shift_scz_pick', 'PICKUP', 'SANTA_CRUZ', 'Santa Cruz', null, 'Recojo Santa Cruz', monSat, '09:00', '13:00', ['rider_3']),
      shift('shift_scz_del', 'DELIVERY', 'SANTA_CRUZ', 'Santa Cruz', null, 'Entregas Santa Cruz', monSat, '14:00', '19:00', ['rider_3']),
    ]);
  }
}

/// `weekdays` del body: lista de números (o de strings numéricos).
List<int> _weekdaysIn(dynamic v) => v is List ? [for (final e in v) asInt(e)] : const [];
