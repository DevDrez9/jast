import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/config/app_features.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../application/live_viewer_prefs.dart';
import '../../domain/live_room_event.dart';
import '../../domain/live_room_state.dart';
import '../../application/live_room_controller.dart';
import 'live_sheet.dart';
import 'live_side_drag.dart';
import 'live_catalog_panel.dart';
import 'live_chat.dart';
import 'live_effects.dart';
import 'live_gifts_panel.dart';
import 'live_glass.dart';
import 'live_like_icon.dart';
import 'live_room_header.dart';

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
    this.onStoreTap,
    this.profile,
    this.menu,
    this.reply,
    this.cancelReply,
  });

  final VoidCallback? onStoreTap, cancelReply;
  final ValueChanged<LiveComment>? profile, menu;
  final LiveComment? reply;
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

class _LiveBuyerOverlayState extends ConsumerState<LiveBuyerOverlay> {
  bool get _canBuy =>
      !widget.room.isOwner && widget.room.detail?.isOwner != true;

  static const _coachKey = 'buyer_live_gestures_seen';
  static bool _coachSeenWithoutStorage = false;
  bool _showCoach = false;
  Timer? _coachTimer;

  @override
  void initState() {
    super.initState();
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

  @override
  void dispose() {
    _coachTimer?.cancel();
    super.dispose();
  }

  void _comments(bool open) {
    if (!open) FocusScope.of(context).unfocus();
    ref.read(liveViewerPrefsProvider.notifier).setCommentsOpen(open);
  }

  void _gifts() {
    final id = widget.live.id;
    showLiveSheet(
      context,
      (sheet, scroll) => Consumer(
        builder: (context, ref, _) {
          final room = ref.watch(liveRoomProvider(id));
          if (!mounted || room.ended || room.kicked) {
            return const Center(child: Text('Live finalizado'));
          }
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Regalos',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.textInverse,
                      ),
                    ),
                  ),
                  LiveIcon(
                    Icons.close,
                    'Cerrar hoja',
                    () => Navigator.pop(sheet),
                  ),
                ],
              ),
              Expanded(
                child: LiveGiftsPanel(
                  scrollController: scroll,
                  id: id,
                  room: room,
                  login: widget.login,
                  coins: widget.coins,
                  message: (message) {
                    if (sheet.mounted) Navigator.pop(sheet);
                    widget.message(message);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(liveViewerPrefsProvider);
    final open = prefs.commentsOpen;
    void panel(bool value) {
      if (value) FocusScope.of(context).unfocus();
      ref.read(liveViewerPrefsProvider.notifier).setPanelOpen(value);
    }

    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final room = widget.room;
    final featured = room.pinnedProduct;
    final count = widget.likesCount ?? room.likesCount;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth * .7;
        return Stack(
          fit: StackFit.expand,
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: RepaintBoundary(
                    child: LiveRoomHeader(
                      onStoreTap: widget.onStoreTap,
                      live: widget.live,
                      topLikers: keyboard == 0 && room.topLikersVisible
                          ? room.topLikers
                          : const [],
                      likesCount: count,
                      views: room.detail == null
                          ? widget.live.viewerCount
                          : room.viewerCount,
                      exit: widget.exit,
                      report: widget.report,
                      reportLive: widget.reportLive,
                    ),
                  ),
                ),
                Expanded(
                  child: keyboard != 0
                      ? const SizedBox.shrink()
                      : LiveSideDrag(
                          commentsOpen: !room.chatReady || open,
                          panelOpen: prefs.panelOpen,
                          onComments: _comments,
                          onPanel: panel,
                          chatWidth: width + AppSpacing.sm,
                          panelWidth: (box.maxWidth * .54)
                              .clamp(180.0, 260.0)
                              .toDouble(),
                          panel: (_) => LiveGlass(
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const SizedBox(width: AppSpacing.sm),
                                    Container(
                                      width: AppSpacing.xs,
                                      height: 18,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    const Expanded(
                                      child: Text(
                                        'Catálogo',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    LiveIcon(
                                      Icons.close,
                                      'Ocultar panel',
                                      () => panel(false),
                                    ),
                                  ],
                                ),
                                Expanded(
                                  child: LiveCatalogPanel(
                                    products: room.catalog,
                                    view: widget.view,
                                    buy: _canBuy ? widget.buy : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          body: (slide, showActions) => Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                SizedBox(
                                  width: width,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (featured != null)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: AppSpacing.xs,
                                          ),
                                          child: _PinnedProduct(
                                            key: ValueKey(featured.productId),
                                            product: featured,
                                            view: () => widget.view(featured),
                                            buy: _canBuy
                                                ? () => widget.buy(featured)
                                                : null,
                                          ),
                                        ),

                                      if (room.chatReady)
                                        Flexible(
                                          child: SizedBox(
                                            width: width,
                                            height: box.maxHeight * .35,
                                            child: slide(
                                              DecoratedBox(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: [
                                                      AppColors.liveBackdrop
                                                          .withValues(alpha: 0),
                                                      AppColors.liveGlass,
                                                    ],
                                                  ),
                                                ),
                                                child: RepaintBoundary(
                                                  child: LiveComments(
                                                    room.comments,
                                                    pinned: room.pinnedComment,
                                                    profile: widget.profile,
                                                    menu: widget.menu,
                                                    onStoreTap:
                                                        widget.onStoreTap,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                if (showActions)
                                  SizedBox(
                                    width: 56,
                                    child: RepaintBoundary(
                                      child: LiveGlass(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            LiveIcon(
                                              Icons.shopping_bag_outlined,
                                              'Abrir catálogo',
                                              () => panel(true),
                                              count: room.catalog.length
                                                  .toString(),
                                            ),
                                            if (AppFeatures.liveGiftsEnabled)
                                              LiveIcon(
                                                Icons.card_giftcard,
                                                'Regalos',
                                                _gifts,
                                              ),
                                            IconButton(
                                              tooltip:
                                                  'Me gusta · ${liveCount(count)}',
                                              onPressed: widget.like,
                                              color: AppColors.primaryOnDark,
                                              icon: const LiveLikeIcon(
                                                size: 20,
                                              ),
                                            ),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                liveCount(count),
                                                semanticsLabel:
                                                    '$count corazones',
                                              ),
                                            ),
                                            LiveIcon(
                                              Icons.share_outlined,
                                              'Compartir live',
                                              widget.share,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                ),
                if (room.chatReady)
                  Padding(
                    padding: EdgeInsets.only(
                      left: AppSpacing.sm,
                      right: AppSpacing.sm,
                      top: AppSpacing.xs,
                      bottom: keyboard,
                    ),
                    child: Row(
                      key: const ValueKey('composer'),
                      children: [
                        Expanded(
                          child: open
                              ? LiveChatInput(
                                  controller: widget.text,
                                  reply: widget.reply,
                                  cancelReply: widget.cancelReply,
                                  send:
                                      room.canInteract &&
                                          !room.muted &&
                                          room.connection ==
                                              LiveConnection.connected
                                      ? widget.send
                                      : null,
                                  hint: room.muted
                                      ? 'No puedes comentar por ahora'
                                      : !room.canInteract
                                      ? 'Inicia sesión para comentar'
                                      : room.connection !=
                                            LiveConnection.connected
                                      ? 'Conectando…'
                                      : 'Escribe un comentario...',
                                )
                              : const SizedBox.shrink(),
                        ),
                        LiveGlass(
                          child: LiveIcon(
                            open
                                ? Icons.chat_bubble_outline
                                : Icons.speaker_notes_off,
                            open
                                ? 'Ocultar comentarios'
                                : 'Mostrar comentarios',
                            () => _comments(!open),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            LiveEffects(
              gift: keyboard == 0 ? room.gifts.firstOrNull : null,
              consume: widget.consumeGift,
              likes: widget.likes,
              tapOrigins: widget.tapOrigins,
            ),
            if (room.chatReady &&
                _showCoach &&
                keyboard == 0 &&
                !prefs.panelOpen)
              Align(
                alignment: const Alignment(0, -.38),
                child: GestureDetector(
                  onTap: _dismissCoach,
                  child: LiveGlass(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Text(
                        widget.showHint
                            ? 'Desliza ↑ otro live · Desliza el chat ← para ocultarlo'
                            : 'Desliza el chat ← para ocultarlo',
                        textAlign: TextAlign.center,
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
