import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../../features/logistics/data/delivery_repository.dart';
import '../auth/auth_provider.dart';
import '../config/app_env.dart';
import '../network/api/addresses_api.dart';
import '../network/api/delivery_admin_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import '../network/mappers/commerce_dto_mappers.dart';
import '../constants/app_enums.dart';
import '../error/app_exception.dart';
import '../models/delivery_profit_requests.dart';
import '../mock/mock_seeds.dart';
import '../mock/v4/mock_v4.dart';
import '../network/mappers/people.dart';
import '../constants/delivery_zones.dart';
import '../models/commerce_models.dart';

export '../models/commerce_models.dart';
import '../utils/status_labels.dart';

// Datos de logística: direcciones del comprador, dirección de recojo de
// cada tienda, tarifas y repartidores. En modo demo viven en memoria; con la
// API salen de `/users/me/addresses`, `/admin/delivery/rates`,
// `/admin/delivery/intercity-rates` y `/admin/delivery/riders`.

const int kMaxAddresses = 10;

// ── Direcciones del comprador ─────────────────────────────────────────

class AddressesNotifier extends StateNotifier<List<Address>> {
  AddressesNotifier(this._ref, {required bool loggedIn}) : super(AppEnv.useMock ? MockSeeds.addresses() : const []) {
    if (AppEnv.useApi && loggedIn) load();
  }

  final Ref _ref;
  int _seq = 5; // demo: addr_1…addr_4 vienen en los datos de ejemplo

  AddressesApi get _api => _ref.read(addressesApiProvider);

  /// GET /users/me/addresses (la predeterminada primero).
  Future<void> load() async {
    if (AppEnv.useMock) return;
    try {
      final list = [for (final a in await _api.list()) a.toDomain()];
      if (mounted) state = list;
    } catch (_) {}
  }

  /// Reglas v4 de una dirección (las mismas que valida el backend):
  /// zona activa, pin en el mapa, referencia ≤ 150 y horario válido.
  String? validate(Address a) {
    if (a.zone == null) return 'Elige la zona de entrega';
    if (AppEnv.useMock && !_ref.read(mockV4Provider).isZoneActive(a.zone!.id)) {
      return 'La zona ${a.zone!.name} ya no tiene reparto. Elige otra zona.';
    }
    if (a.pin == null) return 'Marca en el mapa dónde entregamos';
    if ((a.reference ?? '').length > 150) return 'La referencia puede tener hasta 150 caracteres';
    if (a.phone.trim().length < 7) return 'Ingresa un celular de contacto';
    if ((a.receptionFrom == null) != (a.receptionTo == null)) return 'Completa el horario de recepción o déjalo vacío';
    return a.reception?.error;
  }

  /// POST /users/me/addresses. La primera queda como predeterminada.
  Future<String?> add(Address draft) async {
    if (state.length >= kMaxAddresses) return 'Puedes guardar hasta $kMaxAddresses direcciones';
    final invalid = validate(draft);
    if (invalid != null) return invalid;
    final makeDefault = state.isEmpty || draft.isDefault;
    final created = Address(
      id: 'addr_${_seq++}',
      label: draft.label,
      department: draft.zone?.department ?? draft.department,
      city: DeliveryZones.normalizeCity(draft.zone?.city ?? draft.city),
      zone: draft.zone,
      reference: draft.reference?.trim(),
      phone: draft.phone,
      lat: draft.lat,
      lng: draft.lng,
      receptionFrom: draft.receptionFrom,
      receptionTo: draft.receptionTo,
      isDefault: makeDefault,
    );
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.create(createAddressDtoFrom(created)));
      if (error == null) await load();
      return error;
    }
    state = [
      for (final a in state) makeDefault ? a.copyWith(isDefault: false) : a,
      created,
    ];
    return null;
  }

  /// PATCH /users/me/addresses/:id. Al completar zona y pin deja de
  /// necesitar actualización.
  Future<String?> update(Address changed) async {
    if (!state.any((a) => a.id == changed.id)) return 'Dirección no encontrada';
    final invalid = validate(changed);
    if (invalid != null) return invalid;
    final normalized = changed.copyWith(
      department: changed.zone?.department,
      city: DeliveryZones.normalizeCity(changed.zone?.city ?? changed.city),
      needsUpdate: false,
    );
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.update(changed.id, updateAddressDtoFrom(normalized)));
      if (error == null) await load();
      return error;
    }
    state = [
      for (final a in state)
        if (a.id == changed.id)
          normalized
        else if (changed.isDefault)
          a.copyWith(isDefault: false)
        else
          a,
    ];
    if (!state.any((a) => a.isDefault) && state.isNotEmpty) {
      state = [state.first.copyWith(isDefault: true), ...state.skip(1)];
    }
    return null;
  }

  /// PATCH /users/me/addresses/:id { isDefault: true }.
  Future<String?> setDefault(String id) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.update(id, const UpdateAddressDto(isDefault: true)));
      if (error == null) await load();
      return error;
    }
    state = [for (final a in state) a.copyWith(isDefault: a.id == id)];
    return null;
  }

  /// DELETE /users/me/addresses/:id. Si era la predeterminada, pasa a la primera.
  Future<String?> remove(String id) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.remove(id));
      if (error == null) await load();
      return error;
    }
    final wasDefault = state.any((a) => a.id == id && a.isDefault);
    final rest = state.where((a) => a.id != id).toList();
    if (wasDefault && rest.isNotEmpty) rest[0] = rest[0].copyWith(isDefault: true);
    state = rest;
    return null;
  }
}

final addressesProvider = StateNotifierProvider<AddressesNotifier, List<Address>>((ref) {
  final scope = ref.watch(sessionScopeProvider);
  return AddressesNotifier(ref, loggedIn: scope != null);
});

final defaultAddressProvider = Provider<Address?>((ref) {
  final list = ref.watch(addressesProvider);
  for (final a in list) {
    if (a.isDefault) return a;
  }
  return list.isEmpty ? null : list.first;
});

// ── Dirección de recojo de cada tienda ───────────────────────────────

class StorePickupsNotifier extends StateNotifier<Map<String, StorePickup>> {
  /// seller_5 (Casa Chiquitana) aún no configuró su dirección de recojo:
  /// sirve para probar el error del checkout.
  StorePickupsNotifier() : super(AppEnv.useMock ? MockSeeds.storePickups() : const {});

  void set(String sellerId, StorePickup pickup) => state = {...state, sellerId: pickup};
}

final storePickupsProvider =
    StateNotifierProvider<StorePickupsNotifier, Map<String, StorePickup>>((ref) => StorePickupsNotifier());

final storePickupProvider = Provider.family<StorePickup?, String>((ref, sellerId) {
  return ref.watch(storePickupsProvider)[sellerId];
});

// ── Tarifas (las carga el admin) ──────────────────────────────────────

class DeliveryRatesNotifier extends StateNotifier<List<DeliveryRate>> {
  DeliveryRatesNotifier(this._ref) : super(AppEnv.useMock ? MockSeeds.deliveryRates() : const []) {
    if (AppEnv.useApi) load();
  }

  final Ref _ref;
  int _seq = 1;

  /// `GET /admin/delivery/rates` (con `priorityFee`).
  Future<void> load() async {
    if (AppEnv.useMock) return;
    try {
      state = await _ref.read(deliveryRepositoryProvider).rates();
    } catch (_) {
      // La pantalla de tarifas muestra la lista vacía; no bloquea.
    }
  }

  /// Alta o edición desde el panel (`POST /admin/delivery/rates`). Valida
  /// como el backend (la prioritaria no puede ser menor que la normal) y,
  /// con la API, guarda por [DeliveryRepository]. Devuelve el error o null.
  Future<String?> save(DeliveryRateInput input) async {
    final invalid = input.validate();
    if (invalid != null) return invalid;
    if (AppEnv.useMock) {
      return upsert(
        department: input.department,
        city: input.city,
        fee: input.fee,
        isActive: input.isActive,
        priorityFee: input.priorityFee,
        keepPriorityFee: input.keepPriorityFee,
      );
    }
    try {
      final saved = await _ref.read(deliveryRepositoryProvider).saveRate(input);
      state = state.any((r) => r.id == saved.id) ? [for (final r in state) r.id == saved.id ? saved : r] : [...state, saved];
      return null;
    } catch (e) {
      return e is AppException ? e.message : 'No se pudo guardar la tarifa';
    }
  }

  /// `DELETE /admin/delivery/rates/:id`.
  Future<String?> delete(String id) async {
    if (AppEnv.useApi) {
      try {
        await _ref.read(deliveryRepositoryProvider).deleteRate(id);
      } catch (e) {
        return e is AppException ? e.message : 'No se pudo eliminar la tarifa';
      }
    }
    remove(id);
    return null;
  }

  /// POST /admin/delivery/rates (crea o reemplaza la del mismo alcance).
  /// [priorityFee]: tarifa del delivery prioritario; `null` lo quita. Con
  /// [keepPriorityFee] se omite en el body y se conserva el valor actual.
  /// Devuelve el error del backend o null.
  String? upsert({
    BolivianDepartment? department,
    String? city,
    required double fee,
    bool isActive = true,
    double? priorityFee,
    bool keepPriorityFee = false,
  }) {
    final normalizedCity = city == null || city.trim().isEmpty ? null : DeliveryZones.normalizeCity(city);
    final dept = department;
    final existing = state.where((r) => r.department == dept && r.city == normalizedCity).toList();
    final priority = keepPriorityFee && existing.isNotEmpty ? existing.first.priorityFee : priorityFee;
    if (priority != null && priority < fee) return PriorityDeliveryErrors.lowerThanFee;
    final rate = DeliveryRate(
      id: existing.isEmpty ? 'rate_new_${_seq++}' : existing.first.id,
      department: dept,
      city: normalizedCity,
      fee: fee,
      isActive: isActive,
      priorityFee: priority,
    );
    state = existing.isEmpty ? [...state, rate] : [for (final r in state) r.id == rate.id ? rate : r];
    return null;
  }

  void remove(String id) => state = state.where((r) => r.id != id).toList();
}

final deliveryRatesProvider =
    StateNotifierProvider<DeliveryRatesNotifier, List<DeliveryRate>>((ref) => DeliveryRatesNotifier(ref));

class IntercityRatesNotifier extends StateNotifier<List<IntercityRate>> {
  IntercityRatesNotifier(this._ref) : super(AppEnv.useMock ? MockSeeds.intercityRates() : const []) {
    if (AppEnv.useApi) load();
  }

  final Ref _ref;
  int _seq = 100;

  DeliveryAdminApi get _api => _ref.read(deliveryAdminApiProvider);

  /// GET /admin/delivery/intercity-rates (ADMIN).
  Future<void> load() async {
    if (AppEnv.useMock) return;
    try {
      final list = [for (final r in await _api.listIntercity()) r.toDomain()];
      if (mounted) state = list;
    } catch (_) {}
  }

  /// POST /admin/delivery/intercity-rates (una por par origen → destino).
  Future<String?> upsert({
    required BolivianDepartment origin,
    required BolivianDepartment dest,
    required double shippingFee,
    required double extraDeliveryFee,
    required int estimatedDays,
    bool isActive = true,
  }) async {
    final existing = state.where((r) => r.originDepartment == origin && r.destDepartment == dest).toList();
    final rate = IntercityRate(
      id: existing.isEmpty ? 'ic_${_seq++}' : existing.first.id,
      originDepartment: origin,
      destDepartment: dest,
      shippingFee: shippingFee,
      extraDeliveryFee: extraDeliveryFee,
      estimatedDays: estimatedDays,
      isActive: isActive,
    );
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.upsertIntercity(upsertIntercityRateDtoFrom(rate)));
      if (error == null) await load();
      return error;
    }
    state = existing.isEmpty ? [...state, rate] : [for (final r in state) r.id == rate.id ? rate : r];
    return null;
  }

  /// DELETE /admin/delivery/intercity-rates/:id.
  Future<String?> remove(String id) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.deleteIntercity(id));
      if (error == null) await load();
      return error;
    }
    state = state.where((r) => r.id != id).toList();
    return null;
  }
}

final intercityRatesProvider =
    StateNotifierProvider<IntercityRatesNotifier, List<IntercityRate>>((ref) => IntercityRatesNotifier(ref));

// ── Repartidores ──────────────────────────────────────────────────────

class RidersNotifier extends StateNotifier<List<Rider>> {
  RidersNotifier(this._ref) : super(AppEnv.useMock ? MockSeeds.riders() : const []);

  final Ref _ref;
  int _seq = 5; // demo: rider_1…rider_4 vienen en los datos de ejemplo

  DeliveryAdminApi get _api => _ref.read(deliveryAdminApiProvider);

  /// GET /admin/delivery/riders?pending= (ADMIN). Conserva la ficha propia
  /// del repartidor logueado.
  Future<String?> load({bool? pending}) async {
    if (AppEnv.useMock) return null;
    try {
      final list = [for (final r in await _api.listRiders(pending: pending)) r.toDomain()];
      final ids = {for (final r in list) r.id};
      if (mounted) state = [...list, for (final r in state) if (!ids.contains(r.id)) r];
      return null;
    } catch (e) {
      return apiErrorText(e);
    }
  }

  /// Agrega o reemplaza una ficha (el repartidor logueado, desde `/users/me`).
  void ensure(Rider rider) => state = [for (final r in state) if (r.id != rider.id) r, rider];

  /// POST /admin/delivery/riders (`CreateRiderDto`: email, phone, password,
  /// department, city, vehicleType?, licensePlate?): crea la cuenta con rol
  /// DELIVERY ya verificada. Si no se indica nombre se deriva del correo.
  Future<String?> create({
    required String email,
    required String phone,
    required String password,
    required BolivianDepartment department,
    required String city,
    String? vehicleType,
    String? licensePlate,
    RiderType riderType = RiderType.priority,
    EmploymentType employmentType = EmploymentType.staff,
  }) async {
    if (password.length < 8) return 'La contraseña debe tener al menos 8 caracteres';
    if (AppEnv.useApi) {
      try {
        final created = await _api.createRider(createRiderDtoFrom(
          email: email.trim().toLowerCase(),
          phone: phone.trim(),
          password: password,
          department: department,
          city: DeliveryZones.normalizeCity(city),
          vehicleType: vehicleType,
          licensePlate: licensePlate,
          riderType: riderType,
          employmentType: employmentType,
        ));
        state = [...state, created.toDomain()];
        return null;
      } catch (e) {
        return apiErrorText(e);
      }
    }
    if (state.any((r) => r.phone == phone)) return 'Ya existe un usuario con ese celular';
    if (state.any((r) => (r.email ?? '').toLowerCase() == email.trim().toLowerCase())) return 'Ya existe un usuario con ese correo';
    state = [
      ...state,
      Rider(
        id: 'rider_$_seq',
        userId: 'user_r${_seq++}',
        name: displayNameFromEmail(email, phone: phone, fallback: 'Repartidor'),
        phone: phone,
        email: email.trim().toLowerCase(),
        department: department,
        city: DeliveryZones.normalizeCity(city),
        vehicleType: vehicleType,
        licensePlate: licensePlate,
        riderType: riderType,
        employmentType: employmentType,
      ),
    ];
    return null;
  }

  /// PATCH /admin/delivery/riders/:id.
  Future<String?> update(Rider rider) async {
    if (AppEnv.useApi) {
      try {
        final saved = (await _api.updateRider(rider.id, updateRiderDtoFrom(rider))).toDomain();
        state = [for (final r in state) r.id == saved.id ? saved : r];
        return null;
      } catch (e) {
        return apiErrorText(e);
      }
    }
    state = [for (final r in state) r.id == rider.id ? rider : r];
    // 05-11-2026: sale de los turnos que ya no le corresponden.
    _ref.read(mockV4Provider).onRiderUpdated(rider);
    return null;
  }
}

final ridersProvider = StateNotifierProvider<RidersNotifier, List<Rider>>((ref) => RidersNotifier(ref));

/// Panel de admin: carga `GET /admin/delivery/riders` al abrir la pantalla
/// (en demo no hace nada). Devuelve el error o null.
final ridersLoadProvider = FutureProvider.autoDispose<String?>((ref) => ref.read(ridersProvider.notifier).load());

/// Repartidor con el que se prueba el panel (mock). En la API sale de
/// `GET /users/me` → `deliveryProfile`.
final currentRiderIdProvider = StateProvider<String>((ref) => 'rider_1');

final currentRiderProvider = Provider<Rider?>((ref) {
  final id = ref.watch(currentRiderIdProvider);
  for (final r in ref.watch(ridersProvider)) {
    if (r.id == id) return r;
  }
  return null;
});

final riderByIdProvider = Provider.family<Rider?, String>((ref, id) {
  for (final r in ref.watch(ridersProvider)) {
    if (r.id == id) return r;
  }
  return null;
});

// ── Cotización del envío ──────────────────────────────────────────────

class ShippingQuote {
  const ShippingQuote({
    this.shipments = const [],
    this.lineErrors = const [],
    this.priorityError,
    this.priorityTotalFee,
    this.standardError,
  });
  final List<ShipmentQuote> shipments;

  /// Por qué el prioritario no está disponible para este checkout (null si
  /// lo está): algún producto sale de otra ciudad, hay varias tiendas o la
  /// ciudad no tiene tarifa prioritaria.
  final String? priorityError;

  /// Suma de los envíos con tarifa prioritaria (null si no está disponible).
  final double? priorityTotalFee;

  /// v4: por qué el estándar no está disponible (sin depósito en el área u
  /// horario de recepción que no coincide con el reparto de la tarde).
  final String? standardError;

  bool get priorityAvailable => priorityError == null && priorityTotalFee != null;
  bool get standardAvailable => standardError == null;

  /// Productos que no se pueden enviar (tienda sin recojo, sin tarifa…).
  final List<QuoteError> lineErrors;

  /// Primer error (el checkout es todo o nada).
  String? get error => lineErrors.isEmpty ? null : lineErrors.first.message;
  double get totalFee => shipments.fold(0, (s, q) => s + q.totalFee);
}

/// Tarifa local que aplica a una ciudad: por ciudad → por departamento →
/// general.
DeliveryRate? localRateFor(List<DeliveryRate> rates, BolivianDepartment department, String city) {
  final active = rates.where((r) => r.isActive).toList();
  final c = DeliveryZones.normalizeCity(city);
  for (final r in active) {
    if (r.city != null && DeliveryZones.normalizeCity(r.city!) == c) return r;
  }
  for (final r in active) {
    if (r.city == null && r.department == department) return r;
  }
  for (final r in active) {
    if (r.city == null && r.department == null) return r;
  }
  return null;
}

/// Tarifa local de una ciudad: por ciudad → por departamento → general.
double? localFeeFor(List<DeliveryRate> rates, BolivianDepartment department, String city) =>
    localRateFor(rates, department, city)?.fee;

/// Tarifa prioritaria de una ciudad (la de la tarifa que aplica). null si
/// esa tarifa no tiene prioritario.
double? priorityFeeFor(List<DeliveryRate> rates, BolivianDepartment department, String city) =>
    localRateFor(rates, department, city)?.priorityFee;

/// Reparto de la tarde del estándar (por defecto del depósito).
const ReceptionWindow kDeliveryWindow = ReceptionWindow('14:00', '19:00');

/// Hora de corte del recojo de la mañana.
const int kPickupCutoffMinutes = 13 * 60;

/// Día hábil (lunes a sábado, como `workDays` del depósito).
bool isWorkDay(DateTime d) => d.weekday != DateTime.sunday;

DateTime _nextWorkDay(DateTime d) {
  var x = DateTime(d.year, d.month, d.day).add(const Duration(days: 1));
  while (!isWorkDay(x)) {
    x = x.add(const Duration(days: 1));
  }
  return x;
}

/// Día en que se recoge un pedido que queda listo [now]: hoy si es día
/// hábil y antes del corte (13:00); si no, el siguiente día hábil.
DateTime estimatedDispatchDay(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  if (isWorkDay(today) && now.hour * 60 + now.minute < kPickupCutoffMinutes) return today;
  return _nextWorkDay(today);
}

/// `YYYY-MM-DD`.
String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Minutos de recorrido en línea recta (proveedor LOCAL: ~25 km/h + 5 min).
int travelMinutes(GeoPoint? from, GeoPoint? to) {
  if (from == null || to == null) return 20;
  final km = from.distanceTo(to) / 1000;
  return (km / 25 * 60).round() + 5;
}

/// Mismo cálculo de envío que el backend: un envío por área de origen, un
/// solo delivery por área (la tarifa más alta de sus tiendas) e interciudad
/// con transporte + delivery extra en destino. No corta en el primer error:
/// los productos que no se pueden enviar van en [ShippingQuote.lineErrors].
///
/// v4:
/// - La tienda necesita **zona y pin** de recojo.
/// - **Estándar**: pasa por el depósito del área ([warehouseByArea]); sale
///   en el recojo de la mañana (corte 13:00) y se entrega en el reparto de
///   la tarde (14:00–19:00) dentro del horario del comprador ([reception]).
///   Sin depósito o con un horario que no coincide (al menos 1 h), el
///   estándar no está disponible ([ShippingQuote.standardError]).
/// - **Prioritario**: un solo paquete de **una** tienda, solo local y en
///   ciudades con `priorityFee`.
ShippingQuote quoteShipping({
  required List<PurchaseLine> lines,
  required Address address,
  required Map<String, StorePickup> pickups,
  required List<DeliveryRate> rates,
  required List<IntercityRate> intercity,
  DeliveryType deliveryType = DeliveryType.standard,
  Map<String, ({String id, GeoPoint pin})> warehouseByArea = const {},
  ReceptionWindow? reception,
  DateTime? now,
}) {
  final clock = now ?? DateTime.now();
  final errors = <QuoteError>[];
  QuoteError err(PurchaseLine l, String message) => QuoteError(productId: l.product.id, size: l.size, message: message);

  final byZone = <String, List<PurchaseLine>>{};
  for (final l in lines) {
    final pickup = pickups[l.product.sellerId];
    if (pickup == null || !pickup.hasLocation) {
      final name = CatalogMockData.sellerOf(l.product.sellerId)?.storeName ?? 'del producto';
      errors.add(err(l, CheckoutV4Errors.storeWithoutLocation(name)));
      continue;
    }
    byZone.putIfAbsent(pickup.zone, () => []).add(l);
  }

  final destZone = DeliveryZones.zoneOf(address.city);
  final window = reception ?? address.reception;
  final deliveryWindow = window == null ? kDeliveryWindow : window.intersect(kDeliveryWindow);
  String? standardError;
  if (window != null && deliveryWindow == null) standardError = CheckoutV4Errors.receptionMismatch(window.label);
  final dispatchDay = estimatedDispatchDay(clock);

  final result = <ShipmentQuote>[];
  // Prioritario: tarifa prioritaria de cada envío local (null = sin tarifa).
  final priorityByZone = <String, double?>{};
  var anyIntercity = false;
  for (final entry in byZone.entries) {
    final ok = <PurchaseLine>[];
    double maxFee = 0;
    double? maxPriority;
    var missingPriority = false;
    StorePickup? reference;
    for (final l in entry.value) {
      final p = pickups[l.product.sellerId]!;
      final fee = localFeeFor(rates, p.department, p.city);
      if (fee == null) {
        errors.add(err(l, 'No hay una tarifa de delivery configurada para esta ciudad'));
        continue;
      }
      ok.add(l);
      if (reference == null || fee >= maxFee) {
        maxFee = fee;
        reference = p;
      }
      final pf = priorityFeeFor(rates, p.department, p.city);
      if (pf == null) {
        missingPriority = true;
      } else if (maxPriority == null || pf > maxPriority) {
        maxPriority = pf;
      }
    }
    final isIntercity = entry.key != destZone;
    if (isIntercity) anyIntercity = true;
    if (ok.isEmpty || reference == null) continue;
    final sellers = {for (final l in ok) l.product.sellerId}.toList();
    final originWarehouse = warehouseByArea[entry.key];
    final destWarehouse = warehouseByArea[destZone];
    if (originWarehouse == null && standardError == null) standardError = CheckoutV4Errors.noWarehouse(entry.key);
    if (isIntercity && destWarehouse == null && standardError == null) standardError = CheckoutV4Errors.noWarehouse(destZone);
    final travel = travelMinutes(isIntercity ? destWarehouse?.pin : (originWarehouse?.pin ?? reference.pin), address.pin);
    if (!isIntercity) {
      priorityByZone[entry.key] = missingPriority ? null : maxPriority;
      result.add(ShipmentQuote(
        originZone: entry.key,
        originDepartment: reference.department,
        originCity: reference.city,
        sellerIds: sellers,
        lines: ok,
        isIntercity: false,
        deliveryFee: maxFee,
        estimatedDispatchDate: isoDay(dispatchDay),
        estimatedDeliveryDate: isoDay(dispatchDay),
        deliveryWindow: deliveryWindow,
        estimatedTravelMinutes: travel,
        warehouseId: originWarehouse?.id,
      ));
      continue;
    }
    IntercityRate? ic;
    for (final r in intercity) {
      if (r.isActive && r.originDepartment == reference.department && r.destDepartment == address.department) ic = r;
    }
    if (ic == null) {
      for (final l in ok) {
        errors.add(err(l, 'No hay envíos disponibles entre estas ciudades'));
      }
      continue;
    }
    var arrival = dispatchDay;
    for (var i = 0; i < ic.estimatedDays; i++) {
      arrival = _nextWorkDay(arrival);
    }
    result.add(ShipmentQuote(
      originZone: entry.key,
      originDepartment: reference.department,
      originCity: reference.city,
      sellerIds: sellers,
      lines: ok,
      isIntercity: true,
      deliveryFee: maxFee,
      intercityFee: ic.shippingFee + ic.extraDeliveryFee,
      estimatedDays: ic.estimatedDays,
      estimatedDispatchDate: isoDay(dispatchDay),
      estimatedDeliveryDate: isoDay(arrival),
      deliveryWindow: deliveryWindow ?? kDeliveryWindow,
      estimatedTravelMinutes: travel,
      warehouseId: originWarehouse?.id,
    ));
  }

  final storeCount = {for (final q in result) ...q.sellerIds}.length;
  String? priorityError;
  if (anyIntercity) {
    priorityError = PriorityDeliveryErrors.sameCityOnly;
  } else if (storeCount > 1) {
    priorityError = PriorityDeliveryErrors.singleStore;
  } else if (priorityByZone.values.any((f) => f == null)) {
    priorityError = PriorityDeliveryErrors.notInCity;
  }
  final priorityTotal = priorityError != null || result.isEmpty
      ? null
      : result.fold<double>(0, (s, q) => s + priorityByZone[q.originZone]!);
  final usePriority = deliveryType.isPriority && priorityTotal != null;
  return ShippingQuote(
    shipments: [
      for (final q in result) usePriority ? q.withType(DeliveryType.priority, priorityByZone[q.originZone]!) : q,
    ],
    lineErrors: errors,
    priorityError: priorityError,
    priorityTotalFee: priorityTotal,
    standardError: standardError,
  );
}

/// Etiqueta de un envío para la UI: «Envío local · La Paz» o
/// «Interciudad · Santa Cruz → La Paz».
String shipmentRouteLabel({required bool isIntercity, required String originCity, required String destCity}) =>
    isIntercity ? 'Interciudad · $originCity → $destCity' : 'Envío local · ${DeliveryZones.zoneOf(destCity)}';

/// Para la UI del departamento.
String departmentLabel(BolivianDepartment d) => d.label;
