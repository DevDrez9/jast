import '../../../../core/config/app_features.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/dto/dto.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../application/live_viewer_prefs.dart';
import '../../domain/live_room_event.dart';
import '../../domain/live_room_state.dart';
import 'live_catalog_panel.dart';
import 'live_chat.dart';
import 'live_effects.dart';
import 'live_gifts_panel.dart';
import 'live_glass.dart';
import 'live_like_icon.dart';
import 'live_room_header.dart';
import 'live_top_likers.dart';

class LiveBuyerOverlay extends ConsumerStatefulWidget {
  const LiveBuyerOverlay({
    super.key,
    required this.live,
    required this.room,
    required this.text,
    required this.showHint,
    required this.likes,
    this.tapOrigins = const {},
    this.likesCount,
    required this.exit,
    required this.report,
    required this.reportLive,
    required this.share,
    required this.like,
    required this.send,
    required this.login,
    required this.coins,
    required this.message,
    required this.view,
    required this.buy,
    required this.consumeGift,
    this.tabs,
  });

  final Widget? tabs;
  final LiveDto live;
  final LiveRoomState room;
  final TextEditingController text;
  final bool showHint;
  final int likes;
  final Map<int, Offset> tapOrigins;
  final int? likesCount;
  final VoidCallback exit, report, reportLive, share, like, send, coins;
  final Future<bool> Function(String) login;
  final ValueChanged<String> message, consumeGift;
  final ValueChanged<LiveProductDto> view, buy;

  @override
  ConsumerState<LiveBuyerOverlay> createState() => _LiveBuyerOverlayState();
}

class _LiveBuyerOverlayState extends ConsumerState<LiveBuyerOverlay>
    with TickerProviderStateMixin {
  bool get _canBuy =>
      !widget.room.isOwner && widget.room.detail?.isOwner != true;

  static const _coachKey = 'buyer_live_gestures_seen';
  static bool _coachSeenWithoutStorage = false;
  static final _spring = SpringDescription.withDurationAndBounce(
    duration: AppMotion.base,
    bounce: 0,
  );

  late final AnimationController _comments, _panel;
  late bool _panelOpen, _commentsOpen, _catalog;
  bool _showCoach = false;
  Timer? _coachTimer;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(liveViewerPrefsProvider);
    _commentsOpen = prefs.commentsOpen;
    _panelOpen = prefs.panelOpen;
    _catalog = !AppFeatures.liveGiftsEnabled || prefs.catalog;
    _comments = AnimationController(vsync: this, value: _commentsOpen ? 1 : 0);
    _panel = AnimationController(vsync: this, value: _panelOpen ? 1 : 0);
    ref.listenManual(liveViewerPrefsProvider, (_, next) {
      final catalog = !AppFeatures.liveGiftsEnabled || next.catalog;
      // Los cambios locales ya tienen destino y conservan su animación.
      if (_commentsOpen == next.commentsOpen &&
          _panelOpen == next.panelOpen &&
          _catalog == catalog) {
        return;
      }
      setState(() {
        if (_commentsOpen != next.commentsOpen) {
          _commentsOpen = next.commentsOpen;
          _comments.value = _commentsOpen ? 1 : 0;
          if (!_commentsOpen) FocusScope.of(context).unfocus();
        }
        if (_panelOpen != next.panelOpen) {
          _panelOpen = next.panelOpen;
          _panel.value = _panelOpen ? 1 : 0;
        }
        _catalog = catalog;
      });
    });
    unawaited(_loadCoach());
  }

  Future<void> _loadCoach() async {
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
    } catch (_) {
      // Use the session flag if storage is unavailable.
    }
    if (!mounted ||
        _coachSeenWithoutStorage ||
        preferences?.getBool(_coachKey) == true) {
      return;
    }
    setState(() => _showCoach = true);
    _coachTimer = Timer(const Duration(seconds: 4), _dismissCoach);
    try {
      _coachSeenWithoutStorage =
          await preferences?.setBool(_coachKey, true) != true;
    } catch (_) {
      _coachSeenWithoutStorage = true;
    }
  }

  void _dismissCoach() {
    _coachTimer?.cancel();
    if (mounted) setState(() => _showCoach = false);
  }

  void _settle(
    AnimationController controller,
    bool open, [
    double velocity = 0,
  ]) {
    final isComments = controller == _comments;
    final changed = open != (isComments ? _commentsOpen : _panelOpen);
    setState(() {
      if (isComments) {
        _commentsOpen = open;
        if (!open) FocusScope.of(context).unfocus();
      } else {
        _panelOpen = open;
      }
    });
    if (changed) {
      final prefs = ref.read(liveViewerPrefsProvider.notifier);
      if (isComments) {
        prefs.setCommentsOpen(open);
      } else {
        prefs.setPanelOpen(open);
      }
    }
    final target = open ? 1.0 : 0.0;
    if (AppMotion.reduced(context) || controller.value == target) {
      controller.value = target;
    } else {
      controller.animateWith(
        SpringSimulation(
          _spring,
          controller.value,
          target,
          (target - controller.value) * velocity > 0 ? velocity : 0,
          snapToEnd: true,
        ),
      );
    }
  }

  Widget _sideDrag({
    required AnimationController controller,
    required bool open,
    required double distance,
    required double direction,
    required Widget child,
  }) {
    return GestureDetector(
      // Las listas hijas participan con su propio reconocedor vertical.
      // La zona de reapertura solo registra el eje horizontal.
      behavior: open ? HitTestBehavior.opaque : HitTestBehavior.translucent,
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: (_) => controller.stop(),
      onHorizontalDragUpdate: (details) {
        controller.value += details.delta.dx * direction / distance;
      },
      onHorizontalDragCancel: () {
        // Losing to a vertical drag needs no snap unless we interrupted one.
        if (!controller.isAnimating && controller.value != (open ? 1 : 0)) {
          _settle(controller, open);
        }
      },
      onHorizontalDragEnd: (details) {
        final speed = (details.primaryVelocity ?? 0) * direction;
        final passedThreshold = open
            ? controller.value <= .65
            : controller.value >= .35;
        final target = speed.abs() >= 700 ? speed > 0 : passedThreshold != open;
        _settle(controller, target, speed / distance);
      },
      child: child,
    );
  }

  void _selectPanelTab(bool catalog) {
    setState(() => _catalog = catalog);
    ref.read(liveViewerPrefsProvider.notifier).setCatalog(catalog);
  }

  void _openCatalog(bool canShowPanel) {
    if (canShowPanel) {
      _selectPanelTab(true);
      _settle(_panel, true);
      return;
    }
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      sheetAnimationStyle: AppMotion.reduced(context)
          ? AnimationStyle.noAnimation
          : AppMotion.sheetStyle,
      builder: (context) => SafeArea(
        child: LiveCatalogPanel(
          products: widget.room.catalog,
          view: (item) {
            Navigator.pop(context);
            widget.view(item);
          },
          buy: _canBuy
              ? (item) {
                  Navigator.pop(context);
                  widget.buy(item);
                }
              : null,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _coachTimer?.cancel();
    _comments.dispose();
    _panel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final keyboard = MediaQuery.viewInsetsOf(context).bottom;
      final wide = constraints.maxWidth >= 520;
      final canShowPanel = wide && keyboard == 0;
      final panelOpen = _panelOpen && canShowPanel;
      final bagOpensCatalog = canShowPanel && (!panelOpen || !_catalog);
      final panelWidth = (constraints.maxWidth - 2 * AppSpacing.sm) * .40;
      final leftWidth =
          constraints.maxWidth -
          2 * AppSpacing.sm -
          (panelOpen ? panelWidth + AppSpacing.sm : 0);
      final commentsWidth = leftWidth * .75;
      final systemInsets = MediaQuery.systemGestureInsetsOf(context);
      final leftSwipeInset = math.max(48.0, systemInsets.left + AppSpacing.xs);
      final rightSwipeInset = math.max(48.0, systemInsets.right + AppSpacing.xs);
      final room = widget.room;
      final featured = room.pinnedProduct;

      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            left: AppSpacing.sm,
            top: LiveRoomHeader.height,
            right: AppSpacing.sm + (panelOpen ? panelWidth + AppSpacing.sm : 0),
            bottom: keyboard
                .clamp(
                  0,
                  (constraints.maxHeight - 160).clamp(0, double.infinity),
                )
                .toDouble(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _LiveSideSlide(
                    progress: _comments,
                    direction: -1,
                    interactive: _commentsOpen,
                    child: LiveRoomStoreCard(live: widget.live),
                  ),
                ),
                if (keyboard == 0 &&
                    room.topLikersVisible &&
                    room.topLikers.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _LiveSideSlide(
                      progress: _comments,
                      direction: -1,
                      interactive: false,
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: AppSpacing.xs,
                          top: AppSpacing.xs,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: math.min(220, commentsWidth),
                          ),
                          child: LiveTopLikersCompact(room.topLikers),
                        ),
                      ),
                    ),
                  ),
                if (_showCoach && widget.showHint && keyboard == 0)
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.arrow_upward, size: 16),
                      SizedBox(width: AppSpacing.xs),
                      Text('Desliza para el siguiente'),
                    ],
                  ),
                Expanded(
                  child: keyboard > 0
                      ? const SizedBox.shrink()
                      : Align(
                          alignment: Alignment.bottomLeft,
                          child: SizedBox(
                            width: commentsWidth,
                            height: constraints.maxHeight * .45,
                            child: _LiveSideSlide(
                              progress: _comments,
                              direction: -1,
                              interactive: _commentsOpen,
                              child: _sideDrag(
                                controller: _comments,
                                open: true,
                                distance: commentsWidth,
                                direction: 1,
                                child: LiveComments(
                                  room.comments,
                                  pinned: room.pinnedComment,
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
                if (featured != null && keyboard == 0)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: _PinnedProduct(
                        key: ValueKey(featured.productId),
                        product: featured,
                        view: () => widget.view(featured),
                        buy: _canBuy ? () => widget.buy(featured) : null,
                      ),
                    ),
                  ),
                LiveRoomComposer(
                  key: const ValueKey('composer'),
                  commentsProgress: _comments,
                  text: widget.text,
                  room: room,
                  likesCount: widget.likesCount,
                  like: widget.like,
                  share: widget.share,
                  bagOpensCatalog: bagOpensCatalog,
                  openCatalog: () => _openCatalog(true),
                  toggleComments: () => _settle(_comments, !_commentsOpen),
                  commentsOpen: _commentsOpen,
                  send: widget.send,
                ),
              ],
            ),
          ),
          LiveEffects(
            gift: keyboard == 0 ? room.gifts.firstOrNull : null,
            consume: widget.consumeGift,
            likes: widget.likes,
            tapOrigins: widget.tapOrigins,
            panelWidth: panelOpen ? panelWidth : 0,
          ),
          if (canShowPanel)
            Positioned(
              key: const ValueKey('live-side-panel'),
              right: AppSpacing.sm,
              top: LiveRoomHeader.height,
              bottom: 0,
              width: panelWidth,
              child: _LiveSideSlide(
                progress: _panel,
                direction: 1,
                interactive: _panelOpen,
                child: _sideDrag(
                  controller: _panel,
                  open: true,
                  distance: panelWidth,
                  direction: -1,
                  child: LiveGlass(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _PanelTab(
                                'Catálogo',
                                _catalog,
                                () => _selectPanelTab(true),
                              ),
                            ),
                            if (AppFeatures.liveGiftsEnabled)
                              Expanded(
                                child: _PanelTab(
                                  'Regalos',
                                  !_catalog,
                                  () => _selectPanelTab(false),
                                ),
                              ),
                            LiveIcon(
                              Icons.close,
                              'Ocultar panel',
                              () => _settle(_panel, false),
                            ),
                          ],
                        ),
                        Expanded(
                          child: IndexedStack(
                            index: _catalog ? 0 : 1,
                            children: [
                              LiveCatalogPanel(
                                products: room.catalog,
                                view: widget.view,
                                buy: _canBuy ? widget.buy : null,
                              ),
                              if (AppFeatures.liveGiftsEnabled)
                                LiveGiftsPanel(
                                  id: widget.live.id,
                                  room: room,
                                  login: widget.login,
                                  coins: widget.coins,
                                  message: widget.message,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (!_commentsOpen &&
              keyboard == 0 &&
              leftSwipeInset < constraints.maxWidth / 2)
            Positioned(
              key: const ValueKey('live-reopen-comments'),
              left: leftSwipeInset,
              top: AppSpacing.xxl + AppSpacing.lg,
              bottom: AppSpacing.xxl + AppSpacing.lg,
              width: constraints.maxWidth / 2 - leftSwipeInset,
              child: _sideDrag(
                controller: _comments,
                open: false,
                distance: commentsWidth,
                direction: 1,
                child: const SizedBox.expand(),
              ),
            ),
          if (canShowPanel &&
              !panelOpen &&
              rightSwipeInset < constraints.maxWidth / 2)
            Positioned(
              key: const ValueKey('live-reopen-panel'),
              right: rightSwipeInset,
              top: AppSpacing.xxl + AppSpacing.lg,
              bottom: AppSpacing.xxl + AppSpacing.lg,
              width: 48,
              child: _sideDrag(
                controller: _panel,
                open: false,
                distance: panelWidth,
                direction: -1,
                child: Center(
                  child: LiveGlass(
                    radius: AppRadius.full,
                    child: LiveIcon(
                      Icons.chevron_left,
                      AppFeatures.liveGiftsEnabled
                          ? 'Abrir panel de catálogo y regalos'
                          : 'Abrir panel de catálogo',
                      () => _settle(_panel, true),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            top: 0,
            left: AppSpacing.sm,
            right: AppSpacing.sm,
            child: LiveRoomHeader(
              tabs: widget.tabs,
              views: room.detail == null
                  ? widget.live.viewerCount
                  : room.viewerCount,
              likes: widget.likesCount,
              share: widget.share,
              exit: widget.exit,
              report: widget.report,
              reportLive: widget.reportLive,
              openCatalog: () => _openCatalog(canShowPanel),
              catalogLabel: canShowPanel && AppFeatures.liveGiftsEnabled
                  ? 'Abrir regalos y catálogo'
                  : 'Catálogo del live',
            ),
          ),
          if (_showCoach && keyboard == 0)
            Align(
              alignment: Alignment.center,
              child: Padding(
                padding: EdgeInsets.only(
                  left: AppSpacing.xxl,
                  right: panelOpen
                      ? panelWidth + AppSpacing.xl
                      : AppSpacing.xxl,
                ),
                child: GestureDetector(
                  onTap: _dismissCoach,
                  child: LiveGlass(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.sm),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          'Desliza ↑ otro live · Toca 💬 para ocultar el chat · '
                          '${AppFeatures.liveGiftsEnabled ? 'Catálogo y regalos' : 'Catálogo'} a la derecha',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _LiveSideSlide extends StatelessWidget {
  const _LiveSideSlide({
    required this.progress,
    required this.direction,
    required this.interactive,
    required this.child,
  });

  final Animation<double> progress;
  final double direction;
  final bool interactive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return IgnorePointer(
      ignoring: !interactive,
      child: ExcludeFocus(
        excluding: !interactive,
        child: ClipRect(
          child: AnimatedBuilder(
            animation: progress,
            child: child,
            builder: (_, child) => Offstage(
              offstage: progress.value == 0,
              child: reduced
                  ? Opacity(opacity: progress.value, child: child)
                  : FractionalTranslation(
                      translation: Offset(direction * (1 - progress.value), 0),
                      child: child,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelTab extends StatelessWidget {
  const _PanelTab(this.label, this.selected, this.onTap);
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: 2,
            color: selected ? AppColors.primary : AppColors.liveGlass,
          ),
        ),
      ),
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          foregroundColor: selected
              ? AppColors.textInverse
              : AppColors.textInverseMuted,
        ),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ),
  );
}

class LiveRoomComposer extends StatelessWidget {
  const LiveRoomComposer({
    super.key,
    required this.text,
    required this.room,
    required this.like,
    this.likesCount,
    required this.share,
    required this.send,
    required this.toggleComments,
    required this.commentsOpen,
    required this.bagOpensCatalog,
    required this.openCatalog,
    this.commentsProgress,
  });

  final TextEditingController text;
  final LiveRoomState room;
  final VoidCallback like, share, openCatalog, send, toggleComments;
  final int? likesCount;
  final bool commentsOpen, bagOpensCatalog;
  final Animation<double>? commentsProgress;

  Widget _input(Widget child) {
    final progress = commentsProgress;
    if (progress == null) return child;
    return _LiveSideSlide(
      progress: progress,
      direction: -1,
      interactive: commentsOpen,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: (_) {},
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _input(
          LiveChatInput(
            controller: text,
            send:
                room.canInteract &&
                    !room.muted &&
                    room.connection == LiveConnection.connected
                ? send
                : null,
            hint: room.muted
                ? 'No puedes comentar por ahora'
                : !room.canInteract
                ? 'Inicia sesión para comentar'
                : room.connection != LiveConnection.connected
                ? 'Conectando…'
                : 'Escribe un comentario...',
          ),
        ),
      ),
      const SizedBox(width: AppSpacing.xs),
      LiveGlass(
        radius: AppRadius.full,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Me gusta · ${liveCount(likesCount ?? room.likesCount)}',
              onPressed: like,
              color: AppColors.primaryOnDark,
              disabledColor: AppColors.textInverse.withValues(alpha: .35),
              icon: const LiveLikeIcon(size: 20),
            ),
            LiveIcon(Icons.share_outlined, 'Compartir live', share),
            SizedBox.square(
              dimension: 48,
              child: LiveIcon(
                commentsOpen
                    ? Icons.chat_bubble_outline
                    : Icons.speaker_notes_off,
                commentsOpen ? 'Ocultar comentarios' : 'Mostrar comentarios',
                toggleComments,
              ),
            ),
            if (bagOpensCatalog)
              LiveIcon(Icons.shopping_bag_outlined, 'Abrir catálogo', openCatalog),
          ],
        ),
      ),
    ],
  );
}

class _PinnedProduct extends StatefulWidget {
  const _PinnedProduct({
    super.key,
    required this.product,
    required this.view,
    required this.buy,
  });
  final LiveProductDto product;
  final VoidCallback view;
  final VoidCallback? buy;

  @override
  State<_PinnedProduct> createState() => _PinnedProductState();
}

class _PinnedProductState extends State<_PinnedProduct>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entry = AnimationController.unbounded(
    vsync: this,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _entry.value = 1;
    } else if (_entry.value == 0 && !_entry.isAnimating) {
      _entry.animateWith(
        SpringSimulation(
          SpringDescription.withDurationAndBounce(
            duration: AppMotion.sheetIn,
            bounce: .12,
          ),
          0,
          1,
          0,
        ),
      );
    }
  }

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return AnimatedBuilder(
      animation: _entry,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, 14 * (1 - _entry.value)),
        child: Opacity(opacity: _entry.value.clamp(0.0, 1.0), child: child),
      ),
      child: LiveGlass(
        radius: AppRadius.lg,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: widget.view,
                child: Tooltip(
                  message: 'Ver producto',
                  child: LiveProductPhoto(p.imageUrl, size: 38),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    LivePrice(p, normal: false),
                    if (p.isReserved) const LiveReservedBadge(),
                  ],
                ),
              ),
              if (widget.buy != null) ...[
                const SizedBox(width: AppSpacing.sm),
                LiveButton(
                  '¡Mío!',
                  p.purchasable && p.stockAvailable > 0 ? widget.buy : null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
