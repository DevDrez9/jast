import '../../../core/error/app_exception.dart';
import '../../../core/network/json_utils.dart';
import '../../catalog/presentation/models/catalog_mock_data.dart';
import 'video_models.dart';
import 'videos_api.dart';

const storeVideoLimit = 10;

abstract class VideosRepository {
  Future<VideoPage<PrivateVideo>> mine({String? cursor});

  Future<List<PrivateVideo>> allMine({bool Function()? shouldContinue}) async {
    final videos = <String, PrivateVideo>{};
    final seenCursors = <String>{};
    String? cursor;
    do {
      final page = await mine(cursor: cursor);
      for (final video in page.items) {
        videos.putIfAbsent(video.id, () => video);
      }
      cursor = page.nextCursor;
    } while ((shouldContinue?.call() ?? true) &&
        cursor != null &&
        cursor.isNotEmpty &&
        seenCursors.add(cursor));
    return videos.values.toList();
  }

  Future<VideoUploadTicket> reserve({
    String? caption,
    String? productId,
    String? businessId,
  });

  Future<void> delete(String id);
}

abstract class PublicVideosRepository extends VideosRepository {
  Future<VideoPage<StoreVideo>> store(String sellerId, {String? cursor});
  Future<StoreVideo> detail(String id);
  Future<int> view(String id, {required int watchedMs});
  Future<({bool liked, int likesCount})> setLike(String id, bool liked);
  Future<int> share(String id);
}

class ApiVideosRepository extends PublicVideosRepository {
  ApiVideosRepository(this._api);

  final VideosApi _api;

  @override
  Future<VideoPage<StoreVideo>> store(String sellerId, {String? cursor}) =>
      _api.store(sellerId, cursor: cursor);

  @override
  Future<StoreVideo> detail(String id) => _api.detail(id);

  @override
  Future<int> view(String id, {required int watchedMs}) =>
      _api.view(id, watchedMs: watchedMs);

  @override
  Future<({bool liked, int likesCount})> setLike(String id, bool liked) =>
      _api.setLike(id, liked);

  @override
  Future<int> share(String id) => _api.share(id);

  @override
  Future<VideoPage<PrivateVideo>> mine({String? cursor}) =>
      _api.mine(cursor: cursor);

  @override
  Future<VideoUploadTicket> reserve({
    String? caption,
    String? productId,
    String? businessId,
  }) => _api.reserve(
    caption: caption,
    productId: productId,
    businessId: businessId,
  );

  @override
  Future<void> delete(String id) async {
    if (!await _api.delete(id)) {
      throw ServerException('No se pudo borrar el video.');
    }
  }
}

class MockVideosRepository extends PublicVideosRepository {
  MockVideosRepository() {
    final now = DateTime.now();
    final sellerId = CatalogMockData.currentSellerId;
    final seller = CatalogMockData.sellerOf(sellerId);
    _seller = {
      'id': sellerId,
      'userId': 'user-demo',
      'storeName': seller?.storeName ?? 'TechZone Bolivia',
      'logoUrl': seller?.storeIconUrl,
      'isVerified': true,
      'isFollowing': false,
    };
    final products = CatalogMockData.mockProducts
        .where((product) => product.sellerId == sellerId)
        .take(3)
        .toList();
    final businesses = {
      for (final business in seller?.businesses ?? [])
        business.id: {
          'id': business.id,
          'name': business.name,
          'color': business.color,
          'icon': business.icon,
          'logoUrl': business.logoUrl,
        },
    };
    for (var index = 0; index < products.length; index++) {
      final product = products[index];
      final id = 'video-demo-$index';
      _videos[id] = {
        'id': id,
        'caption': product.title,
        'videoUrl':
            'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
        'posterUrl': product.imageUrls.firstOrNull,
        'durationMs': [17400, 23600, 12800][index],
        'status': 'READY',
        'isOwner': true,
        'seller': _seller,
        'business': businesses[product.businessId],
        'product': {
          'id': product.id,
          'title': product.title,
          'price': product.price,
          'imageUrl': product.imageUrls.firstOrNull,
        },
        'publishedAt': now
            .subtract(Duration(days: index + 1))
            .toIso8601String(),
        'expiresAt': now.add(Duration(days: 6 - index)).toIso8601String(),
        'viewCount': [134, 387, 72][index],
        'likesCount': [18, 43, 7][index],
        'sharesCount': [2, 13, 1][index],
      };
    }
  }

  final _videos = <String, Json>{};
  final _readyAt = <String, DateTime>{};
  late final Json _seller;
  int _sequence = 0;

  void _completeUploads() {
    final now = DateTime.now();
    for (final id in _readyAt.keys.toList()) {
      final readyAt = _readyAt[id]!;
      if (now.isBefore(readyAt)) continue;
      _readyAt.remove(id);
      _videos[id]!.addAll({
        'status': 'READY',
        'publishedAt': readyAt.toIso8601String(),
        'expiresAt': readyAt.add(const Duration(days: 7)).toIso8601String(),
      });
    }
  }

  VideoPage<T> _page<T extends StoreVideo>(
    Iterable<Json> source,
    String? cursor,
    T Function(Json) parse,
  ) {
    final items = source.toList().reversed.toList();
    final start = cursor == null
        ? 0
        : items.indexWhere((item) => item['id'] == cursor) + 1;
    final page = items.skip(start).take(10).map(parse).toList();
    return VideoPage(
      items: page,
      nextCursor: items.length > start + page.length ? page.last.id : null,
    );
  }

  @override
  Future<VideoPage<PrivateVideo>> mine({String? cursor}) async {
    _completeUploads();
    return _page(_videos.values, cursor, PrivateVideo.fromJson);
  }

  bool _isPublic(Json json) {
    final video = StoreVideo.fromJson(json);
    return video.status == VideoStatus.ready &&
        (video.expiresAt?.isAfter(DateTime.now()) ?? false);
  }

  Json _publicVideo(String id) {
    _completeUploads();
    final video = _videos[id];
    if (video == null || !_isPublic(video)) {
      throw ServerException(
        'Este video ya no está disponible.',
        statusCode: 404,
      );
    }
    return video;
  }

  @override
  Future<VideoPage<StoreVideo>> store(String sellerId, {String? cursor}) async {
    _completeUploads();
    return _page(
      _seller['id'] == sellerId ? _videos.values.where(_isPublic) : const [],
      cursor,
      StoreVideo.fromJson,
    );
  }

  @override
  Future<StoreVideo> detail(String id) async =>
      StoreVideo.fromJson(_publicVideo(id));

  @override
  Future<int> view(String id, {required int watchedMs}) async =>
      asInt(_publicVideo(id)['viewCount']);

  @override
  Future<({bool liked, int likesCount})> setLike(String id, bool liked) async {
    final json = _publicVideo(id);
    var count = asInt(json['likesCount']);
    if (asBool(json['liked']) != liked) count += liked ? 1 : -1;
    json['liked'] = liked;
    json['likesCount'] = count;
    return (liked: liked, likesCount: count);
  }

  @override
  Future<int> share(String id) async {
    final json = _publicVideo(id);
    final count = asInt(json['sharesCount']) + 1;
    json['sharesCount'] = count;
    return count;
  }

  @override
  Future<VideoUploadTicket> reserve({
    String? caption,
    String? productId,
    String? businessId,
  }) async {
    final now = DateTime.now();
    if (_videos.values
            .map(PrivateVideo.fromJson)
            .where((video) => video.countsTowardLimit(now))
            .length >=
        storeVideoLimit) {
      throw ServerException(
        '',
        statusCode: 409,
        errorDetails: {'code': 'VIDEO_LIMIT'},
      );
    }
    final id = 'video-local-${++_sequence}';
    _videos[id] = {
      'id': id,
      'caption': caption,
      'status': 'UPLOADING',
      'isOwner': true,
      'seller': _seller,
    };
    return VideoUploadTicket(
      videoId: id,
      uploadUrl: '',
      token: '',
      maxBytes: 314572800,
      maxDurationSec: 30,
      expiresAt: now.add(const Duration(minutes: 30)),
    );
  }

  void accept(String id, Duration duration) {
    _videos[id]!.addAll({
      'status': 'PROCESSING',
      'durationMs': duration.inMilliseconds,
    });
    _readyAt[id] = DateTime.now().add(const Duration(seconds: 3));
  }

  @override
  Future<void> delete(String id) async {
    _readyAt.remove(id);
    _videos.remove(id);
  }
}
