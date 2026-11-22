import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_env.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/app_config.dart';
import '../json_utils.dart';

final appConfigApiProvider = Provider((ref) => AppConfigApi(ref.watch(apiClientProvider)));

class AppConfigApi {
  AppConfigApi(this._api);
  final ApiClient _api;

  Future<AppConfigDto> fetch() async =>
      AppEnv.useMock
          ? AppConfigDto.defaults
          : AppConfigDto.fromJson(asJson(await _api.send(ApiEndpoints.appConfig)));
}
