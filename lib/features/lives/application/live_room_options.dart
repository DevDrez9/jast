import 'package:livekit_client/livekit_client.dart';

const liveViewerRoomOptions = RoomOptions(adaptiveStream: false, dynacast: true);

const livePublisherRoomOptions = RoomOptions(
  adaptiveStream: true,
  dynacast: true,
  defaultCameraCaptureOptions: CameraCaptureOptions(
    params: VideoParametersPresets.h1080_169,
  ),
  defaultVideoPublishOptions: VideoPublishOptions(
    simulcast: true,
    degradationPreference: DegradationPreference.maintainResolution,
    videoEncoding: VideoEncoding(maxFramerate: 30, maxBitrate: 3800000),
    videoSimulcastLayers: [VideoParametersPresets.h720_169],
  ),
);
