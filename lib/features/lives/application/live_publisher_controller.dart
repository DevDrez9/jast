import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../../core/config/app_env.dart';
import '../../../core/network/dto/lives.dart';
import 'live_room_controller.dart';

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

class LivePublisherController extends ChangeNotifier {
  LivePublisherController({bool mock = false}) : _mock = mock, _isMicOn = mock;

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

  LocalVideoTrack? get track => _track ?? _preview;
  bool get reconnecting => _reconnecting;
  bool get signalLost => _signalLost;

  /// Abre la cámara local y verifica el permiso del micrófono sin publicar.
  Future<bool> prepare() async {
    if (_mock) return true;
    await _enqueue(() async {
      _error = null;
      try {
        _preview ??= await LocalVideoTrack.createCameraTrack(
          CameraCaptureOptions(cameraPosition: _position),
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

      final room = _room = Room();
      room.addListener(_syncConnection);
      try {
        await room.connect(url, media.token);
        if (_disposed || !identical(_media, media)) return;
        final participant = room.localParticipant;
        if (participant == null) throw StateError('No hay participante local');
        final camera = await participant.setCameraEnabled(
          true,
          cameraCaptureOptions: CameraCaptureOptions(cameraPosition: _position),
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
