// Turnos de reparto (back 05-11-2026). Escrito a mano a partir de la guía
// del back: agregar a `tool/gen` cuando se regenere el openapi.
//
// Los notifiers llaman a estos métodos cuando `AppEnv.useApi` es true
// (modo demo apagado en el menú ☰). En modo demo no se usan.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_enums.dart';
import '../../constants/enum_codec.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/dto.dart';
import '../json_utils.dart';

final deliveryShiftsApiProvider = Provider<DeliveryShiftsApi>((ref) => DeliveryShiftsApi(ref.watch(apiClientProvider)));

/// Turnos de reparto: horario del admin y «mis turnos» del repartidor.
class DeliveryShiftsApi {
  DeliveryShiftsApi(this._api);
  final ApiClient _api;

  /// `GET /admin/delivery/shifts?type&department&city&zoneId&riderId&includeInactive` (ADMIN).
  Future<List<DeliveryShiftDto>> list({
    ShiftType? type,
    BolivianDepartment? department,
    String? city,
    String? zoneId,
    String? riderId,
    bool? includeInactive,
    Options? options,
  }) async =>
      [
        for (final e in asJsonList(await _api.send(ApiEndpoints.adminShiftsList,
            query: {
              'type': type?.api,
              'department': department?.api,
              'city': city,
              'zoneId': zoneId,
              'riderId': riderId,
              'includeInactive': includeInactive == null ? null : '$includeInactive',
            },
            options: options)))
          DeliveryShiftDto.fromJson(e),
      ];

  /// `GET /admin/delivery/shifts/{id}` (ADMIN).
  Future<DeliveryShiftDto> get(String id, {Options? options}) async =>
      DeliveryShiftDto.fromJson(asJson(await _api.send(ApiEndpoints.adminShiftsDetail(id), options: options)));

  /// `POST /admin/delivery/shifts` (ADMIN).
  Future<DeliveryShiftDto> create(CreateShiftDto body, {Options? options}) async =>
      DeliveryShiftDto.fromJson(asJson(await _api.send(ApiEndpoints.adminShiftsCreate, data: body.toJson(), options: options)));

  /// `PATCH /admin/delivery/shifts/{id}` (ADMIN).
  Future<DeliveryShiftDto> update(String id, UpdateShiftDto body, {Options? options}) async =>
      DeliveryShiftDto.fromJson(asJson(await _api.send(ApiEndpoints.adminShiftsUpdate(id), data: body.toJson(), options: options)));

  /// `PUT /admin/delivery/shifts/{id}/riders { riderIds }` (ADMIN).
  Future<DeliveryShiftDto> setRiders(String id, SetShiftRidersDto body, {Options? options}) async =>
      DeliveryShiftDto.fromJson(asJson(await _api.send(ApiEndpoints.adminShiftsSetRiders(id), data: body.toJson(), options: options)));

  /// `POST /admin/delivery/shifts/{id}/generate` (ADMIN, solo PICKUP/DELIVERY).
  Future<ShiftGenerateResultDto> generate(String id, {Options? options}) async =>
      ShiftGenerateResultDto.fromJson(asJson(await _api.send(ApiEndpoints.adminShiftsGenerate(id), options: options)));

  /// `DELETE /admin/delivery/shifts/{id}` (ADMIN).
  Future<MessageResponseDto> remove(String id, {Options? options}) async =>
      MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.adminShiftsRemove(id), options: options)));

  /// `GET /delivery/me/shifts` (DELIVERY).
  Future<MyShiftsDto> mine({Options? options}) async =>
      MyShiftsDto.fromJson(asJson(await _api.send(ApiEndpoints.deliveryMyShifts, options: options)));
}
