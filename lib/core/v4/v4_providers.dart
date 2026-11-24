import 'dart:async';

import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../config/app_env.dart';
import '../config/app_features.dart';
import '../providers/orders_provider.dart';
import '../constants/app_enums.dart';
import '../mock/v4/mock_v4.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import '../network/mappers/commerce_dto_mappers.dart';
import '../realtime/socket_service.dart';
import 'v4_repository.dart';

export 'v4_repository.dart';

// Providers de las pantallas v4. Leen [V4Repository] (API o demo) y se
// vuelven a pedir cuando cambia [v4RefreshProvider] (cada acción lo sube).

/// Se incrementa después de cada acción v4 (iniciar ruta, escanear, pagar
/// suscripción…): las pantallas abiertas vuelven a pedir sus datos.
final v4RefreshProvider = StateProvider<int>((ref) => 0);

void bumpV4(WidgetRef ref) => ref.read(v4RefreshProvider.notifier).state++;

/// Ejecuta una acción v4 y devuelve el error para mostrar (o null), y
/// refresca las pantallas.
Future<String?> runV4(WidgetRef ref, Future<void> Function(V4Repository repo) action) async {
  final error = await apiTry(() => action(ref.read(v4RepositoryProvider)));
  bumpV4(ref);
  if (error == null) syncAfterV4(ref);
  return error;
}

/// Con la API, una acción v4 (escaneo, ruta, depósito, plan) también cambia
/// órdenes y envíos que la app guarda en `ordersProvider`: se vuelven a
/// pedir según el modo activo. En demo el mock ya los cambió en memoria.
void syncAfterV4(WidgetRef ref) {
  if (!AppEnv.useApi) return;
  final auth = ref.read(authProvider);
  if (auth is! AuthAuthenticated) return;
  final orders = ref.read(ordersProvider.notifier);
  switch (auth.activeRole) {
    case AppRole.delivery:
      orders.loadRiderShipments();
    case AppRole.seller || AppRole.storeManager:
      orders.salesChanged();
    case AppRole.buyer:
      orders.loadPurchases();
    case AppRole.admin:
      orders.loadAdminShipments();
    case AppRole.warehouseOperator:
      break;
  }
}

// ── Zonas y mapas ─────────────────────────────────────────────────────

/// Zonas activas de una ciudad (o de todo el país con `city: null`).
final zonesProvider = FutureProvider.family<List<DeliveryZone>, ({BolivianDepartment? department, String? city})>((ref, q) async {
  ref.watch(v4RefreshProvider);
  final list = await ref.read(v4RepositoryProvider).zones(department: q.department, city: q.city);
  return [for (final z in list) z.toDomain()];
});

/// Todas las zonas activas (para el selector de ciudad + zona).
final allZonesProvider = FutureProvider<List<DeliveryZone>>((ref) async {
  ref.watch(v4RefreshProvider);
  final list = await ref.read(v4RepositoryProvider).zones();
  return [for (final z in list) z.toDomain()];
});

/// Centro de una zona para abrir el mapa (demo: el centro conocido; API:
/// el de la ciudad).
GeoPoint zoneCenterOf(WidgetRef ref, DeliveryZone zone) =>
    AppEnv.useMock ? ref.read(mockV4Provider).zoneCenter(zone.id) : ZoneCenters.of(zone);

/// `GET /config/maps` (se cachea al iniciar).
final mapsConfigProvider = FutureProvider<MapsConfigDto>((ref) => ref.read(v4RepositoryProvider).mapsConfig());

// ── Planes, suscripción y premios ─────────────────────────────────────

final plansProvider = FutureProvider.autoDispose<List<PlanWithBenefitsDto>>((ref) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).plans();
});

final mySubscriptionProvider = FutureProvider.autoDispose<MySubscriptionDto>((ref) {
  ref.watch(v4RefreshProvider);
  ref.watch(sessionScopeProvider);
  return ref.read(v4RepositoryProvider).mySubscription();
});

/// Solo la sesión activa del dueño puede quedar pausada por su plan.
final storePausedProvider = Provider.autoDispose<bool>((ref) {
  final auth = ref.watch(authProvider);
  if (auth is! AuthAuthenticated || !auth.isSeller || auth.activeRole != AppRole.seller) {
    return false;
  }
  return ref.watch(mySubscriptionProvider).value?.terms.canSell == false;
});

final featuredCreditsProvider = FutureProvider.autoDispose<FeaturedCreditsMineDto>((ref) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).featuredCredits();
});

/// El plan de la tienda tiene un beneficio (p. ej. `EARNINGS_REPORT`).
final hasPlanBenefitProvider = FutureProvider.autoDispose.family<bool, PlanBenefitCode>((ref, code) async {
  final sub = await ref.watch(mySubscriptionProvider.future);
  return sub.benefits.any((b) => b.code == code && !b.comingSoon);
});

// ── Identidad ─────────────────────────────────────────────────────────

final myVerificationsProvider = FutureProvider.autoDispose<List<IdentityVerificationDto>>((ref) {
  ref.watch(v4RefreshProvider);
  ref.watch(sessionScopeProvider);
  return ref.read(v4RepositoryProvider).myVerifications();
});

// ── Turnos de reparto (05-11-2026) ────────────────────────────────────

/// `GET /delivery/me/shifts`: en turno, el turno actual y los próximos.
/// No es autoDispose: `LiveServices` lo usa para mandar la ubicación
/// mientras el repartidor está en turno (se vuelve a pedir cada 60 s).
final myShiftsProvider = FutureProvider<MyShiftsDto>((ref) {
  if (!ref.watch(AppFeatures.deliveryEnabled)) {
    return const MyShiftsDto(onDuty: false, shifts: []);
  }
  ref.watch(v4RefreshProvider);
  ref.watch(sessionScopeProvider);
  return ref.read(v4RepositoryProvider).myShifts();
});

/// Filtro del horario del admin.
typedef ShiftQuery = ({ShiftType? type, String? city, String? zoneId, String? riderId});

final adminShiftsProvider = FutureProvider.autoDispose.family<List<DeliveryShiftDto>, ShiftQuery>((ref, q) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).adminShifts(type: q.type, city: q.city, zoneId: q.zoneId, riderId: q.riderId);
});

final adminShiftProvider = FutureProvider.autoDispose.family<DeliveryShiftDto, String>((ref, id) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).adminShift(id);
});

// ── Rutas, custodia y rastreo ─────────────────────────────────────────

final myRunsProvider = FutureProvider.autoDispose.family<List<DeliveryRunDto>, bool>((ref, all) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).myRuns(all: all);
});

final runProvider = FutureProvider.autoDispose.family<DeliveryRunDto, String>((ref, id) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).run(id);
});

final trackingProvider = FutureProvider.autoDispose.family<ShipmentTrackingDto, String>((ref, shipmentId) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).tracking(shipmentId);
});

final custodyProvider = FutureProvider.autoDispose.family<List<CustodyEventDto>, String>((ref, shipmentId) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).custody(shipmentId);
});

/// Empieza a seguir un envío en vivo (`trackShipment`; en demo, el ticker
/// del mock) y devuelve cómo dejar de seguirlo (llamarlo en `dispose`).
VoidCallback trackShipmentLive(WidgetRef ref, String shipmentId) {
  if (AppEnv.useMock) {
    final mock = ref.read(mockV4Provider);
    mock.track(shipmentId);
    return () => mock.untrack(shipmentId);
  }
  final socket = ref.read(socketServiceProvider.notifier);
  socket.trackShipment(shipmentId);
  return () => socket.untrackShipment(shipmentId);
}

/// `geometry` GeoJSON (`LineString`, `[lng, lat]`) → puntos.
List<GeoPoint> geometryPoints(Object? geometry) {
  if (geometry is! Map) return const [];
  final coords = geometry['coordinates'];
  if (coords is! List) return const [];
  return [
    for (final c in coords)
      if (c is List && c.length >= 2 && c[0] is num && c[1] is num) GeoPoint((c[1] as num).toDouble(), (c[0] as num).toDouble()),
  ];
}

// ── Depósito ──────────────────────────────────────────────────────────

/// Depósito elegido por el admin (null = el del operador logueado).
final selectedWarehouseIdProvider = StateProvider<String?>((ref) => null);

final myWarehouseProvider = FutureProvider.autoDispose<WarehouseEntity>((ref) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).myWarehouse(warehouseId: ref.watch(selectedWarehouseIdProvider));
});

final inventoryProvider = FutureProvider.autoDispose<WarehouseInventoryDto>((ref) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).inventory(warehouseId: ref.watch(selectedWarehouseIdProvider));
});

final discrepanciesProvider = FutureProvider.autoDispose<WarehouseDiscrepanciesDto>((ref) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).discrepancies(warehouseId: ref.watch(selectedWarehouseIdProvider));
});

final warehouseRunsProvider = FutureProvider.autoDispose<RunPageDto>((ref) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).warehouseRuns(warehouseId: ref.watch(selectedWarehouseIdProvider));
});

// ── Admin ─────────────────────────────────────────────────────────────

final adminZonesProvider = FutureProvider.autoDispose<List<AdminDeliveryZoneDto>>((ref) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).adminZones();
});

final adminWarehousesProvider = FutureProvider.autoDispose<List<WarehouseWithStaffDto>>((ref) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).adminWarehouses();
});

final adminRunsProvider = FutureProvider.autoDispose.family<RunPageDto, ({String? warehouseId, RunStatus? status})>((ref, q) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).adminRuns(warehouseId: q.warehouseId, status: q.status, limit: 100);
});

final adminMapProvider = FutureProvider.autoDispose.family<AdminDeliveryMapDto, String?>((ref, warehouseId) {
  ref.watch(v4RefreshProvider);
  // Tope de 30 s: el 29-10 `GET /admin/delivery/map` no respondía nunca y la
  // pantalla quedaba cargando sin error ni «Reintentar».
  return ref
      .read(v4RepositoryProvider)
      .adminDeliveryMap(warehouseId: warehouseId)
      .timeout(const Duration(seconds: 30), onTimeout: () => throw TimeoutException('El mapa no respondió en 30 s'));
});

final adminVerificationsProvider = FutureProvider.autoDispose.family<IdentityReviewPageDto, IdentityStatus?>((ref, status) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).adminVerifications(status: status);
});

final adminVerificationProvider = FutureProvider.autoDispose.family<IdentityAdminDetailDto, String>((ref, id) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).adminVerification(id);
});

final adminPlansProvider = FutureProvider.autoDispose<List<AdminPlanDto>>((ref) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).adminPlans();
});

final adminSubscriptionsProvider = FutureProvider.autoDispose.family<AdminSubscriptionPageDto, SellerSubscriptionStatus?>((ref, status) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).adminSubscriptions(status: status);
});

final adminPlansRevenueProvider = FutureProvider.autoDispose<PlanRevenueDto>((ref) {
  ref.watch(v4RefreshProvider);
  final now = DateTime.now();
  return ref.read(v4RepositoryProvider).adminPlansRevenue(from: now.subtract(const Duration(days: 90)), to: now);
});

final adminFeaturedCreditsProvider = FutureProvider.autoDispose<List<AdminFeaturedCreditDto>>((ref) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).adminFeaturedCredits();
});
