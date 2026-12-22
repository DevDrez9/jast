import '../../../core/network/dto/lives.dart';
import '../../../core/network/json_utils.dart';
import '../../videos/data/video_models.dart';

enum FeedTab { following, foryou, lives }

sealed class FeedItem {
  const FeedItem();

  factory FeedItem.fromJson(Json json) => switch (json['type']) {
    'VIDEO' => FeedVideo(StoreVideo.fromJson(asJson(json['video']))),
    'LIVE' => FeedLive(LiveDto.fromJson(asJson(json['live']))),
    _ => throw FormatException('Tipo de feed desconocido: ${json['type']}'),
  };

  String get key;
}

class FeedVideo extends FeedItem {
  const FeedVideo(this.video);

  final StoreVideo video;

  @override
  String get key => 'VIDEO:${video.id}';
}

class FeedLive extends FeedItem {
  const FeedLive(this.live);

  final LiveDto live;

  @override
  String get key => 'LIVE:${live.id}';
}

class FeedPage {
  const FeedPage({required this.items, this.nextCursor});

  FeedPage.fromJson(Json json)
    : items = asJsonList(json['items']).map(FeedItem.fromJson).toList(),
      nextCursor = asStringOrNull(json['nextCursor']);

  final List<FeedItem> items;
  final String? nextCursor;
}
