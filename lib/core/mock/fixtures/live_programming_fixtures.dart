import '../../network/dto/lives.dart';
import '../../network/json_utils.dart';
import 'catalog_fixtures.dart';

abstract final class LiveProgrammingFixtures {
  static const store = {'id': 'store-1', 'storeName': 'Textiles Illimani', 'followersCount': 51};
  static const followedStoreId = 'seller_4';
  static const followedStore = {'isFollowing': true, 'followersCount': 51};
  static Json storeFor(String id) {
    final catalog = CatalogFixtures.storeById(id);
    return {...store, ...?catalog, 'id': id};
  }

  static const follow = {'isFollowing': false, 'followersCount': 51};
  static const recommendation = {
    'id': '8a103d52-e94f-48f2-8499-c0874019e11a',
    'title': 'Tejidos de invierno',
    'status': 'LIVE',
    'reason': 'Popular ahora',
    'tags': ['invierno', 'tejidos'],
    'store': store,
  };
  static Json scheduled(String id) => {
    'id': 'scheduled-$id',
    'title': id == followedStoreId
        ? 'Nuevos tejidos en directo'
        : 'Novedades de ',
    'status': 'SCHEDULED',
    'scheduledAt': DateTime.now().add(const Duration(days: 1)).toUtc().toIso8601String(),
    'scheduleId': 'schedule-$id',
    'isReminded': false,
    'store': storeFor(id),
  };
  static Json schedule(String id) => {
    'id': 'schedule-$id',
    'sellerId': id,
    'title': 'Tejidos de invierno',
    'weekdays': [2, 4],
    'startTime': '20:00',
    'timezone': 'America/La_Paz',
    'isActive': true,
    'missedCount': 0,
  };
  static LiveDto get recommended => LiveDto.fromJson(recommendation);
  static const ok = {'ok': true};
  static Json reminder(bool value) => {'isReminded': value};
}
