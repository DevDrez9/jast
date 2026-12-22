import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:livekit_client/livekit_client.dart';

import '../../../core/network/dto/lives.dart';
import 'live_room_options.dart';

final viewerRoomsProvider = Provider((ref) => ViewerRooms(_LiveKitViewer.new));

abstract interface class ViewerTransport {
  Future<void> connect(MediaTokenDto media, ValueChanged<VideoTrack?> onTrack);
  void subscribe();
  Future<void> close();
}

// A slot remains occupied until native disconnect/dispose has completed.
class ViewerRooms {
  ViewerRooms(
    this.create, {
    this.connectTimeout = const Duration(seconds: 15),
    this.closeTimeout = const Duration(seconds: 5),
  });
  final Duration connectTimeout, closeTimeout;
  final ViewerTransport Function() create;
  int _used = 0;
  final _waiting = <ViewerSession>[];
  final _closingVisible = <Future<void>>{};

  Future<void> waitForVisibleClosures() async {
    await Future.wait(_closingVisible);
  }

  ViewerSession open(
    MediaTokenDto media, {
    required bool visible,
    VoidCallback? onFailure,
  }) {
    final session = ViewerSession._(this, media, visible, onFailure);
    _waiting.add(session);
    _drain();
    return session;
  }

  void _drain() {
    while (_used < 2 && _waiting.isNotEmpty) {
      _used++;
      unawaited(_waiting.removeAt(0)._connect());
    }
  }
}

class ViewerSession {
  ViewerSession._(this._pool, this.media, this._visible, this.onFailure);
  final VoidCallback? onFailure;
  final ViewerRooms _pool;
  final MediaTokenDto media;
  final track = ValueNotifier<VideoTrack?>(null);
  bool _visible;
  bool _connected = false;
  bool _closed = false;
  bool failed = false;
  ViewerTransport? _transport;

  Future<void> _connect() async {
    try {
      final transport = _transport = _pool.create();
      await transport
          .connect(media, (value) {
            if (!_closed && !failed && _visible) track.value = value;
          })
          .timeout(_pool.connectTimeout);
      if (_closed) return;
      _connected = true;
      if (_visible) transport.subscribe();
    } catch (_) {
      if (!_closed) {
        failed = true;
        _startRelease();
        scheduleMicrotask(() {
          if (!_closed) onFailure?.call();
        });
      }
    }
  }

  void activate() {
    if (_closed || _visible) return;
    _visible = true;
    if (_connected) _transport?.subscribe();
  }

  void close() {
    if (_closed) return;
    _closed = true;
    track.dispose();
    if (_pool._waiting.remove(this) || failed) return;
    _startRelease();
  }

  void _startRelease() {
    final closing = _release();
    if (_visible) {
      _pool._closingVisible.add(closing);
      unawaited(
        closing.whenComplete(() {
          _pool._closingVisible.remove(closing);
        }),
      );
    }
  }

  Future<void> _release() async {
    try {
      await _transport?.close().timeout(_pool.closeTimeout);
    } catch (_) {
      // The native room may already be disconnected.
    } finally {
      _pool._used--;
      _pool._drain();
    }
  }
}

class _LiveKitViewer implements ViewerTransport {
  Future<void> _restoreMediaAudio() async {
    if (_released ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    // LiveKit puede activar el modo de comunicación al iniciar el audio.
    try {
      await rtc.Helper.setAndroidAudioConfiguration(
        rtc.AndroidAudioConfiguration.media,
      );
    } catch (error) {
      debugPrint('No se pudo restaurar el audio multimedia del live: $error');
    }
  }

  bool _released = false;
  EventsListener<RoomEvent>? _events;
  late final _room = Room(roomOptions: liveViewerRoomOptions);
  bool _started = false;
  final _requested = <Object>{};
  late final ValueChanged<VideoTrack?> _onTrack;
  bool _active = false;

  @override
  Future<void> connect(
    MediaTokenDto media,
    ValueChanged<VideoTrack?> onTrack,
  ) async {
    _onTrack = onTrack;
    if (_released) return;
    _started = true;
    await _room.connect(
      media.url!,
      media.token,
      connectOptions: const ConnectOptions(autoSubscribe: false),
    );
    await _restoreMediaAudio();
  }

  @override
  void subscribe() {
    _active = true;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _events = _room.createListener()
        ..on<TrackSubscribedEvent>((event) {
          if (event.track is RemoteAudioTrack) unawaited(_restoreMediaAudio());
        });
    }
    _room.addListener(_sync);
    _sync();
  }

  void _sync() {
    if (!_active) return;
    VideoTrack? video;
    if (_room.connectionState == ConnectionState.connected) {
      for (final participant in _room.remoteParticipants.values) {
        for (final publication in participant.trackPublications.values) {
          if (publication.track == null && _requested.add(publication)) {
            unawaited(
              publication.subscribe().catchError((Object _) {
                _requested.remove(publication);
              }),
            );
          }
          final track = publication.track;
          if (!publication.muted && track is VideoTrack)
            video ??= track as VideoTrack;
        }
      }
    } else {
      _requested.clear();
    }
    _onTrack(video);
  }

  @override
  Future<void> close() async {
    if (_released) return;
    _released = true;
    _active = false;
    if (!_started) return;
    _room.removeListener(_sync);
    try {
      await _events?.dispose().timeout(const Duration(seconds: 1));
      await _room.disconnect().timeout(const Duration(seconds: 2));
    } finally {
      await _room.dispose().timeout(const Duration(seconds: 2));
    }
  }
}
