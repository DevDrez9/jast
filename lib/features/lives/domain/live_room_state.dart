import '../../../core/network/dto/dto.dart';
import 'live_room_event.dart';

typedef LiveRoomState = ({
  LiveDetailDto? detail,
  List<LiveProductDto> catalog,
  int viewerCount,
  int likesCount,
  List<TopLiker> topLikers,
  bool topLikersVisible,
  List<LiveComment> comments,
  LiveComment? pinnedComment,
  List<LiveGift> gifts,
  LiveOrderPurchased? lastPurchase,
  bool chatReady,
  bool videoReady,
  bool extrasReady,
  bool canInteract,
  bool isOwner,
  LiveConnection connection,
  String? streamStatus,
  bool ended,
  String? endedReason,
  bool muted,
  bool kicked,
  MediaTokenDto? media,
  String? playbackUrl,
  LiveRoomError? error,
});

extension LiveRoomStateActions on LiveRoomState {
  LiveRoomState get buyerView => extrasReady
      ? this
      : copyWith(catalog: const [], topLikers: const [], gifts: const []);

  LiveProductDto? get pinnedProduct {
    for (final product in catalog) {
      if (product.pinned) return product;
    }
    return null;
  }

  LiveRoomState copyWith({
    LiveDetailDto? detail,
    List<LiveProductDto>? catalog,
    int? viewerCount,
    int? likesCount,
    List<TopLiker>? topLikers,
    bool? topLikersVisible,
    List<LiveComment>? comments,
    LiveComment? Function()? pinnedComment,
    List<LiveGift>? gifts,
    LiveOrderPurchased? lastPurchase,
    bool? chatReady,
    bool? videoReady,
    bool? extrasReady,
    bool? canInteract,
    bool? isOwner,
    LiveConnection? connection,
    String? streamStatus,
    bool? ended,
    String? endedReason,
    bool? muted,
    bool? kicked,
    MediaTokenDto? Function()? media,
    String? playbackUrl,
    LiveRoomError? Function()? error,
  }) => (
    detail: detail ?? this.detail,
    catalog: catalog == null ? this.catalog : List.unmodifiable(catalog),
    viewerCount: viewerCount ?? this.viewerCount,
    likesCount: likesCount ?? this.likesCount,
    topLikers: topLikers == null
        ? this.topLikers
        : List.unmodifiable(topLikers),
    topLikersVisible: topLikersVisible ?? this.topLikersVisible,
    comments: comments == null ? this.comments : List.unmodifiable(comments),
    pinnedComment: pinnedComment == null ? this.pinnedComment : pinnedComment(),
    gifts: gifts == null ? this.gifts : List.unmodifiable(gifts),
    lastPurchase: lastPurchase ?? this.lastPurchase,
    chatReady: chatReady ?? this.chatReady,
    videoReady: videoReady ?? this.videoReady,
    extrasReady: extrasReady ?? this.extrasReady,
    canInteract: canInteract ?? this.canInteract,
    isOwner: isOwner ?? this.isOwner,
    connection: connection ?? this.connection,
    streamStatus: streamStatus ?? this.streamStatus,
    ended: ended ?? this.ended,
    endedReason: endedReason ?? this.endedReason,
    muted: muted ?? this.muted,
    kicked: kicked ?? this.kicked,
    media: media == null ? this.media : media(),
    playbackUrl: playbackUrl ?? this.playbackUrl,
    error: error == null ? this.error : error(),
  );
}

const LiveRoomState initialLiveRoomState = (
  detail: null,
  catalog: [],
  viewerCount: 0,
  likesCount: 0,
  topLikers: [],
  topLikersVisible: false,
  comments: [],
  pinnedComment: null,
  gifts: [],
  lastPurchase: null,
  chatReady: false,
  videoReady: false,
  extrasReady: true,
  canInteract: false,
  isOwner: false,
  connection: LiveConnection.connecting,
  streamStatus: null,
  ended: false,
  endedReason: null,
  muted: false,
  kicked: false,
  media: null,
  playbackUrl: null,
  error: null,
);
