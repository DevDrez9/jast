import 'dart:async';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_env.dart';
import '../../../core/config/app_features.dart';
import '../../../core/network/dto/lives.dart';
import 'live_camera_filter.dart';
import 'live_room_controller.dart';
import 'live_room_options.dart';

final livePublisherProvider = Provider.autoDispose
    .family<LivePublisherController, String>((ref, id) {
      final controller = LivePublisherController(mock: AppEnv.useMock);
      ref.onDispose(controller.dispose);
      void Function()? releasePublishing;
      ref.listen(
        liveRoomProvider(
          id,
        ).select((state) => state.isOwner && !state.ended && !state.kicked),
        (_, active) {
          if (active) {
            releasePublishing ??= ref.keepAlive().close;
          } else {
            releasePublishing?.call();
            releasePublishing = null;
          }
        },
        fireImmediately: true,
      );
      if (AppEnv.useApi) {
        ref.listen(
          liveRoomProvider(
            id,
          ).select((state) => state.isOwner ? state.media : null),
          (_, next) => unawaited(controller.setMedia(next)),
          fireImmediately: true,
        );
      }
      return controller;
    });

final _deviceTier = _detectDeviceTier();

Future<LiveVideoTier> _resolveDeviceTier() => _deviceTier;

Future<LiveVideoTier> _detectDeviceTier() async {
  try {
    if (kIsWeb) return LiveVideoTier.hd720;
    if (defaultTargetPlatform != TargetPlatform.android) {
      return liveVideoTierFor(
        isIOS: defaultTargetPlatform == TargetPlatform.iOS,
      );
    }
    final info = await DeviceInfoPlugin().androidInfo;
    return liveVideoTierFor(
      isIOS: false,
      androidSdkInt: info.version.sdkInt,
      androidRamMb: info.physicalRamSize,
      androidIsLowRam: info.isLowRamDevice,
    );
  } catch (_) {
    return LiveVideoTier.hd720;
  }
}

class LivePublisherController extends ChangeNotifier {
  LivePublisherController({
    bool mock = false,
    Future<LiveVideoTier> Function() tierResolver = _resolveDeviceTier,
  }) : _tierResolver = tierResolver,
       _mock = mock,
       _isMicOn = mock;

  final Future<LiveVideoTier> Function() _tierResolver;
  late final Future<RoomOptions> _options = _tierResolver().then(
    livePublisherRoomOptionsFor,
  );

  final bool _mock;
  Room? _room;
  LocalVideoTrack? _preview;
  bool _reconnecting = false;
  bool _signalLost = false;
  Future<void> _work = Future.value();
  MediaTokenDto? _media;
  LocalVideoTrack? _track;
  CameraPosition _position = CameraPosition.front;
  bool _isMicOn;
  bool _micRequested = true;
  bool _disposed = false;
  String? _error;
  SharedPreferences? _filterPreferences;
  LiveCameraFilter _filter = LiveCameraFilter.normal;

  LocalVideoTrack? get track => _track ?? _preview;

  /// La vista previa local se puede renderizar antes de publicar en LiveKit.
  bool get isPublishingVideo =>
      _mock ||
      (_track != null && _room?.connectionState == ConnectionState.connected);
  bool get reconnecting => _reconnecting;
  bool get signalLost => _signalLost;
  LiveCameraFilter get filter => _filter;
  LiveCameraFilterProcessor? get _filterProcessor => switch (track?.processor) {
    final LiveCameraFilterProcessor processor => processor,
    _ => null,
  };
  bool get canFilter =>
      AppFeatures.liveFiltersEnabled && (_filterProcessor?.available ?? false);

  Future<CameraCaptureOptions> _captureOptions() async {
    final defaults = (await _options).defaultCameraCaptureOptions;
    LiveCameraFilterProcessor? processor;
    if (AppFeatures.liveFiltersEnabled &&
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      try {
        final preferences = await SharedPreferences.getInstance();
        _filterPreferences = preferences;
        _filter = LiveCameraFilter.read(preferences);
      } catch (_) {
        _filterPreferences = null;
      }
      processor = LiveCameraFilterProcessor(_filter);
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      // iOS also uses this processor to lock frame rotation in portrait.
      processor = LiveCameraFilterProcessor(LiveCameraFilter.normal);
    }
    return CameraCaptureOptions(
      params: defaults.params,
      cameraPosition: _position,
      processor: processor,
    );
  }

  Future<void> setFilter(LiveCameraFilter filter) => _enqueue(() async {
    final processor = _filterProcessor;
    if (processor == null || !await processor.setFilter(filter)) return;
    _filter = filter;
    if (!_disposed) notifyListeners();
    final preferences = _filterPreferences;
    if (preferences != null) await filter.save(preferences);
  });

  /// Abre la cámara local y verifica el permiso del micrófono sin publicar.
  Future<bool> prepare() async {
    if (_mock) return true;
    await _enqueue(() async {
      _error = null;
      try {
        _preview ??= await LocalVideoTrack.createCameraTrack(
          await _captureOptions(),
        );
      } catch (_) {
        _error = 'Permite el acceso a la cámara para ver la vista previa.';
      }
      if (_error == null && !_disposed) {
        try {
          final microphone = await LocalAudioTrack.create(
            const AudioCaptureOptions(),
          );
          await microphone.dispose();
        } catch (_) {
          _error = 'Permite el acceso al micrófono para iniciar el live.';
        }
      }
      if (!_disposed) notifyListeners();
    });
    return !_disposed && _error == null && _preview != null;
  }

  Future<void> releasePreview() => _enqueue(_closePreview);

  Future<void> _closePreview() async {
    final track = _preview;
    _preview = null;
    if (!_disposed) notifyListeners();
    await track?.dispose();
  }

  void _syncConnection() {
    final connection = _room?.connectionState;
    final reconnecting = connection == ConnectionState.reconnecting;
    final lost = connection == ConnectionState.disconnected && _track != null;
    if (!_disposed && (reconnecting != _reconnecting || lost != _signalLost)) {
      _reconnecting = reconnecting;
      _signalLost = lost;
      notifyListeners();
    }
  }

  bool get isMicOn => _isMicOn;
  String? get error => _error;

  Future<void> setMedia(MediaTokenDto? media) {
    if (_disposed ||
        (_media?.url == media?.url && _media?.token == media?.token)) {
      return _work;
    }
    _media = media;
    return _enqueue(() async {
      if (!identical(_media, media)) return;
      await _close();
      if (_disposed || !identical(_media, media)) return;
      _error = null;
      notifyListeners();
      final url = media?.url;
      if (url == null || url.isEmpty || media!.token.isEmpty) return;

      final options = await _options;
      if (_disposed || !identical(_media, media)) return;
      final room = _room = Room(roomOptions: options);
      room.addListener(_syncConnection);
      try {
        await room.connect(url, media.token);
        if (_disposed || !identical(_media, media)) return;
        final participant = room.localParticipant;
        if (participant == null) throw StateError('No hay participante local');
        final camera = await participant.setCameraEnabled(
          true,
          cameraCaptureOptions: await _captureOptions(),
        );
        if (_disposed || !identical(_media, media)) return;
        final track = camera?.track;
        if (track is! LocalVideoTrack) {
          throw StateError('La cámara no está disponible');
        }
        final mic = await participant.setMicrophoneEnabled(_micRequested);
        if (_disposed || !identical(_media, media)) return;
        if (_micRequested && mic == null) {
          throw StateError('El micrófono no está disponible');
        }
        _track = track;
        _signalLost = room.connectionState == ConnectionState.disconnected;
        _isMicOn = _micRequested;
        notifyListeners();
      } catch (_) {
        await _close();
        if (!_disposed && identical(_media, media)) {
          _error = 'No se pudo publicar la cámara y el micrófono';
          notifyListeners();
        }
      }
    });
  }

  Future<void> toggleMic() => _enqueue(() async {
    if (_mock) {
      _isMicOn = !_isMicOn;
      notifyListeners();
      return;
    }
    final participant = _room?.localParticipant;
    if (participant == null || _track == null) return;
    final enabled = !_isMicOn;
    final publication = await participant.setMicrophoneEnabled(enabled);
    if (_disposed) return;
    if (enabled && publication == null) {
      throw StateError('El micrófono no está disponible');
    }
    _micRequested = _isMicOn = enabled;
    notifyListeners();
  });

  Future<void> switchCamera() => _enqueue(() async {
    final track = this.track;
    if (track == null && !_mock) return;
    final position = _position == CameraPosition.front
        ? CameraPosition.back
        : CameraPosition.front;
    await track?.setCameraPosition(position);
    if (!_disposed) {
      _position = position;
      notifyListeners();
    }
  });

  Future<void> _enqueue(Future<void> Function() action) {
    _work = _work.then((_) async {
      if (_disposed) return;
      try {
        await action();
      } catch (_) {
        if (_disposed) return;
        _error = 'No se pudo cambiar la configuración de la transmisión';
        notifyListeners();
      }
    });
    return _work;
  }

  Future<void> _close() async {
    final room = _room;
    _room = null;
    _reconnecting = false;
    _signalLost = false;
    _track = null;
    _isMicOn = false;
    if (room == null) return;
    room.removeListener(_syncConnection);
    try {
      await room.disconnect();
    } finally {
      await room.dispose();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(
      _work
          .whenComplete(() async {
            try {
              await _closePreview();
            } finally {
              await _close();
            }
          })
          .catchError((Object _) {}),
    );
    super.dispose();
  }
}
