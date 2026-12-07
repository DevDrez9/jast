import 'package:flutter/services.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum LiveCameraFilter {
  normal('Normal'),
  beauty('Belleza'),
  bright('Luminoso'),
  warm('Cálido'),
  cool('Frío'),
  monochrome('Blanco y negro');

  const LiveCameraFilter(this.label);

  final String label;

  static const preferenceKey = 'live_camera_filter';

  static LiveCameraFilter read(SharedPreferences preferences) {
    final saved = preferences.getString(preferenceKey);
    return values.firstWhere(
      (filter) => filter.name == saved,
      orElse: () => normal,
    );
  }

  Future<bool> save(SharedPreferences preferences) =>
      preferences.setString(preferenceKey, name);
}

class LiveCameraFilterProcessor
    implements TrackProcessor<VideoProcessorOptions> {
  LiveCameraFilterProcessor(this._filter);

  static const _channel = MethodChannel(
    'devdrez.jota_store/live_camera_filter',
  );

  LiveCameraFilter _filter;
  String? _trackId;
  bool available = true;

  @override
  String get name => 'live-camera-filter';

  @override
  Null get processedTrack => null;

  // LiveKit 2.6.4 passes AudioProcessorOptions to setProcessor even on video.
  @override
  Future<void> init(ProcessorOptions<TrackType> options) async {
    _trackId = options.track.id;
    available = await setFilter(_filter);
  }

  @override
  Future<void> restart(ProcessorOptions<TrackType> options) => init(options);

  Future<bool> setFilter(LiveCameraFilter filter) async {
    final id = _trackId;
    if (id == null) return false;
    try {
      final applied = await _channel.invokeMethod<bool>('setFilter', {
        'trackId': id,
        'filter': filter.name,
      });
      if (applied != true) return false;
      _filter = filter;
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> destroy() async {
    _trackId = null;
  }

  @override
  Future<void> onPublish(Room room) async {}

  @override
  Future<void> onUnpublish() async {}
}
