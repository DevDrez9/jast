import 'dart:async';

import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
// LiveKit accepts an initialized WebRTC renderer for first-frame events.
// ignore: depend_on_referenced_packages
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:livekit_client/livekit_client.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/theme/app_motion.dart';
import '../../application/live_publisher_controller.dart';
import '../../application/live_room_controller.dart';

int liveCoverWidth(BuildContext context) =>
    (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context))
        .ceil()
        .clamp(1, 720)
        .toInt();

class LiveVideoView extends ConsumerWidget {
  const LiveVideoView({
    super.key,
    required this.liveId,
    this.flipCamera = false,
    this.previewUrl,
  });
  final String liveId;
  final bool flipCamera;
  final String? previewUrl;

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
    final cover = _LiveCover(
      url: video.coverUrl?.isNotEmpty == true ? video.coverUrl : previewUrl,
      viewer: !video.isOwner,
    );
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
    final controller = ref.read(liveRoomProvider(liveId).notifier);
    final session = controller.viewerSession;
    if (session == null) return fallback;
    return ValueListenableBuilder<VideoTrack?>(
      valueListenable: session.track,
      builder: (_, track, _) => track == null
          ? fallback
          : _ViewerTrack(
              key: ObjectKey(track),
              track: track,
              fallback: fallback,
              onFirstFrame: () {
                if (identical(session, controller.viewerSession)) {
                  controller.videoStarted();
                }
              },
            ),
    );
  }
}

Widget _renderer(VideoTrack track) =>
    VideoTrackRenderer(track, key: ObjectKey(track), fit: VideoViewFit.cover);

class _ViewerTrack extends StatefulWidget {
  const _ViewerTrack({
    super.key,
    required this.track,
    required this.fallback,
    required this.onFirstFrame,
  });
  final VideoTrack track;
  final Widget fallback;
  final VoidCallback onFirstFrame;

  @override
  State<_ViewerTrack> createState() => _ViewerTrackState();
}

class _ViewerTrackState extends State<_ViewerTrack> {
  final _renderer = rtc.RTCVideoRenderer();
  bool _ready = false;
  bool _attached = false;
  bool _started = false;
  bool _hideCover = false;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  @override
  void dispose() {
    _renderer.onFirstFrameRendered = null;
    if (_ready && !_attached) unawaited(_renderer.dispose());
    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      await _renderer.initialize();
    } catch (_) {
      return;
    }
    if (!mounted) {
      await _renderer.dispose();
      return;
    }
    _renderer.onFirstFrameRendered = () {
      if (!mounted || _started) return;
      setState(() => _started = true);
      widget.onFirstFrame();
    };
    setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    // VideoTrackRenderer owns the initialized renderer from here.
    _attached = _ready;
    if (!_ready) return widget.fallback;
    return Stack(
      fit: StackFit.expand,
      children: [
        VideoTrackRenderer(
          widget.track,
          cachedRenderer: _renderer,
          renderMode: VideoRenderMode.texture,
          fit: VideoViewFit.cover,
        ),
        if (!_hideCover)
          AnimatedOpacity(
            opacity: _started ? 0 : 1,
            duration: AppMotion.reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            onEnd: () => setState(() => _hideCover = true),
            child: widget.fallback,
          ),
      ],
    );
  }
}

class _LiveCover extends StatelessWidget {
  const _LiveCover({required this.url, required this.viewer});
  final bool viewer;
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
        cacheWidth: viewer ? liveCoverWidth(context) : null,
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
