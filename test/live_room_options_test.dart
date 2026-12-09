import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/features/lives/application/live_room_options.dart';
import 'package:livekit_client/livekit_client.dart';

void main() {
  test('el vendedor captura en 1080p con una capa adicional en 720p', () {
    final options = livePublisherRoomOptions;
    final camera = options.defaultCameraCaptureOptions;
    final publish = options.defaultVideoPublishOptions;

    expect(options.adaptiveStream, isTrue);
    expect(options.dynacast, isTrue);
    expect(camera.params, VideoParametersPresets.h1080_169);
    expect(
      camera.copyWith(cameraPosition: CameraPosition.back).params,
      camera.params,
    );
    expect(publish.simulcast, isTrue);
    expect(
      publish.degradationPreference,
      DegradationPreference.maintainResolution,
    );
    expect(publish.videoEncoding?.maxBitrate, 3800000);
    expect(publish.videoEncoding?.maxFramerate, 30);
    expect(publish.videoSimulcastLayers, [VideoParametersPresets.h720_169]);
  });

  test('el espectador desactiva adaptive stream y conserva dynacast', () {
    expect(liveViewerRoomOptions.adaptiveStream, isFalse);
    expect(liveViewerRoomOptions.dynacast, isTrue);
  });
}
