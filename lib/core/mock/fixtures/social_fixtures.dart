import '../../../features/chat/domain/models/chat_session_model.dart';
import '../../config/app_features.dart';
import '../../network/json_utils.dart';
import '../mock_clock.dart';
import 'account_fixtures.dart';
import 'catalog_fixtures.dart';
import 'sale_offer_fixtures.dart';

Json chatVideoFixture(String videoId) => {
  'type': 'video',
  'videoId': videoId,
  'url': 'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
  'posterUrl': 'https://storage.googleapis.com/gtv-videos-bucket/sample/images/ForBiggerFun.jpg',
  'width': 1280,
  'height': 720,
  'durationMs': 15000,
};

/// Chat, notificaciones, reseñas y soporte con la forma del backend v3.
abstract final class SocialFixtures {
  static const reviewChatId = 'chat_4';
  // ── Chat (`ChatSessionListItemDto`, `MessageEntity`) del comprador user_1 ──

  /// v3: la bandeja trae `lastMessage`, `unreadCount`, `myRole`,
  /// `assignedStaff` y las marcas de lectura. [buyerReadAt]: hasta dónde
  /// leyó el comprador (lo posterior cuenta como no leído).
  static Json _session(String id, String stage, String productId, String sellerId, int messages, String createdAt, String updatedAt,
      {String? orderId, String? assignedStaffId, String? firstUnansweredAt, String? buyerReadAt}) {
    final product = CatalogFixtures.productById(productId)!;
    final store = CatalogFixtures.storeById(sellerId);
    final msgs = chatMessages.where((m) => m['chatSessionId'] == id).toList();
    final last = msgs.isEmpty ? null : msgs.last;
    final readAt = buyerReadAt == null ? null : DateTime.parse(buyerReadAt);
    final unread = msgs
        .where((m) => m['senderId'] != 'user_1' && (readAt == null || DateTime.parse(m['createdAt'] as String).isAfter(readAt)))
        .length;
    final staffUser = assignedStaffId == 'staff_1' ? AccountFixtures.userById('user_60') : null;
    final lastBuyer = msgs.where((m) => m['kind'] == 'BUYER').map((m) => m['createdAt']).lastOrNull;
    return {
      'id': id,
      'stage': stage,
      'isNew': stage == 'CONSULTA_NUEVA',
      if (id == 'chat_3') 'activeOffer': saleOfferFixtures.first,
      'messageCount': messages,
      'buyerId': 'user_1',
      'sellerId': sellerId,
      'productId': productId,
      'orderId': orderId,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'assignedStaffId': assignedStaffId,
      'firstUnansweredAt': firstUnansweredAt,
      'lastBuyerMessageAt': lastBuyer,
      'buyerLastReadAt': buyerReadAt,
      'storeLastReadAt': updatedAt,
      'product': {'id': productId, 'title': product['title'], 'imageUrls': product['imageUrls']},
      'buyer': {
        'user': {'displayName': AccountFixtures.userById('user_1')?['displayName'], 'profilePictureUrl': null},
      },
      'seller': {'id': sellerId, 'storeName': store?['storeName'] ?? '', 'logoUrl': store?['logoUrl']},
      'assignedStaff': staffUser == null
          ? null
          : {'id': staffUser['id'], 'email': staffUser['email'], 'displayName': staffUser['displayName']},
      'lastMessage': last == null
          ? null
          : {'content': last['content'], 'kind': last['kind'], 'createdAt': last['createdAt'], 'senderId': last['senderId']},
      'unreadCount': unread,
      'myRole': 'buyer',
    };
  }

  /// `GET /chat/sessions?role=buyer`.
  static final List<Json> chatSessions = [
    _session('chat_1', 'CONSULTA_NUEVA', 'p1', 'seller_1', 3, ago(minutes: 20), ago(minutes: 5), assignedStaffId: 'staff_1'),
    _session('chat_2', 'VENTA_CONCLUIDA', 'p2', 'seller_2', 2, ago(days: 1, hours: 2), ago(days: 1),
        orderId: 'ORD-98427', buyerReadAt: ago(hours: 20)),
    _session('chat_3', 'POR_CONCRETAR', 'p6', 'seller_4', 1, ago(days: 2), ago(days: 2),
        firstUnansweredAt: ago(days: 2), buyerReadAt: ago(days: 2)),
    {
      ..._session(reviewChatId, 'VENTA_CONCLUIDA', 'p3', 'seller_1', 2,
          ago(hours: 5), ago(hours: 3)),
      'canReview': true,
    },
  ];

  static Json _msg(String id, String chatId, String? senderId, String kind, String content, String createdAt, {int? responseTimeSec}) => {
        'id': id,
        'content': content,
        'flaggedByFilter': false,
        'createdAt': createdAt,
        'chatSessionId': chatId,
        'senderId': senderId,
        'kind': kind,
        'responseTimeSec': responseTimeSec,
      };

  /// `GET /chat/sessions/:id/messages` (más antiguos primero).
  static final List<Json> chatMessages = [
    _msg('1a', 'chat_1', 'user_1', 'BUYER', 'Hola, buenas tardes.', ago(minutes: 20)),
    _msg('1b', 'chat_1', 'user_1', 'BUYER', '¿Tienen el iPhone 15 Pro Max en Titanio natural?', ago(minutes: 19)),
    _msg('1c', 'chat_1', 'user_60', 'STAFF', '¡Hola! Sí, tenemos stock en Titanio natural.', ago(minutes: 5), responseTimeSec: 840),
    _msg('2a', 'chat_2', 'user_1', 'BUYER', '¿Ya enviaron mi MacBook?', ago(days: 1, hours: 2)),
    _msg('2b', 'chat_2', 'user_45', 'SELLER', AppFeatures.deliveryAvailable
        ? 'Ya lo marcamos como listo: un repartidor de Jast lo recoge hoy.'
        : 'El producto está listo. Acordemos por chat cómo te lo entrego.', ago(days: 1), responseTimeSec: 7200),
    _msg('3a', 'chat_3', 'user_1', 'BUYER', '¿La talla M le queda a alguien de 1,70?', ago(days: 2)),
    _msg('4a', reviewChatId, 'user_1', 'BUYER', 'Gracias, ya recogí mi compra.', ago(hours: 5)),
    {
      ..._msg('4b', reviewChatId, null, 'SYSTEM', ChatMessage.reviewRequestText, ago(hours: 3)),
      'meta': {'type': ChatMessage.reviewRequestType},
    },
    for (final offer in saleOfferFixtures.reversed)
      {
        ..._msg('message-${offer['id']}', 'chat_3', 'user_44', 'SALE_OFFER', 'Tarjeta de venta', offer['createdAt'] as String),
        'meta': {'offerId': offer['id']},
        'offer': offer,
      },
  ];

  // ── Notificaciones (`NotificationEntity`) de user_1 ─────────────────

  static Json _notif(String id, String type, String title, String message, String createdAt, {bool isRead = false, String? link}) => {
        'id': id,
        'userId': 'user_1',
        'title': title,
        'message': message,
        'isRead': isRead,
        'type': type,
        'link': link,
        'createdAt': createdAt,
        'updatedAt': createdAt,
      };

  /// `GET /notifications/history`.
  static final List<Json> notifications = [
    _notif('n1', 'ORDER', 'Tu pedido va en camino',
        'Esteban Mamani recogió tu pedido y va a tu dirección en Sopocachi. Ten a mano tu PIN de entrega.', ago(minutes: 15),
        link: '/orders/ORD-98427'),
    _notif('n2', 'PAYMENT', 'Pago confirmado',
        'Recibimos Bs 8.879,50 por tu compra. El dinero queda retenido hasta que confirmes la entrega.', ago(days: 1, hours: 5),
        link: '/orders/ORD-98427'),
    _notif('n3', 'PAYMENT', 'Tu QR venció',
        'El QR de Bs 237 venció sin pago. Si ya pagaste, repórtalo desde Mis pagos en los próximos 7 días.', ago(hours: 2),
        link: '/orders/ORD-98435'),
    _notif('n4', 'CHAT', 'Nuevo mensaje de TechZone Bolivia', '¡Hola! Sí, tenemos stock en Titanio natural.', ago(minutes: 5),
        link: '/chat/chat_1'),
    _notif('n5', 'ORDER', 'Pedido entregado',
        'Entregamos tu iPhone 15 Pro Max. Tienes 24 horas para reclamar si algo no está bien.', ago(days: 5, hours: 17),
        isRead: true, link: '/orders/ORD-98421'),
    _notif('n6', 'PAYMENT', 'Pago liberado al vendedor',
        'Pasaron las 24 horas sin reclamos: liberamos el pago a TechZone Bolivia.', ago(days: 4, hours: 17),
        isRead: true, link: '/orders/ORD-98421'),
    _notif('n7', 'SYSTEM', 'Nuevo inicio de sesión', 'Se inició sesión en tu cuenta desde un Android en La Paz.', ago(days: 3), isRead: true),
    _notif('n8', 'CHAT', 'Compra realizada',
        'Compraste ${CatalogFixtures.productById('p3')?['title']} en TechZone Bolivia.',
        ago(hours: 3), link: '/chat/$reviewChatId'),
  ];

  // ── Reseñas (`ReviewEntity`) ───────────────────────────────────────

  static Json _review(String id, String orderId, String buyerId, String sellerId, int rating, String comment, String createdAt,
          {String? reply, String? repliedAt}) =>
      {
        'id': id,
        'rating': rating,
        'comment': comment,
        'sellerReply': reply,
        'sellerRepliedAt': repliedAt,
        'orderId': orderId,
        'buyerId': buyerId,
        'sellerId': sellerId,
        'createdAt': createdAt,
        'updatedAt': repliedAt ?? createdAt,
        'deletedAt': null,
      };

  static final List<Json> reviews = [
    _review('r1', 'ORD-97011', 'user_12', 'seller_1', 5,
        'Llegó sellado y en dos días a Equipetrol. El vendedor respondió rápido por chat.', ago(days: 4),
        reply: '¡Gracias, Carla! Disfruta tu equipo con garantía local.', repliedAt: ago(days: 3, hours: 20)),
    _review('r2', 'ORD-96877', 'user_19', 'seller_1', 4,
        'Todo bien con el producto. El envío a Cochabamba tardó un día más de lo previsto.', ago(days: 11)),
    _review('r3', 'ORD-96120', 'user_23', 'seller_1', 5, 'Originales, verifiqué el número de serie. Recomendado.', ago(days: 20)),
    _review('r4', 'ORD-95502', 'user_31', 'seller_4', 5, 'Abriga muchísimo y no pica. La talla M me quedó perfecta.', ago(days: 8)),
    _review('r5', 'ORD-95310', 'user_40', 'seller_2', 3,
        'Buen equipo, pero la caja llegó golpeada. La tienda respondió y lo solucionamos.', ago(days: 15)),
  ];

  /// Producto de cada orden reseñada (en el backend sale de la orden:
  /// `ReviewEntity.orderId` → `OrderTicket.productId`).
  static const Map<String, String> reviewedOrderProducts = {
    'ORD-97011': 'p1',
    'ORD-96877': 'p1',
    'ORD-96120': 'p3',
    'ORD-95502': 'p6',
    'ORD-95310': 'p2',
  };

  // ── Soporte (`SupportTicketEntity`) ────────────────────────────────

  static Json _ticket(String id, String creatorId, String entityType, String relatedId, String reason, String status, String createdAt,
          {String? agentId, String? resolutionAction, String? resolutionNote, String? refundedAmount, String? resolvedAt, String? topic}) =>
      {
        'id': id,
        'creatorId': creatorId,
        'supportAgentId': agentId,
        'entityType': entityType,
        'relatedEntityId': relatedId,
        'reason': reason,
        'status': status,
        'imageUrls': <String>[],
        'resolutionAction': resolutionAction,
        'resolutionNote': resolutionNote,
        'refundedAmount': refundedAmount,
        'resolvedAt': resolvedAt,
        // Solo PAYMENT («ya pagué»).
        'reference': null,
        'receiptUrl': null,
        'note': null,
        'createdAt': createdAt,
        'updatedAt': createdAt,
        'deletedAt': null,
        // Solo GENERAL («Otro problema»): ACCOUNT | PAYOUT | RIDER | OTHER.
        'topic': topic,
      };

  /// `GET /support/tickets`.
  static final List<Json> supportTickets = [
    _ticket('TK-8421', 'user_63', 'ORDER', 'ORD-98402',
        'La laptop que entregó el repartidor no responde al cargador oficial. Pido cambio inmediato.', 'IN_PROGRESS', ago(minutes: 18),
        agentId: 'user_admin'),
    _ticket('TK-8420', 'user_64', 'ORDER', 'ORD-98399',
        'El repartidor no llegó en el día estimado y el pedido sigue en camino. Solicito reversión.', 'OPEN', ago(minutes: 35)),
    _ticket('TK-8419', 'user_15', 'ORDER', 'ORD-98410', 'La pantalla llegó con una raya visible y la caja estaba abierta.', 'OPEN',
        ago(hours: 18)),
    // «Otro problema» (GENERAL): el back llena relatedEntityId con el usuario.
    _ticket('TK-8418', 'user_45', 'GENERAL', 'user_45',
        'Vendí 3 pedidos la semana pasada y todavía no veo el pago en mi cuenta del banco.', 'OPEN', ago(hours: 5), topic: 'PAYOUT'),
  ];

  /// Datos de las órdenes de los tickets que no están en el mock de compras
  /// (en el backend se leen de la orden).
  static const Map<String, ({String sellerId, double amount})> ticketOrders = {
    'ORD-98402': (sellerId: 'seller_1', amount: 8990.0),
    'ORD-98399': (sellerId: 'seller_2', amount: 1450.0),
  };
}
