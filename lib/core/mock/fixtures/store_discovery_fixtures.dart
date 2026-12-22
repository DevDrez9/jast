import '../../models/zone_models.dart';
import '../../network/dto/store_discovery.dart';
import '../../network/json_utils.dart';
import 'catalog_fixtures.dart';
import 'lives_fixtures.dart';

abstract final class StoreDiscoveryFixtures {
  static const _followers = {
    'seller_1': 1387,
    'seller_2': 926,
    'seller_3': 457,
    'seller_4': 781,
    'seller_5': 264,
  };

  static StoreWallPageDto wall({required int cursor, required int limit}) {
    int followers(Json store) => _followers[store['id']] ?? 0;
    final liveStoreIds = {
      for (final live in LivesFixtures.lives)
        if (live.status == 'LIVE') live.store.id,
    };
    final stores = [...CatalogFixtures.stores]
      ..sort((a, b) => followers(b).compareTo(followers(a)));
    final items = stores.skip(cursor).take(limit).map((store) {
      final id = store['id'];
      final images = CatalogFixtures.products
          .where((product) => product['sellerId'] == id)
          .expand((product) => asStringList(product['imageUrls']))
          .take(3)
          .toList();
      return StoreWallItemDto.fromJson({
        ...store,
        'followersCount': followers(store),
        'isLive': liveStoreIds.contains(id),
        'previewImages': images,
        'score': followers(store),
      });
    }).toList();

    return StoreWallPageDto(
      items: items,
      nextCursor: cursor + limit < stores.length ? cursor + limit : null,
    );
  }

  static const _publicLocations = {
    'seller_2': StoreMapSettingsDto(
      showOnMap: true,
      point: GeoPoint(-16.5113, -68.1242),
      publicAddress: 'Av. 6 de Agosto, Sopocachi',
    ),
    'seller_3': StoreMapSettingsDto(
      showOnMap: true,
      point: GeoPoint(-17.3755, -66.1558),
      publicAddress: 'Av. América, cerca de la plaza de las Banderas',
    ),
  };

  static StoreMapDto map(
    StoreMapBounds bounds,
    StoreMapSettingsDto ownLocation,
  ) {
    final pins = <Json>[];
    final cities = <({String city, String department}), int>{};
    for (final store in CatalogFixtures.stores) {
      final settings = store['id'] == 'seller_1'
          ? ownLocation
          : _publicLocations[store['id']];
      final point = settings?.point;
      if (settings != null &&
          settings.showOnMap &&
          point != null &&
          bounds.contains(point)) {
        pins.add({...store, ...settings.toJson()});
      } else {
        final key = (
          city: asString(store['city']),
          department: asString(store['department']),
        );
        cities.update(key, (count) => count + 1, ifAbsent: () => 1);
      }
    }

    return StoreMapDto.fromJson({
      'pins': pins,
      'cities': [
        for (final entry in cities.entries)
          {
            'city': entry.key.city,
            'department': entry.key.department,
            'count': entry.value,
          },
      ],
    });
  }
}
