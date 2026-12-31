import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/auth/require_login.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/network/dto/live_programming.dart';
import '../../../core/network/api_call.dart';
import '../../../core/providers/share_provider.dart';
import '../../../core/router/video_links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/jota_pressable.dart';
import '../../../core/widgets/report_sheet.dart';
import '../../../core/widgets/user_block_actions.dart';
import '../../lives/presentation/widgets/follow_button.dart';
import '../../lives/presentation/widgets/live_like_icon.dart';
import '../application/video_controller_window.dart';
import '../application/video_feedback.dart';
import '../application/videos_providers.dart';
import '../data/video_models.dart';
import '../data/videos_repository.dart';
import 'video_comments_sheet.dart';

class StoreVideoPlaylist {
  StoreVideoPlaylist(List<StoreVideo> videos, this.initialIndex)
    : videos = List.unmodifiable(videos);

  final List<StoreVideo> videos;
  final int initialIndex;
}

class VideoPlayerScreen extends ConsumerWidget {
  const VideoPlayerScreen({super.key, required this.id, this.playlist});

  final String id;
  final StoreVideoPlaylist? playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = playlist;
    if (source != null &&
        source.initialIndex >= 0 &&
        source.initialIndex < source.videos.length &&
        source.videos[source.initialIndex].id == id) {
      return _VideoPages(playlist: source);
    }
    return ref
        .watch(videoDetailProvider(id))
        .when(
          data: (video) =>
              _VideoPages(playlist: StoreVideoPlaylist([video], 0)),
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Video')),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Scaffold(
            appBar: AppBar(title: const Text('Video')),
            body: ErrorState.fromError(
              error,
              onRetry: () => ref.invalidate(videoDetailProvider(id)),
            ),
          ),
        );
  }
}

class _Playback {
  _Playback(String? url) {
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty) {
      controller = VideoPlayerController.networkUrl(
        uri,
        // This screen coordinates route visibility and app lifecycle itself.
        videoPlayerOptions: VideoPlayerOptions(allowBackgroundPlayback: true),
      );
    }
    ready = _initialize();
    ready.ignore();
  }

  VideoPlayerController? controller;
  late final Future<void> ready;

  Future<void> _initialize() async {
    final player = controller;
    if (player == null) throw StateError('Video sin URL de reproducción');
    await player.initialize().timeout(const Duration(seconds: 20));
    await player.setLooping(true);
  }

  Future<void> dispose() async => await controller?.dispose();
}

class _VideoPages extends StatefulWidget {
  const _VideoPages({required this.playlist});

  final StoreVideoPlaylist playlist;

  @override
  State<_VideoPages> createState() => _VideoPagesState();
}

class _VideoPagesState extends State<_VideoPages> {
  late int _index = widget.playlist.initialIndex;
  late List<StoreVideo> _videos = widget.playlist.videos;
  late final _pages = PageController(initialPage: _index);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _removeVideo(String id) {
    final removed = _videos.indexWhere((video) => video.id == id);
    if (removed < 0) return;
    final remaining = [..._videos]..removeAt(removed);
    if (remaining.isEmpty) {
      final router = GoRouter.maybeOf(context);
      if (router == null) {
        Navigator.of(context).maybePop();
      } else if (router.canPop()) {
        router.pop();
      } else {
        router.go('/home');
      }
    }
    final next = remaining.isEmpty
        ? 0
        : (_index > removed ? _index - 1 : _index).clamp(0, remaining.length - 1);
    final move = next != _index;
    setState(() {
      _videos = remaining;
      _index = next;
    });
    if (move) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pages.hasClients) _pages.jumpToPage(_index);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final videos = _videos;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.liveBackdrop,
        body: VideoPlaybackDeck(
          videos: videos,
          index: videos.isEmpty ? null : _index,
          onVideoDeleted: _removeVideo,
          builder: (context, page) => Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                scrollDirection: Axis.vertical,
                controller: _pages,
                onPageChanged: (index) => setState(() => _index = index),
                itemCount: videos.length,
                itemBuilder: (_, index) => page(index),
              ),
              SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _VideoButton(
                          label: 'Volver',
                          icon: const Icon(Icons.arrow_back_rounded),
                          onPressed: () => context.canPop()
                              ? context.pop()
                              : context.go('/home'),
                        ),
                        const VideoSoundButton(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class VideoSoundButton extends ConsumerWidget {
  const VideoSoundButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = ref.watch(videoMutedProvider);
    return _VideoButton(
      label: muted ? 'Activar sonido' : 'Silenciar',
      icon: Icon(muted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
      onPressed: () => ref.read(videoMutedProvider.notifier).state = !muted,
    );
  }
}

/// Owns the playback window while the caller lays out its own pages.
class VideoPlaybackDeck extends ConsumerStatefulWidget {
  const VideoPlaybackDeck({
    super.key,
    required this.videos,
    required this.index,
    required this.builder,
    this.beforePlay,
    this.onStop,
    this.onVideoDeleted,
  });

  final List<StoreVideo> videos;
  final int? index;
  final Widget Function(BuildContext, Widget Function(int)) builder;
  final Future<void> Function()? beforePlay;
  final ValueChanged<Future<void>>? onStop;
  final ValueChanged<String>? onVideoDeleted;

  @override
  ConsumerState<VideoPlaybackDeck> createState() => _VideoPlaybackDeckState();
}

class _VideoPlaybackDeckState extends ConsumerState<VideoPlaybackDeck>
    with WidgetsBindingObserver {
  late final VideoControllerWindow<_Playback> _window;
  late PublicVideosRepository _repository;
  StoreVideo? _activeVideo;
  _Playback? _active;
  bool _controllerError = false;
  bool _ready = false;
  bool _paused = false;
  bool _routeVisible = false;
  bool _commentsOpen = false;
  bool _foreground = true;
  int _selection = 0;
  final _watched = Stopwatch();
  Timer? _viewTimer;
  int _reportedMs = 0;
  static const _viewThreshold = Duration(seconds: 3);

  List<StoreVideo> get _videos => widget.videos;
  bool get _canPlay =>
      widget.index != null && (_routeVisible || _commentsOpen) && _foreground && !_paused;

  @override
  void initState() {
    super.initState();
    _repository = ref.read(publicVideosRepositoryProvider);
    final binding = WidgetsBinding.instance;
    _foreground =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
    _window = VideoControllerWindow(
      length: _videos.length,
      create: (index) => _Playback(_videos[index].videoUrl),
      dispose: (playback) => playback.dispose(),
    );
    _changePage();
  }

  @override
  void didUpdateWidget(VideoPlaybackDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    final resized = oldWidget.videos.length != _videos.length;
    final previous = oldWidget.videos;
    final replaced = previous.length > _videos.length ||
        previous.indexed.any((entry) => entry.$2.id != _videos[entry.$1].id);
    if (replaced) _window.clear().ignore();
    if (resized) _window.resize(_videos.length).ignore();
    final index = widget.index;
    if (replaced || index != oldWidget.index) {
      _changePage();
    } else if (resized && index != null) {
      // A newly appended video may now be the next one to preload.
      if (_active == null) {
        _prepare(index);
      } else {
        _window.select(index).ignore();
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = ModalRoute.isCurrentOf(context) ?? true;
    if (visible == _routeVisible) return;
    _routeVisible = visible;
    if (!visible && !_commentsOpen) _flushView();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncPlayback();
    });
  }

  Future<String?> _openComments(BuildContext context, StoreVideo video) async {
    _commentsOpen = true;
    try {
      return await showVideoComments(context, video);
    } finally {
      _commentsOpen = false;
      if (mounted) {
        _routeVisible = ModalRoute.of(this.context)?.isCurrent ?? true;
        if (!_routeVisible) _flushView();
        _syncPlayback();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) _flushView();
    _syncPlayback();
  }

  Future<void> _prepare(int index, {bool reload = false}) async {
    final selection = ++_selection;
    try {
      await _window.select(index, reload: reload);
    } catch (_) {
      if (mounted && selection == _selection) {
        setState(() => _controllerError = true);
      }
      return;
    }
    if (!mounted || selection != _selection) return;
    final active = _window[index]!;
    setState(() => _active = active);
    final player = active.controller;
    try {
      await active.ready;
    } catch (_) {
      return; // The page shows the error and a retry action.
    }
    if (!mounted || selection != _selection || player == null) return;
    _ready = true;
    player.addListener(_trackPlayback);
    _syncPlayback();
  }

  void _changePage() {
    ++_selection;
    _stopActive();
    _paused = false;
    _controllerError = false;
    _watched.reset();
    _reportedMs = 0;
    final index = widget.index;
    _activeVideo = index == null ? null : _videos[index];
    if (index == null) {
      _window.clear().ignore();
    } else {
      _prepare(index);
    }
  }

  Future<void> _stopActive() {
    _flushView();
    final player = _active?.controller;
    Future<void> stopped = Future.value();
    if (_ready && player != null) {
      player.removeListener(_trackPlayback);
      stopped = player.pause().then<void>((_) {}, onError: (Object _) {});
      widget.onStop?.call(stopped);
    }
    _ready = false;
    _active = null;
    return stopped;
  }

  Future<void> _deleteVideo(StoreVideo video) async {
    final deleted = await ref.read(deleteVideoAsAdminProvider)(video, () async {
      if (!mounted || _activeVideo?.id != video.id) return;
      ++_selection;
      await _stopActive();
    });
    if (mounted && deleted) widget.onVideoDeleted?.call(video.id);
  }

  Future<void> _syncPlayback() async {
    final player = _active?.controller;
    if (!_ready || player == null) return;
    try {
      if (!_canPlay) {
        await player.pause();
        return;
      }
      final beforePlay = widget.beforePlay;
      if (beforePlay != null) await beforePlay();
      if (!mounted || !_canPlay || player != _active?.controller) return;
      final muted = ref.read(videoMutedProvider);
      await player.setVolume(muted ? 0 : 1);
      if (mounted &&
          _canPlay &&
          _ready &&
          player == _active?.controller &&
          muted == ref.read(videoMutedProvider) &&
          !player.value.isPlaying) {
        await player.play();
      }
      if (mounted && player == _active?.controller) _trackPlayback();
    } catch (_) {
      // A page can be left while a platform playback command is pending.
    }
  }

  void _trackPlayback() {
    final value = _active?.controller?.value;
    if (!_canPlay ||
        value == null ||
        !value.isPlaying ||
        value.isBuffering ||
        value.hasError) {
      _watched.stop();
      _viewTimer?.cancel();
      _viewTimer = null;
      return;
    }
    _watched.start();
    if (_reportedMs != 0 || _viewTimer != null) return;
    final remaining = _viewThreshold - _watched.elapsed;
    _viewTimer = Timer(remaining, () {
      _viewTimer = null;
      _sendView();
    });
  }

  void _flushView() {
    _watched.stop();
    _viewTimer?.cancel();
    _viewTimer = null;
    _sendView();
  }

  void _sendView() {
    final watchedMs = _watched.elapsedMilliseconds.clamp(0, 2147483647);
    if (watchedMs <= _reportedMs) return;
    _reportedMs = watchedMs;
    final video = _activeVideo;
    if (video != null) {
      _repository.view(video.id, watchedMs: watchedMs).ignore();
    }
  }

  void _retry() {
    _stopActive();
    setState(() {
      _paused = false;
      _controllerError = false;
    });
    _prepare(widget.index!, reload: true);
  }

  void _togglePlayback() {
    if (!_ready) return;
    setState(() => _paused = !_paused);
    if (_paused) _trackPlayback();
    _syncPlayback();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopActive();
    _window.close().ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _repository = ref.watch(publicVideosRepositoryProvider);
    ref.listen(videoMutedProvider, (_, _) => _syncPlayback());
    return widget.builder(context, (index) {
      final video = _videos[index];
      if (index != widget.index) return AppNetworkImage(url: video.posterUrl);
      return VideoPlaybackPage(
        key: ValueKey(video.id),
        video: video,
        controller: _active?.controller,
        ready: _active?.ready,
        controllerError: _controllerError,
        paused: _paused,
        onTap: _togglePlayback,
        onRetry: _retry,
        openComments: _openComments,
        onDelete: () => _deleteVideo(video),
      );
    });
  }
}

class VideoPlaybackPage extends ConsumerStatefulWidget {
  const VideoPlaybackPage({
    super.key,
    required this.video,
    required this.controller,
    required this.ready,
    required this.controllerError,
    required this.paused,
    required this.onTap,
    required this.onRetry,
    this.openComments,
    this.onDelete,
  });

  final StoreVideo video;
  final VideoPlayerController? controller;
  final Future<void>? ready;
  final bool controllerError;
  final bool paused;
  final VoidCallback onTap;
  final VoidCallback onRetry;
  final Future<String?> Function(BuildContext, StoreVideo)? openComments;
  final Future<void> Function()? onDelete;

  @override
  ConsumerState<VideoPlaybackPage> createState() => _VideoPlaybackPageState();
}

class _VideoSurface extends StatelessWidget {
  const _VideoSurface({
    required this.poster,
    required this.controller,
    required this.ready,
    required this.controllerError,
    required this.paused,
    required this.onTap,
    required this.onDoubleTapDown,
    required this.onDoubleTap,
    required this.onRetry,
  });

  final String? poster;
  final VideoPlayerController? controller;
  final Future<void>? ready;
  final bool controllerError;
  final bool paused;
  final VoidCallback onTap;
  final GestureTapDownCallback onDoubleTapDown;
  final VoidCallback onDoubleTap;
  final VoidCallback onRetry;

  Widget _error() => Center(
    child: FilledButton.icon(
      onPressed: onRetry,
      icon: const Icon(Icons.refresh_rounded),
      label: const Text('Reintentar video'),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final player = controller;
    return FutureBuilder<void>(
      key: ObjectKey(ready),
      future: ready,
      builder: (context, snapshot) {
        if (controllerError || snapshot.hasError) {
          return Stack(
            fit: StackFit.expand,
            children: [
              AppNetworkImage(url: poster),
              _error(),
            ],
          );
        }
        if (snapshot.connectionState != ConnectionState.done ||
            player == null) {
          return Stack(
            fit: StackFit.expand,
            children: [
              AppNetworkImage(url: poster),
              const Center(child: CircularProgressIndicator()),
            ],
          );
        }
        return ValueListenableBuilder(
          valueListenable: player,
          child: VideoPlayer(player),
          builder: (context, value, child) {
            if (value.hasError) return _error();
            return Semantics(
              button: true,
              label: paused ? 'Reproducir' : 'Pausar',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                onDoubleTapDown: onDoubleTapDown,
                onDoubleTap: onDoubleTap,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FittedBox(
                      fit: value.aspectRatio <= 1
                          ? BoxFit.cover
                          : BoxFit.contain,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: value.size.width,
                        height: value.size.height,
                        child: child,
                      ),
                    ),
                    if (paused)
                      const Center(
                        child: CircleAvatar(
                          backgroundColor: AppColors.scrim,
                          foregroundColor: AppColors.textInverse,
                          radius: AppSpacing.xl,
                          child: Icon(Icons.play_arrow_rounded),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

enum _VideoOption { report, block, delete }

class _VideoPlaybackPageState extends ConsumerState<VideoPlaybackPage> {
  bool _prompting = false;
  bool _sharing = false;
  bool _showingComments = false;
  Offset? _doubleTapPosition;
  Offset? _flowerPosition;
  int _flowerRevision = 0;

  StoreVideo get _video => widget.video;
  VideoLike get _initialLike =>
      (liked: _video.liked, likesCount: _video.likesCount);

  void _notice(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _changeLike({bool onlyLike = false}) async {
    final id = _video.id;
    final current = ref.read(videoLikesProvider)[id];
    if (_prompting || current?.pending == true) return;
    if (onlyLike && isLoggedIn(ref) && (current?.value ?? _initialLike).liked) return;
    setState(() => _prompting = true);
    try {
      final hadSession = isLoggedIn(ref);
      final signedIn = await requireLogin(
        context,
        ref,
        reason: 'Inicia sesión para dar me gusta a este video.',
      );
      if (!mounted || !signedIn) return;
      final session = ref.read(sessionScopeProvider);
      final repository = ref.read(publicVideosRepositoryProvider);
      final updates = ref.read(videoLikesProvider.notifier);
      final cached = updates.state[id];
      if (cached?.pending == true) return;
      var previous = cached?.value ?? _initialLike;
      if (!hadSession && cached == null) {
        final updated = await repository.detail(id);
        if (!mounted || ref.read(sessionScopeProvider) != session) return;
        final latest = updates.state[id];
        if (latest?.pending == true) return;
        previous = (liked: updated.liked, likesCount: updated.likesCount);
        previous = latest?.value ?? previous;
      }
      if (onlyLike && previous.liked) {
        updates.state = {...updates.state, id: (value: previous, pending: false)};
        return;
      }
      final liked = onlyLike || !previous.liked;
      final next = (
        liked: liked,
        likesCount: (previous.likesCount + (liked ? 1 : -1)).clamp(
          0,
          2147483647,
        ),
      );
      updates.state = {...updates.state, id: (value: next, pending: true)};
      HapticFeedback.lightImpact();
      try {
        final result = await repository.setLike(id, liked);
        if (updates.mounted) {
          updates.state = {
            ...updates.state,
            id: (value: result, pending: false),
          };
        }
      } catch (_) {
        if (updates.mounted) {
          updates.state = {
            ...updates.state,
            id: (value: previous, pending: false),
          };
        }
        rethrow;
      }
    } catch (error) {
      if (mounted) _notice(videoErrorMessage(error));
    } finally {
      if (mounted) setState(() => _prompting = false);
    }
  }

  void _doubleTap() {
    setState(() {
      _flowerPosition = _doubleTapPosition;
      _flowerRevision++;
    });
    unawaited(_changeLike(onlyLike: true));
  }

  Future<void> _share(BuildContext buttonContext) async {
    if (_sharing) return;
    final box = buttonContext.findRenderObject();
    final origin = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    setState(() => _sharing = true);
    try {
      final config = ref.read(shareConfigProvider).value;
      final link = videoShareUrl(config, _video.id);
      ref.read(publicVideosRepositoryProvider).share(_video.id).ignore();
      await SharePlus.instance.share(
        ShareParams(text: link, sharePositionOrigin: origin),
      );
    } catch (_) {
      if (mounted) _notice('No se pudo abrir la hoja para compartir.');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _comments() async {
    if (_showingComments) return;
    _showingComments = true;
    try {
      final location = await (widget.openComments ?? showVideoComments)(context, _video);
      if (location != null && mounted) await context.push<void>(location);
    } finally {
      _showingComments = false;
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _VideoSurface(
        poster: _video.posterUrl,
        controller: widget.controller,
        ready: widget.ready,
        controllerError: widget.controllerError,
        paused: widget.paused,
        onTap: widget.onTap,
        onDoubleTapDown: (details) => _doubleTapPosition = details.localPosition,
        onDoubleTap: _doubleTap,
        onRetry: widget.onRetry,
      ),
      if (_flowerPosition case final position?)
        Positioned(
          left: position.dx - 32,
          top: position.dy - 32,
          child: IgnorePointer(
            child: _TapCantuta(
              key: ValueKey(_flowerRevision),
              onEnd: () => setState(() => _flowerPosition = null),
            ),
          ),
        ),
      Align(alignment: Alignment.bottomCenter, child: _overlay(context)),
    ],
  );

  bool _deleting = false;

  Future<void> _delete() async {
    final delete = widget.onDelete;
    final auth = ref.read(authProvider);
    if (_deleting || delete == null || auth is! AuthAuthenticated || !auth.isAdmin) return;
    setState(() => _deleting = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Eliminar video'),
          content: const Text('Este video se eliminará definitivamente.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Eliminar'),
            ),
          ],
        ),
      );
      if (confirmed == true && mounted) await delete();
    } catch (error) {
      if (mounted) _notice(apiErrorText(error));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _moderate(_VideoOption option) async {
    switch (option) {
      case _VideoOption.delete:
        await _delete();
      case _VideoOption.report:
        await showReportSheet(
          context, ref, entityType: SupportEntityType.video, relatedEntityId: _video.id,
        );
      case _VideoOption.block:
        final name = _video.author.name;
        final blocked = await changeUserBlock(
          context, ref, userId: _video.author.userId!, block: true,
        );
        if (blocked && mounted) _notice('Bloqueaste a $name.');
    }
  }

  Widget _overlay(BuildContext context) {
    final text = Theme.of(context).textTheme;
    ref.watch(shareConfigProvider);
    final update = ref.watch(
      videoLikesProvider.select((likes) => likes[_video.id]),
    );
    final like = update?.value ?? _initialLike;
    final commentsCount = ref.watch(videoCommentCountsProvider.select((counts) => counts[_video.id])) ?? _video.commentsCount;
    final authorId = _video.author.userId;
    final viewerId = ref.watch(sessionScopeProvider);
    final auth = ref.watch(authProvider);
    final canDelete = auth is AuthAuthenticated && auth.isAdmin && widget.onDelete != null;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.scrim,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    VideoAuthorHeader(video: _video),
                    if (_video.business case final business?)
                      Text(
                        business.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelMedium?.copyWith(
                          color: AppColors.textInverseMuted,
                        ),
                      ),
                    if (_video.caption case final caption?
                        when caption.isNotEmpty)
                      Text(
                        caption,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.textInverse,
                        ),
                      ),
                    if (_video.product case final product?)
                      _VideoProductCard(product: product),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.sm,
            children: [
              _VideoAction(
                label: like.liked ? 'Quitar me gusta' : 'Me gusta',
                count: like.likesCount,
                icon: like.liked
                    ? const LiveLikeFlower(size: 28)
                    : Stack(
                        children: [
                          // La silueta es una imagen y no admite sombras.
                          ImageFiltered(
                            imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                            child: const LiveLikeIcon(size: 28, color: AppColors.scrim),
                          ),
                          const LiveLikeIcon(size: 28),
                        ],
                      ),
                onPressed: _prompting || update?.pending == true
                    ? null
                    : _changeLike,
              ),
              _VideoAction(
                label: 'Comentarios',
                count: commentsCount,
                icon: const Icon(Icons.chat_bubble_outline, shadows: _onVideoShadows),
                onPressed: _comments,
              ),
              Builder(
                builder: (buttonContext) => _VideoAction(
                  label: 'Compartir',
                  icon: const Icon(Icons.share_outlined, shadows: _onVideoShadows),
                  onPressed: _sharing ? null : () => _share(buttonContext),
                ),
              ),
              PopupMenuButton<_VideoOption>(
                tooltip: 'Más opciones',
                enabled: !_deleting,
                iconSize: 28,
                icon: const Icon(Icons.more_horiz, color: AppColors.textInverse, shadows: _onVideoShadows),
                onSelected: _moderate,
                itemBuilder: (_) => [
                  const PopupMenuItem(value: _VideoOption.report, child: Text('Reportar')),
                  if (canDelete)
                    const PopupMenuItem(value: _VideoOption.delete, child: Text('Eliminar video')),
                  if (authorId != null && authorId.isNotEmpty && !_video.isOwner && authorId != viewerId)
                    const PopupMenuItem(value: _VideoOption.block, child: Text('Bloquear usuario')),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TapCantuta extends StatelessWidget {
  const _TapCantuta({super.key, required this.onEnd});

  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      // Más larga que los tokens: tiene que alcanzar a verse sobre el video.
      duration: const Duration(milliseconds: 650),
      onEnd: onEnd,
      child: const LiveLikeFlower(size: 64),
      builder: (_, progress, flower) => Opacity(
        opacity: progress < 0.15 ? progress / 0.15 : progress < 0.55 ? 1 : (1 - progress) / 0.45,
        child: reduced ? flower : Transform.scale(
          scale: 0.95 + 0.1 * AppMotion.easeOut.transform(progress),
          child: flower,
        ),
      ),
    );
  }
}

class VideoAuthorHeader extends StatelessWidget {
  const VideoAuthorHeader({super.key, required this.video});

  final StoreVideo video;

  @override
  Widget build(BuildContext context) {
    final author = video.author;
    final seller = video.seller;
    final official = video.authorType == VideoAuthorType.admin;
    final text = Theme.of(context).textTheme;
    final location = switch (video.authorType) {
      VideoAuthorType.seller when seller != null && seller.id.isNotEmpty =>
        '/store-profile/${Uri.encodeComponent(seller.id)}',
      VideoAuthorType.buyer when author.userId?.isNotEmpty == true =>
        videoAuthorLocation(author.userId!),
      _ => null,
    };
    final identity = Row(
      spacing: AppSpacing.sm,
      children: [
        ClipOval(
          child: official
              ? Image.asset(
                  'assets/branding/app_icon.png',
                  width: 32,
                  height: 32,
                  fit: BoxFit.cover,
                )
              : AppNetworkImage(
                  url: author.avatarUrl,
                  width: 32,
                  height: 32,
                  iconSize: 18,
                ),
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!official)
                Text(
                  author.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(color: AppColors.textInverse),
                ),
              if (video.authorType == VideoAuthorType.buyer)
                Text(
                  'Comprador',
                  style: text.labelMedium?.copyWith(color: AppColors.textInverseMuted),
                ),
              if (official)
                Row(
                  spacing: AppSpacing.xs,
                  children: [
                    const Icon(Icons.verified, size: 18, color: AppColors.primaryOnDark),
                    Flexible(
                      child: Text(
                        'Jast oficial',
                        style: text.titleSmall?.copyWith(
                          color: AppColors.primaryOnDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
    return Row(
      spacing: AppSpacing.sm,
      children: [
        Expanded(
          child: location == null ? identity : JotaPressable(
            onTap: () => context.push<void>(location),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
              child: identity,
            ),
          ),
        ),
        if (!video.isOwner && video.authorType == VideoAuthorType.seller && seller != null)
          FollowButton(
            sellerId: seller.id,
            compact: true,
            onDark: true,
            initialStatus: FollowStatusDto(seller.isFollowing, null),
          ),
        if (!video.isOwner && video.authorType == VideoAuthorType.buyer && author.userId?.isNotEmpty == true)
          PersonFollowButton(
            userId: author.userId!,
            compact: true,
            onDark: true,
            initialStatus: FollowStatusDto(author.isFollowing, null),
          ),
      ],
    );
  }
}

class _VideoProductCard extends StatelessWidget {
  const _VideoProductCard({required this.product});

  final VideoProduct product;

  @override
  Widget build(BuildContext context) => JotaPressable(
    onTap: () => context.push('/product/${Uri.encodeComponent(product.id)}'),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: Row(
          spacing: AppSpacing.sm,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.normal),
              child: AppNetworkImage(
                url: product.imageUrl,
                width: 48,
                height: 48,
                iconSize: 20,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.title,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(formatBs(product.price), style: AppTypography.priceSm),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    ),
  );
}

class _VideoButton extends StatelessWidget {
  const _VideoButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final Widget icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    icon: icon,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: AppColors.scrim,
      foregroundColor: AppColors.textInverse,
      disabledForegroundColor: AppColors.textInverseMuted,
      minimumSize: const Size(48, 48),
    ),
  );
}

// Sin fondo detrás: la sombra los separa de un video claro.
const _onVideoShadows = [
  Shadow(color: AppColors.scrim, blurRadius: 4),
  Shadow(color: AppColors.scrim, blurRadius: 8),
];

/// Acción lateral de un video, con su número pegado debajo del ícono.
class _VideoAction extends StatelessWidget {
  const _VideoAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.count,
  });

  final String label;
  final Widget icon;
  final int? count;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    iconSize: 28,
    icon: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        if (count case final count?)
          Text(
            '$count',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.textInverse,
              shadows: _onVideoShadows,
            ),
          ),
      ],
    ),
    onPressed: onPressed,
    style: IconButton.styleFrom(
      foregroundColor: AppColors.textInverse,
      disabledForegroundColor: AppColors.textInverseMuted,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.all(AppSpacing.xs),
    ),
  );
}
