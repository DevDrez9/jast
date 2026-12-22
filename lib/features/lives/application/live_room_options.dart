import 'package:livekit_client/livekit_client.dart';

const liveViewerRoomOptions = RoomOptions(adaptiveStream: true, dynacast: true);
const live720pMaxBitrate = 1_700_000;

enum LiveQuality {
  hd720('720p'),
  hd1080('1080p');

  const LiveQuality(this.label);
  final String label;

  static LiveQuality resolve(String? value, bool fullHd) {
    final selected = values.where((q) => q.name == value).firstOrNull;
    return selected == hd1080 && fullHd ? hd1080 : hd720;
  }

  double scale(bool fullHd) => fullHd && this == hd720 ? 1.5 : 1.0;
}

bool supportsFullHd(LiveVideoTier tier, Map<String, dynamic> settings) {
  final width = int.tryParse('${settings['width']}') ?? 0;
  final height = int.tryParse('${settings['height']}') ?? 0;
  return tier == LiveVideoTier.hd1080 &&
      ((width >= 1920 && height >= 1080) || (height >= 1920 && width >= 1080));
}

enum LiveVideoTier { hd1080, hd720 }

LiveVideoTier liveVideoTierFor({
  required bool isIOS,
  int? androidSdkInt,
  int? androidRamMb,
  bool? androidIsLowRam,
}) {
  if (isIOS) return LiveVideoTier.hd1080;
  // Android puede informar menos de 4096 MB en equipos de 4 GB.
  final capable =
      (androidSdkInt ?? 0) >= 28 &&
      (androidRamMb ?? 0) >= 3800 &&
      androidIsLowRam == false;
  return capable ? LiveVideoTier.hd1080 : LiveVideoTier.hd720;
}

RoomOptions livePublisherRoomOptionsFor(LiveVideoTier tier) => RoomOptions(
  adaptiveStream: true,
  dynacast: true,
  defaultCameraCaptureOptions: CameraCaptureOptions(
    params: tier == LiveVideoTier.hd1080
        ? VideoParametersPresets.h1080_169
        : VideoParametersPresets.h720_169,
  ),
  defaultVideoPublishOptions: VideoPublishOptions(
    simulcast: false,
    degradationPreference: DegradationPreference.maintainResolution,
    videoEncoding: VideoEncoding(
      maxFramerate: 30,
      maxBitrate: live720pMaxBitrate,
    ),
  ),
);

