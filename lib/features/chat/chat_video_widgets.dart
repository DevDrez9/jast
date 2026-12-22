import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_network_image.dart';
import 'chat_video_uploads.dart';
import 'domain/models/chat_session_model.dart';

class ChatVideoPreview extends StatelessWidget {
  const ChatVideoPreview({super.key, required this.video});

  final ChatVideo video;

  @override
  Widget build(BuildContext context) {
    final seconds = (video.duration.inMilliseconds / 1000).ceil();
    final duration = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    final landscape = video.width >= video.height;
    return Semantics(
      button: true,
      label: 'Reproducir video de $seconds segundos',
      child: Material(
        color: Colors.black,
        borderRadius: BorderRadius.circular(AppRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute(fullscreenDialog: true,
              builder: (_) => _ChatVideoPlayer(video: video)),
          ),
          child: SizedBox(
            width: landscape ? 224 : 160,
            height: landscape ? 126 : 196,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppNetworkImage(url: video.posterUrl?.toString()),
                const Center(
                  child: CircleAvatar(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                    child: Icon(Icons.play_arrow_rounded),
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      child: Text(duration, style: const TextStyle(color: Colors.white)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PendingChatVideoBubble extends StatelessWidget {
  const PendingChatVideoBubble({
    super.key,
    required this.upload,
    required this.onRetry,
    required this.onDismiss,
  });

  final PendingChatVideo upload;
  final VoidCallback? onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final failed = upload.phase == ChatVideoPhase.failed;
    final text = switch (upload.phase) {
      ChatVideoPhase.sending => 'Enviando video… ${(upload.progress * 100).round()} %',
      ChatVideoPhase.processing => 'Procesando…',
      ChatVideoPhase.failed => upload.error ?? 'No se pudo enviar el video',
    };
    return Align(
      alignment: Alignment.centerRight,
      child: Card(
        color: failed ? colors.errorContainer : colors.surfaceContainerHighest,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(text, style: TextStyle(
                color: failed ? colors.onErrorContainer : colors.onSurface,
              )),
              if (failed)
                Wrap(
                  children: [
                    TextButton(onPressed: onRetry, child: const Text('Reintentar')),
                    TextButton(onPressed: onDismiss, child: const Text('Descartar')),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatVideoPlayer extends StatefulWidget {
  const _ChatVideoPlayer({required this.video});

  final ChatVideo video;

  @override
  State<_ChatVideoPlayer> createState() => _ChatVideoPlayerState();
}

class _ChatVideoPlayerState extends State<_ChatVideoPlayer> {
  late final _controller = VideoPlayerController.networkUrl(widget.video.url);
  late final Future<void> _ready;

  @override
  void initState() {
    super.initState();
    _ready = _initialize();
  }

  Future<void> _initialize() async {
    await _controller.initialize().timeout(const Duration(seconds: 20));
    if (mounted) await _controller.play();
  }

  @override
  void dispose() {
    _controller.dispose().ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Video'),
      ),
      body: FutureBuilder<void>(
        future: _ready,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _error;
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: _controller,
            builder: (context, value, _) {
              if (value.hasError) return _error;
              return SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: value.aspectRatio,
                          child: VideoPlayer(_controller),
                        ),
                      ),
                    ),
                    VideoProgressIndicator(_controller, allowScrubbing: true),
                    IconButton(
                      color: Colors.white,
                      tooltip: value.isPlaying ? 'Pausar' : 'Reproducir',
                      onPressed: () async {
                        if (value.isPlaying) {
                          await _controller.pause();
                        } else {
                          await _controller.play();
                        }
                      },
                      icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  static const _error = Center(
    child: Text('No se pudo reproducir el video.', style: TextStyle(color: Colors.white)),
  );
}
