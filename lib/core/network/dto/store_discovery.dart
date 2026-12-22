import '../../constants/app_enums.dart';
import '../../constants/enum_codec.dart';
import '../../models/zone_models.dart';
import '../json_utils.dart';

class StoreWallItemDto {
  StoreWallItemDto.fromJson(Json json)
    : id = asString(json['id']),
      storeName = asString(json['storeName']),
      logoUrl = asStringOrNull(json['logoUrl']),
      bannerUrl = asStringOrNull(json['bannerUrl']),
      city = asStringOrNull(json['city']),
      department = _department(json),
      followersCount = asInt(json['followersCount']),
      isVerified = asBool(json['isVerified']),
      isLive = asBool(json['isLive']),
      previewImages = List.unmodifiable(
        asStringList(
          json['previewImages'],
        ).where((url) => url.isNotEmpty).take(3),
      ),
      score = asInt(json['score']);

  final String id;
  final String storeName;
  final String? logoUrl;
  final String? bannerUrl;
  final String? city;
  final BolivianDepartment? department;
  final int followersCount;
  final bool isVerified;
  final bool isLive;
  final List<String> previewImages;
  final int score;
}

class StoreWallPageDto {
  const StoreWallPageDto({required this.items, this.nextCursor});

  factory StoreWallPageDto.fromJson(Json json) => StoreWallPageDto(
    items: asJsonList(json['items']).map(StoreWallItemDto.fromJson).toList(),
    nextCursor: asIntOrNull(json['nextCursor']),
  );

  final List<StoreWallItemDto> items;
  final int? nextCursor;
}

class StoreMapPinDto {
  StoreMapPinDto.fromJson(Json json)
    : id = asString(json['id']),
      storeName = asString(json['storeName']),
      logoUrl = asStringOrNull(json['logoUrl']),
      city = asStringOrNull(json['city']),
      department = _department(json),
      publicAddress = asStringOrNull(json['publicAddress']),
      point = _publicPoint(json);

  final String id;
  final String storeName;
  final String? logoUrl;
  final String? city;
  final BolivianDepartment? department;
  final String? publicAddress;
  final GeoPoint? point;
}

class StoreMapCityDto {
  StoreMapCityDto.fromJson(Json json)
    : city = asString(json['city']),
      department = _department(json),
      count = asInt(json['count']);

  final String city;
  final BolivianDepartment? department;
  final int count;
}

class StoreMapDto {
  StoreMapDto.fromJson(Json json)
    : pins = asJsonList(
        json['pins'],
      ).map(StoreMapPinDto.fromJson).where((pin) => pin.point != null).toList(),
      cities = asJsonList(json['cities'])
          .map(StoreMapCityDto.fromJson)
          .where((city) => city.city.trim().isNotEmpty)
          .toList();

  final List<StoreMapPinDto> pins;
  final List<StoreMapCityDto> cities;
}

class StoreMapSettingsDto {
  const StoreMapSettingsDto({
    this.showOnMap = false,
    this.point,
    this.publicAddress,
  });

  StoreMapSettingsDto.fromJson(Json json)
    : showOnMap = asBool(json['showOnMap']),
      point = _publicPoint(json),
      publicAddress = asStringOrNull(json['publicAddress']);

  final bool showOnMap;
  final GeoPoint? point;
  final String? publicAddress;

  Json toJson() => {
    'showOnMap': showOnMap,
    'publicLat': point?.lat,
    'publicLng': point?.lng,
    'publicAddress': publicAddress,
  };
}

typedef StoreMapBounds = ({
  double north,
  double south,
  double east,
  double west,
});

extension StoreMapBoundsQuery on StoreMapBounds {
  Map<String, double> toQuery() => {
    'north': north,
    'south': south,
    'east': east,
    'west': west,
  };

  bool contains(GeoPoint point) =>
      point.lat >= south &&
      point.lat <= north &&
      point.lng >= west &&
      point.lng <= east;
}

BolivianDepartment? _department(Json json) =>
    enumFromApiOrNull(BolivianDepartment.values, json['department']);

GeoPoint? _publicPoint(Json json) {
  final lat = double.tryParse(asString(json['publicLat']));
  final lng = double.tryParse(asString(json['publicLng']));
  if (lat == null ||
      lng == null ||
      !lat.isFinite ||
      !lng.isFinite ||
      lat.abs() > 90 ||
      lng.abs() > 180) {
    return null;
  }
  return GeoPoint(lat, lng);
}
