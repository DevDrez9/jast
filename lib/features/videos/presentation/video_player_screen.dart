import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../../../core/auth/require_login.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/network/dto/live_programming.dart';
import '../../../core/providers/share_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/jota_pressable.dart';
import '../../../core/widgets/report_sheet.dart';
import '../../lives/presentation/widgets/follow_button.dart';
import '../application/video_controller_window.dart';
import '../application/video_feedback.dart';
import '../application/videos_providers.dart';
import '../data/video_models.dart';
import '../data/videos_repository.dart';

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
  late final _pages = PageController(initialPage: _index);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final videos = widget.playlist.videos;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.liveBackdrop,
        body: VideoPlaybackDeck(
          videos: videos,
          index: _index,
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
                          icon: Icons.arrow_back_rounded,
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
      icon: muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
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
  });

  final List<StoreVideo> videos;
  final int? index;
  final Widget Function(BuildContext, Widget Function(int)) builder;
  final Future<void> Function()? beforePlay;
  final ValueChanged<Future<void>>? onStop;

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
  bool _foreground = true;
  int _selection = 0;
  final _watched = Stopwatch();
  Timer? _viewTimer;
  int _reportedMs = 0;
  static const _viewThreshold = Duration(seconds: 3);

  List<StoreVideo> get _videos => widget.videos;
  bool get _canPlay =>
      widget.index != null && _routeVisible && _foreground && !_paused;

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
    if (resized) _window.resize(_videos.length).ignore();
    final index = widget.index;
    if (index != oldWidget.index) {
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
    if (!visible) _flushView();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncPlayback();
    });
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

  void _stopActive() {
    _flushView();
    final player = _active?.controller;
    if (_ready && player != null) {
      player.removeListener(_trackPlayback);
      final stopped = player.pause().then<void>((_) {}, onError: (Object _) {});
      widget.onStop?.call(stopped);
    }
    _ready = false;
    _active = null;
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
        video: video,
        controller: _active?.controller,
        ready: _active?.ready,
        controllerError: _controllerError,
        paused: _paused,
        onTap: _togglePlayback,
        onRetry: _retry,
      );
    });
  }
}

class VideoPlaybackPage extends StatelessWidget {
  const VideoPlaybackPage({
    super.key,
    required this.video,
    required this.controller,
    required this.ready,
    required this.controllerError,
    required this.paused,
    required this.onTap,
    required this.onRetry,
  });

  final StoreVideo video;
  final VideoPlayerController? controller;
  final Future<void>? ready;
  final bool controllerError;
  final bool paused;
  final VoidCallback onTap;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _VideoSurface(
        poster: video.posterUrl,
        controller: controller,
        ready: ready,
        controllerError: controllerError,
        paused: paused,
        onTap: onTap,
        onRetry: onRetry,
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: _VideoOverlay(key: ValueKey(video.id), video: video),
      ),
    ],
  );
}

class _VideoSurface extends StatelessWidget {
  const _VideoSurface({
    required this.poster,
    required this.controller,
    required this.ready,
    required this.controllerError,
    required this.paused,
    required this.onTap,
    required this.onRetry,
  });

  final String? poster;
  final VideoPlayerController? controller;
  final Future<void>? ready;
  final bool controllerError;
  final bool paused;
  final VoidCallback onTap;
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

class _VideoOverlay extends ConsumerStatefulWidget {
  const _VideoOverlay({super.key, required this.video});

  final StoreVideo video;

  @override
  ConsumerState<_VideoOverlay> createState() => _VideoOverlayState();
}

class _VideoOverlayState extends ConsumerState<_VideoOverlay> {
  bool _prompting = false;
  bool _sharing = false;

  StoreVideo get _video => widget.video;
  VideoLike get _initialLike =>
      (liked: _video.liked, likesCount: _video.likesCount);

  void _notice(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleLike() async {
    final id = _video.id;
    if (_prompting || ref.read(videoLikesProvider)[id]?.pending == true) return;
    setState(() => _prompting = true);
    try {
      final hadSession = isLoggedIn(ref);
      final signedIn = await requireLogin(
        context,
        ref,
        reason: 'Inicia sesión para dar me gusta a este video.',
      );
      if (!mounted || !signedIn) return;
      final repository = ref.read(publicVideosRepositoryProvider);
      final updates = ref.read(videoLikesProvider.notifier);
      final cached = updates.state[id];
      if (cached?.pending == true) return;
      var previous = cached?.value ?? _initialLike;
      if (!hadSession && cached == null) {
        final updated = await repository.detail(id);
        if (!mounted) return;
        previous = (liked: updated.liked, likesCount: updated.likesCount);
      }
      final liked = !previous.liked;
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

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    ref.watch(shareConfigProvider);
    final update = ref.watch(
      videoLikesProvider.select((likes) => likes[_video.id]),
    );
    final like = update?.value ?? _initialLike;
    final seller = _video.seller;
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
                    Row(
                      spacing: AppSpacing.sm,
                      children: [
                        ClipOval(
                          child: AppNetworkImage(
                            url: seller.logoUrl,
                            width: 32,
                            height: 32,
                            iconSize: 18,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            seller.storeName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall?.copyWith(
                              color: AppColors.textInverse,
                            ),
                          ),
                        ),
                        if (!_video.isOwner)
                          FollowButton(
                            sellerId: seller.id,
                            compact: true,
                            onDark: true,
                            initialStatus: FollowStatusDto(
                              seller.isFollowing,
                              null,
                            ),
                          ),
                      ],
                    ),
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
              _VideoButton(
                label: like.liked ? 'Quitar me gusta' : 'Me gusta',
                icon: like.liked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                selected: like.liked,
                onPressed: _prompting || update?.pending == true
                    ? null
                    : _toggleLike,
              ),
              Text(
                '${like.likesCount}',
                style: text.labelSmall?.copyWith(
                  color: AppColors.textInverse,
                  shadows: const [
                    Shadow(color: AppColors.scrim, blurRadius: 4),
                  ],
                ),
              ),
              Builder(
                builder: (buttonContext) => _VideoButton(
                  label: 'Compartir',
                  icon: Icons.share_outlined,
                  onPressed: _sharing ? null : () => _share(buttonContext),
                ),
              ),
              _VideoButton(
                label: 'Reportar',
                icon: Icons.flag_outlined,
                onPressed: () => showReportSheet(
                  context,
                  ref,
                  entityType: SupportEntityType.video,
                  relatedEntityId: _video.id,
                ),
              ),
            ],
          ),
        ],
      ),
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
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    icon: Icon(icon),
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: AppColors.scrim,
      foregroundColor: selected
          ? AppColors.primaryOnDark
          : AppColors.textInverse,
      disabledForegroundColor: AppColors.textInverseMuted,
      minimumSize: const Size(48, 48),
    ),
  );
}
