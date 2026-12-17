import 'dart:async';
import 'dart:convert';

import 'package:url_launcher/url_launcher.dart';
import '../../core/location/location_service.dart';
import '../../core/network/dto/pending_handoff.dart';
import '../../core/providers/orders_provider.dart';
import '../../core/widgets/v4/jota_map.dart';
import '../cart_checkout/presentation/widgets/coordinated_handoff.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/network/storage_repository.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_state.dart';
import '../../core/config/app_env.dart';
import '../../core/config/app_features.dart';
import '../../core/constants/app_enums.dart';
import '../../core/error/app_exception.dart';
import '../../core/network/api_call.dart';
import '../../core/widgets/report_sheet.dart';
import '../../core/widgets/user_block_actions.dart';
import '../../core/providers/chat_provider.dart';
import '../../core/realtime/realtime_events.dart';
import '../../core/realtime/socket_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/status_labels.dart';
import '../../core/widgets/jota_pressable.dart';
import 'chat_avatar.dart';
import 'domain/models/chat_session_model.dart';
import '../../core/network/dto/payment_qr.dart';
import '../catalog/presentation/screens/store_payment_qr_screen.dart';
import 'payment_qr_widgets.dart';
import '../../core/network/dto/app_config.dart';
import '../../core/network/dto/sale_offer.dart';
import '../../core/providers/catalog_provider.dart';
import '../../core/providers/sale_offer_provider.dart';
import '../cart_checkout/presentation/screens/checkout_screen.dart';
import 'open_chat.dart';
import 'sale_offer_widgets.dart';
import '../../core/v4/v4_providers.dart' show storePausedProvider;
import '../../core/v4/v4_widgets.dart';

/// Conversación conectada a chatMessagesProvider. En el backend los mensajes
/// llegan por Socket.io (JWT en handshake.auth.token).
class ConversationScreen extends ConsumerStatefulWidget {
  final String chatId;
  final String shopName;

  const ConversationScreen({
    super.key,
    required this.chatId,
    required this.shopName,
  });

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _handoffPoll;
  bool _offerBusy = false;
  bool _moderationBusy = false;
  bool _paymentBusy = false;

  Future<void> _sendPaymentProof() async {
    if (_paymentBusy) return;
    setState(() => _paymentBusy = true);
    try {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (sheet) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Galería'),
                onTap: () => Navigator.pop(sheet, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Cámara'),
                onTap: () => Navigator.pop(sheet, ImageSource.camera),
              ),
            ],
          ),
        ),
      );
      if (source == null || !mounted) return;
      final file = await pickPhoto(source: source);
      if (file == null || !mounted) return;
      final url = AppEnv.useMock
          ? 'data:image/jpeg;base64,${base64Encode(await file.readAsBytes())}'
          : await ref.read(storageRepositoryProvider).upload(file, UploadContext.chat);
      if (!mounted) return;
      if (url.isEmpty) throw ServerException('No se recibió la dirección de la imagen.');
      await ref.read(chatSessionsProvider.notifier).sendPaymentProof(widget.chatId, url);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorText(error))));
    } finally {
      if (mounted) setState(() => _paymentBusy = false);
    }
  }

  Future<void> _paymentAction({required bool markPaid}) async {
    if (_paymentBusy) return;
    setState(() => _paymentBusy = true);
    try {
      if (markPaid) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Marcar como pagado'),
            content: const Text(
              '¿Confirmas que recibiste el pago? El chat pasará a Concretados.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Confirmar'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
      }

      final chats = ref.read(chatSessionsProvider.notifier);
      if (markPaid) {
        await chats.markPaid(widget.chatId);
      } else {
        await chats.sendPaymentQr(widget.chatId);
      }
    } catch (error) {
      if (!mounted) return;
      final qrConflict = !markPaid && error is AppException && error.statusCode == 409;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(apiErrorText(error)),
          action: qrConflict
              ? SnackBarAction(
                  label: 'QR de cobro',
                  onPressed: () {
                    if (mounted) context.push(StorePaymentQrScreen.route);
                  },
                )
              : null,
        ),
      );
    } finally {
      if (mounted) setState(() => _paymentBusy = false);
    }
  }

  Future<void> _moderateUser(String action, String? userId, bool blocked) async {
    if (_moderationBusy) return;
    if (userId == null || userId.isEmpty) {
      showMissingModerationUser(context);
      return;
    }
    setState(() => _moderationBusy = true);
    try {
      if (action == 'report-user') {
        await showReportSheet(context, ref,
            entityType: SupportEntityType.user, relatedEntityId: userId);
        return;
      }
      final changed = await changeUserBlock(context, ref,
          userId: userId, block: !blocked);
      if (!changed || !mounted) return;
      if (!blocked && ModalRoute.of(context)?.isCurrent == true) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/chat');
        }
      }
    } finally {
      if (mounted) setState(() => _moderationBusy = false);
    }
  }

  Future<void> _offerAction(Future<void> Function() action) async {
    if (_offerBusy) return;
    setState(() => _offerBusy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) v4Snack(context, error);
    } finally {
      if (mounted) setState(() => _offerBusy = false);
    }
  }

  Future<void> _payOffer(SaleOfferDto offer) async {
    if (!AppFeatures.paymentsEnabled) return;
    final intentId = await ref.read(saleOfferActionsProvider).pay(offer);
    if (!mounted) return;
    await context.push<void>('/checkout/payment', extra: PaymentArgs(intentId: intentId, chatId: widget.chatId));
    if (!mounted) return;
    if (AppEnv.useMock) ref.read(saleOfferActionsProvider).syncMock(widget.chatId);
    ref.invalidate(chatOffersProvider(widget.chatId));
    if (AppEnv.useApi) await ref.read(chatSessionsProvider.notifier).load();
  }

  @override
  void initState() {
    super.initState();
    // API: al llegar arriba se piden los mensajes anteriores (`before`).
    _scrollController.addListener(_maybeLoadOlder);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      ref.read(chatSessionsProvider.notifier).markAsRead(widget.chatId);
      if (AppEnv.useApi) {
        // Historial + unirse a la sala para recibir `newMessage`.
        ref.read(socketServiceProvider.notifier).joinChat(widget.chatId);
        await Future.wait([
          ref.read(chatMessagesProvider.notifier).load(widget.chatId),
          ref.read(chatSessionsProvider.notifier).load(),
        ]);
        if (!mounted) return;
      }
      _handoffPoll = Timer.periodic(const Duration(seconds: 20), (_) async {
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        if (AppEnv.useMock) {
          ref.read(saleOfferActionsProvider).syncMock(widget.chatId);
          return;
        }
        ref.invalidate(chatOffersProvider(widget.chatId));
        final explicit = GoRouterState.of(context).uri.queryParameters['orderId'];
        final orderId = explicit ?? ref.read(chatByIdProvider(widget.chatId))?.orderId;
        if (orderId != null) await ref.read(ordersProvider.notifier).loadOrder(orderId);
        if (mounted) await ref.read(chatSessionsProvider.notifier).load();
      });
      _scrollToBottom(animate: false);
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.selectionClick();
    _messageController.clear();
    await _sendText(text);
  }

  Future<void> _sendText(String text) async {
    final warning = await ref.read(chatSessionsProvider.notifier).sendMessage(widget.chatId, text);
    if (warning != null && mounted) {
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(warning), action: storePausedSnackAction(context, warning)));
    }
  }

  Future<void> _maybeLoadOlder() async {
    if (!AppEnv.useApi || !_scrollController.hasClients) return;
    if (_scrollController.position.pixels > 80) return;
    final notifier = ref.read(chatMessagesProvider.notifier);
    if (!notifier.hasOlder(widget.chatId)) return;
    final before = _scrollController.position.maxScrollExtent;
    final added = await notifier.loadOlder(widget.chatId);
    if (added == 0 || !mounted) return;
    // Mantiene a la vista el mismo mensaje después de agregar arriba.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final delta = _scrollController.position.maxScrollExtent - before;
      _scrollController.jumpTo(_scrollController.position.pixels + delta);
    });
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (animate && !AppMotion.reduced(context)) {
        _scrollController.animateTo(target, duration: AppMotion.base, curve: AppMotion.easeOut);
      } else {
        _scrollController.jumpTo(target);
      }
    });
  }

  String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _handoffPoll?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool _sharingLocation = false;

  Future<void> _shareLocation() async {
    if (_sharingLocation) return;
    setState(() => _sharingLocation = true);
    try {
      final gps = await LocationService.current();
      if (!mounted) return;
      final point = await pickPointOnMap(
        context,
        initial: gps ?? const GeoPoint(-16.5, -68.15),
        title: 'Compartir ubicación',
        hint: 'Mueve el mapa para elegir el punto que quieres enviar al chat.',
      );
      if (!mounted || point == null) return;
      await ref.read(chatMessagesProvider.notifier).sendLocation(widget.chatId, point.lat, point.lng);
    } catch (error) {
      if (!mounted) return;
      if (error is AppException && error.statusCode == 403 && !error.isStorePaused) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(chatBlockedMessage)),
        );
      } else {
        v4Snack(context, error);
      }
    } finally {
      if (mounted) setState(() => _sharingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isSeller = authState is AuthAuthenticated &&
        (authState.activeRole == AppRole.seller || authState.activeRole == AppRole.storeManager);
    final chat = ref.watch(chatByIdProvider(widget.chatId));
    final messages = ref.watch(conversationMessagesProvider(widget.chatId));
    final counterpartKind = chat?.myRole == ChatRole.seller ? MessageKind.buyer : MessageKind.seller;
    final counterpartUserId = chat?.counterpartUserId ?? messages.reversed
        .where((message) => !message.isMine && message.kind == counterpartKind)
        .map((message) => message.senderId)
        .whereType<String>()
        .firstOrNull;
    final blocks = counterpartUserId != null ? ref.watch(blockedUsersProvider) : null;
    final blocked = blocks?.value?.any((user) => user.id == counterpartUserId) ?? false;
    final offers = chat?.productId == null ? null : ref.watch(chatOffersProvider(widget.chatId));
    final byOfferId = {for (final offer in offers?.value ?? const <SaleOfferDto>[]) offer.id: offer};
    final active = (offers?.value ?? [if (chat?.activeOffer != null) chat!.activeOffer!]).where(
      (offer) => (offer.status == SaleOfferStatus.paying && offer.orderId != null) ||
          (offer.status == SaleOfferStatus.pending && offer.expiresAt.isAfter(DateTime.now())),
    ).firstOrNull;
    final productId = chat?.productId;
    final asStore = chat?.myRole == ChatRole.seller;
    final product = asStore && productId != null ? ref.watch(productByIdProvider(productId)) : null;
    final productDetail = AppEnv.useApi && asStore && productId != null
        ? ref.watch(productDetailProvider(productId)) : null;
    final config = ref.watch(appConfigProvider).value ?? AppConfigDto.defaults;
    final query = GoRouterState.of(context).uri.queryParameters;
    final orderId = query['orderId'] ?? chat?.orderId;
    final sellerView = chat == null ? query['as'] == 'seller' || isSeller : asStore;
    final handoffRole = sellerView ? HandoffRole.seller : HandoffRole.buyer;
    final paused = ref.watch(storePausedProvider) && handoffRole == HandoffRole.seller;
    // La sesión solo identifica la primera orden; el servidor valida si hay
    // un pedido pagado en curso en las conversaciones con orden vinculada.
    final blockReply = paused && chat != null && orderId == null && active?.orderId == null;
    if (orderId != null) ref.watch(orderLoaderProvider(orderId));
    final order = orderId == null ? null : ref.watch(orderByIdProvider(orderId));
    final strikes = messages.reversed.where((message) => message.isMine && message.strikes != null).firstOrNull?.strikes;
    final name = chat?.counterpartName ?? widget.shopName;
    final textTheme = Theme.of(context).textTheme;

    // Socket: el filtro ocultó un mensaje propio o el servidor respondió `error`.
    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (_, next) {
      final event = next.value;
      if (AppEnv.useApi &&
          ((event is ChatInboxEvent && event.chatSessionId == widget.chatId) ||
              event is PaymentConfirmedEvent || event is NewPaidOrderEvent)) {
        ref.invalidate(chatOffersProvider(widget.chatId));
        if (event is! ChatInboxEvent || event.kind == MessageKind.system) {
          unawaited(ref.read(chatSessionsProvider.notifier).load());
        }
      }
      final text = switch (event) {
        ChatWarningEvent(:final chatSessionId, :final message) when chatSessionId == null || chatSessionId == widget.chatId => message,
        _ => null,
      };
      if (text != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(text), action: storePausedSnackAction(context, text)));
      }
    });
    ref.listen<List<ChatMessage>>(conversationMessagesProvider(widget.chatId), (prev, next) {
      // Solo un mensaje nuevo al final (no los anteriores que se agregan arriba).
      final newAtEnd = next.isNotEmpty && (prev == null || prev.isEmpty || prev.last.id != next.last.id);
      if (AppEnv.useApi && newAtEnd &&
          (next.last.kind == MessageKind.saleOffer || next.last.kind == MessageKind.system)) {
        ref.invalidate(chatOffersProvider(widget.chatId));
      }
      if ((prev?.length ?? 0) < next.length && newAtEnd) {
        _scrollToBottom();
        // Mensaje entrante mientras la conversación está abierta: ya leído.
        if (!next.last.isMine) {
          ref.read(chatSessionsProvider.notifier).markAsRead(widget.chatId);
        }
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        centerTitle: false,
        title: Row(
          children: [
            ChatAvatar(name: name, url: chat?.counterpartAvatarUrl, radius: 16),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: textTheme.headlineSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (chat != null)
                    Text(
                      chat.stage.label,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (!sellerView || chat != null)
            PopupMenuButton<String>(
              tooltip: 'Más opciones',
              enabled: !_moderationBusy,
              onSelected: (value) async {
                if (value == 'store' && chat != null) {
                  context.push('/store-profile/${chat.counterpartId}');
                } else if (value == 'report') {
                  context.push('/support/report');
                } else {
                  await _moderateUser(value, counterpartUserId, blocked);
                }
              },
              itemBuilder: (_) => [
                if (!sellerView) ...const [
                  PopupMenuItem(value: 'store', child: Text('Ver tienda')),
                  PopupMenuItem(value: 'report', child: Text('Reportar un pedido')),
                ],
                if (chat != null && (counterpartUserId == null || counterpartUserId != Session.userId)) ...[
                  const PopupMenuItem(value: 'report-user', child: Text('Reportar usuario')),
                  PopupMenuItem(
                    value: 'block',
                    child: Text(blocked ? 'Desbloquear' : 'Bloquear usuario'),
                  ),
                ],
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          if (order != null && order.isCoordinated)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: const BoxDecoration(color: AppColors.surface, border: Border(bottom: BorderSide(color: AppColors.border))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (order.size != null) Text('Talla ${order.size}'),
                  CoordinatedHandoff(
                    key: ValueKey(order.id),
                    order: order,
                    compact: true,
                    role: handoffRole,
                  ),
                ],
              ),
            ),
          if (strikes != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xs),
              child: Text('Tienes $strikes de 3 advertencias'),
            ),
          if (chat?.productId != null)
            _ProductHeader(
              title: chat!.productTitle,
              onTap: () => context.push('/product/${chat.productId}', extra: 'chat'),
            ),
          if (!paused && chat?.productId != null && order?.isCoordinated != true)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Text(AppFeatures.paymentsEnabled && handoffRole == HandoffRole.seller
                  ? 'Crea la tarjeta de venta cuando acuerden el pedido'
                  : chatPurchaseNotice),
            ),
          if (!AppFeatures.paymentsEnabled &&
              asStore && !paused && productId != null && orderId == null &&
              !messages.any((message) => message.text == coordinatedSaleNotice))
            TextButton(
              onPressed: _offerBusy
                  ? null
                  : () => _offerAction(() => _sendText(coordinatedSaleNotice)),
              child: const Text('Marcar venta coordinada'),
            ),
          if (AppFeatures.paymentsEnabled && offers?.hasError == true && offers?.value == null)
            TextButton(
              onPressed: () => ref.invalidate(chatOffersProvider(widget.chatId)),
              child: const Text('No se pudieron actualizar las tarjetas. Reintentar'),
            ),
          if (AppFeatures.paymentsEnabled && asStore && !paused && (chat?.stage == ChatStage.consultaNueva || chat?.stage == ChatStage.porConcretar))
            if (active?.status == SaleOfferStatus.pending)
              TextButton(
                onPressed: _offerBusy ? null : () => _offerAction(
                  () => ref.read(saleOfferActionsProvider).cancel(active!),
                ),
                child: const Text('Cancelar tarjeta'),
              )
            else if (active == null && chat?.orderId == null)
              TextButton(
                onPressed: _offerBusy || product == null || productDetail?.isLoading == true ||
                    (AppEnv.useApi && offers?.hasValue != true) ? null : () => _offerAction(() async {
                  final selection = await showSaleOfferSheet(context, product, config);
                  if (!mounted || selection == null || ref.read(storePausedProvider)) return;
                  await ref.read(saleOfferActionsProvider).create(
                    widget.chatId, product, selection.quantity, selection.variant, size: selection.size,
                  );
                }),
                child: const Text('Crear tarjeta de venta'),
              ),
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        'Escribe tu consulta a $name. No compartas teléfonos, enlaces ni datos bancarios: esos mensajes se ocultan y suman una infracción (con 3 se suspende la cuenta). '
                        '${AppFeatures.paymentsEnabled ? 'Paga siempre con QR dentro de Jast.' : ''}',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(color: AppColors.textTertiary),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final m = messages[index];
                      Widget withAvatar(Widget bubble) {
                        final incoming = switch (m.kind) {
                          MessageKind.system => false,
                          MessageKind.buyer || MessageKind.paymentProof => sellerView,
                          MessageKind.location => sellerView
                              ? m.senderId != null && m.senderId == chat?.counterpartUserId
                              : !m.isMine,
                          _ => !sellerView,
                        };
                        if (!incoming || m.isMine) return bubble;
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            ChatAvatar(name: name, url: chat?.counterpartAvatarUrl, radius: 14),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(child: bubble),
                          ],
                        );
                      }

                      if (m.kind == MessageKind.saleOffer) {
                        final id = m.meta?['offerId'] ?? m.offer?.id;
                        final offer = byOfferId[id] ?? m.offer;
                        if (!AppFeatures.paymentsEnabled) {
                          return _Bubble(
                            text: coordinatedSaleNotice,
                            isMine: false,
                            time: _time(m.sentAt),
                            kind: MessageKind.system,
                          );
                        }
                        if (offer != null) {
                          return withAvatar(SaleOfferBubble(
                            offer: offer,
                            onPay: handoffRole == HandoffRole.buyer && !_offerBusy
                                ? () => _offerAction(() => _payOffer(offer)) : null,
                          ));
                        }
                      }
                      return withAvatar(_Bubble(
                        text: m.text,
                        isMine: m.isMine || (handoffRole == HandoffRole.seller && m.kind == MessageKind.autoReply),
                        time: _time(m.sentAt), kind: m.kind,
                        senderName: m.senderName, meta: m.meta, showDisclaimer: m.showDisclaimer,
                      ));
                    },
                  ),
          ),
          StorePaymentActions(
            asStore: asStore,
            stage: chat?.stage,
            busy: _paymentBusy,
            onSendQr: () => _paymentAction(markPaid: false),
            onSendProof: chat?.myRole == ChatRole.buyer && !blockReply ? _sendPaymentProof : null,
            onMarkPaid: () => _paymentAction(markPaid: true),
          ),
          if (blockReply)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: V4Notice(
                  tone: V4Tone.warning,
                  text: AppFeatures.paymentsEnabled
                      ? 'Tu tienda está pausada: activa tu plan para responder.'
                      : 'Tu tienda está pausada. Contacta con soporte para reactivarla.',
                  action: AppFeatures.paymentsEnabled
                      ? TextButton(
                          onPressed: () => context.push('/subscriptions/mine'),
                          child: const Text('Mi plan'),
                        )
                      : null,
                ),
              ),
            )
          else
            _InputArea(controller: _messageController, onSend: _sendMessage, onShareLocation: _sharingLocation ? null : _shareLocation),
        ],
      ),
    );
  }
}

class _ProductHeader extends StatelessWidget {
  const _ProductHeader({required this.title, required this.onTap});
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return JotaPressable(
      onTap: onTap,
      scale: 0.99,
      child: Container(
        color: AppColors.surface,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin, vertical: AppSpacing.sm),
        child: Row(
          children: [
            const Icon(Icons.sell_outlined, size: 16, color: AppColors.textTertiary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.isMine, required this.time, this.kind = MessageKind.buyer, this.senderName, this.meta, this.showDisclaimer = false});
  final String text;
  final bool isMine;
  final String time;
  final MessageKind kind;
  final String? senderName;
  final Map<String, dynamic>? meta;
  final bool showDisclaimer;

  /// Etiqueta de autor: respuesta automática o encargado de la tienda.
  String? get _author => switch (kind) {
        MessageKind.autoReply => 'Respuesta automática',
        MessageKind.staff => senderName == null ? 'Encargado de la tienda' : 'Encargado · $senderName',
        MessageKind.system => 'Jast',
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hidden = ChatFilter.isHidden(text);
    final system = kind == MessageKind.system;
    final lat = meta?['lat'];
    final lng = meta?['lng'];
    final point = kind == MessageKind.location && lat is num && lng is num &&
        lat.abs() <= 90 && lng.abs() <= 180
        ? GeoPoint(lat.toDouble(), lng.toDouble()) : null;
    // El mensaje ocultado por el filtro va al centro como aviso: a veces el
    // back lo devuelve sin el remitente y se dibujaba como si lo hubiera
    // escrito la tienda (prueba 30-10).
    return Align(
      alignment: hidden || system ? Alignment.center : (isMine ? Alignment.centerRight : Alignment.centerLeft),
      child: Column(
        crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
        decoration: BoxDecoration(
          // flaggedByFilter: estilo de advertencia.
          color: hidden
              ? AppColors.warningLight
              : isMine
                  ? AppColors.primary
                  : (kind == MessageKind.autoReply || system ? AppColors.primaryLight : AppColors.surface),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.lg),
            topRight: const Radius.circular(AppRadius.lg),
            bottomLeft: Radius.circular(isMine || hidden ? AppRadius.lg : AppRadius.sm),
            bottomRight: Radius.circular(isMine && !hidden ? AppRadius.sm : AppRadius.lg),
          ),
          border: hidden ? Border.all(color: AppColors.warning) : (isMine ? null : Border.all(color: AppColors.border)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm + 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (_author != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    _author!,
                    style: textTheme.labelSmall?.copyWith(
                      color: isMine ? AppColors.textInverseMuted : AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            if (kind == MessageKind.paymentProof)
              PaymentProofMessage(
                imageUrl: meta?['imageUrl']?.toString(),
                foreground: isMine ? AppColors.textInverse : AppColors.textPrimary,
              )
            else if (kind == MessageKind.paymentQr)
              PaymentQrMessage(
                qr: PaymentQrDto.fromJson(meta ?? const {}),
                foreground: isMine ? AppColors.textInverse : AppColors.textPrimary,
              )
            else if (point != null)
              SizedBox(
                width: 215,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(meta?['label']?.toString() ?? point.label,
                        style: textTheme.bodyMedium?.copyWith(color: isMine ? AppColors.textInverse : AppColors.textPrimary)),
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: isMine ? AppColors.textInverse : AppColors.primaryDark),
                      onPressed: () async {
                        final uri = Uri.https('www.google.com', '/maps/search/', {
                          'api': '1', 'query': '${point.lat},${point.lng}',
                        });
                        final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
                        if (!opened && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo abrir Maps')));
                        }
                      },
                      icon: const Icon(Icons.place_outlined),
                      label: const Text('Abrir en Maps'),
                    ),
                  ],
                ),
              )
            else Text(
              ChatFilter.display(text),
              style: textTheme.bodyLarge?.copyWith(
                color: hidden ? AppColors.warningDark : (isMine ? AppColors.textInverse : AppColors.textPrimary),
                fontStyle: hidden ? FontStyle.italic : null,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              time,
              style: textTheme.bodySmall?.copyWith(
                color: hidden ? AppColors.textTertiary : (isMine ? AppColors.textInverseMuted : AppColors.textTertiary),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
      if (showDisclaimer)
        const SizedBox(
          width: 240,
          child: Chip(
            label: Text('Si la compra se hace por fuera de la app, Jast no se hace responsable de estafas'),
          ),
        ),
      ]),
    );
  }
}

class _InputArea extends StatelessWidget {
  const _InputArea({required this.controller, required this.onSend, this.onShareLocation});
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback? onShareLocation;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Compartir ubicación',
              icon: const Icon(Icons.add_location_alt_outlined),
              onPressed: onShareLocation,
            ),
            Expanded(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: 'Escribe un mensaje',
                  filled: true,
                  fillColor: AppColors.surfaceContainerLow,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
                textCapitalization: TextCapitalization.sentences,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.filled(
              tooltip: 'Enviar',
              onPressed: onSend,
              icon: const Icon(Icons.send_rounded, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textInverse,
                minimumSize: const Size(48, 48),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
