import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../application/live_publisher_controller.dart';
import '../../application/live_room_controller.dart';
import '../../application/seller_live_mock.dart';
import '../../domain/live_room_event.dart';
import '../../domain/live_room_state.dart';
import '../widgets/live_effects.dart';
import '../widgets/live_glass.dart';
import '../widgets/live_immersive.dart';
import '../widgets/live_video_view.dart';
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
  bool _panel = true;
  bool _gifts = false;
  bool _mirror = false;
  bool _ending = false;
  bool _pinning = false;
  bool _confirming = false;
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
    unawaited(_display.set(false));
    super.dispose();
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
    final result = await _room.comment(text);
    if (!result.ok && mounted) {
      showSellerLiveError(context, switch (result.error) {
        LiveCommentError.rateLimited =>
          'Espera un momento antes de comentar otra vez.',
        LiveCommentError.muted => 'El chat está silenciado.',
        LiveCommentError.filtered => 'Revisa el contenido de tu comentario.',
        _ => 'No se pudo enviar el comentario.',
      });
    }
    return result.ok;
  }

  Future<void> _moderate(LiveComment comment) async {
    final action = await _sheet<String>([
      ('pin', 'Fijar', Icons.push_pin_outlined),
      ('delete', 'Borrar', Icons.delete_outline),
      if (!comment.isSeller) ...[
        ('mute', 'Silenciar usuario', Icons.volume_off_outlined),
        ('unmute', 'Quitar silencio', Icons.volume_up_outlined),
        ('kick', 'Expulsar', Icons.person_remove_outlined),
      ],
    ]);
    if (!mounted || action == null) return;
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
    if (action == 'pin' || action == 'delete') {
      final result = action == 'pin'
          ? await _room.pinComment(comment.id)
          : await _room.deleteComment(comment.id);
      if (mounted && !result.ok) {
        showSellerLiveError(context, 'No se pudo moderar el comentario.');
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

  Future<void> _effects() async {
    final action = await _sheet([
      (
        'mirror',
        _mirror ? 'Quitar espejo de cámara' : 'Espejo de cámara',
        Icons.flip_outlined,
      ),
      ('hearts', 'Lluvia de corazones', Icons.favorite_border),
    ]);
    if (!mounted || action == null) return;
    setState(() {
      if (action == 'mirror') {
        _mirror = !_mirror;
      } else {
        _localHearts += 12;
      }
    });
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
    final state = ref.watch(provider);
    final publisher = ref.watch(livePublisherProvider(widget.id));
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
        backgroundColor: AppColors.liveBackdrop,
        body: Stack(
          fit: StackFit.expand,
          children: [
            LiveVideoView(liveId: widget.id, flipCamera: _mirror),
            const ColoredBox(color: AppColors.scrimLight),
            SafeArea(
              child: DefaultTextStyle.merge(
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.textInverse),
                child: IconTheme.merge(
                  data: const IconThemeData(color: AppColors.textInverse),
                  child: ListenableBuilder(
                    listenable: publisher,
                    builder: (_, _) => LayoutBuilder(
                      builder: (_, constraints) {
                        final narrowHeight = constraints.maxHeight < 296;
                        final isPortrait = constraints.maxWidth < 550;
                        if (isPortrait &&
                            MediaQuery.orientationOf(context) ==
                                Orientation.portrait) {
                          return const Center(
                            child: Text('Gira el teléfono para transmitir.'),
                          );
                        }
                        final layout = _layout(
                          state,
                          publisher,
                          constraints.maxWidth,
                        );
                        if (!narrowHeight) return layout;
                        return SingleChildScrollView(
                          reverse: true,
                          child: SizedBox(
                            height: 296,
                            width: constraints.maxWidth,
                            child: layout,
                          ),
                        );
                      },
                    ),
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
    double width,
  ) {
    final left = width * .36;
    final right = width * .35;
    final owner = state.isOwner && !state.ended;
    final product =
        state.catalog.where((p) => p.productId == _productId).firstOrNull ??
        state.pinnedProduct ??
        state.catalog.firstOrNull;
    final connected = state.connection == LiveConnection.connected;
    final lost =
        owner &&
        (!connected ||
            publisher.reconnecting ||
            publisher.signalLost ||
            publisher.error != null ||
            (!AppEnv.useMock && publisher.track == null));
    final retry =
        state.connection == LiveConnection.disconnected ||
        publisher.signalLost ||
        publisher.error != null;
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
            panelWidth: _panel ? right : 0,
          ),
          Column(
            children: [
              Row(
                children: [
                  if (detail?.status == 'LIVE')
                    const LiveHostOnAir()
                  else
                    const LiveHostPill(child: Text('Transmisión')),
                  const SizedBox(width: AppSpacing.xs),
                  LiveHostPill(
                    child: LiveHostTimer(startedAt: detail?.startedAt),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  LiveHostPill(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.visibility_outlined, size: 16),
                        const SizedBox(width: AppSpacing.xs),
                        Text('${state.viewerCount}'),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  if (lost)
                    Flexible(
                      child: LiveHostPill(
                        child: Text(
                          retry
                              ? 'Reconectando… Reintenta la señal'
                              : 'Reconectando…',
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
                  const Spacer(),
                  LiveIcon(Icons.arrow_back, 'Salir de la transmisión', _exit),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: left,
                      child: Column(
                        children: [
                          if (detail != null) LiveHostStore(detail),
                          const SizedBox(height: AppSpacing.xs),
                          Expanded(
                            child: LiveHostChat(
                              comments: state.comments,
                              pinned: state.pinnedComment,
                              canComment:
                                  owner &&
                                  connected &&
                                  state.canInteract &&
                                  !state.muted,
                              send: _send,
                              moderate: (comment) {
                                if (owner) unawaited(_moderate(comment));
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (_panel)
                      SizedBox(
                        width: right,
                        child: LiveHostManage(
                          id: widget.id,
                          showGifts: _gifts,
                          onTab: (gifts) => setState(() => _gifts = gifts),
                          close: () => setState(() => _panel = false),
                          product: product,
                          changeProduct: owner && state.catalog.isNotEmpty
                              ? () => _choose(state.catalog)
                              : null,
                          pin: owner && product != null && !_pinning
                              ? () => _pin(product)
                              : null,
                          gifts: _room.recentGifts,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        LiveHostControl(
                          publisher.isMicOn
                              ? Icons.mic_none
                              : Icons.mic_off_outlined,
                          publisher.isMicOn ? 'Micrófono' : 'Mic. apagado',
                          owner ? publisher.toggleMic : null,
                          selected: !publisher.isMicOn,
                        ),
                        LiveHostControl(
                          Icons.cameraswitch_outlined,
                          'Cambiar cámara',
                          owner ? publisher.switchCamera : null,
                        ),
                        LiveHostControl(
                          Icons.inventory_2_outlined,
                          'Producto',
                          () => setState(() {
                            _panel = true;
                            _gifts = false;
                          }),
                        ),
                        LiveHostControl(
                          Icons.auto_awesome_outlined,
                          'Efectos',
                          _effects,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: right,
                    child: FilledButton.icon(
                      onPressed: owner && !_ending ? _end : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.textInverse,
                      ),
                      icon: const Icon(Icons.videocam_off_outlined),
                      label: Text(_ending ? 'Finalizando…' : 'Finalizar live'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
