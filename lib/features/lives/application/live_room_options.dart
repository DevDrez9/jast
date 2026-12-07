import 'package:livekit_client/livekit_client.dart';

const liveViewerRoomOptions = RoomOptions(adaptiveStream: true, dynacast: true);

const livePublisherRoomOptions = RoomOptions(
  adaptiveStream: true,
  dynacast: true,
  defaultCameraCaptureOptions: CameraCaptureOptions(
    params: VideoParametersPresets.h720_169,
  ),
  defaultVideoPublishOptions: VideoPublishOptions(
    simulcast: true,
    videoEncoding: VideoEncoding(maxFramerate: 30, maxBitrate: 1700000),
    videoSimulcastLayers: [
      VideoParametersPresets.h180_169,
      VideoParametersPresets.h360_169,
    ],
  ),
);
