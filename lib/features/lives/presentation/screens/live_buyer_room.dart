import 'dart:async';
import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/auth/require_login.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/chat_provider.dart';
import '../../../../core/providers/share_provider.dart';
import '../../../../core/router/video_links.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/report_sheet.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../cart_checkout/presentation/screens/checkout_screen.dart';
import '../../application/live_room_controller.dart';
import '../../application/lives_providers.dart';
import '../../domain/live_room_event.dart';
import '../../domain/live_room_state.dart';
import '../widgets/live_buyer_overlay.dart';
import '../widgets/live_comment_actions.dart';
import '../widgets/live_glass.dart';
import '../widgets/live_keep_awake.dart';
import '../widgets/live_product_sheet.dart';
import '../../../catalog/presentation/widgets/purchase_coordination.dart';
import '../widgets/live_room_header.dart';
import '../widgets/live_room_status.dart';
import '../widgets/live_video_view.dart';

final buyerLowRamProvider = FutureProvider<bool>((ref) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
  try {
    final info = await DeviceInfoPlugin().androidInfo;
    return info.isLowRamDevice ||
        info.physicalRamSize < 3800 ||
        info.version.sdkInt < 28;
  } catch (_) {
    return true;
  }
});

class BuyerLiveSurface extends ConsumerWidget {
  const BuyerLiveSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => BuyerLiveStyle(
    lowRam: ref.watch(buyerLowRamProvider).value ?? true,
    child: child,
  );
}

class LiveBuyerRoom extends ConsumerStatefulWidget {
  const LiveBuyerRoom({
    super.key,
    required this.id,
    required this.preview,
    required this.showHint,
    required this.exit,
    required this.checkout,
    required this.inPortrait,
    this.next,
    this.tabs,
  });

  final String id;
  final LiveDto? preview;
  final bool showHint;
  final Widget? tabs;
  final VoidCallback exit;
  final VoidCallback? next;
  final Future<void> Function(BuyNowRequest) checkout;
  final Future<T?> Function<T>(Future<T> Function()) inPortrait;

  @override
  ConsumerState<LiveBuyerRoom> createState() => _LiveBuyerRoomState();
}

class _LiveBuyerRoomState extends ConsumerState<LiveBuyerRoom> {
  final _text = TextEditingController();
  Timer? _toastTimer;
  String? _toast;
  LiveDto? _lastLive;
  LiveVideoView? _video;
  LiveVideoView get _viewerVideo {
    if (_video?.liveId != widget.id ||
        _video?.previewUrl != widget.preview?.coverUrl) {
      _video = LiveVideoView(
        liveId: widget.id,
        previewUrl: widget.preview?.coverUrl,
      );
    }
    return _video!;
  }

  int _localLikes = 0;
  Map<int, Offset> _tapOrigins = {};
  int _optimisticLikes = 0;
  LiveComment? _reply;
  bool _commenting = false;

  Future<void> _commentMenu(LiveComment comment) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, label, icon) in liveCommentActions(comment))
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                onTap: () => Navigator.pop(context, value),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (!await _login('Inicia sesión para interactuar en el chat.') || !mounted)
      return;
    if (action == 'reply') {
      setState(() => _reply = comment);
    } else {
      await reportLiveComment(context, comment, _controller.report);
    }
  }

  bool _openingProduct = false;
  bool _authPrompt = false;

  LiveRoomController get _controller =>
      ref.read(liveRoomProvider(widget.id).notifier);
  LiveRoomState get _room => ref.read(liveRoomProvider(widget.id));

  void _message(String text) {
    if (!mounted) return;
    _toastTimer?.cancel();
    setState(() => _toast = text);
    _toastTimer = Timer(
      const Duration(seconds: 3),
      () => setState(() => _toast = null),
    );
  }

  Future<bool> _login(String reason) async {
    if (isLoggedIn(ref)) return true;
    if (_authPrompt) return false;
    _authPrompt = true;
    try {
      return await widget.inPortrait(
            () => requireLogin(context, ref, reason: reason),
          ) ??
          false;
    } finally {
      _authPrompt = false;
    }
  }

  Future<void> _sendComment() async {
    final text = _text.text.trim();
    if (text.isEmpty || _commenting) return;
    _commenting = true;
    FocusScope.of(context).unfocus();
    try {
      final reply = _reply;
      final result = await _controller.comment(text, replyTo: reply?.id);
      if (!mounted) return;
      if (result.ok) {
        if (_text.text.trim() == text) _text.clear();
        if (reply != null && reply == _reply) setState(() => _reply = null);
      } else {
        _message(switch (result.error) {
          LiveCommentError.rateLimited =>
            'Espera un momento para volver a comentar.',
          LiveCommentError.muted => 'No puedes comentar por ahora.',
          LiveCommentError.symbolArt => 'Evita figuras con símbolos.',
          LiveCommentError.tooManyEmojis =>
            'Usa hasta 10 emojis por comentario.',
          LiveCommentError.duplicate =>
            'Ya enviaste este comentario en el último minuto.',
          LiveCommentError.filtered =>
            'Puedes compartir teléfonos y enlaces de WhatsApp. Los demás enlaces y los insultos están prohibidos. Jast no se hace responsable por compras realizadas fuera de la app.',
          _ => 'No se pudo enviar el comentario. Intenta de nuevo.',
        });
      }
    } finally {
      _commenting = false;
    }
  }

  void _tapVideo(TapUpDetails details) {
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      FocusScope.of(context).unfocus();
      return;
    }
    unawaited(_like(details.globalPosition));
  }

  Future<void> _like([Offset? origin]) async {
    if (!isLoggedIn(ref)) {
      if (!await _login('Inicia sesión para dar Me gusta.') || !mounted) return;
      await _controller.ready;
      if (!mounted) return;
    }
    if (!_room.canInteract) {
      _message('Espera a que se conecte el live.');
      return;
    }
    if (_room.muted) {
      _message('No puedes dar Me gusta mientras estés silenciado.');
      return;
    }
    _controller.like();
    setState(() {
      _localLikes++;
      if (origin != null) _tapOrigins[_localLikes] = origin;
      _optimisticLikes = max(_room.likesCount, _optimisticLikes) + 1;
    });
  }

  Future<void> _share() async {
    if (kIsWeb) {
      final path = '/lives/${Uri.encodeComponent(widget.id)}';
      await copyShareLink(
        context,
        Uri.base.replace(fragment: path).toString(),
        what: 'live',
      );
      if (mounted) _controller.share();
      return;
    }
    final config = await ref.read(shareConfigProvider.future);
    if (!mounted) return;
    final base = Uri.tryParse(config?.baseUrl ?? '');
    if (config?.enabled != true || base == null || !base.hasAuthority) {
      _message('Por ahora no se puede compartir este live.');
      return;
    }
    await copyShareLink(context, liveShareUrl(base, widget.id), what: 'live');
    if (mounted) _controller.share();
  }

  Future<void> _report() async {
    if (!await _login('Inicia sesión para reportar un comentario.') ||
        !mounted) {
      return;
    }
    final comments = _room.comments.reversed
        .where((c) => !ownLiveComment(c))
        .toList();
    if (comments.isEmpty) {
      _message('Aún no hay comentarios para reportar.');
      return;
    }
    final selection = await showModalBottomSheet<LiveComment>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      sheetAnimationStyle: AppMotion.reduced(context)
          ? AnimationStyle.noAnimation
          : AppMotion.sheetStyle,
      builder: (context) => SafeArea(
        child: ListView(
          children: [
            const ListTile(
              title: Text('Selecciona el comentario que quieres reportar'),
            ),
            for (final comment in comments)
              ListTile(
                title: Text(comment.name),
                subtitle: Text(comment.text),
                onTap: () => Navigator.pop(context, comment),
              ),
          ],
        ),
      ),
    );
    if (selection == null || !mounted) return;
    await reportLiveComment(context, selection, _controller.report);
  }

  Future<void> _product(LiveProductDto item, {required bool buy}) async {
    final live = _room.detail;
    if (live == null || _openingProduct) return;
    _openingProduct = true;
    try {
      if (!buy && !AppFeatures.paymentsEnabled) {
        await widget.inPortrait(
          () => context.push<void>('/product/${item.productId}'),
        );
        return;
      }
      if (buy &&
          (!await _login('Inicia sesión para comprar este producto.') ||
              !mounted)) {
        return;
      }
      if (!AppFeatures.paymentsEnabled) {
        await _controller.ready;
        if (!mounted) return;
      }
      if (_room.isOwner || _room.detail?.isOwner == true) return;
      var details = ref.read(productByIdProvider(item.productId));
      if (AppEnv.useApi) {
        details = await ref.read(productDetailProvider(item.productId).future);
        if (!mounted) return;
      }
      BuyNowRequest? request;
      if (buy && item.sizes.isEmpty) {
        if (details?.requiresSize != true &&
            (AppFeatures.paymentsEnabled ||
                !AppEnv.useApi ||
                details != null)) {
          request = livePurchase(live, item, details);
        }
      }
      if (!mounted) return;
      request ??= await showLiveProduct(context, live: live, product: item);
      if (request == null || !mounted) return;
      if (!await _login('Inicia sesión para comprar este producto.') ||
          !mounted) {
        return;
      }

      if (_availableProduct(request) == null) return;
      final hasWhatsapp = details?.hasWhatsapp ?? false;
      final channel = await choosePurchaseChannel(context, hasWhatsapp: hasWhatsapp);
      if (!mounted || channel == null) return;
      final available = _availableProduct(request);
      if (available == null) return;
      if (channel == PurchaseChannel.whatsapp) {
        await contactStoreOnWhatsapp(context, ref, sellerId: live.store.id, product: request.product);
      } else if (AppFeatures.paymentsEnabled && !hasWhatsapp) {
        await widget.checkout(request);
      } else {
        await _requestByChat(live, available, request);
      }
    } catch (error) {
      if (AppFeatures.paymentsEnabled) rethrow;
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(apiErrorText(error))));
      }
    } finally {
      _openingProduct = false;
    }
  }

  LiveProductDto? _availableProduct(BuyNowRequest request) {
    final room = _room;
    final current = room.catalog
        .where((product) => product.productId == request.product.id)
        .firstOrNull;
    if (room.ended ||
        room.kicked ||
        current == null ||
        !current.purchasable ||
        current.stockAvailable < request.quantity) {
      _message('Este producto ya no está disponible en esa cantidad.');
      return null;
    }
    if (current.currentPrice != request.product.finalPrice) {
      _message('El precio cambió. Revisa el producto antes de comprar.');
      return null;
    }
    return current;
  }

  Future<void> _requestByChat(
    LiveDetailDto live,
    LiveProductDto item,
    BuyNowRequest request,
  ) async {
    final chats = ref.read(chatSessionsProvider.notifier);
    final result = await chats.open(
      counterpartId: live.store.id,
      counterpartName: live.store.storeName,
      productId: item.productId,
      productTitle: item.title,
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final chatId = result.id;
    if (chatId == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(result.error ?? 'No se pudo abrir el chat')),
      );
      return;
    }
    final current = _availableProduct(request);
    if (current == null) return;
    final size = request.size == null ? '' : ', talla ${request.size}';
    final normalPrice = current.currentPrice < current.price
        ? '; precio normal ${formatBs(current.price)}'
        : '';
    final error = await chats.sendMessage(
      chatId,
      '¡Mío! Quiero ${current.title}$size × ${request.quantity} a '
      '${formatBs(current.currentPrice)} (precio del live «${live.title}»$normalPrice)',
      confirmDelivery: true,
      fromLiveClaim: true,
    );
    if (!mounted) return;
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    if (_room.canInteract && !_room.muted && !_room.ended && !_room.kicked) {
      unawaited(_announcePurchase(current.title));
    }
    // El cambio a vertical puede desmontar el State del live.
    final router = GoRouter.of(context);
    await widget.inPortrait(
      () => router.push<void>(
        '/chat/conversation/$chatId',
        extra: live.store.storeName,
      ),
    );
  }

  Future<void> _announcePurchase(String title) async {
    try {
      await _controller.comment('¡Mío! 🛍️ $title');
    } catch (_) {
      // El mensaje a la tienda ya fue enviado.
    }
  }

  Future<void> _replay(String url) async {
    try {
      final uri = Uri.parse(url);
      if ((uri.scheme == 'https' || uri.scheme == 'http') &&
          await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      // Algunos dispositivos no tienen una app asociada al formato.
    }
    _message('No se pudo abrir la repetición.');
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = liveRoomProvider(widget.id);
    final room = ref.watch(provider);
    ref.listen(provider.select((room) => room.lastPurchase), (_, purchase) {
      if (purchase != null) _message('¡Alguien compró ${purchase.title}!');
    });

    _lastLive = room.detail ?? widget.preview ?? _lastLive;
    final live = _lastLive;
    final error = const {
      'OPEN_FAILED',
      'VIDEO_FAILED',
      'JOIN_FAILED',
    }.contains(room.error?.code);
    final terminal = room.ended || room.kicked || live?.status == 'SCHEDULED';
    final replay = !room.kicked ? room.detail?.replayUrl : null;
    final showRoom = !terminal && !error && live != null;
    final sideInset = showRoom ? 0.0 : AppSpacing.sm;
    final tabs = widget.tabs;
    final tapOrigins = _tapOrigins;
    _tapOrigins = {};

    final content = DefaultTextStyle.merge(
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: AppColors.textInverse),
      child: IconTheme.merge(
        data: const IconThemeData(color: AppColors.textInverse),
        child: Stack(
          fit: StackFit.expand,
          children: [
            LiveKeepAwake(active: !terminal && !error),
            RepaintBoundary(
              child: room.detail != null
                  ? _viewerVideo
                  : AppNetworkImage(
                      url: live?.coverUrl,
                      cacheWidth: liveCoverWidth(context),
                    ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapUp: showRoom ? _tapVideo : null,
              child: ColoredBox(
                color: AppColors.liveBackdrop.withValues(alpha: .18),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  sideInset,
                  tabs == null ? AppSpacing.sm : LiveRoomHeader.tabsHeight,
                  sideInset,
                  AppSpacing.sm,
                ),
                child: terminal && live != null
                    ? LiveRoomStatus(
                        room: room,
                        live: live,
                        exit: widget.exit,
                        next: widget.next,
                        replay: replay == null || replay.isEmpty
                            ? null
                            : () => _replay(replay),
                      )
                    : error || live == null
                    ? Center(
                        child: LiveGlass(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!error)
                                  const SkeletonPulse(
                                    child: SkeletonBox(width: 180, height: 64),
                                  )
                                else ...[
                                  const Text('No se pudo abrir el live.'),
                                  LiveButton('Reintentar', () {
                                    ref.invalidate(
                                      liveDetailProvider(widget.id),
                                    );
                                    ref.invalidate(provider);
                                  }),
                                ],
                                LiveButton(
                                  'Salir',
                                  widget.exit,
                                  outlined: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : LiveBuyerOverlay(
                        key: ValueKey('overlay-${live.id}'),
                        live: live,
                        onStoreTap: () => widget.inPortrait<void>(() async {
                          if (!mounted) return;
                          final id = Uri.encodeComponent(live.store.id);
                          await context.push<void>('/store-profile/$id');
                        }),
                        room: room.buyerView,
                        text: _text,
                        menu: _commentMenu,
                        reply: _reply,
                        cancelReply: () => setState(() => _reply = null),
                        profile: (comment) => showLiveProfile(
                          context,
                          comment,
                          live.store.id,
                          (id) => widget.inPortrait<void>(() async {
                            if (mounted) {
                              await context.push<void>(
                                '/store-profile/${Uri.encodeComponent(id)}',
                              );
                            }
                          }),
                          liveId: widget.id,
                          openPerson: (id) => widget.inPortrait<void>(() async {
                            if (mounted) await context.push<void>(videoAuthorLocation(id));
                          }),
                        ),
                        showHint: widget.showHint,
                        likes: _localLikes,
                        tapOrigins: tapOrigins,
                        likesCount: max(
                          room.detail == null
                              ? live.likesCount
                              : room.likesCount,
                          _optimisticLikes,
                        ),
                        exit: widget.exit,
                        report: _report,
                        reportLive: () => showReportSheet(
                          context,
                          ref,
                          entityType: SupportEntityType.live,
                          relatedEntityId: live.id,
                          login: _login,
                        ),
                        share: _share,
                        like: _like,
                        send: _sendComment,
                        login: _login,
                        coins: () => widget.inPortrait(
                          () => context.push<void>('/lives/coins'),
                        ),
                        message: _message,
                        view: (item) => _product(item, buy: false),
                        buy: (item) => _product(item, buy: true),
                        consumeGift: (id) => _controller.consumeGift(id),
                      ),
              ),
            ),
            if (tabs != null)
              SafeArea(
                bottom: false,
                child: Align(alignment: Alignment.topCenter, child: tabs),
              ),
            if (_toast case final toast?)
              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: EdgeInsets.only(
                      top:
                          AppSpacing.xl +
                          kMinInteractiveDimension +
                          (tabs == null ? 0 : LiveRoomHeader.tabsHeight),
                    ),
                    child: IgnorePointer(
                      child: LiveGlass(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(toast, textAlign: TextAlign.center),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    return BuyerLiveSurface(child: content);
  }
}
