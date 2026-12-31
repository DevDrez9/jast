import '../../core/config/app_features.dart';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/chat/domain/models/chat_session_model.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../config/app_env.dart';
import '../mock/fixtures/handoff_fixtures.dart';
import '../mock/fixtures/social_fixtures.dart' show chatVideoFixture;
import '../constants/app_enums.dart';
import '../mock/mock_seeds.dart';
import '../error/app_exception.dart';
import '../network/api/chat_api.dart';
import '../network/api/payment_qr_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import '../network/dto/sale_offer.dart';
import '../network/mappers/social_dto_mappers.dart';
import '../realtime/realtime_events.dart';
import '../realtime/socket_service.dart';
import '../utils/formatters.dart';
import 'admin_provider.dart';
import 'catalog_provider.dart';
import 'logistics_provider.dart';
import 'orders_provider.dart';
import 'store_provider.dart';

const chatBlockedMessage = 'No puedes enviar mensajes a este usuario';

/// Moderación del chat en el demo. Oculta insultos y enlaces ajenos a
/// WhatsApp. Tres infracciones suspenden la cuenta.
class ChatFilter {
  static const hiddenPrefix = '[MENSAJE OCULTO';
  static const maxStrikes = 3;

  static final _link = RegExp(
    r'''(?:[a-z][a-z\d+.-]*://|//|www\.)[^\s<>"'(),;]+|(?:[\w-]+\.)+(?:[a-z]{2,63}(?=[:/?#@])|com|bo|net|org|me|ly|info|biz|dev|app|link|shop|store|site|online|xyz|io|co|tv|gg|gl)\b[^\s<>"'(),;]*''',
    caseSensitive: false,
  );

  static bool _isWhatsappLink(String value) {
    final link = value.replaceFirst(RegExp(r'\.+$'), '');
    final uri = Uri.tryParse(
      link.contains('://') ? link : 'https://${link.replaceFirst(RegExp(r'^//'), '')}',
    );
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.userInfo.isNotEmpty || uri.hasPort) return false;
    return uri.host == 'wa.me' || uri.host == 'whatsapp.com' ||
        uri.host.endsWith('.whatsapp.com');
  }

  static const _insults = ['idiota', 'estupido', 'estúpido', 'imbecil', 'imbécil', 'pendejo', 'cojudo', 'mierda'];

  /// Devuelve el motivo si el mensaje debe ocultarse, o null.
  static String? reason(String text) {
    final lower = text.toLowerCase();
    if (_link.allMatches(lower).any((match) => !_isWhatsappLink(match.group(0)!))) {
      return 'enlaces externos';
    }
    if (_insults.any(lower.contains)) return 'lenguaje ofensivo';
    return null;
  }

  static bool isHidden(String text) => text.startsWith(hiddenPrefix);

  static final _hiddenTag = RegExp(r'\[MENSAJE OCULTO[^\]]*\]');

  /// Texto para mostrar en vez del crudo del back
  /// («[MENSAJE OCULTO: Infracción de políticas de seguridad detectada]»).
  static String display(String text) {
    if (!isHidden(text)) return text;
    final why = RegExp(r'contenía ([^\]]+)').firstMatch(text)?.group(1);
    return why == null
        ? 'Mensaje oculto: tenía un dato que no se permite en el chat.'
        : 'Mensaje oculto: contenía $why.';
  }

  /// Vista previa en la bandeja: «Tú: Mensaje oculto».
  static String preview(String text) => text.replaceAll(_hiddenTag, 'Mensaje oculto');
}

/// Conversaciones. Demo: semillas en memoria. API: `GET /chat/sessions`
/// (con `lastMessage`, `unreadCount` y `myRole`) + Socket.IO para los
/// mensajes nuevos.
class ChatSessionsNotifier extends StateNotifier<List<ChatSessionModel>> {
  ChatSessionsNotifier(this._ref, {bool loggedIn = false}) : super(AppEnv.useMock ? MockSeeds.chatSessions() : const []) {
    if (AppEnv.useApi && loggedIn) load();
  }

  final Ref _ref;

  final _mockReplyTimers = <Timer>{};
  ChatApi get _api => _ref.read(chatApiProvider);
  String get _myUserId => Session.userId ?? '';
  final Set<String> _seen = {};

  int _archiveVersion = 0;

  Future<bool> setArchived(String id, bool value) async {
    if (!mounted) return false;
    try {
      if (AppEnv.useApi && !await _api.setArchived(id, value)) return false;
      if (!mounted) return false;
      _archiveVersion++;
      state = [for (final c in state) c.id == id ? c.copyWith(archived: value) : c];
      return true;
    } catch (_) {
      return false;
    }
  }

  /// GET /chat/sessions. Con [silent] en false el error llega a quien llama
  /// (la bandeja lo muestra con «Reintentar» en vez de parecer vacía).
  Future<void> load({bool archived = false, bool silent = true}) async {
    final version = _archiveVersion;
    if (AppEnv.useMock) return;
    final auth = _ref.read(authProvider);
    final store = auth is AuthAuthenticated && (auth.isSeller || auth.isStoreManager);
    try {
      Future<List<ChatSessionListItemDto>> fetch(String role) async {
        try {
          return await _api.getMySessions(role: role, archived: archived);
        } on AppException catch (error) {
          // Servidores anteriores con validación estricta de parámetros.
          if (error.statusCode != 400) rethrow;
          if (archived) return const [];
          return _api.getMySessions(role: role);
        }
      }

      // `?role=buyer` y, si atiende una tienda, `?role=seller`.
      final byId = <String, ChatSessionModel>{
        for (final c in await fetch('buyer'))
          if (c.archived == archived) c.id: c.toDomain(myUserId: _myUserId),
      };
      if (store) {
        for (final c in await fetch('seller')) {
          if (c.archived != archived) continue;
          byId[c.id] = c.toDomain(myUserId: _myUserId);
        }
      }
      if (!mounted || version != _archiveVersion) return;
      for (final c in state) {
        if (c.archived != archived) byId.putIfAbsent(c.id, () => c);
      }
      final list = byId.values.toList()..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
      if (mounted) state = list;
    } catch (_) {
      if (archived || !silent) rethrow;
    }
  }

  /// Abre (o recupera) la conversación. API: el comprador usa
  /// `POST /chat/sessions { productId }`; la tienda (dueño o encargado),
  /// desde una venta pagada, `POST /chat/sessions { orderId }`. El back es
  /// idempotente: si ya había conversación devuelve la misma. Devuelve el
  /// id o el error.
  Future<({String? id, String? error})> open({
    required String counterpartId,
    required String counterpartName,
    String? productId,
    String productTitle = '',
    String? orderId,
  }) async {
    final asStore = _actingAsStore;
    final fromSale = asStore && orderId != null && orderId.isNotEmpty;
    if (asStore && !fromSale && (productId == null || productId.isEmpty)) {
      return (id: null, error: 'Escríbele al comprador desde el detalle de la venta');
    }
    if (AppEnv.useMock) {
      return (
        id: openOrCreate(
          counterpartId: counterpartId,
          counterpartName: counterpartName,
          productId: productId,
          productTitle: productTitle,
          myRole: fromSale ? ChatRole.seller : ChatRole.buyer,
        ),
        error: null,
      );
    }
    // La tienda inicia el chat desde la venta (`{ orderId }`, orden pagada).
    if (fromSale) {
      try {
        final session = await _api.createSession(CreateChatSessionDto(orderId: orderId));
        await load();
        return (id: session.id, error: null);
      } catch (e) {
        return (id: null, error: apiErrorText(e));
      }
    }
    if (productId == null || productId.isEmpty) {
      return (id: null, error: 'Escribe a la tienda desde uno de sus productos');
    }
    try {
      final session = await _api.createSession(CreateChatSessionDto(productId: productId));
      await load();
      if (mounted) {
        final chat = byId(session.id);
        if (chat == null) {
          state = [
            ChatSessionModel(
              id: session.id,
              counterpartId: session.sellerId,
              counterpartName: counterpartName,
              productId: productId,
              productTitle: productTitle,
              orderId: session.orderId,
              lastMessage: '',
              lastMessageAt: session.updatedAt,
              unread: 0,
              stage: session.stage,
              isNew: session.isNew,
              archived: session.archived,
              activeOffer: session.activeOffer,
            ),
            ...state,
          ];
        } else if (session.isNew) {
          state = [for (final chat in state) if (chat.id == session.id) chat.copyWith(isNew: true) else chat];
        }
      }
      return (id: session.id, error: null);
    } catch (e) {
      return (id: null, error: apiErrorText(e));
    }
  }

  bool get _actingAsStore {
    final auth = _ref.read(authProvider);
    return auth is AuthAuthenticated && (auth.activeRole == AppRole.seller || auth.activeRole == AppRole.storeManager);
  }

  void applyMockOffer(SaleOfferDto offer, {bool created = false, bool clearOrder = false}) {
    final active = offer.status == SaleOfferStatus.pending || offer.status == SaleOfferStatus.paying;
    state = [
      for (final chat in state)
        if (chat.id == offer.chatSessionId)
          chat.copyWith(
            activeOffer: offer,
            clearActiveOffer: !active,
            orderId: offer.orderId,
            clearOrder: clearOrder,
            stage: created ? ChatStage.porConcretar : chat.stage,
            lastMessageKind: created ? MessageKind.saleOffer : null,
            lastMessageAt: created ? offer.createdAt : null,
          )
        else chat,
    ];
    if (created) {
      _ref.read(chatMessagesProvider.notifier).add(
        offer.chatSessionId, 'Tarjeta de venta', isMine: true,
        kind: MessageKind.saleOffer, offer: offer, meta: {'offerId': offer.id},
      );
    }
  }

  /// Mensaje que llegó por el socket (`newMessage`, `inboxMessage`,
  /// `storeMessage`): actualiza la vista previa y los no leídos. Si la
  /// conversación no está en la lista, la vuelve a pedir.
  void applyIncoming(MessageEntity m) {
    // El mismo mensaje puede llegar por `newMessage` y por `inboxMessage`.
    if (!_seen.add(m.id)) return;
    final chat = byId(m.chatSessionId);
    if (chat == null) {
      load();
      return;
    }
    final mine = m.senderId != null && m.senderId == _myUserId;
    state = [
      for (final c in state)
        if (c.id == m.chatSessionId)
          c.copyWith(
            lastMessage: m.content,
            activeOffer: m.offer,
            stage: c.stage == ChatStage.consultaNueva &&
                (m.offer != null || m.kind == MessageKind.seller || m.kind == MessageKind.staff)
                ? ChatStage.porConcretar : c.stage,
            lastMessageAt: m.createdAt,
            lastMessageKind: m.kind,
            lastMessageIsMine: mine,
            unread: mine ? c.unread : c.unread + 1,
          )
        else
          c,
    ]..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
  }

  /// Devuelve la conversación con ese interlocutor (y producto, si se indica)
  /// o crea una nueva. Así "Contactar" nunca abre un chat vacío sin sesión.
  String openOrCreate({
    required String counterpartId,
    required String counterpartName,
    String? productId,
    String productTitle = '',
    ChatRole myRole = ChatRole.buyer,
  }) {
    for (final chat in state) {
      final sameProduct = productId == null || chat.productId == productId;
      if (chat.myRole == myRole && chat.counterpartId == counterpartId && sameProduct &&
          (chat.stage == ChatStage.consultaNueva || chat.stage == ChatStage.porConcretar)) {
        return chat.id;
      }
    }
    final id = 'chat_${DateTime.now().millisecondsSinceEpoch}';
    state = [
      ChatSessionModel(
        id: id,
        counterpartId: counterpartId,
        counterpartName: counterpartName,
        myRole: myRole,
        productId: productId,
        productTitle: productTitle,
        lastMessage: '',
        lastMessageAt: DateTime.now(),
        unread: 0,
        stage: ChatStage.consultaNueva,
        isNew: true,
      ),
      ...state,
    ];
    // Conversación nueva (`isNew: true`): si la tienda tiene respuesta
    // automática, llega un AUTO_REPLY con los datos del producto.
    // La sala de la tienda recibe `newChatSession`.
    _ref.read(realtimeBusProvider).emit(NewChatSessionEvent(chatSessionId: id));
    final reply = myRole == ChatRole.buyer ? _autoReplyFor(counterpartId, productId) : null;
    if (reply != null) {
      _ref.read(chatMessagesProvider.notifier).add(id, reply, isMine: false, kind: MessageKind.autoReply);
      _touch(id, reply, incrementUnread: true, kind: MessageKind.autoReply);
    }
    return id;
  }

  /// Texto del AUTO_REPLY: saludo + precio, oferta, stock, tallas, medidas y
  /// envío estimado a la dirección predeterminada.
  String? _autoReplyFor(String sellerId, String? productId) {
    final productGreeting = productId == null ? null : _ref.read(productByIdProvider(productId))?.chatGreeting;
    if (productGreeting != null && productGreeting.trim().isNotEmpty) return productGreeting;
    final isMine = sellerId == CatalogMockData.currentSellerId;
    final profile = _ref.read(storeProfileProvider);
    // Mock: la tienda propia usa su configuración; TechZone, MacCenter y
    // Tejidos Illimani la tienen activada.
    final enabled = isMine ? profile.autoReplyEnabled : const {'seller_1', 'seller_2', 'seller_4'}.contains(sellerId);
    if (!enabled) return null;
    final greeting = isMine
        ? (profile.autoReplyTemplate ?? kDefaultAutoReply)
        : '¡Hola! Gracias por escribir a ${CatalogMockData.sellerOf(sellerId)?.storeName ?? 'la tienda'}.';
    if (productId == null) return greeting;
    final product = _ref.read(productByIdProvider(productId));
    if (product == null) return greeting;
    final lines = <String>[
      greeting,
      '',
      '• ${product.title}',
      product.hasOffer
          ? '• Precio: ${formatBs(product.finalPrice)} (antes ${formatBs(product.price)}, -${product.discountText})'
          : '• Precio: ${formatBs(product.price)}',
      '• Stock: ${product.stockAvailable > 0 ? '${product.stockAvailable} disponibles' : 'agotado'}',
      if (product.variants.isNotEmpty) '• Opciones: ${product.variants.join(', ')}',
      if (product.measurements != null && !product.measurements!.isEmpty)
        '• Medidas (cm): ${product.measurements!.sizes.entries.map((e) => '${e.key} ${e.value.entries.map((m) => '${CatalogMockData.measurementLabel(m.key).toLowerCase()} ${m.value.toStringAsFixed(0)}').join('/')}').join(' · ')}',
    ];
    final address = _ref.read(defaultAddressProvider);
    if (address != null && _ref.read(AppFeatures.deliveryEnabled)) {
      final quote = quoteShipping(
        lines: [PurchaseLine(product: product, quantity: 1)],
        address: address,
        pickups: _ref.read(storePickupsProvider),
        rates: _ref.read(deliveryRatesProvider),
        intercity: _ref.read(intercityRatesProvider),
      );
      if (quote.error == null && quote.shipments.isNotEmpty) {
        // Backend: «Envío a La Paz: Bs 15.00 (prioritario: Bs 25.00)».
        final priority = quote.priorityTotalFee;
        lines.add('• Envío a ${address.city}: ${formatBs(quote.totalFee)}'
            '${priority != null ? ' (prioritario: ${formatBs(priority)})' : ''}');
      }
    }
    return lines.join('\n');
  }

  /// Envía un mensaje (Socket.IO `sendMessage`, máx. 2000 caracteres).
  /// Aplica el filtro de seguridad y avanza la etapa automáticamente:
  /// al 5º mensaje la conversación pasa a POR_CONCRETAR. Devuelve un aviso
  /// para mostrar si el mensaje fue ocultado.
  Future<void> sendPaymentQr(String chatId) async {
    final messages = _ref.read(chatMessagesProvider.notifier);
    if (AppEnv.useMock) {
      final qr = await _ref.read(paymentQrApiProvider).load();
      if (!mounted) return;
      if (!qr.hasImage || qr.isExpiredAt(DateTime.now())) {
        throw ServerException(
          qr.hasImage
              ? 'Tu QR de cobro venció, sube uno nuevo'
              : 'Primero sube tu QR de cobro',
          statusCode: 409,
        );
      }
      messages.add(
        chatId,
        'QR de pago',
        isMine: true,
        kind: MessageKind.paymentQr,
        meta: qr.toJson(),
      );
      _touch(chatId, 'QR de pago', isMine: true, kind: MessageKind.paymentQr);
      return;
    }
    await _api.sendPaymentQr(chatId);
    if (!mounted) return;
    await Future.wait([messages.load(chatId), load()]);
  }

  Future<void> sendPaymentProof(String chatId, String imageUrl) async {
    if (byId(chatId)?.myRole != ChatRole.buyer) {
      throw ServerException('Solo el comprador puede enviar un comprobante.');
    }
    if (AppEnv.useMock) {
      const label = 'Comprobante de pago';
      _ref.read(chatMessagesProvider.notifier).add(
        chatId,
        label,
        isMine: true,
        kind: MessageKind.paymentProof,
        meta: {'imageUrl': imageUrl},
      );
      _touch(chatId, label, isMine: true, kind: MessageKind.paymentProof);
      return;
    }
    final message = await _api.sendPaymentProof(chatId, imageUrl);
    if (!mounted) return;
    _ref.read(chatMessagesProvider.notifier).appendRemote(message);
    applyIncoming(message);
  }

  Future<void> markPaid(String chatId) async {
    final mockChat = AppEnv.useMock ? byId(chatId) : null;
    if (mockChat?.stage == ChatStage.ventaConcluida) return;
    final messages = _ref.read(chatMessagesProvider.notifier);
    if (AppEnv.useApi) await _api.markPaid(chatId);
    if (!mounted) return;
    state = [
      for (final chat in state)
        if (chat.id == chatId)
          chat.copyWith(
            stage: ChatStage.ventaConcluida,
            canReview: AppEnv.useMock && chat.myRole == ChatRole.buyer &&
                chat.orderId == null && chat.reviewId == null,
          )
        else
          chat,
    ];
    if (AppEnv.useMock) {
      const notice = ChatMessage.reviewRequestText;
      messages.add(chatId, notice, isMine: false, kind: MessageKind.system,
          meta: const {'type': ChatMessage.reviewRequestType});
      _touch(chatId, notice, kind: MessageKind.system);
    } else {
      await Future.wait([messages.load(chatId), load()]);
    }
  }

  void recordMockReview(String chatId, String reviewId) {
    state = [
      for (final chat in state)
        chat.id == chatId ? chat.copyWith(canReview: false, reviewId: reviewId) : chat,
    ];
  }

  /// Con [confirmDelivery] o [fromLiveClaim] espera la respuesta por REST.
  Future<String?> sendMessage(
    String chatId,
    String text, {
    bool confirmDelivery = false,
    bool fromLiveClaim = false,
  }) async {
    if (AppEnv.useApi) {
      return _sendRemote(
        chatId,
        text,
        confirmDelivery: confirmDelivery,
        fromLiveClaim: fromLiveClaim,
      );
    }
    return _mockSendMessage(chatId, text);
  }

  /// Socket.IO `sendMessage` (el mensaje vuelve por `newMessage`) o, si el
  /// socket está caído, `POST /chat/sessions/:id/messages`.
  Future<String?> _sendRemote(
    String chatId,
    String text, {
    required bool confirmDelivery,
    required bool fromLiveClaim,
  }) async {
    final content = text.length > 2000 ? text.substring(0, 2000) : text;
    if (!confirmDelivery && !fromLiveClaim &&
        _ref.read(socketServiceProvider.notifier).sendMessage(chatId, content)) {
      markAsRead(chatId, remote: false);
      return null;
    }
    try {
      final m = await _api.sendMessage(
        chatId,
        SendMessageBodyDto(content: content, fromLiveClaim: fromLiveClaim),
      );
      _ref.read(chatMessagesProvider.notifier).appendRemote(m);
      applyIncoming(m);
      markAsRead(chatId, remote: false);
      return m.flaggedByFilter ? kHiddenMessageWarning : null;
    } catch (e) {
      if (!confirmDelivery && e is AppException && e.statusCode == 403 && !e.isStorePaused) {
        return chatBlockedMessage;
      }
      return apiErrorText(e);
    }
  }

  String? _mockSendMessage(String chatId, String text) {
    final messages = _ref.read(chatMessagesProvider.notifier);
    final isFirst = messages.messagesOf(chatId).isEmpty;
    final content = text.length > 2000 ? text.substring(0, 2000) : text;
    final hiddenReason = ChatFilter.reason(content);
    final stored = hiddenReason == null
        ? content
        : '${ChatFilter.hiddenPrefix}: contenía $hiddenReason]';
    final auth = _ref.read(authProvider);
    final role = byId(chatId)?.myRole == ChatRole.seller
        ? (auth is AuthAuthenticated && auth.activeRole == AppRole.storeManager
            ? AppRole.storeManager : AppRole.seller)
        : AppRole.buyer;
    final kind = switch (role) {
      AppRole.seller => MessageKind.seller,
      AppRole.storeManager => MessageKind.staff,
      _ => MessageKind.buyer,
    };
    messages.add(
      chatId,
      stored,
      isMine: true,
      kind: kind,
      senderName: role == AppRole.storeManager && auth is AuthAuthenticated ? auth.name : null,
    );
    // Enviar también marca la conversación como leída.
    _touch(chatId, stored, markRead: true, isMine: true, kind: kind);
    // Comprador → la tienda recibe `storeMessage`; tienda → el comprador
    // recibe `inboxMessage`.
    _ref.read(realtimeBusProvider).emit(ChatInboxEvent(
          chatSessionId: chatId,
          content: stored,
          kind: kind,
          forStore: kind == MessageKind.buyer,
        ));
    _advanceAfterStoreReply(chatId, kind);

    String? warning;
    if (hiddenReason != null) {
      final admin = _ref.read(adminUsersProvider.notifier);
      admin.addStrike(kCurrentBuyerId);
      final strikes = _ref.read(adminUsersProvider).firstWhere((u) => u.id == kCurrentBuyerId).strikes;
      if (strikes >= ChatFilter.maxStrikes) {
        // El servidor desconecta el socket ("io server disconnect") → login.
        _ref.read(authProvider.notifier).bannedByStrikes();
        return null;
      }
      warning = 'Tu mensaje se ocultó por contener $hiddenReason. '
          'Infracción $strikes de ${ChatFilter.maxStrikes}: a la tercera se suspende la cuenta.';
      return warning;
    }

    // Mock: la tienda contesta la primera consulta del comprador (en la API
    // llega por Socket.IO `newMessage`).
    final humanMessages = messages.messagesOf(chatId).where((m) => m.kind != MessageKind.autoReply).length;
    if (role == AppRole.buyer && (isFirst || humanMessages == 1)) {
      final chat = byId(chatId);
      late final Timer replyTimer;
      replyTimer = Timer(const Duration(seconds: 2), () {
        _mockReplyTimers.remove(replyTimer);
        final reply = 'Hola, soy de ${chat?.counterpartName ?? 'la tienda'}. Sí, lo tenemos. ' +
            (AppFeatures.paymentsEnabled
                ? 'Coordinemos la entrega por aquí y te envío la tarjeta para pagar en Jast.'
                : 'Acordemos el pago y la entrega directamente por este chat.');
        messages.add(chatId, reply, isMine: false, kind: MessageKind.staff, senderName: 'Rodrigo');
        _touch(chatId, reply, incrementUnread: true, kind: MessageKind.staff);
        state = [for (final c in state) c.id == chatId ? c.copyWith(assignedStaffName: 'Rodrigo Aliaga') : c];
        _ref.read(realtimeBusProvider).emit(ChatInboxEvent(chatSessionId: chatId, content: reply, kind: MessageKind.staff));
        _advanceAfterStoreReply(chatId, MessageKind.staff);
      });
      _mockReplyTimers.add(replyTimer);
    }
    return warning;
  }

  void _advanceAfterStoreReply(String chatId, MessageKind kind) {
    if ((kind == MessageKind.seller || kind == MessageKind.staff) &&
        byId(chatId)?.stage == ChatStage.consultaNueva) {
      _setStage(chatId, ChatStage.porConcretar);
    }
  }

  /// Al pagarse una orden (HELD_IN_ESCROW) el chat de ese producto pasa a
  /// VENTA_CONCLUIDA.
  void markSaleConcluded(String sellerId, String productId, {String? orderId}) {
    final linkedId = orderId == null ? null : state.where((chat) => chat.orderId == orderId).firstOrNull?.id;
    for (final chat in state) {
      if (linkedId != null ? chat.id == linkedId :
          chat.counterpartId == sellerId && chat.productId == productId &&
          (chat.stage == ChatStage.consultaNueva || chat.stage == ChatStage.porConcretar)) {
        _setStage(chat.id, ChatStage.ventaConcluida);
        if (orderId != null) {
          state = [for (final item in state) if (item.id == chat.id) item.copyWith(orderId: orderId) else item];
          _ref.read(chatMessagesProvider.notifier).add(
            chat.id,
            'Pago recibido. Coordinen aquí la entrega o el envío. El dinero se libera cuando los dos confirmen la entrega.',
            isMine: false, kind: MessageKind.system,
          );
        }
      }
    }
  }

  /// Actualiza `lastMessage` y `unreadCount` de la conversación (en la API
  /// vienen en `GET /chat/sessions`).
  void _touch(String chatId, String text,
      {bool markRead = false, bool incrementUnread = false, bool isMine = false, MessageKind? kind}) {
    state = [
      for (final chat in state)
        if (chat.id == chatId)
          chat.copyWith(
            lastMessage: text,
            lastMessageAt: DateTime.now(),
            unread: markRead ? 0 : chat.unread + (incrementUnread ? 1 : 0),
            lastMessageIsMine: isMine,
            lastMessageKind: kind,
          )
        else
          chat,
    ]..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
  }

  void addMockVideo(String chatId, String videoId) {
    final chat = byId(chatId);
    final auth = _ref.read(authProvider);
    final kind = chat?.myRole != ChatRole.seller
        ? MessageKind.buyer
        : auth is AuthAuthenticated && auth.activeRole == AppRole.storeManager
            ? MessageKind.staff
            : MessageKind.seller;
    final meta = chatVideoFixture(videoId);
    final text = 'Video: ${meta['url']}';
    _ref.read(chatMessagesProvider.notifier).add(
      chatId, text, isMine: true, kind: kind, meta: meta,
    );
    _touch(chatId, text, isMine: true, markRead: true, kind: kind);
    _advanceAfterStoreReply(chatId, kind);
  }

  ChatSessionModel? byId(String id) {
    for (final chat in state) {
      if (chat.id == id) return chat;
    }
    return null;
  }

  /// La etapa la mueve el backend (no hay endpoint para cambiarla a mano)
  /// y solo avanza.
  void _setStage(String id, ChatStage newStage) {
    state = state.map((chat) {
      if (chat.id == id && newStage.index > chat.stage.index) {
        return chat.copyWith(stage: newStage);
      }
      return chat;
    }).toList();
  }

  /// POST /chat/sessions/:id/read al abrir la conversación. En la tienda la
  /// marca es compartida entre el dueño y los encargados.
  void markAsRead(String id, {bool remote = true}) {
    if (AppEnv.useApi && remote) apiTry(() => _api.markRead(id));
    state = state.map((chat) {
      if (chat.id == id) {
        return chat.copyWith(unread: 0);
      }
      return chat;
    }).toList();
  }
  @override
  void dispose() {
    for (final timer in _mockReplyTimers) {
      timer.cancel();
    }
    super.dispose();
  }
}

/// Aviso cuando el filtro del chat ocultó un mensaje propio.
const kHiddenMessageWarning =
    'Ocultamos parte de tu mensaje. Puedes compartir tu teléfono o WhatsApp, pero no correos ni enlaces de Telegram. A las 3 infracciones se suspende la cuenta.';

final chatSessionsProvider = StateNotifierProvider<ChatSessionsNotifier, List<ChatSessionModel>>((ref) {
  final scope = ref.watch(sessionScopeProvider);
  return ChatSessionsNotifier(ref, loggedIn: scope != null);
});

final chatSessionDetailProvider = FutureProvider.autoDispose.family<ChatSessionDetailDto, String>((ref, id) async {
  ref.watch(sessionScopeProvider);
  if (AppEnv.useApi) return ref.watch(chatApiProvider).getSession(id);

  // read: la pantalla ya observa el chat; si ambos cambian con ella pausada,
  // Riverpod invalidaría este provider durante el build al volver.
  final chat = ref.read(chatByIdProvider(id));
  return ChatSessionDetailDto(
    canReview: chat?.canReview ?? false,
    reviewId: chat?.reviewId,
  );
});

/// Bandeja al abrir la pestaña de chats (API: vuelve a pedir la lista).
final chatSessionsLoaderProvider = FutureProvider.autoDispose<void>((ref) => ref.watch(chatSessionsProvider.notifier).load(silent: false));
final archivedLoaderProvider = FutureProvider.autoDispose<void>(
  (ref) => ref.watch(chatSessionsProvider.notifier).load(archived: true),
);

/// Mensajes por conversación.
class ChatMessagesNotifier extends StateNotifier<Map<String, List<ChatMessage>>> {
  ChatMessagesNotifier(this._ref) : super(AppEnv.useMock ? MockSeeds.chatMessages() : const {});

  final Ref _ref;

  List<ChatMessage> messagesOf(String chatId) => state[chatId] ?? const [];

  ChatMessage _fromRemote(MessageEntity m) {
    final staffName = m.kind == MessageKind.staff ? _ref.read(chatByIdProvider(m.chatSessionId))?.assignedStaffName : null;
    return m.toDomain(myUserId: Session.userId ?? '', senderName: staffName);
  }

  /// GET /chat/sessions/:id/messages (los 50 últimos, ascendente).
  Future<void> load(String chatId) async {
    if (AppEnv.useMock) return;
    final before = messagesOf(chatId);
    try {
      final list = await _ref.read(chatApiProvider).getSessionMessages(chatId, limit: 50);
      if (!mounted) return;
      if (list.length < 50) _complete.add(chatId);
      final known = {for (final message in before) message.id};
      final history = {for (final message in list) message.id: _fromRemote(message)};
      for (final message in messagesOf(chatId)) {
        if (!known.contains(message.id)) {
          history.putIfAbsent(message.id, () => message);
        }
      }
      state = {...state, chatId: history.values.toList()};
    } catch (_) {}
  }

  /// Recupera videos listos si el evento no llegó mientras se procesaban.
  Future<void> syncPendingVideos(String chatId, Set<String> videoIds) async {
    final list = await _ref.read(chatApiProvider).getSessionMessages(chatId, limit: 50);
    if (!mounted) return;
    final current = messagesOf(chatId);
    final merged = [...current];
    final known = {for (final message in current) message.id};
    for (final message in list) {
      if (message.meta?['type'] == 'video' &&
          videoIds.contains(message.meta?['videoId']) &&
          known.add(message.id)) {
        final index = merged.indexWhere((item) => item.sentAt.isAfter(message.createdAt));
        merged.insert(index < 0 ? merged.length : index, _fromRemote(message));
      }
    }
    if (merged.length != current.length) state = {...state, chatId: merged};
  }

  /// Conversaciones sin mensajes más antiguos que pedir.
  final Set<String> _complete = {};
  bool _loadingOlder = false;

  bool hasOlder(String chatId) => AppEnv.useApi && !_complete.contains(chatId);

  /// GET /chat/sessions/:id/messages?before= (createdAt del más viejo).
  /// Devuelve cuántos mensajes agregó arriba.
  Future<int> loadOlder(String chatId) async {
    if (AppEnv.useMock || _loadingOlder || _complete.contains(chatId)) return 0;
    final current = messagesOf(chatId);
    if (current.isEmpty) return 0;
    _loadingOlder = true;
    try {
      final list = await _ref.read(chatApiProvider).getSessionMessages(
            chatId,
            limit: 50,
            before: current.first.sentAt.toUtc().toIso8601String(),
          );
      if (!mounted) return 0;
      if (list.length < 50) _complete.add(chatId);
      final known = {for (final m in current) m.id};
      final older = [for (final m in list) if (!known.contains(m.id)) _fromRemote(m)];
      if (older.isNotEmpty) state = {...state, chatId: [...older, ...messagesOf(chatId)]};
      return older.length;
    } catch (_) {
      return 0;
    } finally {
      _loadingOlder = false;
    }
  }

  /// Mensaje del socket o del POST (sin duplicar).
  void appendRemote(MessageEntity m) {
    final current = messagesOf(m.chatSessionId);
    if (current.any((x) => x.id == m.id)) return;
    state = {...state, m.chatSessionId: [...current, _fromRemote(m)]};
  }

  Future<void> sendLocation(String chatId, double lat, double lng) async {
    final message = AppEnv.useMock
        ? MessageEntity.fromJson(chatLocationFixture(chatId, lat, lng))
        : await _ref.read(chatApiProvider).sendLocation(chatId, lat: lat, lng: lng);
    if (!mounted) return;
    if (AppEnv.useMock) {
      add(chatId, message.content, isMine: true, kind: message.kind, meta: message.meta);
    } else {
      final own = message.senderId == null && Session.userId != null
          ? MessageEntity.fromJson({...message.toJson(), 'senderId': Session.userId})
          : message;
      _ref.read(chatSessionsProvider.notifier).applyIncoming(own);
    }
  }

  void add(String chatId, String text, {required bool isMine, MessageKind kind = MessageKind.buyer, String? senderName, Map<String, dynamic>? meta, SaleOfferDto? offer}) {
    final message = ChatMessage(
      id: '${chatId}_${DateTime.now().microsecondsSinceEpoch}',
      text: text,
      isMine: isMine,
      sentAt: DateTime.now(),
      kind: kind,
      senderName: senderName,
      meta: meta,
      offer: offer,
    );
    state = {
      ...state,
      chatId: [...messagesOf(chatId), message],
    };
  }
}

final chatMessagesProvider = StateNotifierProvider<ChatMessagesNotifier, Map<String, List<ChatMessage>>>((ref) {
  ref.watch(sessionScopeProvider);
  return ChatMessagesNotifier(ref);
});

final conversationMessagesProvider =
    Provider.family<List<ChatMessage>, String>((ref, chatId) {
  return ref.watch(chatMessagesProvider)[chatId] ?? const [];
});

final chatByIdProvider = Provider.family<ChatSessionModel?, String>((ref, id) {
  for (final chat in ref.watch(chatSessionsProvider)) {
    if (chat.id == id) return chat;
  }
  return null;
});

/// En «Comprar» se ven las consultas propias. En modo tienda también se
/// incluyen las conversaciones atendidas como vendedor. En demo se ven todas.
final modeChatsProvider = Provider<List<ChatSessionModel>>((ref) {
  final all = ref.watch(chatSessionsProvider);
  if (AppEnv.useMock) return all;
  final auth = ref.watch(authProvider);
  final asStore = auth is AuthAuthenticated && (auth.activeRole == AppRole.seller || auth.activeRole == AppRole.storeManager);
  return asStore ? all : all.where((c) => c.myRole == ChatRole.buyer).toList();
});

/// Chats de la tienda que el modo «Comprar» no lista: la bandeja avisa y
/// ofrece pasar a la tienda. Null si no hay nada que avisar.
final hiddenStoreChatsProvider = Provider<({AppRole role, int unread})?>((ref) {
  if (AppEnv.useMock) return null;
  final auth = ref.watch(authProvider);
  if (auth is! AuthAuthenticated || auth.activeRole != AppRole.buyer) return null;
  if (!auth.isSeller && !auth.isStoreManager) return null;
  final chats = ref.watch(chatSessionsProvider).where((c) => c.myRole == ChatRole.seller && !c.archived);
  if (chats.isEmpty) return null;
  return (
    role: auth.isSeller ? AppRole.seller : AppRole.storeManager,
    unread: chats.where((c) => c.unread > 0).length,
  );
});

/// `GET /chat/unread-count` → `{ conversations, messages }`.
final chatUnreadSummaryProvider = Provider<({int conversations, int messages})>((ref) {
  final chats = ref.watch(modeChatsProvider).where((c) => !c.archived);
  return (
    conversations: chats.where((c) => c.unread > 0).length,
    messages: chats.fold(0, (sum, c) => sum + c.unread),
  );
});

/// Badge del tab Chats: conversaciones con mensajes sin leer, incluidas las de
/// la tienda aunque se esté comprando.
final unreadChatsProvider = Provider<int>((ref) =>
    ref.watch(chatUnreadSummaryProvider).conversations + (ref.watch(hiddenStoreChatsProvider)?.unread ?? 0));

final sellerChatsByTabProvider =
    Provider.family<List<ChatSessionModel>, SellerChatTab>((ref, tab) {
      final allChats = ref.watch(modeChatsProvider);
      final filteredChats = allChats
          .where((chat) => !chat.archived && tab.matches(chat.stage))
          .toList();

      // Ordenar por el último mensaje (más reciente primero)
      filteredChats.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));

      return filteredChats;
    });
