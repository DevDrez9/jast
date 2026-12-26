import 'package:flutter/widgets.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/mock/fixtures/lives_fixtures.dart';
import '../../../core/network/json_utils.dart';
import '../../catalog/presentation/models/catalog_mock_data.dart';
import 'video_models.dart';
import 'videos_api.dart';

abstract class VideosRepository {
  Future<VideoLimits> limits();
  Future<VideoPage<PrivateVideo>> adminList({
    VideoAuthorType? author,
    String? cursor,
  });
  Future<VideoUploadTicket> adminReserve({String? caption});
  Future<void> adminDelete(String id);
  Future<VideoPage<PrivateVideo>> mine({String? cursor});

  Future<List<PrivateVideo>> allMine({
    bool Function()? shouldContinue,
    bool official = false,
  }) async {
    final videos = <String, PrivateVideo>{};
    final seenCursors = <String>{};
    String? cursor;
    do {
      final page = official
          ? await adminList(author: VideoAuthorType.admin, cursor: cursor)
          : await mine(cursor: cursor);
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
  Future<VideoAuthorProfile> authorProfile(String userId);
  Future<VideoPage<StoreVideo>> authorVideos(String userId, {String? cursor});
  Future<StoreVideo> detail(String id);
  Future<VideoCommentPage> comments(String id, {String? cursor});
  Future<VideoComment> addComment(String id, String text);
  Future<void> deleteComment(String id, String commentId);
  Future<int> view(String id, {required int watchedMs});
  Future<({bool liked, int likesCount})> setLike(String id, bool liked);
  Future<int> share(String id);
}

class ApiVideosRepository extends PublicVideosRepository {
  ApiVideosRepository(this._api);

  final VideosApi _api;

  @override
  Future<VideoLimits> limits() => _api.limits();

  @override
  Future<VideoPage<PrivateVideo>> adminList({
    VideoAuthorType? author,
    String? cursor,
  }) => _api.adminList(author: author, cursor: cursor);

  @override
  Future<VideoUploadTicket> adminReserve({String? caption}) =>
      _api.adminReserve(caption: caption);

  @override
  Future<void> adminDelete(String id) => _api.adminDelete(id);

  @override
  Future<VideoPage<StoreVideo>> store(String sellerId, {String? cursor}) =>
      _api.store(sellerId, cursor: cursor);

  @override
  Future<StoreVideo> detail(String id) => _api.detail(id);

  @override
  Future<VideoCommentPage> comments(String id, {String? cursor}) =>
      _api.comments(id, cursor: cursor);

  @override
  Future<VideoComment> addComment(String id, String text) => _api.addComment(id, text);

  @override
  Future<void> deleteComment(String id, String commentId) async {
    if (!await _api.deleteComment(id, commentId)) {
      throw ServerException('No se pudo eliminar el comentario.');
    }
  }

  @override
  Future<VideoAuthorProfile> authorProfile(String userId) =>
      _api.authorProfile(userId);

  @override
  Future<VideoPage<StoreVideo>> authorVideos(String userId, {String? cursor}) =>
      _api.authorVideos(userId, cursor: cursor);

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
  static const demoUserId = 'user-demo';
  static const demoBuyerId = 'demo-viewer-0';

  MockVideosRepository({
    this.buyer = false,
    this.buyerName = 'Comprador',
    this.buyerAvatarUrl,
    bool authenticated = true,
  }) {
    final now = DateTime.now();
    final demoBuyer = {'userId': demoBuyerId, 'name': LivesFixtures.viewerNames[demoBuyerId]};
    final sellerId = CatalogMockData.currentSellerId;
    final seller = CatalogMockData.sellerOf(sellerId);
    _seller = {
      'id': sellerId,
      'userId': demoUserId,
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
        'isOwner': authenticated && !buyer,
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
    _videos[demoBuyerId] = {
      'id': demoBuyerId,
      'caption': 'Así quedó mi compra',
      'videoUrl': 'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
      'status': 'READY',
      'authorType': 'BUYER',
      'author': demoBuyer,
      'publishedAt': now.toIso8601String(),
      'expiresAt': now.add(const Duration(days: 7)).toIso8601String(),
    };
    for (final video in _videos.values.where((video) => video['seller'] != null)) {
      _insertComment(video, '¡Gracias por mostrar el producto!', demoBuyer);
    }
  }

  final bool buyer;
  final String buyerName;
  final String? buyerAvatarUrl;
  final _videos = <String, Json>{};
  final _readyAt = <String, DateTime>{};
  final _comments = <String, Map<int, Json>>{};
  int _commentSequence = 0;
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
        'videoUrl': 'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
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
    return _page(
      _videos.values.where((video) =>
          video['isOwner'] == true && video['authorType'] != 'ADMIN'),
      cursor,
      PrivateVideo.fromJson,
    );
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
      _videos.values.where((video) =>
          asJson(video['seller'])['id'] == sellerId && _isPublic(video)),
      cursor,
      StoreVideo.fromJson,
    );
  }

  List<StoreVideo> publicFeed() {
    _completeUploads();
    return _videos.values.where(_isPublic).map(StoreVideo.fromJson).toList();
  }

  void _checkAuthor(String userId) {
    if (userId != demoUserId && !LivesFixtures.viewerNames.containsKey(userId)) {
      throw ServerException('Este perfil ya no está disponible.', statusCode: 404);
    }
    _completeUploads();
  }

  Iterable<Json> _buyerVideos(String userId) => _videos.values.where(
    (video) => video['authorType'] == 'BUYER' &&
        asJson(video['author'])['userId'] == userId && _isPublic(video),
  );

  @override
  Future<VideoAuthorProfile> authorProfile(String userId) async {
    _checkAuthor(userId);
    final viewerName = LivesFixtures.viewerNames[userId];
    return VideoAuthorProfile.fromJson({
      'userId': userId,
      'name': viewerName ?? (buyer ? buyerName : _seller['storeName']),
      if (viewerName == null) ...{
        'avatarUrl': buyer ? buyerAvatarUrl : _seller['logoUrl'],
        'sellerId': buyer ? null : _seller['id'],
      },
      'videosCount': _buyerVideos(userId).length,
    });
  }

  @override
  Future<VideoPage<StoreVideo>> authorVideos(String userId, {String? cursor}) async {
    _checkAuthor(userId);
    return _page(_buyerVideos(userId), cursor, StoreVideo.fromJson);
  }

  @override
  Future<StoreVideo> detail(String id) async =>
      StoreVideo.fromJson(_publicVideo(id));

  Json _insertComment(Json video, String text, Json author, {bool own = false}) {
    final comments = _comments.putIfAbsent(asString(video['id']), () => {});
    final key = ++_commentSequence;
    final comment = <String, dynamic>{
      'id': '$key',
      'text': text,
      'createdAt': DateTime.now().toIso8601String(),
      'author': author,
      'isMine': own,
      'isCreator': own && asBool(video['isOwner']),
      'canDelete': own || asBool(video['isOwner']),
    };
    comments[key] = comment;
    video['commentsCount'] = comments.length;
    return comment;
  }

  @override
  Future<VideoCommentPage> comments(String id, {String? cursor}) async {
    _publicVideo(id);
    final before = cursor == null ? null : int.tryParse(cursor);
    final entries = (_comments[id]?.entries ?? const <MapEntry<int, Json>>[])
        .where((entry) => before == null || entry.key < before)
        .toList().reversed.take(21).toList();
    return VideoCommentPage(
      items: entries.take(20).map((entry) => VideoComment.fromJson(entry.value)).toList(),
      nextCursor: entries.length > 20 ? '${entries[19].key}' : null,
    );
  }

  @override
  Future<VideoComment> addComment(String id, String text) async {
    final video = _publicVideo(id);
    final value = text.trim();
    if (value.isEmpty || value.characters.length > 200) {
      throw ValidationException('Escribe entre 1 y 200 caracteres.');
    }
    return VideoComment.fromJson(_insertComment(video, value, {
      'userId': demoUserId,
      'name': buyer ? buyerName : _seller['storeName'],
      'avatarUrl': buyer ? buyerAvatarUrl : _seller['logoUrl'],
      'sellerId': buyer ? null : _seller['id'],
    }, own: true));
  }

  @override
  Future<void> deleteComment(String id, String commentId) async {
    final video = _publicVideo(id);
    final comments = _comments[id];
    final key = int.tryParse(commentId);
    final comment = comments?[key];
    if (comment == null) {
      throw ServerException('Este comentario ya no está disponible.', statusCode: 404);
    }
    if (!asBool(comment['canDelete'])) {
      throw ServerException('No puedes eliminar este comentario.', statusCode: 403);
    }
    comments!.remove(key);
    video['commentsCount'] = comments.length;
  }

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
    if (buyer && (productId != null || businessId != null)) {
      throw ValidationException('Solo las tiendas pueden etiquetar productos o negocios');
    }
    return _reserve(_limits(_regularAuthor), caption);
  }

  @override
  Future<VideoLimits> limits() async => _limits(_regularAuthor);

  VideoAuthorType get _regularAuthor =>
      buyer ? VideoAuthorType.buyer : VideoAuthorType.seller;

  VideoLimits _limits(VideoAuthorType author) {
    _completeUploads();
    final isBuyer = author == VideoAuthorType.buyer;
    final count = _videos.values
        .map(PrivateVideo.fromJson)
        .where((video) => video.authorType == author &&
            (author == VideoAuthorType.admin || video.isOwner) &&
            video.countsTowardLimit(DateTime.now()))
        .length;
    return VideoLimits(
      authorType: author,
      maxActive: switch (author) {
        VideoAuthorType.seller => 10,
        VideoAuthorType.buyer => 3,
        VideoAuthorType.admin => const VideoLimits.official().maxActive,
      },
      activeCount: count,
      maxDurationSec: isBuyer ? 60 : 180,
      maxBytes: (isBuyer ? 300 : 600) * 1024 * 1024,
      days: 7,
    );
  }

  @override
  Future<VideoPage<PrivateVideo>> adminList({
    VideoAuthorType? author,
    String? cursor,
  }) async {
    _completeUploads();
    return _page(
      _videos.values.where((video) => author == null ||
          (video['authorType'] ?? 'SELLER') == author.apiValue),
      cursor,
      PrivateVideo.fromJson,
    );
  }

  @override
  Future<VideoUploadTicket> adminReserve({String? caption}) async =>
      _reserve(_limits(VideoAuthorType.admin), caption);

  @override
  Future<void> adminDelete(String id) async => _remove(id);

  VideoUploadTicket _reserve(VideoLimits limits, String? caption) {
    final author = limits.authorType;
    final now = DateTime.now();
    if (limits.atLimit) {
      throw ServerException(
        'Ya tienes ${limits.maxActive} videos activos. Borra uno para subir otro.',
        statusCode: 409,
        errorDetails: {'code': 'VIDEO_LIMIT'},
      );
    }
    final id = 'video-local-${++_sequence}';
    _videos[id] = {
      'id': id,
      'caption': caption,
      'status': 'UPLOADING',
      'isOwner': author != VideoAuthorType.admin,
      'authorType': author.apiValue,
      'seller': author == VideoAuthorType.seller ? _seller : null,
      if (author != VideoAuthorType.seller)
        'author': author == VideoAuthorType.admin
            ? {'name': 'Jast'}
            : {'userId': demoUserId, 'name': buyerName, 'avatarUrl': buyerAvatarUrl},
    };
    return VideoUploadTicket(
      videoId: id,
      uploadUrl: '',
      token: '',
      maxBytes: limits.maxBytes,
      maxDurationSec: limits.maxDurationSec,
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
    if (_videos[id]?['isOwner'] != true) {
      throw ServerException('No se pudo borrar el video.', statusCode: 404);
    }
    _remove(id);
  }

  void _remove(String id) {
    _readyAt.remove(id);
    _videos.remove(id);
  }
}
