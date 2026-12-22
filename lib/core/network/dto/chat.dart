// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Chat.

class ChatSessionDetailDto {
  const ChatSessionDetailDto({
    this.buyerUserId,
    this.canReview = false,
    this.reviewId,
  });

  factory ChatSessionDetailDto.fromJson(Json json) => ChatSessionDetailDto(
        buyerUserId: asStringOrNull(asJson(json['buyer'])['userId']),
        canReview: asBool(json['canReview']),
        reviewId: asStringOrNull(json['reviewId']),
      );

  final String? buyerUserId;
  final bool canReview;
  final String? reviewId;
}

class ChatLastMessageDto {
  const ChatLastMessageDto({
    required this.content,
    required this.kind,
    required this.createdAt,
    this.senderId,
  });

  factory ChatLastMessageDto.fromJson(Json json) => ChatLastMessageDto(
        content: asString(json['content']),
        kind: enumFromApi(MessageKind.values, json['kind'], MessageKind.values.first),
        createdAt: _date(json['createdAt']),
        senderId: asStringOrNull(json['senderId']),
      );

  /// Ej.: `Hola, ¿sigue disponible?`.
  final String content;
  /// Ej.: `BUYER`.
  final MessageKind kind;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// User.id del remitente. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? senderId;

  Json toJson() => {
        'content': content,
        'kind': kind.api,
        'createdAt': _dateOut(createdAt),
        'senderId': senderId,
      };
}

class ChatProductDto {
  const ChatProductDto({
    required this.title,
    required this.imageUrls,
    required this.id,
  });

  factory ChatProductDto.fromJson(Json json) => ChatProductDto(
        title: asString(json['title']),
        imageUrls: asStringList(json['imageUrls']),
        id: asString(json['id']),
      );

  /// Ej.: `Samsung Galaxy S23`.
  final String title;
  final List<String> imageUrls;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;

  Json toJson() => {
        'title': title,
        'imageUrls': imageUrls,
        'id': id,
      };
}

class ChatReadResponseDto {
  const ChatReadResponseDto({
    required this.chatSessionId,
    required this.readAt,
    required this.unreadCount,
  });

  factory ChatReadResponseDto.fromJson(Json json) => ChatReadResponseDto(
        chatSessionId: asString(json['chatSessionId']),
        readAt: _date(json['readAt']),
        unreadCount: asInt(json['unreadCount']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String chatSessionId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime readAt;
  /// Ej.: `0`.
  final int unreadCount;

  Json toJson() => {
        'chatSessionId': chatSessionId,
        'readAt': _dateOut(readAt),
        'unreadCount': unreadCount,
      };
}

class ChatSellerDto {
  const ChatSellerDto({
    required this.id,
    this.userId,
    required this.storeName,
    this.logoUrl,
  });

  factory ChatSellerDto.fromJson(Json json) => ChatSellerDto(
        id: asString(json['id']),
        userId: asStringOrNull(json['userId']),
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
      );

  /// sellerId. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  final String? userId;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  final String? logoUrl;

  Json toJson() => {
        'id': id,
        if (userId != null) 'userId': userId,
        'storeName': storeName,
        'logoUrl': logoUrl,
      };
}

class ChatSessionCountsDto {
  const ChatSessionCountsDto({
    required this.consultaNueva,
    required this.porConcretar,
    required this.ventaConcluida,
    required this.cerradoDisputa,
  });

  factory ChatSessionCountsDto.fromJson(Json json) => ChatSessionCountsDto(
        consultaNueva: asInt(json['CONSULTA_NUEVA']),
        porConcretar: asInt(json['POR_CONCRETAR']),
        ventaConcluida: asInt(json['VENTA_CONCLUIDA']),
        cerradoDisputa: asInt(json['CERRADO_DISPUTA']),
      );

  /// Ej.: `4`.
  final int consultaNueva;
  /// Ej.: `2`.
  final int porConcretar;
  /// Ej.: `7`.
  final int ventaConcluida;
  /// Ej.: `0`.
  final int cerradoDisputa;

  Json toJson() => {
        'CONSULTA_NUEVA': consultaNueva,
        'POR_CONCRETAR': porConcretar,
        'VENTA_CONCLUIDA': ventaConcluida,
        'CERRADO_DISPUTA': cerradoDisputa,
      };
}

class ChatSessionEntity {
  final bool isNew;
  final bool archived;
  final SaleOfferDto? activeOffer;
  const ChatSessionEntity({
    required this.id,
    required this.stage,
    required this.messageCount,
    required this.buyerId,
    required this.sellerId,
    required this.productId,
    this.orderId,
    required this.createdAt,
    required this.updatedAt,
    this.assignedStaffId,
    this.firstUnansweredAt,
    this.lastBuyerMessageAt,
    this.buyerLastReadAt,
    this.storeLastReadAt,
    this.isNew = false,
    this.archived = false,
    this.activeOffer,
  });

  factory ChatSessionEntity.fromJson(Json json) => ChatSessionEntity(
        id: asString(json['id']),
        stage: enumFromApi(ChatStage.values, json['stage'], ChatStage.values.first),
        messageCount: asInt(json['messageCount']),
        buyerId: asString(json['buyerId']),
        sellerId: asString(json['sellerId']),
        productId: asString(json['productId']),
        orderId: asStringOrNull(json['orderId']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        assignedStaffId: asStringOrNull(json['assignedStaffId']),
        firstUnansweredAt: asDate(json['firstUnansweredAt']),
        lastBuyerMessageAt: asDate(json['lastBuyerMessageAt']),
        buyerLastReadAt: asDate(json['buyerLastReadAt']),
        storeLastReadAt: asDate(json['storeLastReadAt']),
        isNew: asBool(json['isNew']),
        archived: asBool(json['archived']),
        activeOffer: json['activeOffer'] is Map ? SaleOfferDto.fromJson(asJson(json['activeOffer'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `CONSULTA_NUEVA`.
  final ChatStage stage;
  /// Ej.: `0`.
  final int messageCount;
  /// BuyerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String buyerId;
  /// SellerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String productId;
  /// Primera orden ligada a la conversación
  final String? orderId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  /// Encargado que atiende la conversación (User.id)
  final String? assignedStaffId;
  /// Primer mensaje del comprador aún sin responder
  final DateTime? firstUnansweredAt;
  final DateTime? lastBuyerMessageAt;
  /// Última vez que el comprador abrió la conversación
  final DateTime? buyerLastReadAt;
  /// Última vez que la tienda (dueño o encargado) abrió la conversación
  final DateTime? storeLastReadAt;

  Json toJson() => {
        'id': id,
        'stage': stage.api,
        'messageCount': messageCount,
        'buyerId': buyerId,
        'sellerId': sellerId,
        'productId': productId,
        'orderId': orderId,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'assignedStaffId': assignedStaffId,
        'firstUnansweredAt': _dateOut(firstUnansweredAt),
        'lastBuyerMessageAt': _dateOut(lastBuyerMessageAt),
        'buyerLastReadAt': _dateOut(buyerLastReadAt),
        'storeLastReadAt': _dateOut(storeLastReadAt),
        'isNew': isNew,
        'archived': archived,
        if (activeOffer != null) 'activeOffer': activeOffer!.toJson(),
      };
}

class ChatSessionListItemDto {
  final bool isNew;
  final bool archived;
  final SaleOfferDto? activeOffer;
  const ChatSessionListItemDto({
    required this.id,
    required this.stage,
    required this.messageCount,
    required this.buyerId,
    required this.sellerId,
    required this.productId,
    this.orderId,
    required this.createdAt,
    required this.updatedAt,
    this.assignedStaffId,
    this.firstUnansweredAt,
    this.lastBuyerMessageAt,
    this.buyerLastReadAt,
    this.storeLastReadAt,
    this.isNew = false,
    this.archived = false,
    this.activeOffer,
    required this.product,
    required this.buyer,
    required this.seller,
    this.assignedStaff,
    this.lastMessage,
    required this.unreadCount,
    required this.myRole,
  });

  factory ChatSessionListItemDto.fromJson(Json json) => ChatSessionListItemDto(
        id: asString(json['id']),
        stage: enumFromApi(ChatStage.values, json['stage'], ChatStage.values.first),
        messageCount: asInt(json['messageCount']),
        buyerId: asString(json['buyerId']),
        sellerId: asString(json['sellerId']),
        productId: asString(json['productId']),
        orderId: asStringOrNull(json['orderId']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        assignedStaffId: asStringOrNull(json['assignedStaffId']),
        firstUnansweredAt: asDate(json['firstUnansweredAt']),
        lastBuyerMessageAt: asDate(json['lastBuyerMessageAt']),
        buyerLastReadAt: asDate(json['buyerLastReadAt']),
        storeLastReadAt: asDate(json['storeLastReadAt']),
        isNew: asBool(json['isNew']),
        archived: asBool(json['archived']),
        activeOffer: json['activeOffer'] is Map ? SaleOfferDto.fromJson(asJson(json['activeOffer'])) : null,
        product: ChatProductDto.fromJson(asJson(json['product'])),
        buyer: ChatBuyerDto.fromJson(asJson(json['buyer'])),
        seller: ChatSellerDto.fromJson(asJson(json['seller'])),
        assignedStaff: json['assignedStaff'] is Map ? ChatStaffDto.fromJson(asJson(json['assignedStaff'])) : null,
        lastMessage: json['lastMessage'] is Map ? ChatLastMessageDto.fromJson(asJson(json['lastMessage'])) : null,
        unreadCount: asInt(json['unreadCount']),
        myRole: asString(json['myRole']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `CONSULTA_NUEVA`.
  final ChatStage stage;
  /// Ej.: `0`.
  final int messageCount;
  /// BuyerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String buyerId;
  /// SellerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String productId;
  /// Primera orden ligada a la conversación
  final String? orderId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  /// Encargado que atiende la conversación (User.id)
  final String? assignedStaffId;
  /// Primer mensaje del comprador aún sin responder
  final DateTime? firstUnansweredAt;
  final DateTime? lastBuyerMessageAt;
  /// Última vez que el comprador abrió la conversación
  final DateTime? buyerLastReadAt;
  /// Última vez que la tienda (dueño o encargado) abrió la conversación
  final DateTime? storeLastReadAt;
  final ChatProductDto product;
  /// Comprador: nombre visible y foto
  final ChatBuyerDto buyer;
  final ChatSellerDto seller;
  /// Encargado que atiende la conversación
  final ChatStaffDto? assignedStaff;
  /// Último mensaje (null si no hay mensajes)
  final ChatLastMessageDto? lastMessage;
  /// Mensajes no leídos por mí en esta conversación: como comprador cuenta los de la tienda (SELLER/STAFF/AUTO_REPLY/SYSTEM); como tienda cuenta los del comprador. Se pone en 0 con POST /chat/sessions/:id/read. Ej.: `2`.
  final int unreadCount;
  /// Cómo participo yo en esta conversación. Ej.: `seller`.
  final String myRole;

  Json toJson() => {
        'id': id,
        'stage': stage.api,
        'messageCount': messageCount,
        'buyerId': buyerId,
        'sellerId': sellerId,
        'productId': productId,
        'orderId': orderId,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'assignedStaffId': assignedStaffId,
        'firstUnansweredAt': _dateOut(firstUnansweredAt),
        'lastBuyerMessageAt': _dateOut(lastBuyerMessageAt),
        'buyerLastReadAt': _dateOut(buyerLastReadAt),
        'storeLastReadAt': _dateOut(storeLastReadAt),
        'isNew': isNew,
        'archived': archived,
        if (activeOffer != null) 'activeOffer': activeOffer!.toJson(),
        'product': product.toJson(),
        'buyer': buyer.toJson(),
        'seller': seller.toJson(),
        'assignedStaff': assignedStaff?.toJson(),
        'lastMessage': lastMessage?.toJson(),
        'unreadCount': unreadCount,
        'myRole': myRole,
      };
}

class ChatStaffDto {
  const ChatStaffDto({
    required this.id,
    required this.email,
    required this.displayName,
  });

  factory ChatStaffDto.fromJson(Json json) => ChatStaffDto(
        id: asString(json['id']),
        email: asString(json['email']),
        displayName: asString(json['displayName']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `encargado@tienda.com`.
  final String email;
  /// Ej.: `Lucía Quispe`.
  final String displayName;

  Json toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
      };
}

class ChatUnreadSummaryDto {
  const ChatUnreadSummaryDto({
    required this.conversations,
    required this.messages,
  });

  factory ChatUnreadSummaryDto.fromJson(Json json) => ChatUnreadSummaryDto(
        conversations: asInt(json['conversations']),
        messages: asInt(json['messages']),
      );

  /// Conversaciones con al menos un mensaje no leído. Ej.: `3`.
  final int conversations;
  /// Total de mensajes no leídos. Ej.: `7`.
  final int messages;

  Json toJson() => {
        'conversations': conversations,
        'messages': messages,
      };
}

class MessageEntity {
  final SaleOfferDto? offer;
  const MessageEntity({
    required this.id,
    required this.content,
    required this.flaggedByFilter,
    required this.createdAt,
    required this.chatSessionId,
    this.senderId,
    required this.kind,
    this.responseTimeSec,
    this.meta,
    this.showDisclaimer = false,
    this.offer,
    this.strikes,
  });

  factory MessageEntity.fromJson(Json json) => MessageEntity(
        id: asString(json['id']),
        content: asString(json['content']),
        meta: json['meta'] is Map ? asJson(json['meta']) : null,
        offer: json['offer'] is Map ? SaleOfferDto.fromJson(asJson(json['offer'])) : null,
        showDisclaimer: asBool(json['showDisclaimer']),
        strikes: _intN(json['strikes']),
        flaggedByFilter: asBool(json['flaggedByFilter']),
        createdAt: _date(json['createdAt']),
        chatSessionId: asString(json['chatSessionId']),
        senderId: asStringOrNull(json['senderId']),
        kind: enumFromApi(MessageKind.values, json['kind'], MessageKind.values.first),
        responseTimeSec: _intN(json['responseTimeSec']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Si flaggedByFilter=true el contenido real se reemplaza por "[MENSAJE OCULTO: Infracción de políticas de seguridad detectada]". Ej.: `Hola, ¿sigue disponible?`.
  final String content;
  final Json? meta;
  final bool showDisclaimer;
  final int? strikes;
  /// Ej.: `False`.
  final bool flaggedByFilter;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String chatSessionId;
  /// User.id del remitente (null en AUTO_REPLY) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? senderId;
  /// AUTO_REPLY = respuesta automática (senderId null) Ej.: `BUYER`.
  final MessageKind kind;
  /// Segundos que tardó la tienda en responder (solo respuestas que atendieron una cola del comprador) Ej.: `95`.
  final int? responseTimeSec;

  Json toJson() => {
        'id': id,
        'content': content,
        'meta': meta,
        if (offer != null) 'offer': offer!.toJson(),
        'showDisclaimer': showDisclaimer,
        if (strikes != null) 'strikes': strikes,
        'flaggedByFilter': flaggedByFilter,
        'createdAt': _dateOut(createdAt),
        'chatSessionId': chatSessionId,
        'senderId': senderId,
        'kind': kind.api,
        'responseTimeSec': responseTimeSec,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateChatSessionDto {
  const CreateChatSessionDto({
    this.productId,
    this.orderId,
  });

  /// Comprador: producto sobre el que consulta. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? productId;
  /// Tienda (dueño o encargado): orden pagada de una venta suya. Abre o recupera el chat con el comprador de esa orden. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? orderId;

  Json toJson() => {
        if (productId != null) 'productId': productId,
        if (orderId != null) 'orderId': orderId,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class SendMessageBodyDto {
  const SendMessageBodyDto({
    required this.content,
    this.fromLiveClaim = false,
  });

  final bool fromLiveClaim;

  /// Ej.: `Hola, ¿tienen talla M?`.
  final String content;

  Json toJson() => {
        'content': content,
        if (fromLiveClaim) 'fromLiveClaim': true,
      };
}
