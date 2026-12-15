import 'package:livekit_client/livekit_client.dart';

const liveViewerRoomOptions = RoomOptions(
  adaptiveStream: false,
  dynacast: true,
);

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
      maxBitrate: tier == LiveVideoTier.hd1080 ? 3_800_000 : 1_700_000,
    ),
  ),
);
