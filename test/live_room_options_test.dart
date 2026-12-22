import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/features/lives/application/live_publisher_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jota_store/features/lives/application/live_room_options.dart';
import 'package:livekit_client/livekit_client.dart';

void main() {
  test('la preferencia anterior de Automática se restaura como 720p', () async {
    SharedPreferences.setMockInitialValues({
      'live.publisher.quality': 'automatic',
    });
    final publisher = LivePublisherController(mock: true);
    addTearDown(publisher.dispose);
    await publisher.prepare();
    expect(publisher.quality, LiveQuality.hd720);

    expect(LiveQuality.resolve('automatic', true), LiveQuality.hd720);
    expect(LiveQuality.resolve('desconocida', true), LiveQuality.hd720);
    expect(LiveQuality.resolve(null, true), LiveQuality.hd720);
  });
  test('la calidad elegida persiste al volver a preparar', () async {
    SharedPreferences.setMockInitialValues({});
    final first = LivePublisherController(mock: true);
    final next = LivePublisherController(mock: true);
    addTearDown(first.dispose);
    addTearDown(next.dispose);
    expect(await first.setQuality(LiveQuality.hd720), isTrue);
    await next.prepare();
    expect(next.quality, LiveQuality.hd720);
    expect(await next.setQuality(LiveQuality.hd1080), isFalse);
  });
  test('1080p exige cámara y equipo compatibles, incluso al restaurar', () {
    expect(
      supportsFullHd(LiveVideoTier.hd1080, {'width': 1080, 'height': 1920}),
      isTrue,
    );
    expect(
      supportsFullHd(LiveVideoTier.hd720, {'width': 1920, 'height': 1080}),
      isFalse,
    );
    expect(supportsFullHd(LiveVideoTier.hd1080, {}), isFalse);
    expect(LiveQuality.resolve('hd1080', false), LiveQuality.hd720);
    expect(LiveQuality.resolve('hd1080', true), LiveQuality.hd1080);
    expect(LiveQuality.resolve('hd720', true).scale(true), 1.5);
    expect(LiveQuality.hd720.scale(false), 1);
    expect(LiveQuality.hd1080.scale(true), 1);
  });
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

  for (final (tier, preset) in [
    (LiveVideoTier.hd1080, VideoParametersPresets.h1080_169),
    (LiveVideoTier.hd720, VideoParametersPresets.h720_169),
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
      expect(publish.videoEncoding?.maxBitrate, 1_700_000);
      expect(publish.videoEncoding?.maxFramerate, 30);
      expect(publish.videoSimulcastLayers, isEmpty);
    });
  }

  test('el espectador activa adaptive stream y conserva dynacast', () {
    expect(liveViewerRoomOptions.adaptiveStream, isTrue);
    expect(liveViewerRoomOptions.dynacast, isTrue);
  });
}
