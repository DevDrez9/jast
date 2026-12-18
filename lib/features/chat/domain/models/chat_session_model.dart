import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/dto/sale_offer.dart';

/// Rol del usuario en la conversación (`myRole` de `GET /chat/sessions`):
/// comprador, o tienda (dueño o encargado, que comparten la marca de lectura).
enum ChatRole { buyer, seller }

class ChatSessionModel {
  final bool isNew;
  final bool archived;
  final SaleOfferDto? activeOffer;
  final String id;

  /// `myRole`.
  final ChatRole myRole;

  /// `lastMessage.kind` y si lo envié yo (`lastMessage.senderId == user.id`).
  final MessageKind? lastMessageKind;
  final bool lastMessageIsMine;

  /// `assignedStaff.displayName`: encargado que atiende la conversación.
  final String? assignedStaffName;

  /// Id del otro participante (sellerId si soy comprador, buyerId si vendo).
  final String counterpartId;
  final String? counterpartUserId;
  final String? counterpartAvatarUrl;
  final String counterpartName;
  final String? productId;
  final String? orderId;
  final String productTitle;
  final String lastMessage;
  final DateTime lastMessageAt;
  final int unread;
  final ChatStage stage;

  ChatSessionModel({
    required this.id,
    required this.counterpartName,
    required this.productTitle,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.unread,
    required this.stage,
    this.counterpartId = '',
    this.counterpartUserId,
    this.counterpartAvatarUrl,
    this.productId,
    this.orderId,
    this.myRole = ChatRole.buyer,
    this.lastMessageKind,
    this.lastMessageIsMine = false,
    this.assignedStaffName,
    this.isNew = false,
    this.archived = false,
    this.activeOffer,
  });

  /// Vista previa de la bandeja: «Tú: …» o «Respuesta automática: …».
  String get preview {
    if (lastMessageKind == MessageKind.paymentProof) return 'Comprobante de pago';
    if (lastMessageKind == MessageKind.saleOffer) return 'Tarjeta de venta';
    if (lastMessage.isEmpty) return productTitle;
    if (lastMessageIsMine) return 'Tú: $lastMessage';
    if (lastMessageKind == MessageKind.autoReply) return 'Respuesta automática: ${lastMessage.split('\n').first}';
    return lastMessage;
  }

  ChatSessionModel copyWith({
    String? id,
    String? counterpartId,
    String? counterpartName,
    String? productId,
    String? orderId,
    String? productTitle,
    String? lastMessage,
    DateTime? lastMessageAt,
    int? unread,
    ChatStage? stage,
    ChatRole? myRole,
    MessageKind? lastMessageKind,
    bool? lastMessageIsMine,
    String? assignedStaffName,
    bool? isNew,
    bool? archived,
    SaleOfferDto? activeOffer,
    bool clearActiveOffer = false,
    bool clearOrder = false,
  }) {
    return ChatSessionModel(
      id: id ?? this.id,
      isNew: isNew ?? this.isNew,
      archived: archived ?? this.archived,
      activeOffer: clearActiveOffer ? null : activeOffer ?? this.activeOffer,
      myRole: myRole ?? this.myRole,
      lastMessageKind: lastMessageKind ?? this.lastMessageKind,
      lastMessageIsMine: lastMessageIsMine ?? this.lastMessageIsMine,
      assignedStaffName: assignedStaffName ?? this.assignedStaffName,
      counterpartId: counterpartId ?? this.counterpartId,
      counterpartUserId: counterpartUserId,
      counterpartAvatarUrl: counterpartAvatarUrl,
      counterpartName: counterpartName ?? this.counterpartName,
      productId: productId ?? this.productId,
      orderId: clearOrder ? null : orderId ?? this.orderId,
      productTitle: productTitle ?? this.productTitle,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unread: unread ?? this.unread,
      stage: stage ?? this.stage,
    );
  }

  factory ChatSessionModel.fromJson(Map<String, dynamic> json) {
    return ChatSessionModel(
      id: json['id'] as String? ?? '',
      isNew: json['isNew'] == true,
      activeOffer: json['activeOffer'] is Map<String, dynamic>
          ? SaleOfferDto.fromJson(json['activeOffer'] as Map<String, dynamic>) : null,
      counterpartId: json['counterpartId'] as String? ?? '',
      counterpartAvatarUrl: json['counterpartAvatarUrl'] as String?,
      counterpartUserId: json['counterpartUserId'] as String?,
      counterpartName: json['counterpartName'] as String? ?? '',
      productId: json['productId'] as String?,
      orderId: json['orderId'] as String?,
      productTitle: json['productTitle'] as String? ?? '',
      lastMessage: json['lastMessage'] as String? ?? '',
      lastMessageAt: json['lastMessageAt'] != null
          ? DateTime.parse(json['lastMessageAt'] as String)
          : DateTime.now(),
      unread: json['unread'] as int? ?? 0,
      stage: json['stage'] != null
          ? ChatStage.fromApi(json['stage'] as String)
          : ChatStage.consultaNueva,
    );
  }
}

/// Mensaje de una conversación. En el backend llega por Socket.io.
class ChatMessage {
  final SaleOfferDto? offer;
  final String id;
  final String text;
  final bool isMine;
  final DateTime sentAt;

  /// Autor (`MessageKind`): BUYER, SELLER (dueño), STAFF (encargado),
  /// AUTO_REPLY (respuesta automática, sin remitente) o SYSTEM.
  final MessageKind kind;

  /// Nombre del encargado que respondió (solo STAFF).
  final String? senderName;
  final String? senderId;
  final Map<String, dynamic>? meta;
  final bool showDisclaimer;
  final int? strikes;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.isMine,
    required this.sentAt,
    this.kind = MessageKind.buyer,
    this.senderName,
    this.senderId,
    this.meta,
    this.offer,
    this.showDisclaimer = false,
    this.strikes,
  });
}
