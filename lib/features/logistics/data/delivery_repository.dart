import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/constants/delivery_zones.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/mock/mock_backend.dart';
import '../../../core/models/delivery_profit_requests.dart';
import '../../../core/models/paged.dart';
import '../../../core/network/api/delivery_admin_api.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dto/dto.dart';
import '../../../core/network/json_utils.dart';
import '../../../core/network/mappers/commerce_dto_mappers.dart';
import '../../../core/providers/logistics_provider.dart';
import '../../../core/providers/orders_provider.dart';

/// Reparto con delivery prioritario:
/// - `GET/POST/DELETE /admin/delivery/rates` (con `priorityFee`).
/// - `GET /admin/delivery/shipments?deliveryType=` y `GET /admin/delivery/report` (`byDeliveryType`).
///
/// API: `DeliveryAdminApi`; mock: `MockBackend`. Todo pasa
/// por los DTO (`DeliveryRateEntity`, `RiderShipmentDto`, `DeliveryReportDto`)
/// y sus mappers.
final deliveryRepositoryProvider = Provider<DeliveryRepository>(
  (ref) => AppEnv.useApi
      ? ApiDeliveryRepository(ref.watch(apiClientProvider), ref.watch(deliveryAdminApiProvider))
      : MockDeliveryRepository(ref),
);

abstract interface class DeliveryRepository {
  Future<List<DeliveryRate>> rates();

  /// 400 «La tarifa prioritaria no puede ser menor que la tarifa normal».
  Future<DeliveryRate> saveRate(DeliveryRateInput input);

  Future<void> deleteRate(String id);

  Future<Paged<Shipment>> adminShipments(AdminShipmentsQuery query);

  Future<DeliveryReport> report(DeliveryReportQuery query);
}

Paged<Shipment> _shipmentsPage(AdminShipmentListDto dto) => Paged(
      data: [for (final s in dto.data) s.toDomain()],
      total: dto.total,
      page: dto.page,
      limit: dto.limit,
    );

class ApiDeliveryRepository implements DeliveryRepository {
  ApiDeliveryRepository(this._client, this._admin);
  final ApiClient _client;
  final DeliveryAdminApi _admin;

  @override
  Future<List<DeliveryRate>> rates() async => [for (final r in await _admin.listRates()) r.toDomain()];

  /// Body armado a mano: `priorityFee: null` tiene que viajar (el `toJson`
  /// del DTO omite los nulos).
  @override
  Future<DeliveryRate> saveRate(DeliveryRateInput input) async {
    final invalid = input.validate();
    if (invalid != null) throw ValidationException(invalid);
    final json = await _client.send(ApiEndpoints.deliveryAdminUpsertRate, data: input.toJson());
    return DeliveryRateEntity.fromJson(asJson(json)).toDomain();
  }

  @override
  Future<void> deleteRate(String id) => _admin.deleteRate(id);

  @override
  Future<Paged<Shipment>> adminShipments(AdminShipmentsQuery query) async => _shipmentsPage(await _admin.listShipments(
        status: query.status,
        city: query.city,
        deliveryType: query.deliveryType,
        page: query.page,
        limit: query.limit,
      ));

  @override
  Future<DeliveryReport> report(DeliveryReportQuery query) async {
    final q = query.toQuery();
    return (await _admin.report(from: q['from'] as String, to: q['to'] as String)).toDomain();
  }
}

class MockDeliveryRepository implements DeliveryRepository {
  MockDeliveryRepository(this._ref);
  final Ref _ref;

  List<Order> _ordersOf(String shipmentId) => _ref.read(ordersOfShipmentProvider(shipmentId));

  @override
  Future<List<DeliveryRate>> rates() async =>
      [for (final r in _ref.read(deliveryRatesProvider)) DeliveryRateEntity.fromJson(MockBackend.rate(r)).toDomain()];

  @override
  Future<DeliveryRate> saveRate(DeliveryRateInput input) async {
    final invalid = input.validate();
    if (invalid != null) throw ValidationException(invalid);
    final error = _ref.read(deliveryRatesProvider.notifier).upsert(
          department: input.department,
          city: input.city,
          fee: input.fee,
          isActive: input.isActive,
          priorityFee: input.priorityFee,
          keepPriorityFee: input.keepPriorityFee,
        );
    if (error != null) throw ValidationException(error);
    // Mismo alcance que usa el upsert (departamento + ciudad normalizada).
    final raw = input.city;
    final city = raw == null || raw.trim().isEmpty ? null : DeliveryZones.normalizeCity(raw);
    final saved = _ref.read(deliveryRatesProvider).firstWhere((r) => r.department == input.department && r.city == city);
    return DeliveryRateEntity.fromJson(MockBackend.rate(saved)).toDomain();
  }

  @override
  Future<void> deleteRate(String id) async => _ref.read(deliveryRatesProvider.notifier).remove(id);

  @override
  Future<Paged<Shipment>> adminShipments(AdminShipmentsQuery query) async => _shipmentsPage(AdminShipmentListDto.fromJson(
        MockBackend.adminShipments(
          shipments: _ref.read(shipmentsProvider),
          ordersOf: _ordersOf,
          pickups: _ref.read(storePickupsProvider),
          query: query,
        ),
      ));

  @override
  Future<DeliveryReport> report(DeliveryReportQuery query) async => DeliveryReportDto.fromJson(MockBackend.deliveryReport(
        shipments: _ref.read(shipmentsProvider),
        riders: _ref.read(ridersProvider),
        from: query.from,
        to: query.to,
      )).toDomain();
}

// ── Providers listos para las pantallas ───────────────────────────────
// Hoy las pantallas de reparto leen el estado del mock directo
// (`shipmentsProvider`, `deliveryReportProvider`) para
// que sus acciones se vean al instante. Al conectar la API se cambian por
// estos, que van por el repositorio (en mock dan el mismo resultado).

/// `GET /admin/delivery/shipments?status=&city=&deliveryType=&page=&limit=`.
final adminShipmentsPageProvider = FutureProvider.family<Paged<Shipment>, AdminShipmentsQuery>((ref, query) async {
  if (AppEnv.useMock) {
    ref.watch(shipmentsProvider);
    ref.watch(ordersProvider);
  }
  return ref.watch(deliveryRepositoryProvider).adminShipments(query);
});

/// `GET /admin/delivery/report?from=&to=` (`byDeliveryType` y prioritarios
/// por repartidor).
final deliveryReportByQueryProvider = FutureProvider.family<DeliveryReport, DeliveryReportQuery>((ref, query) async {
  if (AppEnv.useMock) ref.watch(shipmentsProvider);
  return ref.watch(deliveryRepositoryProvider).report(query);
});
