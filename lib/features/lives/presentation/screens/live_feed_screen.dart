import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../cart_checkout/presentation/screens/checkout_screen.dart';
import '../../application/live_discovery.dart';
import '../../application/live_viewer_prefs.dart';
import '../../application/lives_providers.dart';
import '../widgets/live_discovery_widgets.dart';
import '../widgets/live_glass.dart';
import '../widgets/live_room_header.dart';
import '../widgets/live_immersive.dart';
import 'live_buyer_room.dart';

class LiveFeedScreen extends ConsumerStatefulWidget {
  const LiveFeedScreen({super.key, this.initialId});
  final String? initialId;

  @override
  ConsumerState<LiveFeedScreen> createState() => _LiveFeedEntryState();
}

class _LiveFeedEntryState extends ConsumerState<LiveFeedScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(liveViewerPrefsProvider);
    final id = widget.initialId;
    if (id == null) return;
    final detail = liveDetailProvider(id);
    if (ref.read(detail).asData?.value.status == 'SCHEDULED') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(detail);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.initialId;
    if (id == null) return const _LiveRoomFeed();
    final detail = liveDetailProvider(id);
    return ref
        .watch(detail)
        .when(
          loading: () => const Scaffold(
            backgroundColor: AppColors.liveBackdrop,
            body: Center(child: liveRowsSkeleton),
          ),
          error: (error, _) => Scaffold(
            appBar: AppBar(),
            body: ErrorState.fromError(
              error,
              onRetry: () => ref.invalidate(detail),
            ),
          ),
          data: (live) =>
              live.status != 'SCHEDULED' && live.status != 'CANCELLED'
              ? _LiveRoomFeed(key: ValueKey(id), initialLive: live)
              : Scaffold(
                  appBar: AppBar(title: const Text('Live')),
                  body: ListView(
                    children: [
                      LiveListingTile(live: live, open: false),
                      if (live.description case final description?)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.margin),
                          child: Text(description),
                        ),
                      if (live.status == 'SCHEDULED')
                        TextButton(
                          onPressed: () => ref.invalidate(detail),
                          child: const Text('Actualizar estado'),
                        ),
                    ],
                  ),
                ),
        );
  }
}

class _LiveRoomFeed extends ConsumerStatefulWidget {
  const _LiveRoomFeed({super.key, this.initialLive});
  final LiveDto? initialLive;

  @override
  ConsumerState<_LiveRoomFeed> createState() => _LiveFeedScreenState();
}

class _LiveFeedScreenState extends ConsumerState<_LiveRoomFeed> {
  final _display = LiveImmersive();
  static bool _hintShown = false;
  static const _dwellThreshold = Duration(milliseconds: 3001);
  static const _fallbackReason = 'En vivo ahora';
  final _pages = PageController(keepPage: false);
  final _recommendations = LiveRecommendationEvents();
  String? _visibleId;
  Timer? _dwell;
  Offset? _pointerStart;
  double _horizontalDrag = 0;
  bool _following = false;
  int _current = 0;
  bool _checkout = false;
  bool _checkoutCovered = false;
  bool _showHint = false;
  Timer? _hintTimer;
  Timer? _feedRefresh;

  Future<void> _mode(bool immersive) => _display.set(immersive);

  @override
  void initState() {
    super.initState();
    unawaited(_mode(true));
    _feedRefresh = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_following ||
          _checkout ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          ModalRoute.of(context)?.isCurrent == false ||
          !TickerMode.getNotifier(context).value) {
        return;
      }
      if (!ref.read(livesFeedProvider).isLoading) {
        ref.invalidate(livesFeedProvider);
      }
    });
  }

  void _select(bool following) {
    if (_following == following) return;
    _dwell?.cancel();
    _visibleId = null;
    setState(() {
      _following = following;
      _current = 0;
      _showHint = false;
    });
  }

  void _trackVisible(LiveDto? live) {
    if (live?.id == _visibleId) return;
    _visibleId = live?.id;
    _dwell?.cancel();
    if (live == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _visibleId != live.id) return;
      _recommendations.record(
        ref,
        live,
        'impression',
        fallbackReason: _fallbackReason,
      );
      _dwell = Timer(_dwellThreshold, () {
        if (mounted &&
            _visibleId == live.id &&
            ModalRoute.isCurrentOf(context) != false) {
          _recommendations.record(
            ref,
            live,
            'click',
            fallbackReason: _fallbackReason,
          );
        }
      });
    });
  }

  void _startHint(int roomCount) {
    if (_hintShown || roomCount < 2) return;
    _hintShown = true;
    _showHint = true;
    _hintTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showHint = false);
    });
  }

  void _exit() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  Future<void> _checkoutWith(BuyNowRequest request) async {
    if (_checkout) return;
    setState(() => _checkout = true);
    await _mode(false);
    if (!mounted) return;
    try {
      await context.push<void>('/checkout', extra: request);
    } finally {
      // El QR y el comprobante reemplazan la ruta anterior. El live recupera
      // la orientación solo cuando vuelve a ser la ruta visible.
      if (mounted && ModalRoute.of(context)?.isCurrent == true) _resume();
    }
  }

  void _resume() {
    if (!mounted || !_checkout || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    setState(() {
      _checkout = false;
      _checkoutCovered = false;
    });
    unawaited(_mode(true));
  }

  Future<T?> _inPortrait<T>(Future<T> Function() action) async {
    await _mode(false);
    if (!mounted) return null;
    try {
      return await action();
    } finally {
      if (mounted && !_checkout) unawaited(_mode(true));
    }
  }

  @override
  void dispose() {
    _dwell?.cancel();
    _hintTimer?.cancel();
    _feedRefresh?.cancel();
    _pages.dispose();
    unawaited(_mode(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentRoute = ModalRoute.isCurrentOf(context) ?? true;
    if (_checkout && !currentRoute) _checkoutCovered = true;
    if (_checkout && _checkoutCovered && currentRoute) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _resume());
    }
    final signedIn = ref.watch(authProvider) is AuthAuthenticated;
    // Mantiene ambas consultas observadas durante toda la sesión de pantalla.
    final forYou = ref.watch(livesFeedProvider);
    final following = signedIn ? ref.watch(followingLivesProvider) : null;
    final feed = _following ? following : forYou;
    final initial = _following ? null : widget.initialLive;
    final items = (feed?.value ?? const <LiveDto>[])
        .where((live) => live.status == 'LIVE')
        .toList();
    final rooms = [
      if (initial != null)
        items.where((live) => live.id == initial.id).firstOrNull ?? initial,
      ...items.where((live) => live.id != initial?.id),
    ];
    final index = _current < rooms.length ? _current : 0;
    if (index != _current) {
      _current = index;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pages.hasClients) _pages.jumpToPage(0);
      });
    }
    _startHint(rooms.length);
    if (index + 1 < rooms.length) {
      ref.watch(liveDetailProvider(rooms[index + 1].id));
    }

    final visible = !_following && currentRoute
        ? rooms.elementAtOrNull(index)
        : null;
    _trackVisible(visible?.status == 'LIVE' ? visible : null);
    final activeProvider = _following
        ? followingLivesProvider
        : livesFeedProvider;
    final hasForYou =
        widget.initialLive?.status == 'LIVE' ||
        forYou.asData?.value.any((live) => live.status == 'LIVE') == true;
    final hasFollowing =
        following?.asData?.value.any((live) => live.status == 'LIVE') == true;
    final other = _following ? forYou : following;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.liveBackdrop,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _horizontalDrag = 0,
        onHorizontalDragUpdate: (details) =>
            _horizontalDrag += details.delta.dx,
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          final direction = velocity.abs() > 500 ? velocity : _horizontalDrag;
          if (velocity.abs() > 500 || _horizontalDrag.abs() > 48) {
            _select(direction > 0);
          }
        },
        child: RefreshIndicator(
          onRefresh: () async {
            if (_following && !signedIn) return;
            try {
              await ref.refresh(activeProvider.future);
            } catch (_) {
              // El proveedor publica el error para la pantalla.
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (rooms.isNotEmpty)
                PageView.builder(
                  key: ValueKey(_following),
                  controller: _pages,
                  scrollDirection: Axis.vertical,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: rooms.length,
                  onPageChanged: (index) => setState(() {
                    _current = index;
                    _showHint = false;
                  }),
                  itemBuilder: (context, page) {
                    final entry = rooms[page];
                    if (page != index) {
                      return AppNetworkImage(url: entry.coverUrl);
                    }
                    return Listener(
                      key: ValueKey(entry.id),
                      onPointerDown: (event) => _pointerStart = event.position,
                      onPointerCancel: (_) => _pointerStart = null,
                      onPointerUp: (event) {
                        final start = _pointerStart;
                        _pointerStart = null;
                        if (start != null &&
                            (event.position - start).distance < AppSpacing.sm &&
                            _visibleId == entry.id) {
                          _recommendations.record(
                            ref,
                            entry,
                            'click',
                            fallbackReason: _fallbackReason,
                          );
                        }
                      },
                      child: LiveBuyerRoom(
                        id: entry.id,
                        preview: entry,
                        tabs: _tabs(),
                        showHint: _showHint,
                        exit: _exit,
                        checkout: _checkoutWith,
                        inPortrait: _inPortrait,
                        next: rooms.length < 2
                            ? null
                            : () {
                                final target = (index + 1) % rooms.length;
                                if (AppMotion.reduced(context) || target == 0) {
                                  _pages.jumpToPage(target);
                                } else {
                                  unawaited(
                                    _pages.animateToPage(
                                      target,
                                      duration: AppMotion.base,
                                      curve: AppMotion.easeOut,
                                    ),
                                  );
                                }
                              },
                      ),
                    );
                  },
                )
              else
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.margin,
                      LiveRoomHeader.height,
                      AppSpacing.margin,
                      0,
                    ),
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_following && !signedIn) ...[
                                  _stateText(
                                    'Inicia sesión para ver los lives de las tiendas que sigues',
                                  ),
                                  LiveButton('Iniciar sesión', () {
                                    final from = GoRouterState.of(
                                      context,
                                    ).uri.toString();
                                    // Navega en el mismo frame; la orientación se
                                    // ajusta en paralelo y se restaura al volver.
                                    unawaited(_mode(false));
                                    unawaited(
                                      context
                                          .push<void>(
                                            '/auth/login?from=${Uri.encodeComponent(from)}',
                                          )
                                          .whenComplete(() {
                                            if (mounted && !_checkout) {
                                              unawaited(_mode(true));
                                            }
                                          }),
                                    );
                                  }),
                                ] else if (feed?.isLoading == true) ...[
                                  const SkeletonPulse(
                                    child: SkeletonBox(width: 216, height: 112),
                                  ),
                                ] else if (feed?.hasError == true) ...[
                                  _stateText(apiErrorText(feed!.error!)),
                                  LiveButton(
                                    'Reintentar',
                                    () => ref.invalidate(activeProvider),
                                  ),
                                ] else if (_following &&
                                    (hasForYou || other?.hasError == true)) ...[
                                  _stateText(
                                    'Ninguna tienda que sigues está en vivo ahora',
                                  ),
                                  LiveButton(
                                    'Ver Para ti',
                                    () => _select(false),
                                  ),
                                ] else if (!_following &&
                                    (hasFollowing ||
                                        other?.hasError == true)) ...[
                                  _stateText('No hay lives en Para ti ahora'),
                                  LiveButton(
                                    'Ver Siguiendo',
                                    () => _select(true),
                                  ),
                                ] else if (other?.isLoading == true) ...[
                                  const SkeletonPulse(
                                    child: SkeletonBox(width: 216, height: 112),
                                  ),
                                ] else ...[
                                  _stateText('No hay lives en vivo ahora'),
                                  LiveButton('Salir', _exit, outlined: true),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (rooms.isEmpty)
                SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(width: 200, child: _tabs()),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stateText(String label) => Text(
    label,
    textAlign: TextAlign.center,
    style: Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(color: AppColors.textInverse),
  );

  Widget _tabs() => LiveGlass(
    key: const ValueKey('live-feed-tabs'),
    radius: AppRadius.full,
    blur: false,
    child: Row(
      children: [
        Expanded(child: _tab('Siguiendo', true)),
        Expanded(child: _tab('Para ti', false)),
      ],
    ),
  );

  Widget _tab(String label, bool following) {
    final selected = _following == following;
    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: () => _select(following),
        style: TextButton.styleFrom(
          foregroundColor: selected
              ? AppColors.textInverse
              : AppColors.textInverseMuted,
          minimumSize: const Size(0, LiveRoomHeader.height),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected
                    ? AppColors.textInverse
                    : AppColors.textInverse.withValues(alpha: 0),
                width: 2,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
          ),
        ),
      ),
    );
  }
}
