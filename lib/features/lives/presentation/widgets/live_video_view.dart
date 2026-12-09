import 'dart:async';

import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_motion.dart';
import '../../application/live_publisher_controller.dart';
import '../../application/live_room_controller.dart';
import '../../application/live_room_options.dart';

class LiveVideoView extends ConsumerWidget {
  const LiveVideoView({
    super.key,
    required this.liveId,
    this.flipCamera = false,
  });
  final String liveId;
  final bool flipCamera;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final video = ref.watch(
      liveRoomProvider(liveId).select(
        (state) => (
          coverUrl: state.detail?.coverUrl,
          hasPlayback:
              state.playbackUrl?.isNotEmpty == true ||
              state.detail?.replayUrl?.isNotEmpty == true,
          isOwner: state.isOwner,
          media: state.media,
          ended: state.ended,
        ),
      ),
    );
    final cover = _LiveCover(url: video.coverUrl);
    if (AppEnv.useMock) {
      return video.ended ? cover : _MovingLiveCover(child: cover);
    }
    final fallback = Stack(
      fit: StackFit.expand,
      children: [
        cover,
        if (video.hasPlayback)
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.all(12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.all(Radius.circular(6)),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    'Video no disponible aquí',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    if (video.ended || video.media == null) return fallback;
    if (video.isOwner) {
      final publisher = ref.watch(livePublisherProvider(liveId));
      return ListenableBuilder(
        listenable: publisher,
        builder: (_, _) {
          final track = publisher.track;
          if (track == null) return fallback;
          return flipCamera
              ? Transform.flip(flipX: true, child: _renderer(track))
              : _renderer(track);
        },
      );
    }
    return _LiveViewer(media: video.media!, fallback: fallback);
  }
}

Widget _renderer(VideoTrack track) =>
    VideoTrackRenderer(track, key: ObjectKey(track), fit: VideoViewFit.cover);

class _LiveViewer extends StatefulWidget {
  const _LiveViewer({required this.media, required this.fallback});
  final MediaTokenDto media;
  final Widget fallback;

  @override
  State<_LiveViewer> createState() => _LiveViewerState();
}

class _LiveViewerState extends State<_LiveViewer> {
  Room? _room;
  VideoTrack? _track;
  Future<void> _work = Future.value();
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void didUpdateWidget(covariant _LiveViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.media.url != widget.media.url ||
        oldWidget.media.token != widget.media.token) {
      _track = null;
      _connect();
    }
  }

  void _connect() {
    final media = widget.media;
    final revision = ++_revision;
    _work = _work.then((_) async {
      try {
        await _close();
        final url = media.url;
        if (!mounted ||
            revision != _revision ||
            url == null ||
            url.isEmpty ||
            media.token.isEmpty) {
          return;
        }
        final room = _room = Room(roomOptions: liveViewerRoomOptions);
        room.addListener(_syncTrack);
        await room.connect(url, media.token);
        if (mounted && revision == _revision) _syncTrack();
      } catch (_) {
        if (mounted && revision == _revision) setState(() => _track = null);
        await _close().catchError((Object _) {});
      }
    });
  }

  void _syncTrack() {
    final room = _room;
    if (!mounted || room == null) return;
    final publication = room.connectionState == ConnectionState.connected
        ? room.remoteParticipants.values
              .expand((participant) => participant.videoTrackPublications)
              .where(
                (publication) =>
                    !publication.muted && publication.track is VideoTrack,
              )
              .firstOrNull
        : null;
    final track = publication?.track as VideoTrack?;
    if (identical(track, _track)) return;
    setState(() => _track = track);
    if (publication != null) {
      unawaited(publication.setVideoQuality(VideoQuality.HIGH));
    }
  }

  Future<void> _close() async {
    final room = _room;
    _room = null;
    if (room == null) return;
    room.removeListener(_syncTrack);
    try {
      await room.disconnect();
    } finally {
      await room.dispose();
    }
  }

  @override
  void dispose() {
    _revision++;
    _room?.removeListener(_syncTrack);
    unawaited(_work.whenComplete(_close).catchError((Object _) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final track = _track;
    return track == null ? widget.fallback : _renderer(track);
  }
}

class _LiveCover extends StatelessWidget {
  const _LiveCover({required this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    const background = ColoredBox(color: Colors.black);
    final image = url;
    if (image == null || image.isEmpty) {
      return const SizedBox.expand(child: background);
    }
    return SizedBox.expand(
      child: Image.network(
        image,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => background,
      ),
    );
  }
}

class _MovingLiveCover extends StatefulWidget {
  const _MovingLiveCover({required this.child});
  final Widget child;

  @override
  State<_MovingLiveCover> createState() => _MovingLiveCoverState();
}

class _MovingLiveCoverState extends State<_MovingLiveCover>
    with SingleTickerProviderStateMixin {
  // Ciclo de ambientación para simular video.
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  // La curva va primero (t en [0, 1]) y después la escala.
  late final _scale = _motion.drive(
    Tween<double>(
      begin: 1,
      end: 1.06,
    ).chain(CurveTween(curve: AppMotion.easeInOut)),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _motion.reset();
    } else if (!_motion.isAnimating) {
      _motion.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ClipRect(
      child: ScaleTransition(scale: _scale, child: widget.child),
    ),
  );
}
