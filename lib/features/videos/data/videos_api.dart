import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/json_utils.dart';
import '../../lives/data/feed_models.dart';
import 'video_models.dart';

class VideosApi {
  VideosApi(this._api);

  final ApiClient _api;

  Future<FeedPage> feed(FeedTab tab, {String? cursor}) async =>
      FeedPage.fromJson(
        asJson(
          await _api.send(
            ApiEndpoints.feed,
            query: {
              'tab': tab.name,
              'limit': 15,
              if (cursor != null) 'cursor': cursor,
            },
          ),
        ),
      );

  Future<VideoUploadTicket> reserve({
    String? caption,
    String? productId,
    String? businessId,
  }) async => VideoUploadTicket.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.videoUploads,
        data: {
          if (caption != null) 'caption': caption,
          if (productId != null) 'productId': productId,
          if (businessId != null) 'businessId': businessId,
        },
      ),
    ),
  );

  Future<VideoUploadTicket> reserveChat(String sessionId) async =>
      VideoUploadTicket.fromJson(
        asJson(await _api.send(ApiEndpoints.chatVideoUploads(sessionId))),
      );

  Future<VideoPage<PrivateVideo>> mine({String? cursor}) async =>
      VideoPage.fromJson(
        asJson(
          await _api.send(ApiEndpoints.videosMine, query: {'cursor': cursor}),
        ),
        PrivateVideo.fromJson,
      );

  Future<StoreVideo> detail(String id) async => StoreVideo.fromJson(
    asJson(await _api.send(ApiEndpoints.videoDetail(id))),
  );

  Future<VideoPage<StoreVideo>> store(
    String sellerId, {
    String? cursor,
  }) async => VideoPage.fromJson(
    asJson(
      await _api.send(
        ApiEndpoints.storeVideos(sellerId),
        query: {'cursor': cursor},
      ),
    ),
    StoreVideo.fromJson,
  );

  Future<bool> delete(String id) async =>
      asBool(asJson(await _api.send(ApiEndpoints.videoDelete(id)))['deleted']);

  Future<int> view(String id, {required int watchedMs}) async => asInt(
    asJson(
      await _api.send(
        ApiEndpoints.videoView(id),
        data: {'watchedMs': watchedMs},
      ),
    )['viewCount'],
  );

  Future<({bool liked, int likesCount})> setLike(String id, bool liked) async {
    final json = asJson(
      await _api.send(
        liked ? ApiEndpoints.videoLike(id) : ApiEndpoints.videoUnlike(id),
      ),
    );
    return (
      liked: asBool(json['liked']),
      likesCount: asInt(json['likesCount']),
    );
  }

  Future<int> share(String id) async => asInt(
    asJson(await _api.send(ApiEndpoints.videoShare(id)))['sharesCount'],
  );
}
