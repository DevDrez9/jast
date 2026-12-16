import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api_client.dart';
import '../dto/store_followers.dart';
import '../json_utils.dart';

final storeFollowersApiProvider = Provider((ref) => StoreFollowersApi(ref.watch(apiClientProvider)));

class StoreFollowersApi {
  StoreFollowersApi(this._api);
  final ApiClient _api;

  Future<StoreFollowersPageDto> list({String? cursor, int limit = 20}) async =>
      StoreFollowersPageDto.fromJson(
        asJson(
          await _api.get(
            '/stores/me/followers',
            query: {if (cursor != null) 'cursor': cursor, 'limit': limit},
          ),
        ),
      );
}
