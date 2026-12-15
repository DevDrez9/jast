import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/features/lives/application/live_room_options.dart';
import 'package:livekit_client/livekit_client.dart';

void main() {
  test('iOS usa 1080p', () {
    expect(liveVideoTierFor(isIOS: true), LiveVideoTier.hd1080);
  });

  for (final (sdk, ram, lowRam, expected) in [
    (28, 3800, false, LiveVideoTier.hd1080),
    (35, 8192, false, LiveVideoTier.hd1080),
    (28, 3799, false, LiveVideoTier.hd720),
    (27, 4096, false, LiveVideoTier.hd720),
    (33, 4096, true, LiveVideoTier.hd720),
    (null, 4096, false, LiveVideoTier.hd720),
    (33, null, false, LiveVideoTier.hd720),
    (33, 4096, null, LiveVideoTier.hd720),
    (null, null, null, LiveVideoTier.hd720),
  ]) {
    test('Android SDK $sdk, RAM $ram MB, lowRam $lowRam usa $expected', () {
      expect(
        liveVideoTierFor(
          isIOS: false,
          androidSdkInt: sdk,
          androidRamMb: ram,
          androidIsLowRam: lowRam,
        ),
        expected,
      );
    });
  }

  for (final (tier, preset, bitrate) in [
    (LiveVideoTier.hd1080, VideoParametersPresets.h1080_169, 3_800_000),
    (LiveVideoTier.hd720, VideoParametersPresets.h720_169, 1_700_000),
  ]) {
    test('el vendedor publica una sola capa en $tier', () {
      final options = livePublisherRoomOptionsFor(tier);
      final camera = options.defaultCameraCaptureOptions;
      final publish = options.defaultVideoPublishOptions;

      expect(options.adaptiveStream, isTrue);
      expect(options.dynacast, isTrue);
      expect(camera.params, preset);
      expect(
        camera.copyWith(cameraPosition: CameraPosition.back).params,
        camera.params,
      );
      expect(publish.simulcast, isFalse);
      expect(
        publish.degradationPreference,
        DegradationPreference.maintainResolution,
      );
      expect(publish.videoEncoding?.maxBitrate, bitrate);
      expect(publish.videoEncoding?.maxFramerate, 30);
      expect(publish.videoSimulcastLayers, isEmpty);
    });
  }

  test('el espectador desactiva adaptive stream y conserva dynacast', () {
    expect(liveViewerRoomOptions.adaptiveStream, isFalse);
    expect(liveViewerRoomOptions.dynacast, isTrue);
  });
}
