import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api_client.dart';
import '../dto/live_programming.dart';
import '../dto/lives.dart';
import '../json_utils.dart';

final liveProgrammingApiProvider = Provider<LiveProgrammingApi>(
  (ref) => LiveProgrammingApi(ref.watch(apiClientProvider)),
);

class LiveProgrammingApi {
  LiveProgrammingApi(this._api);

  final ApiClient _api;

  Future<FollowStatusDto> followStatus(String id) async =>
      FollowStatusDto.fromJson(asJson(await _api.get('/stores/$id/follow')));

  Future<FollowStatusDto> follow(String id, bool value) async =>
      FollowStatusDto.fromJson(asJson(await (value
          ? _api.post('/stores/$id/follow')
          : _api.delete('/stores/$id/follow'))));

  Future<List<LiveStoreDto>> following() async => [
    for (final item in asJsonList(asJson(await _api.get('/stores/following/me'))['data']))
      LiveStoreDto.fromJson(item),
  ];

  Future<LiveListDto> storeLives(String id, String status) async =>
      LiveListDto.fromJson(asJson(await _api.get(
        '/stores/$id/lives', query: {'status': status},
      )));

  Future<bool> remind(String id, bool value) async => asBool(
    asJson(await (value ? _api.post('/lives/$id/remind') : _api.delete('/lives/$id/remind')))['isReminded'],
  );

  Future<void> recommendationEvent(LiveDto live, String kind, {String? reason}) async {
    await _api.post('/lives/recommended/events', data: {
      'liveId': live.id,
      'section': 'live',
      'reason': reason ?? live.reason,
      'kind': kind,
    });
  }

  Future<List<LiveScheduleDto>> schedules({String? storeId}) async => [
    for (final item in asJsonList(await _api.get(
      storeId == null ? '/lives/schedules' : '/stores/$storeId/live-schedules',
    ))) LiveScheduleDto.fromJson(item),
  ];

  Future<LiveScheduleDto> saveSchedule(Json data, {String? id}) async =>
    LiveScheduleDto.fromJson(asJson(await (id == null
        ? _api.post('/lives/schedules', data: data)
        : _api.patch('/lives/schedules/$id', data: data))));

  Future<void> deleteSchedule(String id) async {
    await _api.delete('/lives/schedules/$id');
  }

  Future<void> cancel(String id) async {
    await _api.post('/lives/$id/cancel', data: {'reason': 'Cambio de agenda'});
  }
}
