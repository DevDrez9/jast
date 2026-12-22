import '../../../features/chat/domain/models/chat_session_model.dart';
import '../../../features/notifications/domain/models/notification_model.dart';
import '../../../features/reviews/domain/review_model.dart';
import '../../constants/app_enums.dart';
import '../../constants/enum_codec.dart';
import '../../providers/admin_provider.dart';
import '../../providers/devices_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/orders_provider.dart' show ResolutionAction;
import '../../providers/support_provider.dart';
import '../dto/dto.dart';
import 'people.dart';

// DTOs de chat, notificaciones, reseñas, soporte y usuarios → modelos de la app.

// ── Chat ───────────────────────────────────────────────────────────────

extension ChatSessionListItemDtoMapper on ChatSessionListItemDto {
  /// v3 trae `lastMessage`, `unreadCount`, `myRole` (buyer | seller),
  /// `assignedStaff` y el `displayName` del comprador. [myUserId]: para
  /// saber si el último mensaje es mío.
  ChatSessionModel toDomain({required String myUserId}) {
    final asSeller = myRole == 'seller';
    final last = lastMessage;
    return ChatSessionModel(
      id: id,
      myRole: asSeller ? ChatRole.seller : ChatRole.buyer,
      counterpartId: asSeller ? buyerId : sellerId,
      counterpartUserId: (asSeller ? buyer.userId : seller.userId) ??
          (last?.kind == (asSeller ? MessageKind.buyer : MessageKind.seller)
              ? last?.senderId
              : null),
      counterpartAvatarUrl: asSeller ? buyer.user.profilePictureUrl : seller.logoUrl,
      counterpartName: asSeller ? buyer.user.displayName : seller.storeName,
      productId: productId,
      orderId: orderId,
      productTitle: product.title,
      lastMessage: last?.content ?? '',
      lastMessageAt: last?.createdAt ?? updatedAt,
      lastMessageKind: last?.kind,
      lastMessageIsMine: last?.senderId != null && last?.senderId == myUserId,
      unread: unreadCount,
      stage: stage,
      isNew: isNew,
      archived: archived,
      activeOffer: activeOffer,
      assignedStaffName: assignedStaff?.displayName,
    );
  }
}

/// `GET /chat/unread-count`.
extension ChatUnreadSummaryDtoMapper on ChatUnreadSummaryDto {
  ({int conversations, int messages}) toDomain() => (conversations: conversations, messages: messages);
}

extension MessageEntityMapper on MessageEntity {
  /// [myUserId]: `User.id` de quien mira. [senderName]: nombre del encargado
  /// (solo STAFF).
  ChatMessage toDomain({required String myUserId, String? senderName}) => ChatMessage(
        id: id,
        text: content,
        senderId: senderId,
        isMine: senderId != null && senderId == myUserId,
        sentAt: createdAt,
        meta: meta,
        offer: offer,
        showDisclaimer: showDisclaimer || flaggedByFilter,
        strikes: strikes,
        kind: kind,
        senderName: kind == MessageKind.staff ? senderName : null,
      );
}

// ── Notificaciones ─────────────────────────────────────────────────────

/// `NotificationEntity.type` (SYSTEM | ORDER | PAYMENT | CHAT) → tipo y
/// categoría de la app.
(NotificationType, String) notificationKindOf(String apiType) => switch (apiType) {
      'ORDER' => (NotificationType.logistics, 'Pedidos'),
      'PAYMENT' => (NotificationType.finance, 'Pago QR'),
      'CHAT' => (NotificationType.chat, 'Chat'),
      // v4: avisos de recojo, depósito, reparto y llegada del repartidor.
      'DELIVERY' => (NotificationType.delivery, 'Reparto'),
      'SUPPORT' => (NotificationType.security, 'Soporte'),
      _ => (NotificationType.security, 'Cuenta'),
    };

String? _buttonFor(String? link) {
  if (link == null) return null;
  if (link.startsWith('/orders')) return 'Ver pedido';
  if (link.startsWith('/chat')) return 'Abrir chat';
  if (link.startsWith('/store/payments')) return 'Ver cobros';
  if (link.startsWith('/support')) return 'Ver reclamo';
  return 'Ver detalle';
}

extension NotificationEntityMapper on NotificationEntity {
  NotificationModel toDomain() {
    final (type, kindCategory) = notificationKindOf(this.type);
    // Soporte llega como SYSTEM: se reconoce por el link (`/support/...`).
    final category = (link ?? '').startsWith('/support') ? 'Soporte' : kindCategory;
    return NotificationModel(
      id: id,
      title: title,
      body: message,
      category: category,
      type: type,
      createdAt: createdAt,
      isRead: isRead,
      buttonText: _buttonFor(link),
      link: link,
    );
  }
}

// ── Reseñas ────────────────────────────────────────────────────────────

/// `GET /reviews/mine` (v3: con producto, talla y tienda).
extension MyReviewDtoMapper on MyReviewDto {
  Review toDomain({required String authorId, required String authorName}) => Review(
        id: id,
        orderId: orderId,
        productId: product.id,
        productTitle: product.title,
        sellerId: sellerId,
        authorId: authorId,
        authorName: authorName,
        rating: rating,
        comment: comment ?? '',
        createdAt: createdAt,
        sellerReply: sellerReply,
      );
}

extension ReviewEntityMapper on ReviewEntity {
  /// La reseña solo trae `orderId`: el producto sale de la orden.
  Review toDomain({required String productId, required String productTitle, required String authorName}) => Review(
        id: id,
        orderId: orderId,
        productId: productId,
        productTitle: productTitle,
        sellerId: sellerId,
        authorId: buyerId,
        authorName: authorName,
        rating: rating,
        comment: comment ?? '',
        createdAt: createdAt,
        sellerReply: sellerReply,
      );
}

CreateReviewDto createReviewDtoFrom(Review r) => CreateReviewDto(rating: r.rating, comment: r.comment.trim().isEmpty ? null : r.comment);

// ── Soporte ────────────────────────────────────────────────────────────

extension SupportTicketEntityMapper on SupportTicketEntity {
  /// El backend guarda solo `reason`: título y prioridad se derivan del tipo.
  /// [userName]: nombre del creador. [shopName] y [amount]: de la orden
  /// disputada (en admin vienen en `related`). v3 trae la resolución
  /// (`resolutionAction`, `resolutionNote`, `refundedAmount`, `resolvedAt`)
  /// y, en PAYMENT, `reference` y `receiptUrl`.
  SupportTicket toDomain({
    required String userName,
    String? shopName,
    double? amount,
    String? title,
    String? userContact,
  }) {
    final (defaultTitle, priority) = switch (entityType) {
      'ORDER' => ('Disputa del pedido $relatedEntityId', 'Alta'),
      // «Otro problema»: el tema es el título (Mi cuenta, Cobros…).
      'GENERAL' => (topic?.label ?? 'Otro problema', 'Media'),
      'PAYMENT' => ('Reporte de pago de un QR vencido', 'Media'),
      'REVIEW' => ('Reseña reportada', 'Baja'),
      'USER' => ('Usuario reportado', 'Media'),
      'PRODUCT' => ('Publicación reportada', 'Media'),
      'LIVE' => ('Live reportado', 'Media'),
      _ => ('Ticket $entityType', 'Media'),
    };
    return SupportTicket(
      id: id,
      title: title == null || entityType == 'GENERAL' ? defaultTitle : '$defaultTitle: $title',
      description: reason,
      reason: reason,
      priority: priority,
      status: status,
      createdAt: createdAt,
      userId: creatorId,
      userName: userName,
      orderId: entityType == 'ORDER' ? relatedEntityId : null,
      reviewId: entityType == 'REVIEW' ? relatedEntityId : null,
      paymentIntentId: entityType == 'PAYMENT' ? relatedEntityId : null,
      shopName: shopName,
      amount: amount,
      paymentReference: reference,
      receiptUrl: receiptUrl,
      resolution: resolutionNote,
      resolutionAction: enumFromApiOrNull(ResolutionAction.values, resolutionAction),
      refundedAmount: refundedAmount,
      resolvedAt: resolvedAt,
      imageUrls: imageUrls,
      isGeneral: entityType == 'GENERAL',
      reportedEntityType: enumFromApiOrNull(
        const [SupportEntityType.user, SupportEntityType.product, SupportEntityType.live, SupportEntityType.video],
        entityType,
      ),
      topic: topic,
      userContact: userContact,
    );
  }
}

/// `GET /support/tickets` (admin, v3): cada ticket con `related { sellerId,
/// storeName, amount, buyerEmail, title }`.
extension AdminSupportTicketDtoMapper on AdminSupportTicketDto {
  SupportTicket toDomain({String? userName}) => SupportTicketEntity(
        id: id,
        creatorId: creatorId,
        supportAgentId: supportAgentId,
        entityType: entityType,
        relatedEntityId: relatedEntityId,
        reason: reason,
        status: status,
        imageUrls: imageUrls,
        resolutionAction: resolutionAction,
        resolutionNote: resolutionNote,
        refundedAmount: refundedAmount,
        resolvedAt: resolvedAt,
        reference: reference,
        receiptUrl: receiptUrl,
        note: note,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
        topic: topic,
      ).toDomain(
        // GENERAL: `related` trae quién escribió (userName, buyerEmail, phone).
        userName: userName ?? reportedByName ?? related?.userName ?? displayNameFromEmail(related?.buyerEmail),
        shopName: related?.storeName,
        amount: related?.amount,
        title: related?.title,
        userContact: [
          if (related?.buyerEmail != null) related!.buyerEmail!,
          if (related?.phone != null) related!.phone!,
        ].join(' · '),
      );
}

// ── Usuarios (admin) ───────────────────────────────────────────────────

extension AdminUserListItemDtoMapper on AdminUserListItemDto {
  /// v3 trae `displayName` y `sellerProfile { id, storeName, kycStatus }`.
  AdminUser toDomain({KycStatus? kycStatus}) => AdminUser(
        id: id,
        name: displayName.isNotEmpty ? displayName : displayNameFromEmail(email, phone: phone),
        contact: email,
        roles: roles,
        status: status,
        strikes: strikes,
        kycStatus: sellerProfile?.kycStatus ?? kycStatus ?? KycStatus.unverified,
        sellerId: sellerProfile?.id,
        storeName: sellerProfile?.storeName,
        phone: phone,
      );
}

// ── Favoritos y dispositivos ───────────────────────────────────────────

/// `GET /users/me/favorites`: el favorito y el producto (con tienda y oferta).
extension FavoriteDtoMapper on FavoriteDto {
  Favorite toDomain() => Favorite(productId: productId, createdAt: createdAt);
}

/// `GET /users/me/devices`.
extension UserDeviceEntityMapper on UserDeviceEntity {
  UserDevice toDomain() => UserDevice(token: token, platform: platform, createdAt: createdAt);
}

/// `POST /users/me/devices { token, platform }`.
RegisterDeviceDto registerDeviceDtoFrom(UserDevice d) => RegisterDeviceDto(token: d.token, platform: d.platform);
