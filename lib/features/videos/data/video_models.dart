import '../../../core/network/json_utils.dart';

enum VideoAuthorType {
  seller, buyer, admin;

  String get apiValue => name.toUpperCase();

  static VideoAuthorType fromJson(Object? value) =>
      values.byName(asString(value).toLowerCase());
}

class VideoAuthor {
  const VideoAuthor({this.userId, required this.name, this.avatarUrl, this.isFollowing = false});

  VideoAuthor.fromJson(Json json)
    : userId = asStringOrNull(json['userId']),
      name = asString(json['name']),
      avatarUrl = asStringOrNull(json['avatarUrl']),
      isFollowing = asBool(json['isFollowing']);

  final String? userId;
  final String name;
  final String? avatarUrl;
  final bool isFollowing;
}

class VideoAuthorProfile {
  VideoAuthorProfile.fromJson(Json json)
    : userId = asString(json['userId']),
      name = asString(json['name']),
      avatarUrl = asStringOrNull(json['avatarUrl']),
      sellerId = asStringOrNull(json['sellerId']),
      videosCount = asInt(json['videosCount']),
      isFollowing = asBool(json['isFollowing']),
      followersCount = asInt(json['followersCount']);

  final String userId;
  final String name;
  final String? avatarUrl;
  final String? sellerId;
  final int videosCount;
  final bool isFollowing;
  final int followersCount;
}

class VideoComment {
  VideoComment.fromJson(Json json)
    : id = asString(json['id']),
      text = asString(json['text']),
      createdAt = asDate(json['createdAt']),
      author = VideoAuthor.fromJson(asJson(json['author'])),
      sellerId = asStringOrNull(asJson(json['author'])['sellerId']),
      isMine = asBool(json['isMine']),
      isCreator = asBool(json['isCreator']),
      canDelete = asBool(json['canDelete']);

  final String id;
  final String text;
  final DateTime? createdAt;
  final VideoAuthor author;
  final String? sellerId;
  final bool isMine;
  final bool isCreator;
  final bool canDelete;
}

class VideoCommentPage {
  const VideoCommentPage({required this.items, this.nextCursor});

  VideoCommentPage.fromJson(Json json)
    : items = asJsonList(json['items']).map(VideoComment.fromJson).toList(),
      nextCursor = asStringOrNull(json['nextCursor']);

  final List<VideoComment> items;
  final String? nextCursor;
}

class VideoLimits {
  const VideoLimits({
    required this.authorType,
    required this.maxActive,
    required this.activeCount,
    required this.maxDurationSec,
    required this.maxBytes,
    required this.days,
  });

  VideoLimits.fromJson(Json json)
    : authorType = VideoAuthorType.fromJson(json['authorType']),
      maxActive = asInt(json['maxActive']),
      activeCount = asInt(json['activeCount']),
      maxDurationSec = asInt(json['maxDurationSec']),
      maxBytes = asInt(json['maxBytes']),
      days = asInt(json['days']);

  // El contrato no define un endpoint de límites para la cuenta oficial.
  const VideoLimits.official()
    : this(
        authorType: VideoAuthorType.admin,
        maxActive: 20,
        activeCount: 0,
        maxDurationSec: 180,
        maxBytes: 600 * 1024 * 1024,
        days: 7,
      );

  final VideoAuthorType authorType;
  final int maxActive;
  final int activeCount;
  final int maxDurationSec;
  final int maxBytes;
  final int days;

  Duration get maxDuration => Duration(seconds: maxDurationSec);
  bool get atLimit => activeCount >= maxActive;
  bool get canTag => authorType == VideoAuthorType.seller;
}

enum VideoStatus {
  uploading,
  processing,
  ready,
  failed;

  static VideoStatus fromJson(Object? value) =>
      VideoStatus.values.byName(asString(value).toLowerCase());
}

enum VideoFailReason {
  tooLong('TOO_LONG', 'Dura demasiado'),
  tooBig('TOO_BIG', 'Pesa demasiado'),
  invalid('INVALID', 'Formato no válido'),
  processingError('PROCESSING_ERROR', 'No se pudo procesar');

  const VideoFailReason(this.code, this.label);

  final String code;
  final String label;

  static VideoFailReason? fromJson(Object? value) {
    for (final reason in values) {
      if (reason.code == value) return reason;
    }
    return null;
  }
}

class VideoSeller {
  VideoSeller.fromJson(Json json)
    : id = asString(json['id']),
      userId = asString(json['userId']),
      storeName = asString(json['storeName']),
      logoUrl = asStringOrNull(json['logoUrl']),
      isVerified = asBool(json['isVerified']),
      isFollowing = asBool(json['isFollowing']);

  final String id;
  final String userId;
  final String storeName;
  final String? logoUrl;
  final bool isVerified;
  final bool isFollowing;
}

class VideoBusiness {
  VideoBusiness.fromJson(Json json)
    : id = asString(json['id']),
      name = asString(json['name']),
      color = asString(json['color']),
      icon = asString(json['icon']),
      logoUrl = asStringOrNull(json['logoUrl']);

  final String id;
  final String name;
  final String color;
  final String icon;
  final String? logoUrl;
}

class VideoProduct {
  VideoProduct.fromJson(Json json)
    : id = asString(json['id']),
      title = asString(json['title']),
      price = asDouble(json['price']),
      imageUrl = asStringOrNull(json['imageUrl']);

  final String id;
  final String title;
  final double price;
  final String? imageUrl;
}

class StoreVideo {
  StoreVideo.fromJson(Json json)
    : id = asString(json['id']),
      caption = asStringOrNull(json['caption']),
      videoUrl = asStringOrNull(json['videoUrl']),
      posterUrl = asStringOrNull(json['posterUrl']),
      width = asIntOrNull(json['width']),
      height = asIntOrNull(json['height']),
      durationMs = asIntOrNull(json['durationMs']),
      publishedAt = asDate(json['publishedAt']),
      expiresAt = asDate(json['expiresAt']),
      viewCount = asInt(json['viewCount']),
      likesCount = asInt(json['likesCount']),
      commentsCount = asInt(json['commentsCount']),
      sharesCount = asInt(json['sharesCount']),
      liked = asBool(json['liked']),
      isOwner = asBool(json['isOwner']),
      status = VideoStatus.fromJson(json['status']),
      authorType = VideoAuthorType.fromJson(json['authorType'] ?? 'SELLER'),
      author = json['author'] != null
          ? VideoAuthor.fromJson(asJson(json['author']))
          : VideoAuthor(
              userId: asStringOrNull(asJson(json['seller'])['userId']),
              name: asString(asJson(json['seller'])['storeName']),
              avatarUrl: asStringOrNull(asJson(json['seller'])['logoUrl']),
              isFollowing: asBool(asJson(json['seller'])['isFollowing']),
            ),
      seller = json['seller'] == null
          ? null
          : VideoSeller.fromJson(asJson(json['seller'])),
      business = json['business'] == null
          ? null
          : VideoBusiness.fromJson(asJson(json['business'])),
      product = json['product'] == null
          ? null
          : VideoProduct.fromJson(asJson(json['product']));

  final String id;
  final String? caption;
  final String? videoUrl;
  final String? posterUrl;
  final int? width;
  final int? height;
  final int? durationMs;
  final DateTime? publishedAt;
  final DateTime? expiresAt;
  final int viewCount;
  final int likesCount;
  final int commentsCount;
  final int sharesCount;
  final bool liked;
  final bool isOwner;
  final VideoStatus status;
  final VideoAuthorType authorType;
  final VideoAuthor author;
  final VideoSeller? seller;
  final VideoBusiness? business;
  final VideoProduct? product;
}

class PrivateVideo extends StoreVideo {
  PrivateVideo.fromJson(Json json)
    : failReason = VideoFailReason.fromJson(json['failReason']),
      super.fromJson(json);

  final VideoFailReason? failReason;

  // /videos/mine no incluye la fecha de creación de las reservas.
  bool countsTowardLimit(DateTime now) => switch (status) {
    VideoStatus.uploading || VideoStatus.processing => true,
    VideoStatus.ready => expiresAt?.isAfter(now) ?? false,
    VideoStatus.failed => false,
  };
}

class VideoPage<T extends StoreVideo> {
  const VideoPage({required this.items, this.nextCursor});

  VideoPage.fromJson(Json json, T Function(Json) parse)
    : items = asJsonList(json['items']).map(parse).toList(),
      nextCursor = asStringOrNull(json['nextCursor']);

  final List<T> items;
  final String? nextCursor;
}

class VideoUploadTicket {
  const VideoUploadTicket({
    required this.videoId,
    required this.uploadUrl,
    required this.token,
    required this.maxBytes,
    required this.maxDurationSec,
    required this.expiresAt,
  });

  VideoUploadTicket.fromJson(Json json)
    : videoId = json['videoId'] as String,
      uploadUrl = json['uploadUrl'] as String,
      token = json['token'] as String,
      maxBytes = (json['maxBytes'] as num).toInt(),
      maxDurationSec = (json['maxDurationSec'] as num).toInt(),
      expiresAt = DateTime.parse(json['expiresAt'] as String);

  final String videoId;
  final String uploadUrl;
  final String token;
  final int maxBytes;
  final int maxDurationSec;
  final DateTime expiresAt;
}
