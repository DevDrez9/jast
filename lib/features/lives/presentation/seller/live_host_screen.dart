import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/share_store_sheet.dart';
import '../../../../core/providers/share_provider.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/config/app_features.dart';
import '../../application/lives_providers.dart';
import '../../data/socket_live_room_client.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../application/live_publisher_controller.dart';
import '../widgets/live_quality_selector.dart';
import '../../application/live_room_controller.dart';
import '../../application/seller_live_mock.dart';
import '../../domain/live_room_event.dart';
import '../../domain/live_room_state.dart';
import '../widgets/live_effects.dart';
import '../widgets/live_comment_actions.dart';
import 'live_activity_toasts.dart';
import '../widgets/live_side_drag.dart';
import '../widgets/live_catalog_panel.dart';
import '../widgets/live_keep_awake.dart';
import '../widgets/live_glass.dart';
import '../widgets/live_immersive.dart';
import '../widgets/live_video_view.dart';
import 'live_catalog_screen.dart';
import 'live_host_chat.dart';
import 'live_host_hud.dart';
import 'live_host_manage.dart';
import 'seller_live_widgets.dart';

class LiveHostScreen extends ConsumerStatefulWidget {
  const LiveHostScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<LiveHostScreen> createState() => _LiveHostScreenState();
}

class _LiveHostScreenState extends ConsumerState<LiveHostScreen> {
  final _display = LiveImmersive();
  LiveComment? _reply;
  bool _mirror = false;
  LiveVideoView? _video;
  bool _ending = false;
  bool _pinning = false;
  bool _confirming = false;
  bool _wasConnected = false;
  Timer? _connectionStabilityTimer;
  LivePublisherController? _observedPublisher;
  int _localHearts = 0;
  String? _productId;

  String get _path => '/store/lives/${widget.id}';
  LiveRoomController get _room =>
      ref.read(liveRoomProvider(widget.id).notifier);

  @override
  void initState() {
    super.initState();
    unawaited(_display.set(true));
  }

  @override
  void dispose() {
    _connectionStabilityTimer?.cancel();
    _observedPublisher?.removeListener(_onPublisherChanged);
    unawaited(_display.set(false));
    super.dispose();
  }

  bool _isReady(LiveRoomState state, LivePublisherController publisher) =>
      state.connection == LiveConnection.connected &&
      publisher.isPublishingVideo &&
      !publisher.reconnecting &&
      !publisher.signalLost &&
      publisher.error == null;

  void _onPublisherChanged() {
    _trackConnection(
      ref.read(liveRoomProvider(widget.id)),
      _observedPublisher!,
    );
  }

  void _trackConnection(
    LiveRoomState state,
    LivePublisherController publisher,
  ) {
    if (_wasConnected) return;
    if (!state.isOwner || state.ended || !_isReady(state, publisher)) {
      _connectionStabilityTimer?.cancel();
      _connectionStabilityTimer = null;
      return;
    }
    _connectionStabilityTimer ??= Timer(const Duration(seconds: 5), () {
      _connectionStabilityTimer = null;
      _wasConnected = true;
    });
  }

  Future<void> _exit() async {
    if (_confirming || _ending) return;
    _confirming = true;
    final close = await confirmSellerLive(
      context,
      title: '¿Salir de la transmisión?',
      message: 'El live seguirá en vivo. Puedes volver desde Mis lives.',
      action: 'Salir',
    );
    _confirming = false;
    if (!close || !mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/store/lives');
    }
  }

  Future<void> _end() async {
    if (_ending || _confirming) return;
    _confirming = true;
    final end = await confirmSellerLive(
      context,
      title: '¿Finalizar live?',
      message:
          'La transmisión terminará para todas las personas que están mirando.',
      action: 'Finalizar live',
    );
    _confirming = false;
    if (!end || !mounted || ref.read(liveRoomProvider(widget.id)).ended) return;
    setState(() => _ending = true);
    unawaited(HapticFeedback.mediumImpact());
    final error = await _room.end();
    if (!mounted) return;
    if (error != null) {
      setState(() => _ending = false);
      showSellerLiveError(context, error);
    }
  }

  Future<bool> _send(String text) async {
    final reply = _reply;
    final result = await _room.comment(text, replyTo: reply?.id);
    if (mounted && result.ok && reply != null && reply == _reply) {
      setState(() => _reply = null);
    }
    if (!result.ok && mounted) {
      showSellerLiveError(context, switch (result.error) {
        LiveCommentError.rateLimited =>
          'Espera un momento antes de comentar otra vez.',
        LiveCommentError.muted => 'El chat está silenciado.',
        LiveCommentError.symbolArt => 'Evita figuras con símbolos.',
        LiveCommentError.tooManyEmojis => 'Usa hasta 10 emojis por comentario.',
        LiveCommentError.duplicate =>
          'Ya enviaste este comentario en el último minuto.',
        LiveCommentError.symbolArt => 'Evita figuras con símbolos.',
        LiveCommentError.tooManyEmojis => 'Usa hasta 10 emojis por comentario.',
        LiveCommentError.duplicate =>
          'Ya enviaste este comentario en el último minuto.',
        LiveCommentError.symbolArt => 'Evita figuras con símbolos.',
        LiveCommentError.tooManyEmojis => 'Usa hasta 10 emojis por comentario.',
        LiveCommentError.duplicate =>
          'Ya enviaste este comentario en el último minuto.',
        LiveCommentError.filtered => 'Revisa el contenido de tu comentario.',
        _ => 'No se pudo enviar el comentario.',
      });
    }
    return result.ok;
  }

  Future<void> _shareStore(LiveStoreDto store) async {
    await ref.read(shareConfigProvider.future);
    if (!mounted) return;
    if (ref.read(
          shareLinkProvider((productId: null, sellerId: store.id, userId: null)),
        ) == null) {
      showSellerLiveError(
        context,
        'No se pudo obtener el enlace de tu tienda. Inténtalo de nuevo.',
      );
      return;
    }
    await showShareStoreSheet(
      context,
      ref,
      sellerId: store.id,
      storeName: store.storeName,
      logoUrl: store.logoUrl,
    );
  }

  Future<void> _moderate(LiveComment comment, {String? direct}) async {
    final action =
        direct ??
        await _sheet<String>([
          ...liveCommentActions(
            comment,
            owner: true,
            pinned:
                ref.read(liveRoomProvider(widget.id)).pinnedComment?.id ==
                comment.id,
          ),
          ('delete', 'Borrar', Icons.delete_outline),
          if (!comment.isSeller) ...[
            ('mute', 'Silenciar usuario', Icons.volume_off_outlined),
            ('unmute', 'Quitar silencio', Icons.volume_up_outlined),
            ('kick', 'Expulsar', Icons.person_remove_outlined),
          ],
        ]);
    if (!mounted || action == null) return;
    if (action == 'reply') {
      setState(() => _reply = comment);
      return;
    }
    if (action == 'report') {
      await reportLiveComment(context, comment, _room.report);
      return;
    }
    if (action == 'kick') {
      final confirmed = await confirmSellerLive(
        context,
        title: '¿Expulsar a ${comment.name}?',
        message: 'Esa persona saldrá de la transmisión.',
        action: 'Expulsar',
      );
      if (!confirmed || !mounted) return;
      unawaited(HapticFeedback.mediumImpact());
    }
    if (action == 'pin' || action == 'unpin' || action == 'delete') {
      if (action == 'unpin' &&
          ref.read(liveRoomProvider(widget.id)).pinnedComment?.id != comment.id)
        return;
      final result = action != 'delete'
          ? await _room.pinComment(action == 'pin' ? comment.id : null)
          : await _room.deleteComment(comment.id);
      if (mounted && !result.ok) {
        showSellerLiveError(
          context,
          action == 'delete'
              ? 'No se pudo borrar el comentario.'
              : 'No se pudo cambiar el anclaje. Inténtalo de nuevo.',
        );
      }
      return;
    }
    final error = await _room.moderate(comment.userId, switch (action) {
      'mute' => LiveModerationAction.mute,
      'unmute' => LiveModerationAction.unmute,
      _ => LiveModerationAction.kick,
    });
    if (error != null && mounted) showSellerLiveError(context, error);
  }

  Future<T?> _sheet<T>(List<(T, String, IconData)> options) =>
      showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        sheetAnimationStyle: AppMotion.reduced(context)
            ? AnimationStyle.noAnimation
            : const AnimationStyle(
                duration: AppMotion.sheetIn,
                reverseDuration: AppMotion.sheetOut,
              ),
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final (value, text, icon) in options)
                ListTile(
                  leading: Icon(icon),
                  title: Text(text),
                  onTap: () => Navigator.pop(context, value),
                ),
            ],
          ),
        ),
      );

  bool _commentsOpen = true;
  bool _panelOpen = false;
  bool _showGifts = false;

  void _manage() => _setPanel(true);

  void _setPanel(bool open) {
    if (open) FocusScope.of(context).unfocus();
    setState(() {
      _panelOpen = open;
      if (open) _showGifts = false;
    });
  }

  Widget _management(LiveRoomState state) {
    final owner = state.isOwner;
    final connected = state.connection == LiveConnection.connected;
    final product =
        state.catalog.where((p) => p.productId == _productId).firstOrNull ??
        state.pinnedProduct ??
        state.catalog.firstOrNull;

    return LiveHostManage(
      id: widget.id,
      showGifts: _showGifts,
      onTab: (value) => setState(() => _showGifts = value),
      close: () => _setPanel(false),
      product: product,
      editCatalog: owner && state.detail != null && !_pinning
          ? () => _editCatalog(state)
          : null,
      changeProduct: owner && state.catalog.isNotEmpty
          ? () => _choose(state.catalog)
          : null,
      pin: owner && product != null && !_pinning ? () => _pin(product) : null,
      gifts: _room.recentGifts,
      topLikers: state.topLikers,
      topLikersVisible: state.topLikersVisible,
      onTopLikersVisibility: owner && connected
          ? _room.setTopLikersVisible
          : null,
    );
  }

  Future<void> _editCatalog(LiveRoomState room) async {
    final detail = room.detail;
    if (detail == null || _pinning) return;
    final live = LiveDetailDto.fromJson({
      ...detail.toJson(),
      'productsCount': room.catalog.length,
      'products': room.catalog.map((product) => product.toJson()).toList(),
    });
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (context) => FractionallySizedBox(
        heightFactor: .85,
        child: ScaffoldMessenger(
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Agregar productos'),
              leading: IconButton(
                tooltip: 'Cerrar catálogo',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close),
              ),
            ),
            body: SafeArea(child: LiveCatalogEditor(live: live, inHost: true)),
          ),
        ),
      ),
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Catálogo del live actualizado.')),
    );
  }

  Future<void> _choose(List<LiveProductDto> catalog) async {
    final id = await _sheet([
      for (final product in catalog)
        (
          product.productId,
          '${product.title} · ${formatBs(product.currentPrice)}',
          Icons.inventory_2_outlined,
        ),
    ]);
    if (mounted && id != null) setState(() => _productId = id);
  }

  Future<void> _pin(LiveProductDto product) async {
    if (_pinning) return;
    setState(() => _pinning = true);
    final error = product.pinned
        ? await _room.unpin()
        : await _room.pinProduct(product.productId);
    if (!mounted) return;
    if (error != null) showSellerLiveError(context, error);
    setState(() => _pinning = false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = liveRoomProvider(widget.id);
    if (_video?.liveId != widget.id || _video?.flipCamera != _mirror) {
      _video = LiveVideoView(liveId: widget.id, flipCamera: _mirror);
    }
    final state = ref.watch(provider);
    final publisher = ref.watch(livePublisherProvider(widget.id));
    if (!identical(_observedPublisher, publisher)) {
      _observedPublisher?.removeListener(_onPublisherChanged);
      _connectionStabilityTimer?.cancel();
      _connectionStabilityTimer = null;
      _observedPublisher = publisher;
      publisher.addListener(_onPublisherChanged);
    }
    ref.listen(provider, (_, next) => _trackConnection(next, publisher));
    _trackConnection(state, publisher);
    ref.listen(provider.select((value) => value.ended), (previous, ended) {
      if (ended && context.mounted) {
        final router = GoRouter.maybeOf(context);
        if (router != null) router.pushReplacement('$_path/summary');
      }
    });
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) unawaited(_exit());
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: AppColors.liveBackdrop,
        body: Stack(
          fit: StackFit.expand,
          children: [
            LiveKeepAwake(active: !state.ended && !state.kicked),
            RepaintBoundary(child: _video),
            const ColoredBox(color: AppColors.scrimLight),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: DefaultTextStyle.merge(
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textInverse,
                  ),
                  child: IconTheme.merge(
                    data: const IconThemeData(color: AppColors.textInverse),
                    child: ListenableBuilder(
                      listenable: publisher,
                      builder: (_, _) => LayoutBuilder(
                        builder: (_, constraints) {
                          final height = constraints.maxHeight < 296
                              ? 296.0
                              : constraints.maxHeight;
                          // Keep the composer mounted when the IME changes the height.
                          return SingleChildScrollView(
                            reverse: true,
                            child: SizedBox(
                              height: height,
                              width: constraints.maxWidth,
                              child: _layout(state, publisher, height),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (state.isOwner && !state.ended)
              LiveActivityToasts(_room.activity)
            else if (publisherBusy(state.error?.code))
              const Center(
                child: LiveGlass(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      publisherBusyMessage,
                      style: TextStyle(color: AppColors.textInverse),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _layout(
    LiveRoomState state,
    LivePublisherController publisher,
    double height,
  ) {
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final owner = state.isOwner && !state.ended;
    final connected = state.connection == LiveConnection.connected;
    final ready = _isReady(state, publisher);
    final lost = owner && !ready;
    final retry =
        state.connection == LiveConnection.disconnected ||
        publisher.signalLost ||
        publisher.error != null;
    final connectionLabel = _wasConnected ? 'Reconectando…' : 'Conectando…';
    final detail = state.detail;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Stack(
        fit: StackFit.expand,
        children: [
          LiveEffects(
            gift: state.gifts.firstOrNull,
            consume: _room.consumeGift,
            likes: state.likesCount + _localHearts,
          ),
          Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          flex: 2,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                LiveHostOnAir(
                                  isLive: detail?.status == 'LIVE',
                                  viewerCount: state.viewerCount,
                                  loadViewers: () =>
                                      SocketLiveRoomClient.viewersFor(
                                        widget.id,
                                      ),
                                  likesCount: state.likesCount,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                LiveHostPill(
                                  child: LiveHostTimer(
                                    startedAt: detail?.startedAt,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        if (lost)
                          Flexible(
                            child: LiveHostPill(
                              child: Text(
                                retry
                                    ? '$connectionLabel Reintenta la señal'
                                    : connectionLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        if (retry && owner)
                          LiveIcon(
                            Icons.refresh,
                            'Retomar señal',
                            () => context.pushReplacement('$_path/prepare'),
                          ),
                        if (!owner &&
                            detail != null &&
                            !state.ended &&
                            (AppEnv.useMock
                                ? ref.read(sellerLiveMockProvider).owns(detail)
                                : detail.isOwner))
                          Flexible(
                            child: LiveButton(
                              'Preparar transmisión',
                              () => context.pushReplacement('$_path/prepare'),
                            ),
                          ),
                      ],
                    ),
                  ),
                  LiveIcon(Icons.arrow_back, 'Salir de la transmisión', _exit),
                ],
              ),

              if (!typing)
                Row(
                  children: [
                    Expanded(
                      child: detail == null
                          ? const SizedBox.shrink()
                          : LiveHostStore(detail),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    LiveButton(
                      _ending ? 'Finalizando…' : 'Finalizar live',
                      owner && !_ending ? _end : null,
                    ),
                  ],
                ),
              if (!typing &&
                  owner &&
                  detail != null &&
                  AppFeatures.liveGiftsEnabled)
                Consumer(
                  builder: (context, ref, _) {
                    final summary = ref
                        .watch(giftSummaryProvider(widget.id))
                        .value;
                    if (summary == null) return const SizedBox.shrink();
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: LiveHostPill(
                        child: Text(
                          '${formatBs(summary.sellerAmount)} estimados',
                          style: sellerLiveNumberStyle(
                            context,
                            color: AppColors.textInverse,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              Expanded(
                key: const ValueKey('host-body'),
                child: LayoutBuilder(
                  builder: (_, box) => LiveSideDrag(
                    commentsOpen: _commentsOpen,
                    panelOpen: _panelOpen && !typing,
                    onComments: (open) {
                      if (!open) FocusScope.of(context).unfocus();
                      setState(() => _commentsOpen = open);
                    },
                    onPanel: _setPanel,
                    padding: AppSpacing.sm,
                    bottom: 56,
                    chatWidth: typing
                        ? box.maxWidth + AppSpacing.sm
                        : box.maxWidth - 48,
                    panel: (_) => _management(state),
                    body: (slide, showActions) => Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (state.pinnedProduct case final product?
                                  when !typing)
                                Flexible(
                                  child: SingleChildScrollView(
                                    child: LiveGlass(
                                      child: ListTile(
                                        onTap: _manage,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.sm,
                                            ),
                                        leading: LiveProductPhoto(
                                          product.imageUrl,
                                          size: 40,
                                        ),
                                        title: Text(
                                          product.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelLarge
                                              ?.copyWith(
                                                color: AppColors.textInverse,
                                              ),
                                        ),
                                        subtitle: LivePrice(
                                          product,
                                          normal: false,
                                        ),
                                        trailing: const Icon(
                                          Icons.push_pin,
                                          color: AppColors.primaryOnDark,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              SizedBox(
                                key: const ValueKey('host-chat'),
                                height: typing ? height - 80 : height * .36,
                                child: slide(
                                  LiveHostChat(
                                    comments: state.comments,
                                    pinned: state.pinnedComment,
                                    canComment:
                                        owner &&
                                        connected &&
                                        state.canInteract &&
                                        !state.muted,
                                    send: _send,
                                    reply: _reply,
                                    cancelReply: () =>
                                        setState(() => _reply = null),
                                    profile: (comment) => showLiveProfile(
                                      context,
                                      comment,
                                      detail?.store.id,
                                      (id) => context.push<void>(
                                        '/store-profile/${Uri.encodeComponent(id)}',
                                      ),
                                      liveId: widget.id,
                                    ),
                                    pin: owner
                                        ? (comment) => _moderate(
                                            comment,
                                            direct:
                                                state.pinnedComment?.id ==
                                                    comment.id
                                                ? 'unpin'
                                                : 'pin',
                                          )
                                        : null,
                                    moderate: (comment) {
                                      if (owner) unawaited(_moderate(comment));
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!typing) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Visibility(
                            visible: showActions,
                            maintainSize: true,
                            maintainAnimation: true,
                            maintainState: true,
                            child: SingleChildScrollView(
                              reverse: true,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                spacing: AppSpacing.xs,
                                children: [
                                  LiveHostControl(
                                    Icons.cameraswitch_outlined,
                                    'Cambiar cámara',
                                    owner ? publisher.switchCamera : null,
                                  ),
                                  if (owner)
                                    LiveHostControl(
                                      Icons.hd_outlined,
                                      'Calidad de transmisión',
                                      () => showModalBottomSheet<void>(
                                        context: context,
                                        useSafeArea: true,
                                        showDragHandle: true,
                                        builder: (_) => SafeArea(
                                          child: LiveQualitySelector(publisher),
                                        ),
                                      ),
                                    ),
                                  if (owner && detail != null)
                                    LiveHostControl(
                                      Icons.share_outlined,
                                      'Compartir tienda',
                                      () => _shareStore(detail.store),
                                    ),
                                  if (owner && publisher.canFilter)
                                    LiveHostFilterControl(publisher),
                                  LiveHostControl(
                                    Icons.flip_outlined,
                                    'Espejo de cámara',
                                    () => setState(() => _mirror = !_mirror),
                                    selected: _mirror,
                                  ),
                                  LiveHostControl(
                                    publisher.isMicOn
                                        ? Icons.mic_none
                                        : Icons.mic_off_outlined,
                                    publisher.isMicOn
                                        ? 'Micrófono'
                                        : 'Mic. apagado',
                                    owner ? publisher.toggleMic : null,
                                    selected: !publisher.isMicOn,
                                  ),
                                  LiveHostControl(
                                    Icons.favorite_border,
                                    'Lluvia de corazones',
                                    () => setState(() => _localHearts += 12),
                                  ),
                                  LiveHostControl(
                                    Icons.inventory_2_outlined,
                                    'Productos',
                                    _manage,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
