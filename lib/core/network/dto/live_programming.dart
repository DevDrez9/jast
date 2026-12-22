import '../json_utils.dart';

class FollowStatusDto {
  const FollowStatusDto(this.isFollowing, this.followersCount, [this.notifyLives = true]);
  final bool notifyLives;
  FollowStatusDto withNotifications(bool enabled)=>FollowStatusDto(isFollowing,followersCount,enabled);

  factory FollowStatusDto.fromJson(Json json) =>
      FollowStatusDto(asBool(json['isFollowing']), asIntOrNull(json['followersCount']), json['notifyLives'] != false);

  final bool isFollowing;
  final int? followersCount;

  FollowStatusDto toggled() => FollowStatusDto(
    !isFollowing,
    switch (followersCount) {
      null => null,
      final count => isFollowing ? (count > 0 ? count - 1 : 0) : count + 1,
    },
  );
}

class LiveScheduleDto {
  LiveScheduleDto.fromJson(Json json)
    : id = asString(json['id']),
      sellerId = asStringOrNull(json['sellerId']),
      title = asString(json['title']),
      weekdays = (json['weekdays'] as List? ?? const []).map(asInt).toList(),
      startTime = asString(json['startTime']),
      timezone = asStringOrNull(json['timezone']),
      startsOn = asDay(json['startsOn']),
      endsOn = asDay(json['endsOn']),
      isActive = asBool(json['isActive']),
      missedCount = asInt(json['missedCount']);

  final String id;
  final String? sellerId;
  final String title;
  final List<int> weekdays;
  final String startTime;
  final String? timezone;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final bool isActive;
  final int missedCount;
}

class LiveFollowerRequirementDto {
  LiveFollowerRequirementDto.fromJson(Json json)
    : followersCount = asIntOrNull(json['followersCount']),
      required = asInt(json['required']),
      canSell = asBool(json['canSell'], true);

  final int? followersCount;
  final int required;
  final bool canSell;

  bool get blocked => needsPlan || needsFollowers;
  bool get needsPlan => !canSell;
  bool get needsFollowers => required > 0 && (followersCount == null || followersCount! < required);
}

class LiveProductStockDto {
  LiveProductStockDto.fromJson(Json json)
    : liveId = asString(json['liveId']),
      productId = asString(json['productId']),
      stockAvailable = asInt(json['stockAvailable']),
      reserved = json['reserved'] == null ? null : asInt(json['reserved']);

  final String liveId;
  final String productId;
  final int stockAvailable;
  final int? reserved;
}
