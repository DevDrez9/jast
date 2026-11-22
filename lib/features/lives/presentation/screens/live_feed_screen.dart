import 'dart:async';

import '../../../../core/widgets/error_state.dart';
import '../widgets/live_discovery_widgets.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../cart_checkout/presentation/screens/checkout_screen.dart';
import '../../application/lives_providers.dart';
import '../widgets/live_glass.dart';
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
    if (id == null) return const LiveDiscoveryScreen();
    final detail = liveDetailProvider(id);
    return ref.watch(detail).when(
      loading: () => const Scaffold(body: Center(child: liveRowsSkeleton)),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState.fromError(error, onRetry: () => ref.invalidate(detail)),
      ),
      data: (live) => live.status != 'SCHEDULED' && live.status != 'CANCELLED'
          ? _LiveRoomFeed(key: ValueKey(id), initialId: id)
          : Scaffold(
              appBar: AppBar(title: const Text('Live')),
              body: ListView(children: [
                LiveListingTile(live: live, open: false),
                if (live.description case final description?)
                  Padding(padding: const EdgeInsets.all(AppSpacing.margin), child: Text(description)),
                if (live.status == 'SCHEDULED')
                  TextButton(onPressed: () => ref.invalidate(detail), child: const Text('Actualizar estado')),
              ]),
            ),
    );
  }
}

class _LiveRoomFeed extends ConsumerStatefulWidget {
  const _LiveRoomFeed({super.key, required this.initialId});
  final String? initialId;

  @override
  ConsumerState<_LiveRoomFeed> createState() => _LiveFeedScreenState();
}

class _LiveFeedScreenState extends ConsumerState<_LiveRoomFeed> {
  final _display = LiveImmersive();
  static bool _hintShown = false;
  final _pages = PageController();
  List<({String id, LiveDto? cover})> _rooms = [];
  int _current = 0;

  bool _checkout = false;
  bool _checkoutCovered = false;
  bool _showHint = false;
  Timer? _hintTimer;

  Future<void> _mode(bool immersive) => _display.set(immersive);

  @override
  void initState() {
    super.initState();
    final id = widget.initialId;
    final cached = ref.read(livesFeedProvider).value;
    if (cached != null) _setRooms(cached);
    if (id != null && _rooms.isEmpty) _rooms = [(id: id, cover: null)];
    unawaited(_mode(true));
  }

  void _setRooms(List<LiveDto> lives) {
    final selected = _rooms.elementAtOrNull(_current)?.id ?? widget.initialId;
    final index = lives.indexWhere((live) => live.id == selected);
    final ordered = index > 0
        ? [...lives.skip(index), ...lives.take(index)]
        : lives;
    _rooms = [
      if (selected != null && index < 0) (id: selected, cover: null),
      for (final live in ordered) (id: live.id, cover: live),
    ];
    _current = 0;
  }

  void _startHint() {
    if (_hintShown || _rooms.length < 2) return;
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
    _hintTimer?.cancel();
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
    ref.listen(livesFeedProvider, (_, next) {
      final lives = next.asData?.value;
      if (lives == null || _rooms.length > 1) return;
      setState(() {
        _setRooms(lives);
        _startHint();
      });
    });
    final feed = ref.watch(livesFeedProvider);
    final loaded = feed.asData?.value;
    if (_rooms.isEmpty && loaded != null) _setRooms(loaded);
    _startHint();
    if (_current + 1 < _rooms.length) {
      ref.watch(liveDetailProvider(_rooms[_current + 1].id));
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.liveBackdrop,
      body: _rooms.isEmpty
          ? SafeArea(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (feed.isLoading)
                      const SkeletonPulse(
                        child: SkeletonBox(width: 216, height: 112),
                      ),
                    if (!feed.isLoading)
                      Text(
                        feed.hasError
                            ? 'No se pudieron cargar los lives'
                            : 'Por ahora no hay lives en vivo',
                        style: const TextStyle(color: AppColors.textInverse),
                      ),
                    if (feed.hasError)
                      LiveButton(
                        'Reintentar',
                        () => ref.invalidate(livesFeedProvider),
                      ),
                    LiveButton('Salir', _exit, outlined: true),
                  ],
                ),
              ),
            )
          : PageView.builder(
              controller: _pages,
              scrollDirection: Axis.vertical,
              itemCount: _rooms.length,
              onPageChanged: (index) => setState(() {
                _current = index;
                _showHint = false;
              }),
              itemBuilder: (context, index) {
                final entry = _rooms[index];
                if (index != _current) {
                  return AppNetworkImage(url: entry.cover?.coverUrl);
                }
                return LiveBuyerRoom(
                  key: ValueKey(entry.id),
                  id: entry.id,
                  preview: entry.cover,
                  showHint: _showHint,
                  exit: _exit,
                  checkout: _checkoutWith,
                  inPortrait: _inPortrait,
                  next: _rooms.length < 2
                      ? null
                      : () {
                          final target = (_current + 1) % _rooms.length;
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
                );
              },
            ),
    );
  }
}
