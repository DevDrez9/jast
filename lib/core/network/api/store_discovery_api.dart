import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/store_discovery.dart';
import '../json_utils.dart';

final storeDiscoveryApiProvider = Provider(
  (ref) => StoreDiscoveryApi(ref.watch(apiClientProvider)),
);

class StoreDiscoveryApi {
  StoreDiscoveryApi(this._api);
  final ApiClient _api;

  Future<StoreWallPageDto> wall({
    required int cursor,
    required int limit,
  }) async => StoreWallPageDto.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.storesWall,
        query: {'cursor': cursor, 'limit': limit},
      ),
    ),
  );

  Future<StoreMapDto> map(StoreMapBounds bounds) async => StoreMapDto.fromJson(
    asJson(await _api.send(ApiEndpoints.storesMap, query: bounds.toQuery())),
  );
}
