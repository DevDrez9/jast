import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/notifications/domain/models/notification_model.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../constants/enum_codec.dart';
import '../mock/mock_seeds.dart';
import '../network/api/support_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import '../network/mappers/social_dto_mappers.dart';
import 'notifications_provider.dart';
import 'orders_provider.dart';
import 'reviews_provider.dart';

/// Ticket de soporte / mediación: una orden (`ORDER`, es una disputa), una
/// reseña (`REVIEW`) o el pago de un QR vencido (`PAYMENT`, lo crea
/// `POST /payment-intents/:id/report-payment`). Uno abierto por entidad.
class SupportTicket {
  final String id;
  final String title;
  final String description;
  final String reason;
  final String priority; // Baja, Media, Alta, Crítica
  final SupportTicketStatus status;
  final DateTime createdAt;
  final String userId;
  final String userName;
  final String? orderId;
  final String? reviewId;
  final String? shopName;
  final double? amount;
  final String? resolution;
  final ResolutionAction? resolutionAction;

  /// QR reportado como pagado («ya pagué»).
  final String? paymentIntentId;

  /// Referencia bancaria, comprobante y nota del reporte de pago.
  final String? paymentReference;
  final String? receiptUrl;

  /// v3: `refundedAmount` y `resolvedAt` del ticket resuelto (con
  /// `resolutionAction` y `resolutionNote` = [resolution]).
  final double? refundedAmount;
  final DateTime? resolvedAt;

  /// Fotos de evidencia (`imageUrls`, subidas con `/storage/upload`).
  final List<String> imageUrls;

  /// «Otro problema» (`entityType: GENERAL`): sin pedido ni reseña, con
  /// [topic]. Se cierra solo con una nota (DISMISS o sin acción).
  final bool isGeneral;
  final SupportTopic? topic;

  /// Admin, GENERAL: correo y celular de quien escribió (`related`).
  final String? userContact;
  final SupportEntityType? reportedEntityType;

  bool get isReviewReport => reviewId != null;
  bool get isPaymentReport => paymentIntentId != null;

  SupportEntityType get entityType => reportedEntityType ?? (isGeneral
      ? SupportEntityType.general
      : isPaymentReport
          ? SupportEntityType.payment
          : isReviewReport
              ? SupportEntityType.review
              : SupportEntityType.order);
  bool get isOpen => status == SupportTicketStatus.open || status == SupportTicketStatus.inProgress;

  const SupportTicket({
    required this.id,
    required this.title,
    required this.description,
    required this.reason,
    required this.priority,
    required this.createdAt,
    required this.userId,
    required this.userName,
    this.status = SupportTicketStatus.open,
    this.orderId,
    this.reviewId,
    this.shopName,
    this.amount,
    this.resolution,
    this.resolutionAction,
    this.paymentIntentId,
    this.paymentReference,
    this.receiptUrl,
    this.refundedAmount,
    this.resolvedAt,
    this.imageUrls = const [],
    this.isGeneral = false,
    this.topic,
    this.userContact,
    this.reportedEntityType,
  });

  SupportTicket copyWith({
    SupportTicketStatus? status,
    String? resolution,
    ResolutionAction? resolutionAction,
    double? refundedAmount,
    DateTime? resolvedAt,
  }) =>
      SupportTicket(
        refundedAmount: refundedAmount ?? this.refundedAmount,
        resolvedAt: resolvedAt ?? this.resolvedAt,
        id: id,
        title: title,
        description: description,
        reason: reason,
        priority: priority,
        createdAt: createdAt,
        userId: userId,
        userName: userName,
        status: status ?? this.status,
        orderId: orderId,
        reviewId: reviewId,
        shopName: shopName,
        amount: amount,
        resolution: resolution ?? this.resolution,
        resolutionAction: resolutionAction ?? this.resolutionAction,
        paymentIntentId: paymentIntentId,
        paymentReference: paymentReference,
        receiptUrl: receiptUrl,
        imageUrls: imageUrls,
        isGeneral: isGeneral,
        topic: topic,
        userContact: userContact,
        reportedEntityType: reportedEntityType,
      );
}

class SupportTicketsNotifier extends StateNotifier<List<SupportTicket>> {
  SupportTicketsNotifier(this._ref, {bool loggedIn = false}) : super(AppEnv.useMock ? MockSeeds.supportTickets() : const []) {
    if (AppEnv.useApi && loggedIn) load();
  }

  final Ref _ref;
  int _seq = 8422;

  SupportApi get _api => _ref.read(supportApiProvider);

  bool get _isAdmin {
    final auth = _ref.read(authProvider);
    return auth is AuthAuthenticated && auth.isAdmin;
  }

  String get _myName {
    final auth = _ref.read(authProvider);
    return auth is AuthAuthenticated ? auth.name : 'Yo';
  }

  int _page = 0;
  bool _hasMore = false;

  /// Quedan tickets en el servidor (API).
  bool get hasMoreRemote => AppEnv.useApi && _hasMore;

  /// API: el ADMIN ve todos (`GET /support/tickets`, 50 por página); el
  /// resto, los suyos (`GET /support/my-tickets`). Vuelve a la página 1.
  Future<void> load() async {
    if (AppEnv.useMock) return;
    try {
      final (list, hasMore) = await _fetch(1);
      _page = 1;
      _hasMore = hasMore;
      if (mounted) state = list..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {}
  }

  /// Agrega o reemplaza tickets que llegaron por otro camino (p. ej. las
  /// disputas de `GET /admin/orders/:id`).
  void upsert(List<SupportTicket> tickets) {
    if (tickets.isEmpty) return;
    final byId = {for (final t in tickets) t.id: t};
    state = [
      for (final t in state) byId.remove(t.id) ?? t,
      ...byId.values,
    ];
  }

  /// Página siguiente (scroll infinito de la bandeja de tickets).
  Future<void> loadMore() async {
    if (AppEnv.useMock || !_hasMore) return;
    try {
      final (list, hasMore) = await _fetch(_page + 1);
      _page++;
      _hasMore = hasMore;
      final known = {for (final t in state) t.id};
      if (mounted) state = [...state, for (final t in list) if (!known.contains(t.id)) t];
    } catch (_) {}
  }

  Future<(List<SupportTicket>, bool)> _fetch(int page) async {
    if (_isAdmin) {
      final p = await _api.getAllTickets(page: page, limit: 50);
      return ([for (final t in p.data) t.toDomain()], p.page * p.limit < p.total);
    }
    final p = await _api.getMyTickets(page: page, limit: 50);
    return ([for (final t in p.data) t.toDomain(userName: _myName)], p.page * p.limit < p.total);
  }

  /// POST /orders/:id/dispute (o POST /support con entityType ORDER si
  /// hay fotos de evidencia): solo el comprador y con el pago
  /// HELD_IN_ESCROW. Congela los fondos (orden DISPUTED) y crea el ticket.
  /// Devuelve el error del backend o null.
  Future<String?> openOrderDispute({
    required String orderId,
    required String reason,
    required String userName,
    String? title,
    List<String> imageUrls = const [],
  }) async {
    if (AppEnv.useApi) {
      final text = title == null ? reason : '$title: $reason';
      final String? error;
      if (imageUrls.isEmpty) {
        // POST /orders/:id/dispute: el backend congela los fondos y crea el ticket.
        error = await _ref.read(ordersProvider.notifier).openDispute(orderId, text);
      } else {
        // POST /support { entityType: ORDER, imageUrls }: mismo efecto, con evidencia.
        error = await apiTry(() => _api.createTicket(CreateTicketDto(
              entityType: SupportEntityType.order,
              relatedEntityId: orderId,
              reason: text,
              imageUrls: imageUrls,
            )));
        if (error == null) await _ref.read(ordersProvider.notifier).loadOrder(orderId);
      }
      if (error == null) await load();
      return error;
    }
    final order = _ref.read(orderByIdProvider(orderId));
    if (order == null) return 'Orden no encontrada';
    if (order.buyerId != currentBuyerKey) return 'Solo el comprador puede disputar esta orden mediante este canal';
    if (state.any((t) => t.orderId == orderId && t.isOpen)) return 'Ya hay una disputa abierta para esta orden';
    // API: POST /orders/:id/dispute (el backend crea el ticket). El ticket
    // local sigue siendo mock hasta conectar Soporte.
    final error = await _ref.read(ordersProvider.notifier).openDispute(orderId, reason);
    if (error != null) return error;
    state = [
      SupportTicket(
        id: 'TK-${_seq++}',
        title: title ?? 'Disputa del pedido $orderId',
        description: reason,
        reason: title ?? 'Disputa',
        priority: 'Alta',
        createdAt: DateTime.now(),
        userId: kCurrentBuyerId,
        userName: userName,
        orderId: orderId,
        shopName: order.sellerName,
        amount: order.totalAmount,
        imageUrls: imageUrls,
      ),
      ...state,
    ];
    return null;
  }

  /// Ticket que abre el backend solo: entrega fallida o pedido sin entregar
  /// en plazo (auto-disputa). Uno por orden.
  void openSystemDispute({required Order order, required String reason}) {
    if (state.any((t) => t.orderId == order.id && t.isOpen)) return;
    state = [
      SupportTicket(
        id: 'TK-${_seq++}',
        title: 'Disputa del pedido ${order.id}',
        description: reason,
        reason: reason.startsWith('Entrega fallida') ? 'Entrega fallida' : 'Sin entrega en plazo',
        priority: 'Alta',
        createdAt: DateTime.now(),
        userId: order.buyerId,
        userName: order.buyerName,
        orderId: order.id,
        shopName: order.sellerName,
        amount: order.totalAmount,
      ),
      ...state,
    ];
  }

  /// POST /payment-intents/:id/report-payment: ticket PAYMENT para que un
  /// admin compare con la pasarela. Devuelve el id del ticket.
  String openPaymentReport({
    required PaymentIntent intent,
    required String userName,
    String? reference,
    String? receiptUrl,
    String? note,
  }) {
    final id = 'TK-${_seq++}';
    state = [
      SupportTicket(
        id: id,
        title: 'Pago por verificar: QR ${intent.id}',
        description: (note ?? '').trim().isEmpty ? 'El usuario dice que pagó el QR después de que venciera.' : note!.trim(),
        reason: 'Pago de QR vencido',
        priority: 'Alta',
        createdAt: DateTime.now(),
        userId: intent.ownerId,
        userName: userName,
        amount: intent.totalAmount,
        paymentIntentId: intent.id,
        paymentReference: (reference ?? '').trim().isEmpty ? null : reference!.trim(),
        receiptUrl: receiptUrl,
      ),
      ...state,
    ];
    _ref.read(notificationsProvider.notifier).notify(
          'Recibimos tu reporte de pago',
          'Soporte comparará tu pago con la pasarela y te avisará el resultado.',
          type: NotificationType.finance,
          category: 'Pago QR',
        );
    return id;
  }

  /// Cierra el ticket PAYMENT al verificar o rechazar el reporte.
  void closePaymentReport(String ticketId, {required String resolution, required bool resolved}) {
    state = [
      for (final t in state)
        t.id == ticketId
            ? t.copyWith(
                status: resolved ? SupportTicketStatus.resolved : SupportTicketStatus.closed,
                resolution: resolution,
                resolvedAt: DateTime.now(),
              )
            : t,
    ];
  }

  /// POST /support con entityType REVIEW: lo puede hacer el comprador o el
  /// vendedor de esa reseña. Un reporte abierto por reseña.
  Future<String?> reportReview({
    required String reviewId,
    required String reason,
    required String userName,
    String? title,
    List<String> imageUrls = const [],
  }) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.createTicket(CreateTicketDto(
            entityType: SupportEntityType.review,
            relatedEntityId: reviewId,
            reason: title == null ? reason : '$title: $reason',
            imageUrls: imageUrls.isEmpty ? null : imageUrls,
          )));
      if (error == null) await load();
      return error;
    }
    if (state.any((t) => t.reviewId == reviewId && t.isOpen)) return 'Ya hay un reporte abierto para esta reseña';
    state = [
      SupportTicket(
        id: 'TK-${_seq++}',
        title: title ?? 'Reporte de reseña',
        description: reason,
        reason: title ?? 'Reseña reportada',
        priority: 'Media',
        createdAt: DateTime.now(),
        userId: kCurrentBuyerId,
        userName: userName,
        reviewId: reviewId,
        imageUrls: imageUrls,
      ),
      ...state,
    ];
    return null;
  }

  /// «Otro problema»: `POST /support { entityType: GENERAL, topic, reason,
  /// imageUrls }` (cualquier rol, sin `relatedEntityId`). Máximo 3 abiertas.
  Future<String?> openGeneral({
    required SupportTopic topic,
    required String reason,
    required String userName,
    List<String> imageUrls = const [],
  }) async {
    final text = reason.trim().length > 1000 ? reason.trim().substring(0, 1000) : reason.trim();
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.createTicket(CreateTicketDto(
            entityType: SupportEntityType.general,
            topic: topic,
            reason: text,
            imageUrls: imageUrls,
          )));
      if (error == null) await load();
      return error;
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final open = state.where((t) => t.isGeneral && t.isOpen && t.userId == kCurrentBuyerId).length;
    if (open >= 3) return 'Ya tienes 3 consultas abiertas. Espera la respuesta de soporte antes de abrir otra.';
    state = [
      SupportTicket(
        id: 'TK-${_seq++}',
        title: topic.label,
        description: text,
        reason: text,
        priority: 'Media',
        createdAt: DateTime.now(),
        userId: kCurrentBuyerId,
        userName: userName,
        imageUrls: imageUrls,
        isGeneral: true,
        topic: topic,
        userContact: _myContact,
      ),
      ...state,
    ];
    return null;
  }

  String? get _myContact {
    final auth = _ref.read(authProvider);
    if (auth is! AuthAuthenticated) return null;
    return [if (auth.email.isNotEmpty) auth.email, if (auth.phone.isNotEmpty) auth.phone].join(' · ');
  }

  /// PATCH /support/ticket/:id/resolve con `resolutionAction`:
  /// REFUND_BUYER, PARTIAL_REFUND (`amountToRefund`), RELEASE_TO_SELLER
  /// (órdenes), REMOVE_REVIEW (reseñas) o DISMISS (solo cierra).
  /// Devuelve el error o null.
  Future<String?> resolve(String id, ResolutionAction action, String resolution, {double? amountToRefund, bool refundDeliveryFee = false}) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.resolveTicket(
            id,
            ResolveTicketDto(
              resolutionAction: action.api,
              amountToRefund: action == ResolutionAction.partialRefund ? amountToRefund : null,
              refundDeliveryFee: action == ResolutionAction.refundBuyer && refundDeliveryFee ? true : null,
              resolutionNote: resolution.trim().isEmpty ? null : resolution.trim(),
            ),
          ));
      if (error == null) {
        await load();
        SupportTicket? t;
        for (final x in state) {
          if (x.id == id) t = x;
        }
        if (t?.orderId != null) await _ref.read(ordersProvider.notifier).loadOrder(t!.orderId!);
      }
      return error;
    }
    return _mockResolve(id, action, resolution, amountToRefund: amountToRefund, refundDeliveryFee: refundDeliveryFee);
  }

  Future<String?> _mockResolve(String id, ResolutionAction action, String resolution, {double? amountToRefund, bool refundDeliveryFee = false}) async {
    SupportTicket? ticket;
    for (final t in state) {
      if (t.id == id) ticket = t;
    }
    if (ticket == null) return 'Ticket no encontrado';
    if (ticket.isGeneral && action != ResolutionAction.dismiss) {
      return 'Las consultas GENERAL se cierran con una nota (DISMISS o sin acción)';
    }
    final orderId = ticket.orderId;
    final orderAction = action == ResolutionAction.refundBuyer ||
        action == ResolutionAction.partialRefund ||
        action == ResolutionAction.releaseToSeller;
    if (orderAction && orderId == null) return 'Esta acción solo aplica a tickets de órdenes';
    if (action == ResolutionAction.removeReview && ticket.reviewId == null) {
      return 'Esta acción solo aplica a reportes de reseñas';
    }
    if (action == ResolutionAction.partialRefund) {
      final amount = amountToRefund ?? 0;
      if (amount <= 0 || (ticket.amount != null && amount >= ticket.amount!)) {
        return 'El monto a reembolsar debe ser mayor a 0 y menor al total';
      }
    }
    if (orderAction) {
      final error = await _ref.read(ordersProvider.notifier).resolveDispute(
            orderId!,
            action,
            refundDeliveryFee: refundDeliveryFee,
            amountToRefund: amountToRefund,
          );
      if (error != null) return error;
    }
    if (action == ResolutionAction.removeReview) {
      _ref.read(reviewsProvider.notifier).remove(ticket.reviewId!);
    }
    state = [
      for (final t in state)
        t.id == id
            ? t.copyWith(
                status: SupportTicketStatus.resolved,
                resolution: resolution,
                resolutionAction: action,
                resolvedAt: DateTime.now(),
                refundedAmount: switch (action) {
                  ResolutionAction.refundBuyer => (ticket.amount ?? 0) + (refundDeliveryFee ? _deliveryFeeOf(orderId) : 0),
                  ResolutionAction.partialRefund => amountToRefund,
                  _ => null,
                },
              )
            : t,
    ];
    if (ticket.userId == kCurrentBuyerId) {
      _ref.read(notificationsProvider.notifier).push(
            NotificationModel(
              id: 'ticket-$id-${DateTime.now().millisecondsSinceEpoch}',
              title: ticket.isGeneral ? 'Soporte respondió tu consulta' : 'Tu reporte #$id fue resuelto',
              body: resolution,
              category: 'Soporte y mediación',
              type: NotificationType.security,
              createdAt: DateTime.now(),
            ),
          );
    }
    return null;
  }

  double _deliveryFeeOf(String? orderId) {
    if (orderId == null) return 0;
    final order = _ref.read(orderByIdProvider(orderId));
    final shipment = order == null ? null : _ref.read(shipmentByIdProvider(order.shipmentId));
    return shipment != null && shipment.deliveryFeeRefunded ? shipment.totalFee : 0;
  }

  /// PATCH /admin/orders/:orderId/resolve-dispute: resuelve el ticket de la
  /// orden (si no existe, el backend lo crea y lo cierra).
  Future<String?> resolveByOrder(String orderId, ResolutionAction action, String resolution, {double? amountToRefund, bool refundDeliveryFee = false}) async {
    for (final t in state) {
      if (t.orderId == orderId && t.isOpen) {
        return resolve(t.id, action, resolution, amountToRefund: amountToRefund, refundDeliveryFee: refundDeliveryFee);
      }
    }
    return _ref.read(ordersProvider.notifier).resolveDispute(orderId, action,
        amountToRefund: amountToRefund, refundDeliveryFee: refundDeliveryFee);
  }
}

final supportTicketsProvider = StateNotifierProvider<SupportTicketsNotifier, List<SupportTicket>>((ref) {
  final scope = ref.watch(sessionScopeProvider);
  return SupportTicketsNotifier(ref, loggedIn: scope != null);
});

/// Pantallas de soporte y admin: vuelve a pedir los tickets al abrirse.
final supportTicketsLoaderProvider = FutureProvider.autoDispose<void>((ref) => ref.read(supportTicketsProvider.notifier).load());

/// Disputas (admin, API): tickets ORDER abiertos y el detalle de cada orden
/// para que [disputedOrdersProvider] las muestre.
final disputesLoaderProvider = FutureProvider.autoDispose<void>((ref) async {
  if (AppEnv.useMock) return;
  final auth = ref.watch(authProvider);
  final asAdmin =
      auth is AuthAuthenticated && (auth.isAdmin || auth.roles.contains('SUPPORT'));
  final support = ref.read(supportTicketsProvider.notifier);
  await support.load();
  if (!ref.mounted) return;
  final orders = ref.read(ordersProvider.notifier);
  final ids = {
    for (final t in ref.read(supportTicketsProvider))
      if (t.isOpen && t.orderId != null) t.orderId!,
  };
  await Future.wait<void>(ids.map((id) async {
    if (asAdmin) {
      final (:order, :tickets) = await orders.loadAdminOrder(id);
      if (!ref.mounted) return;
      support.upsert([
        for (final ticket in tickets)
          ticket.toDomain(
            userName: order?.buyerName ?? 'Comprador',
            shopName: order?.storeName,
            amount: order?.totalAmount,
          ),
      ]);
    } else {
      await orders.loadOrder(id);
    }
  }));
});

final openOrderDisputeReasonsProvider = Provider<Map<String, String>>((ref) {
  final latest = <String, SupportTicket>{};
  for (final ticket in ref.watch(supportTicketsProvider)) {
    final id = ticket.orderId;
    if (id == null || !ticket.isOpen || ticket.entityType != SupportEntityType.order) {
      continue;
    }
    final previous = latest[id];
    if (previous == null || ticket.createdAt.isAfter(previous.createdAt)) {
      latest[id] = ticket;
    }
  }
  return {
    for (final entry in latest.entries)
      entry.key: entry.value.reason.trim().isNotEmpty
          ? entry.value.reason.trim()
          : entry.value.description.trim(),
  }..removeWhere((_, reason) => reason.isEmpty);
});

/// `GET /support/stats` (ADMIN): usuarios, órdenes y fondos en custodia.
final supportStatsProvider = FutureProvider.autoDispose<AdminStatsDto?>((ref) async {
  if (AppEnv.useMock) return null;
  return ref.read(supportApiProvider).getAdminStats();
});

final ticketByIdProvider = Provider.family<SupportTicket?, String>((ref, id) {
  for (final t in ref.watch(supportTicketsProvider)) {
    if (t.id == id) return t;
  }
  return null;
});

final myTicketsProvider = Provider<List<SupportTicket>>((ref) {
  final me = AppEnv.useApi ? (Session.userId ?? '') : kCurrentBuyerId;
  return ref.watch(supportTicketsProvider).where((t) => t.userId == me).toList();
});

/// Reportes de pago por verificar (`GET /support/tickets?entityType=PAYMENT`).
final paymentReportsProvider = Provider<List<SupportTicket>>((ref) {
  return ref.watch(supportTicketsProvider).where((t) => t.isPaymentReport).toList();
});

extension SupportTicketStatusX on SupportTicketStatus {
  String get label => switch (this) {
        SupportTicketStatus.open => 'Abierto',
        SupportTicketStatus.inProgress => 'En revisión',
        SupportTicketStatus.resolved => 'Resuelto',
        SupportTicketStatus.closed => 'Cerrado',
      };
}
