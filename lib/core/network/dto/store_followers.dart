import '../json_utils.dart';
import 'live_programming.dart';
import 'lives.dart';

class StoreFollowerDto {
  StoreFollowerDto.fromJson(Json json)
    : userId = asString(json['userId']),
      displayName = asString(json['displayName'], 'Usuario'),
      avatarUrl = asStringOrNull(json['avatarUrl']),
      followedAt = asDate(json['followedAt']),
      store = json['store'] == null ? null : LiveStoreDto.fromJson(asJson(json['store'])),
      status = json['store'] == null ? null : FollowStatusDto.fromJson(asJson(json['store']));

  final String userId;
  final String displayName;
  final String? avatarUrl;
  final DateTime? followedAt;
  final LiveStoreDto? store;
  final FollowStatusDto? status;
}

class StoreFollowersPageDto {
  StoreFollowersPageDto.fromJson(Json json)
    : items = asJsonList(json['items']).map(StoreFollowerDto.fromJson).toList(),
      nextCursor = asStringOrNull(json['nextCursor']),
      total = asInt(json['total']);

  final List<StoreFollowerDto> items;
  final String? nextCursor;
  final int total;
}
