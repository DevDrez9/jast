import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../constants/enum_codec.dart';
import '../error/app_exception.dart';
import '../mock/v4/mock_v4.dart';
import '../network/api/admin_delivery_zones_api.dart';
import '../network/api/admin_identity_api.dart';
import '../network/api/admin_logistics_api.dart';
import '../network/api/admin_plans_api.dart';
import '../network/api/delivery_shifts_api.dart';
import '../network/api/delivery_zones_api.dart';
import '../network/api/featured_admin_api.dart';
import '../network/api/featured_api.dart';
import '../network/api/handoff_api.dart';
import '../network/api/identity_api.dart';
import '../network/api/maps_config_api.dart';
import '../network/api/my_subscription_api.dart';
import '../network/api/plans_public_api.dart';
import '../network/api/rider_runs_api.dart';
import '../network/api/warehouse_operator_api.dart';
import '../network/dto/dto.dart';

/// Funciones nuevas del backend v4 (2026-10-14): zonas y mapas, planes y
/// suscripción, premios de destacado, identidad, rutas, turnos de reparto
/// (05-11-2026), custodia QR, rastreo, depósito y sus pantallas de admin.
///
/// Cada método devuelve el **DTO generado** del OpenAPI v4: con la API llama
/// a la clase de `network/api/*`; en modo demo, al backend simulado
/// ([MockV4]) que arma el mismo JSON y lo pasa por `XDto.fromJson`. Las
/// pantallas no saben de dónde viene: conectar el backend es apagar el modo
/// demo. Los errores llegan como `AppException` con el `message` del backend.
final v4RepositoryProvider = Provider<V4Repository>((ref) => V4Repository(ref));

class V4Repository {
  V4Repository(this._ref);
  final Ref _ref;

  MockV4 get _mock => _ref.read(mockV4Provider);

  /// Demo: una pequeña espera (como la red) y el mismo error que el backend.
  Future<T> _call<T>(T Function(MockV4 m) mock, Future<T> Function() api) async {
    if (AppEnv.useApi) return api();
    await Future<void>.delayed(const Duration(milliseconds: 220));
    return mock(_mock);
  }

  List<T> _list<T>(List<Json> json, T Function(Json) from) => [for (final j in json) from(j)];

  // ══ Zonas y mapas ════════════════════════════════════════════════════

  /// `GET /delivery-zones?department=&city=` (público).
  Future<List<DeliveryZoneDto>> zones({BolivianDepartment? department, String? city}) => _call(
        (m) => _list(m.zones(department: department, city: city), DeliveryZoneDto.fromJson),
        () => _ref.read(deliveryZonesApiProvider).list(department: department, city: city),
      );

  /// `GET /config/maps` (`mapboxPublicToken` hoy es null).
  Future<MapsConfigDto> mapsConfig() => _call(
        (m) => MapsConfigDto.fromJson(m.mapsConfig()),
        () => _ref.read(mapsConfigApiProvider).maps(),
      );

  Future<List<AdminDeliveryZoneDto>> adminZones({BolivianDepartment? department, String? city, bool includeInactive = true}) => _call(
        (m) => _list(m.adminZones(department: department, city: city, includeInactive: includeInactive), AdminDeliveryZoneDto.fromJson),
        () => _ref.read(adminDeliveryZonesApiProvider).list(department: department, city: city, includeInactive: includeInactive),
      );

  Future<AdminDeliveryZoneDto> adminCreateZone(CreateDeliveryZoneDto body) => _call(
        (m) => AdminDeliveryZoneDto.fromJson(
            m.createZone(department: body.department, city: body.city, name: body.name, code: body.code, color: body.color, sortOrder: body.sortOrder)),
        () => _ref.read(adminDeliveryZonesApiProvider).create(body),
      );

  Future<AdminDeliveryZoneDto> adminUpdateZone(String id, UpdateDeliveryZoneDto body) => _call(
        (m) => AdminDeliveryZoneDto.fromJson(
            m.updateZone(id, name: body.name, code: body.code, color: body.color, sortOrder: body.sortOrder, isActive: body.isActive)),
        () => _ref.read(adminDeliveryZonesApiProvider).update(id, body),
      );

  Future<MessageResponseDto> adminDeactivateZone(String id) => _call(
        (m) => MessageResponseDto.fromJson(m.deactivateZone(id)),
        () => _ref.read(adminDeliveryZonesApiProvider).remove(id),
      );

  // ══ Planes, suscripción y premios ════════════════════════════════════

  /// `GET /plans`.
  Future<List<PlanWithBenefitsDto>> plans() => _call(
        (m) => _list(m.plans(), PlanWithBenefitsDto.fromJson),
        () => _ref.read(plansPublicApiProvider).list(),
      );

  /// `GET /stores/me/subscription`.
  Future<MySubscriptionDto> mySubscription() => _call(
        (m) => MySubscriptionDto.fromJson(m.mySubscription()),
        () => _ref.read(mySubscriptionApiProvider).mine(),
      );

  /// `POST /stores/me/subscription { planOptionId }`.
  Future<SubscribeResponseDto> subscribe(String planOptionId) => _call(
        (m) => SubscribeResponseDto.fromJson(m.subscribe(planOptionId)),
        () => _ref.read(mySubscriptionApiProvider).subscribe(SubscribeDto(planOptionId: planOptionId)),
      );

  /// `POST /stores/me/subscription/renew`.
  Future<RenewSubscriptionResponseDto> renewSubscription() => _call(
        (m) => RenewSubscriptionResponseDto.fromJson(m.renew()),
        () => _ref.read(mySubscriptionApiProvider).renew(),
      );

  /// `PATCH /stores/me/subscription { autoRenew?, cancelAtPeriodEnd? }`.
  Future<SellerSubscriptionDto> updateMySubscription({bool? autoRenew, bool? cancelAtPeriodEnd}) => _call(
        (m) => SellerSubscriptionDto.fromJson(m.updateMySubscription(autoRenew: autoRenew, cancelAtPeriodEnd: cancelAtPeriodEnd)),
        () => _ref.read(mySubscriptionApiProvider).update(UpdateMySubscriptionDto(autoRenew: autoRenew, cancelAtPeriodEnd: cancelAtPeriodEnd)),
      );

  /// `DELETE /stores/me/subscription/pending`.
  Future<MessageResponseDto> cancelPendingSubscription() => _call(
        (m) => MessageResponseDto.fromJson(m.cancelPendingSubscription()),
        () => _ref.read(mySubscriptionApiProvider).cancelPending(),
      );

  /// `GET /featured/credits`.
  Future<FeaturedCreditsMineDto> featuredCredits() => _call(
        (m) => FeaturedCreditsMineDto.fromJson(m.myCredits()),
        () => _ref.read(featuredApiProvider).myCredits(),
      );

  /// `POST /featured/credits/:id/redeem { productId, startsAt? }`.
  Future<RedeemCreditResponseDto> redeemCredit(String creditId, {required String productId, DateTime? startsAt}) => _call(
        (m) => RedeemCreditResponseDto.fromJson(m.redeemCredit(creditId, productId: productId, startsAt: startsAt)),
        () => _ref.read(featuredApiProvider).redeem(creditId, RedeemCreditDto(productId: productId, startsAt: startsAt)),
      );

  Future<List<AdminPlanDto>> adminPlans() => _call(
        (m) => _list(m.adminPlans(), AdminPlanDto.fromJson),
        () => _ref.read(adminPlansApiProvider).list(),
      );

  Future<AdminPlanDetailDto> adminPlan(String id) => _call(
        (m) => AdminPlanDetailDto.fromJson(m.adminPlan(id)),
        () => _ref.read(adminPlansApiProvider).get(id),
      );

  Future<SubscriptionPlanEntity> adminCreatePlan(CreatePlanDto body) => _call(
        (m) => SubscriptionPlanEntity.fromJson(m.createPlan(body.toJson())),
        () => _ref.read(adminPlansApiProvider).create(body),
      );

  Future<SubscriptionPlanEntity> adminUpdatePlan(String id, UpdatePlanDto body) => _call(
        (m) => SubscriptionPlanEntity.fromJson(m.updatePlan(id, body.toJson())),
        () => _ref.read(adminPlansApiProvider).update(id, body),
      );

  Future<MessageResponseDto> adminDeletePlan(String id) => _call(
        (m) => MessageResponseDto.fromJson(m.deletePlan(id)),
        () => _ref.read(adminPlansApiProvider).remove(id),
      );

  Future<SubscriptionPlanEntity> adminUpsertPlanOption(String id, PlanOptionInputDto body) => _call(
        (m) => SubscriptionPlanEntity.fromJson(m.upsertPlanOption(id, body.toJson())),
        () => _ref.read(adminPlansApiProvider).upsertOption(id, body),
      );

  Future<AdminPlanDetailDto> adminDeactivatePlanOption(String id, String optionId) => _call(
        (m) => AdminPlanDetailDto.fromJson(m.deactivatePlanOption(id, optionId)),
        () => _ref.read(adminPlansApiProvider).deactivateOption(id, optionId),
      );

  Future<AdminSubscriptionPageDto> adminSubscriptions({SellerSubscriptionStatus? status, String? sellerId, DateTime? expiringBefore, int page = 1, int limit = 50}) =>
      _call(
        (m) => AdminSubscriptionPageDto.fromJson(
            m.adminSubscriptions(status: status, sellerId: sellerId, expiringBefore: expiringBefore, page: page, limit: limit)),
        () => _ref.read(adminPlansApiProvider).subscriptions(
              status: status,
              sellerId: sellerId,
              expiringBefore: expiringBefore?.toUtc().toIso8601String(),
              page: page,
              limit: limit,
            ),
      );

  Future<PlanRevenueDto> adminPlansRevenue({required DateTime from, required DateTime to}) => _call(
        (m) => PlanRevenueDto.fromJson(m.adminPlansRevenue(from: from, to: to)),
        () => _ref.read(adminPlansApiProvider).revenue(from: _day(from), to: _day(to)),
      );

  Future<SubscribeResponseDto> adminAssignPlan(String sellerId, AssignPlanDto body) => _call(
        (m) => SubscribeResponseDto.fromJson(m.adminAssignPlan(sellerId, body.toJson())),
        () => _ref.read(adminPlansApiProvider).assign(sellerId, body),
      );

  Future<List<AdminFeaturedCreditDto>> adminFeaturedCredits({FeaturedCreditStatus? status}) => _call(
        (m) => _list(m.adminCredits(status: status), AdminFeaturedCreditDto.fromJson),
        () => _ref.read(featuredAdminApiProvider).creditsList(status: status),
      );

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // ══ Identidad ════════════════════════════════════════════════════════

  /// `GET /identity/verifications/me` (la última por propósito).
  Future<List<IdentityVerificationDto>> myVerifications() => _call(
        (m) => _list(m.myVerifications(), IdentityVerificationDto.fromJson),
        () => _ref.read(identityApiProvider).mine(),
      );

  /// `POST /identity/verifications { purpose, ciNumber, consent: true }`.
  Future<IdentityActionResponseDto> startVerification({required IdentityPurpose purpose, required String ciNumber, required bool consent}) => _call(
        (m) => IdentityActionResponseDto.fromJson(m.startVerification(purpose: purpose, ciNumber: ciNumber, consent: consent)),
        () => _ref.read(identityApiProvider).start(StartIdentityDto(purpose: purpose, ciNumber: ciNumber, consent: consent)),
      );

  /// `POST /identity/verifications/didit-session`.
  Future<IdentityActionResponseDto> startDiditSession({required IdentityPurpose purpose, String? ciNumber, required bool consent}) => _call(
        (m) => IdentityActionResponseDto.fromJson(m.startDiditSession(purpose: purpose, ciNumber: ciNumber, consent: consent)),
        () => _ref.read(identityApiProvider).startDiditSession({
          'purpose': purpose.api,
          if (ciNumber != null) 'ciNumber': ciNumber,
          'consent': consent,
        }),
      );

  /// `POST /identity/verifications/:id/didit-sync`.
  Future<IdentityVerificationDto> syncDidit(String id) => _call(
        (m) => IdentityVerificationDto.fromJson(m.syncDidit(id)),
        () => _ref.read(identityApiProvider).syncDidit(id),
      );

  /// `PUT /identity/verifications/:id/documents/:kind` (multipart `file`,
  /// JPG/PNG/WEBP/HEIC hasta 8 MB).
  Future<IdentityVerificationDto> uploadIdentityDocument(String id, IdentityDocumentKind kind, {required List<int> bytes, required String filename}) {
    if (bytes.length > 8 * 1024 * 1024) throw ValidationException('La foto supera los 8 MB: toma otra con menos resolución');
    return _call(
      (m) => IdentityVerificationDto.fromJson(m.uploadIdentityDocument(id, kind)),
      () => _ref.read(identityApiProvider).upload(id, kind.api, FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: filename)})),
    );
  }

  /// `POST /identity/verifications/:id/submit`.
  Future<IdentityActionResponseDto> submitVerification(String id) => _call(
        (m) => IdentityActionResponseDto.fromJson(m.submitVerification(id)),
        () => _ref.read(identityApiProvider).submit(id),
      );

  Future<IdentityReviewPageDto> adminVerifications({IdentityStatus? status, IdentityPurpose? purpose, int page = 1, int limit = 30}) => _call(
        (m) => IdentityReviewPageDto.fromJson(m.adminVerifications(status: status, purpose: purpose, page: page, limit: limit)),
        () => _ref.read(adminIdentityApiProvider).list(status: status, purpose: purpose, page: page, limit: limit),
      );

  Future<IdentityAdminDetailDto> adminVerification(String id) => _call(
        (m) => IdentityAdminDetailDto.fromJson(m.adminVerification(id)),
        () => _ref.read(adminIdentityApiProvider).get(id),
      );

  Future<IdentityAdminDetailDto> decideVerification(String id, {required IdentityStatus decision, String? reason}) => _call(
        (m) => IdentityAdminDetailDto.fromJson(m.decideVerification(id, decision: decision, reason: reason)),
        () => _ref.read(adminIdentityApiProvider).decide(id, IdentityDecisionDto(decision: decision, reason: reason)),
      );

  // ══ Rutas del repartidor estándar ════════════════════════════════════
  // 05-11-2026: las rutas llegan asignadas por turno (ya no hay «Rutas
  // disponibles» ni «Aceptar ruta»).

  /// Listas de rutas: el back tarda más de 15 s con muchas rutas abiertas
  /// (prueba 05-11): se espera hasta 45 s antes de dar error.
  static final _slowList = Options(receiveTimeout: const Duration(seconds: 45));

  Future<List<DeliveryRunDto>> myRuns({bool all = false}) => _call(
        (m) => _list(m.myRuns(all: all), DeliveryRunDto.fromJson),
        () => _ref.read(riderRunsApiProvider).mine(all: all ? 'true' : null, options: _slowList),
      );

  Future<DeliveryRunDto> run(String id) => _call(
        (m) => DeliveryRunDto.fromJson(m.runDetail(id)),
        () => _ref.read(riderRunsApiProvider).detail(id),
      );

  Future<RunActionResponseDto> startRun(String id) => _call(
        (m) => RunActionResponseDto.fromJson(m.startRun(id)),
        () => _ref.read(riderRunsApiProvider).start(id),
      );

  Future<RunActionResponseDto> markStopArrived(String runId, String stopId) => _call(
        (m) => RunActionResponseDto.fromJson(m.markStopArrived(runId, stopId)),
        () => _ref.read(riderRunsApiProvider).arrived(runId, stopId),
      );

  Future<RunActionResponseDto> failStop(String runId, String stopId, String reason) => _call(
        (m) => RunActionResponseDto.fromJson(m.failStop(runId, stopId, reason)),
        () => _ref.read(riderRunsApiProvider).failStop(runId, stopId, FailStopDto(reason: reason)),
      );

  /// `POST /delivery/location { points }` (respaldo del socket, hasta 100).
  /// 05-11-2026: también sin ruta si el repartidor está en turno.
  Future<LocationIngestResponseDto> sendLocationBatch(List<LocationPointDto> points) => _call(
        (m) => LocationIngestResponseDto.fromJson(m.ingestLocation([for (final p in points) p.toJson()])),
        () => _ref.read(riderRunsApiProvider).location(LocationBatchDto(points: points.take(100).toList())),
      );

  // ══ Turnos de reparto (05-11-2026) ═══════════════════════════════════

  /// `GET /delivery/me/shifts` (repartidor).
  Future<MyShiftsDto> myShifts() => _call(
        (m) => MyShiftsDto.fromJson(m.myShifts()),
        () => _ref.read(deliveryShiftsApiProvider).mine(),
      );

  /// `GET /admin/delivery/shifts?type&department&city&zoneId&riderId&includeInactive`.
  Future<List<DeliveryShiftDto>> adminShifts({
    ShiftType? type,
    BolivianDepartment? department,
    String? city,
    String? zoneId,
    String? riderId,
    bool includeInactive = true,
  }) =>
      _call(
        (m) => _list(
            m.adminShifts(type: type, department: department, city: city, zoneId: zoneId, riderId: riderId, includeInactive: includeInactive),
            DeliveryShiftDto.fromJson),
        () => _ref.read(deliveryShiftsApiProvider).list(
              type: type,
              department: department,
              city: city,
              zoneId: zoneId,
              riderId: riderId,
              includeInactive: includeInactive,
            ),
      );

  Future<DeliveryShiftDto> adminShift(String id) => _call(
        (m) => DeliveryShiftDto.fromJson(m.adminShift(id)),
        () => _ref.read(deliveryShiftsApiProvider).get(id),
      );

  Future<DeliveryShiftDto> adminCreateShift(CreateShiftDto body) => _call(
        (m) => DeliveryShiftDto.fromJson(m.createShift(body.toJson())),
        () => _ref.read(deliveryShiftsApiProvider).create(body),
      );

  Future<DeliveryShiftDto> adminUpdateShift(String id, UpdateShiftDto body) => _call(
        (m) => DeliveryShiftDto.fromJson(m.updateShift(id, body.toJson())),
        () => _ref.read(deliveryShiftsApiProvider).update(id, body),
      );

  /// `PUT /admin/delivery/shifts/:id/riders` (reemplaza la lista).
  Future<DeliveryShiftDto> adminSetShiftRiders(String id, List<String> riderIds) => _call(
        (m) => DeliveryShiftDto.fromJson(m.setShiftRiders(id, riderIds)),
        () => _ref.read(deliveryShiftsApiProvider).setRiders(id, SetShiftRidersDto(riderIds: riderIds)),
      );

  /// `POST /admin/delivery/shifts/:id/generate` («Generar ahora»).
  Future<ShiftGenerateResultDto> adminGenerateShift(String id) => _call(
        (m) => ShiftGenerateResultDto.fromJson(m.generateShift(id)),
        () => _ref.read(deliveryShiftsApiProvider).generate(id),
      );

  Future<MessageResponseDto> adminDeleteShift(String id) => _call(
        (m) => MessageResponseDto.fromJson(m.deleteShift(id)),
        () => _ref.read(deliveryShiftsApiProvider).remove(id),
      );

  // ══ Custodia QR y rastreo ════════════════════════════════════════════

  /// `POST /handoffs/scan { code, lat?, lng?, warehouseId? }`.
  Future<HandoffScanResponseDto> scan(String code, {double? lat, double? lng, String? warehouseId}) => _call(
        (m) => HandoffScanResponseDto.fromJson(m.scan(code, lat: lat, lng: lng, warehouseId: warehouseId)),
        () => _ref.read(handoffApiProvider).scan(ScanDto(code: code.trim(), lat: lat, lng: lng, warehouseId: warehouseId)),
      );

  /// `GET /orders/:orderId/label?reprint=`.
  Future<PackageLabelDto> packageLabel(String orderId, {bool reprint = false}) => _call(
        (m) => PackageLabelDto.fromJson(m.packageLabel(orderId, reprint: reprint)),
        () => _ref.read(handoffApiProvider).label(orderId, reprint: reprint ? true : null),
      );

  /// `GET /orders/:orderId/delivery-qr` (un uso, 10 min).
  Future<DeliveryQrDto> deliveryQr(String orderId) => _call(
        (m) => DeliveryQrDto.fromJson(m.deliveryQr(orderId)),
        () => _ref.read(handoffApiProvider).deliveryQr(orderId),
      );

  /// `GET /shipments/:id/tracking`.
  Future<ShipmentTrackingDto> tracking(String shipmentId) => _call(
        (m) => ShipmentTrackingDto.fromJson(m.tracking(shipmentId)),
        () => _ref.read(handoffApiProvider).trackingOf(shipmentId),
      );

  /// `GET /shipments/:id/custody`.
  Future<List<CustodyEventDto>> custody(String shipmentId) => _call(
        (m) => _list(m.custody(shipmentId), CustodyEventDto.fromJson),
        () => _ref.read(handoffApiProvider).custodyOf(shipmentId),
      );

  // ══ Depósito ═════════════════════════════════════════════════════════

  Future<WarehouseEntity> myWarehouse({String? warehouseId}) => _call(
        (m) => WarehouseEntity.fromJson(m.myWarehouse(warehouseId: warehouseId)),
        () => _ref.read(warehouseOperatorApiProvider).me(warehouseId: warehouseId),
      );

  Future<WarehouseInventoryDto> inventory({String? warehouseId}) => _call(
        (m) => WarehouseInventoryDto.fromJson(m.inventory(warehouseId: warehouseId)),
        () => _ref.read(warehouseOperatorApiProvider).inventory(warehouseId: warehouseId),
      );

  Future<WarehouseDiscrepanciesDto> discrepancies({String? warehouseId}) => _call(
        (m) => WarehouseDiscrepanciesDto.fromJson(m.discrepancies(warehouseId: warehouseId)),
        () => _ref.read(warehouseOperatorApiProvider).discrepancies(warehouseId: warehouseId),
      );

  Future<WarehouseReceiveResponseDto> receivePackage(String orderId, {String? warehouseId}) => _call(
        (m) => WarehouseReceiveResponseDto.fromJson(m.receivePackage(orderId, warehouseId: warehouseId)),
        () => _ref.read(warehouseOperatorApiProvider).receive(ReceivePackageDto(orderId: orderId), warehouseId: warehouseId),
      );

  Future<WarehouseDispatchResponseDto> dispatchToCarrier(String shipmentId, {required String carrierName, String? trackingCode, String? receiptUrl}) =>
      _call(
        (m) => WarehouseDispatchResponseDto.fromJson(
            m.dispatchToCarrier(shipmentId, carrierName: carrierName, trackingCode: trackingCode, receiptUrl: receiptUrl)),
        () => _ref.read(warehouseOperatorApiProvider).dispatch(
              shipmentId,
              DispatchFromWarehouseDto(carrierName: carrierName, carrierTrackingCode: trackingCode, carrierReceiptUrl: receiptUrl),
            ),
      );

  Future<RunGenerationResultDto> generateRuns({List<RunType>? types, bool force = false, String? warehouseId}) => _call(
        (m) => RunGenerationResultDto.fromJson(m.generateRuns(types: types, force: force, warehouseId: warehouseId)),
        () => _ref.read(warehouseOperatorApiProvider).generate(GenerateRunsDto(types: types), force: force ? true : null, warehouseId: warehouseId),
      );

  Future<RunPageDto> warehouseRuns({String? warehouseId, RunStatus? status, RunType? type, String? date, int page = 1, int limit = 30}) => _call(
        (m) => RunPageDto.fromJson(m.warehouseRuns(warehouseId: warehouseId, status: status, type: type, date: date, page: page, limit: limit)),
        () => _ref.read(warehouseOperatorApiProvider).runsOf(warehouseId: warehouseId, status: status, type: type, date: date, page: page, limit: limit),
      );

  // ══ Admin: depósitos, rutas y mapa ═══════════════════════════════════

  Future<List<WarehouseWithStaffDto>> adminWarehouses() => _call(
        (m) => _list(m.adminWarehouses(), WarehouseWithStaffDto.fromJson),
        () => _ref.read(adminLogisticsApiProvider).list(),
      );

  Future<WarehouseWithStaffDto> adminWarehouse(String id) => _call(
        (m) => WarehouseWithStaffDto.fromJson(m.adminWarehouse(id)),
        () => _ref.read(adminLogisticsApiProvider).get(id),
      );

  Future<WarehouseEntity> adminCreateWarehouse(CreateWarehouseDto body) => _call(
        (m) => WarehouseEntity.fromJson(m.createWarehouse(body.toJson())),
        () => _ref.read(adminLogisticsApiProvider).create(body),
      );

  Future<WarehouseEntity> adminUpdateWarehouse(String id, UpdateWarehouseDto body) => _call(
        (m) => WarehouseEntity.fromJson(m.updateWarehouse(id, body.toJson())),
        () => _ref.read(adminLogisticsApiProvider).update(id, body),
      );

  Future<WarehouseWithStaffDto> adminAddWarehouseStaff(String id, AddWarehouseStaffDto body) => _call(
        (m) => WarehouseWithStaffDto.fromJson(m.addWarehouseStaff(id, body.toJson())),
        () => _ref.read(adminLogisticsApiProvider).addStaff(id, body),
      );

  Future<WarehouseWithStaffDto> adminRemoveWarehouseStaff(String id, String staffId) => _call(
        (m) => WarehouseWithStaffDto.fromJson(m.removeWarehouseStaff(id, staffId)),
        () => _ref.read(adminLogisticsApiProvider).removeStaff(id, staffId),
      );

  Future<RunPageDto> adminRuns({String? warehouseId, RunStatus? status, RunType? type, String? date, int page = 1, int limit = 30}) => _call(
        (m) => RunPageDto.fromJson(m.adminRuns(warehouseId: warehouseId, status: status, type: type, date: date, page: page, limit: limit)),
        () => _ref.read(adminLogisticsApiProvider).runsList(warehouseId: warehouseId, status: status, type: type, date: date, page: page, limit: limit, options: _slowList),
      );

  Future<DeliveryRunDto> adminRun(String id) => _call(
        (m) => DeliveryRunDto.fromJson(m.adminRun(id)),
        () => _ref.read(adminLogisticsApiProvider).runDetail(id),
      );

  Future<DeliveryRunDto> adminReassignRun(String id, String? riderId) => _call(
        (m) => DeliveryRunDto.fromJson(m.reassignRun(id, riderId)),
        () => _ref.read(adminLogisticsApiProvider).reassign(
              id,
              ReassignRunDto(riderId: riderId, nullFields: riderId == null ? const {'riderId'} : const {}),
            ),
      );

  Future<MessageResponseDto> adminCancelRun(String id) => _call(
        (m) => MessageResponseDto.fromJson(m.cancelRun(id)),
        () => _ref.read(adminLogisticsApiProvider).cancel(id),
      );

  /// `GET /admin/delivery/map` (refrescar cada 10–15 s).
  Future<AdminDeliveryMapDto> adminDeliveryMap({String? warehouseId, String? zone}) => _call(
        (m) => AdminDeliveryMapDto.fromJson(m.adminMap(warehouseId: warehouseId, zone: zone)),
        () => _ref.read(adminLogisticsApiProvider).map(warehouseId: warehouseId, zone: zone, options: _slowList),
      );

  /// `POST /warehouse/runs/generate?warehouseId=&force=true` (admin).
  Future<RunGenerationResultDto> adminForceGenerateRuns(String warehouseId, {List<RunType>? types}) =>
      generateRuns(types: types, force: true, warehouseId: warehouseId);
}
