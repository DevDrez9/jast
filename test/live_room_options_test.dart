import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/features/lives/application/live_room_options.dart';
import 'package:livekit_client/livekit_client.dart';

void main() {
  test('el vendedor captura en 720p y publica tres capas', () {
    final options = livePublisherRoomOptions;
    final camera = options.defaultCameraCaptureOptions;
    final publish = options.defaultVideoPublishOptions;

    expect(options.adaptiveStream, isTrue);
    expect(options.dynacast, isTrue);
    expect(camera.params, VideoParametersPresets.h720_169);
    expect(
      camera.copyWith(cameraPosition: CameraPosition.back).params,
      camera.params,
    );
    expect(publish.simulcast, isTrue);
    expect(publish.videoEncoding?.maxBitrate, 1700000);
    expect(publish.videoEncoding?.maxFramerate, 30);
    expect(publish.videoSimulcastLayers, [
      VideoParametersPresets.h180_169,
      VideoParametersPresets.h360_169,
    ]);
  });

  test('el espectador usa adaptive stream y dynacast', () {
    expect(liveViewerRoomOptions.adaptiveStream, isTrue);
    expect(liveViewerRoomOptions.dynacast, isTrue);
  });
}
