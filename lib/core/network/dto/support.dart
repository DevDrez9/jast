// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Soporte y disputas.

class AdminStatsDto {
  const AdminStatsDto({
    required this.totalUsers,
    required this.totalOrders,
    required this.fundsInEscrow,
  });

  factory AdminStatsDto.fromJson(Json json) => AdminStatsDto(
        totalUsers: asInt(json['totalUsers']),
        totalOrders: asInt(json['totalOrders']),
        fundsInEscrow: asDouble(json['fundsInEscrow']),
      );

  /// Ej.: `152`.
  final int totalUsers;
  /// Ej.: `87`.
  final int totalOrders;
  /// Suma de órdenes HELD_IN_ESCROW (Decimal como string; "0" si no hay ninguna) (Decimal: llega como string.) Ej.: `45230.5`.
  final double fundsInEscrow;

  Json toJson() => {
        'totalUsers': totalUsers,
        'totalOrders': totalOrders,
        'fundsInEscrow': _money(fundsInEscrow),
      };
}

class AdminSupportTicketDto {
  const AdminSupportTicketDto({
    required this.id,
    required this.creatorId,
    this.supportAgentId,
    required this.entityType,
    required this.relatedEntityId,
    this.topic,
    required this.reason,
    required this.status,
    required this.imageUrls,
    this.resolutionAction,
    this.resolutionNote,
    this.refundedAmount,
    this.resolvedAt,
    this.reference,
    this.receiptUrl,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.related,
    this.reportedByName,
  });

  factory AdminSupportTicketDto.fromJson(Json json) => AdminSupportTicketDto(
        id: asString(json['id']),
        creatorId: asString(json['creatorId']),
        supportAgentId: asStringOrNull(json['supportAgentId']),
        entityType: asString(json['entityType']),
        relatedEntityId: asString(json['relatedEntityId']),
        topic: enumFromApiOrNull(SupportTopic.values, json['topic']),
        reason: asString(json['reason']),
        status: enumFromApi(SupportTicketStatus.values, json['status'], SupportTicketStatus.values.first),
        imageUrls: asStringList(json['imageUrls']),
        resolutionAction: asStringOrNull(json['resolutionAction']),
        resolutionNote: asStringOrNull(json['resolutionNote']),
        refundedAmount: _dblN(json['refundedAmount']),
        resolvedAt: asDate(json['resolvedAt']),
        reference: asStringOrNull(json['reference']),
        receiptUrl: asStringOrNull(json['receiptUrl']),
        note: asStringOrNull(json['note']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        related: json['related'] is Map ? TicketRelatedDto.fromJson(asJson(json['related'])) : null,
        // `reportedBy { type: SYSTEM|USER, displayName }`: «Sistema» en las auto-disputas.
        reportedByName: json['reportedBy'] is Map ? asStringOrNull(asJson(json['reportedBy'])['displayName']) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  /// Quién abrió el ticket según el back (`reportedBy.displayName`).
  final String? reportedByName;
  final String id;
  /// User.id que creó el ticket. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String creatorId;
  /// User.id del ADMIN que lo tomó
  final String? supportAgentId;
  /// Ej.: `ORDER`.
  final String entityType;
  /// id de la orden o reseña (en GENERAL, el id del usuario que lo creó) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String relatedEntityId;
  /// Solo GENERAL: tema de la consulta
  final SupportTopic? topic;
  /// Ej.: `El producto llegó dañado`.
  final String reason;
  /// Ej.: `OPEN`.
  final SupportTicketStatus status;
  final List<String> imageUrls;
  /// Cómo se resolvió: REFUND_BUYER | PARTIAL_REFUND | RELEASE_TO_SELLER | REMOVE_REVIEW | DISMISS | DELIVERY_RETRY | PAYMENT_CONFIRMED | PAYMENT_RECOVERED | PAYMENT_REFUNDED | PAYMENT_REFUND_FAILED | PAYMENT_REJECTED. Ej.: `REFUND_BUYER`.
  final String? resolutionAction;
  /// Ej.: `Se devolvió el total al comprador`.
  final String? resolutionNote;
  /// Monto devuelto al comprador (Decimal como string) (Decimal: llega como string.) Ej.: `150.5`.
  final double? refundedAmount;
  final DateTime? resolvedAt;
  /// Solo PAYMENT: referencia del comprobante. Ej.: `BNB-889211`.
  final String? reference;
  /// Solo PAYMENT: foto del comprobante
  final String? receiptUrl;
  /// Solo PAYMENT: nota del usuario
  final String? note;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  /// null si la entidad ya no existe o el tipo no aplica
  final TicketRelatedDto? related;

  Json toJson() => {
        'id': id,
        'creatorId': creatorId,
        'supportAgentId': supportAgentId,
        'entityType': entityType,
        'relatedEntityId': relatedEntityId,
        'topic': topic?.api,
        'reason': reason,
        'status': status.api,
        'imageUrls': imageUrls,
        'resolutionAction': resolutionAction,
        'resolutionNote': resolutionNote,
        'refundedAmount': _money(refundedAmount),
        'resolvedAt': _dateOut(resolvedAt),
        'reference': reference,
        'receiptUrl': receiptUrl,
        'note': note,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'related': related?.toJson(),
      };
}

class AdminSupportTicketPageDto {
  const AdminSupportTicketPageDto({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory AdminSupportTicketPageDto.fromJson(Json json) => AdminSupportTicketPageDto(
        data: [for (final e in asJsonList(json['data'])) AdminSupportTicketDto.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<AdminSupportTicketDto> data;
  /// Ej.: `3`.
  final int total;
  /// Ej.: `1`.
  final int page;
  /// Ej.: `50`.
  final int limit;

  Json toJson() => {
        'data': [for (final e in data) e.toJson()],
        'total': total,
        'page': page,
        'limit': limit,
      };
}

class SupportTicketPageDto {
  const SupportTicketPageDto({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory SupportTicketPageDto.fromJson(Json json) => SupportTicketPageDto(
        data: [for (final e in asJsonList(json['data'])) SupportTicketEntity.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<SupportTicketEntity> data;
  /// Ej.: `3`.
  final int total;
  /// Ej.: `1`.
  final int page;
  /// Ej.: `50`.
  final int limit;

  Json toJson() => {
        'data': [for (final e in data) e.toJson()],
        'total': total,
        'page': page,
        'limit': limit,
      };
}

class TicketRelatedDto {
  const TicketRelatedDto({
    this.sellerId,
    this.storeName,
    this.amount,
    this.buyerEmail,
    this.title,
    this.userName,
    this.phone,
  });

  factory TicketRelatedDto.fromJson(Json json) => TicketRelatedDto(
        sellerId: asStringOrNull(json['sellerId']),
        storeName: asStringOrNull(json['storeName']),
        amount: _dblN(json['amount']),
        buyerEmail: asStringOrNull(json['buyerEmail']),
        title: asStringOrNull(json['title']),
        userName: asStringOrNull(json['userName']),
        phone: asStringOrNull(json['phone']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? sellerId;
  /// Ej.: `Tienda Don Pepe`.
  final String? storeName;
  /// Orden: total de la orden; pago: total del QR; reseña: total de la orden reseñada (Decimal: llega como string.) Ej.: `200`.
  final double? amount;
  /// En GENERAL: correo de quien escribió. Ej.: `comprador@mail.com`.
  final String? buyerEmail;
  /// Producto (orden y reseña) Ej.: `Polera oversize`.
  final String? title;
  /// Solo GENERAL: nombre de quien escribió. Ej.: `Daniela Rojas`.
  final String? userName;
  /// Solo GENERAL: celular de quien escribió. Ej.: `+59170000000`.
  final String? phone;

  Json toJson() => {
        'sellerId': sellerId,
        'storeName': storeName,
        'amount': _money(amount),
        'buyerEmail': buyerEmail,
        'title': title,
        'userName': userName,
        'phone': phone,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateReportDto {
  const CreateReportDto({
    required this.entityType,
    required this.relatedEntityId,
    required this.reason,
  });

  final SupportEntityType entityType;
  final String relatedEntityId;
  final String reason;

  Json toJson() => {
        'entityType': entityType.api,
        'relatedEntityId': relatedEntityId,
        'reason': reason,
      };
}

class CreateTicketDto {
  const CreateTicketDto({
    required this.entityType,
    this.relatedEntityId,
    this.topic,
    required this.reason,
    this.imageUrls,
  });

  /// ORDER (disputa de una orden), REVIEW (reportar una reseña) o GENERAL (consulta sin pedido ni reseña: cuenta, cobros, repartidor, otro) Ej.: `ORDER`.
  final SupportEntityType entityType;
  /// Id de la orden o de la reseña. Obligatorio en ORDER y REVIEW; en GENERAL se ignora. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? relatedEntityId;
  /// Solo GENERAL (obligatorio): ACCOUNT (cuenta), PAYOUT (cobros de la tienda / pago que no aparece), RIDER (solicitud de repartidor), OTHER. Ej.: `ACCOUNT`.
  final SupportTopic? topic;
  /// Se le quitan etiquetas HTML y se recorta a 1000 caracteres. Ej.: `El producto llegó dañado`.
  final String reason;
  /// URLs de evidencia subidas antes con /storage/upload (máx. 10)
  final List<String>? imageUrls;

  Json toJson() => {
        'entityType': entityType.api,
        if (relatedEntityId != null) 'relatedEntityId': relatedEntityId,
        if (topic != null) 'topic': topic!.api,
        'reason': reason,
        if (imageUrls != null) 'imageUrls': imageUrls,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class ResolveTicketDto {
  const ResolveTicketDto({
    this.resolutionAction,
    this.amountToRefund,
    this.refundDeliveryFee,
    this.resolutionNote,
  });

  /// ORDER: REFUND_BUYER (reembolso total, orden→REFUNDED) · PARTIAL_REFUND (requiere amountToRefund; el resto se libera al vendedor) · RELEASE_TO_SELLER. REVIEW: REMOVE_REVIEW (oculta la reseña). DISMISS u omitido: solo cierra el ticket como RESOLVED
  final String? resolutionAction;
  /// Monto en Bs a devolver (solo PARTIAL_REFUND). Debe ser > 0 y < totalAmount de la orden. Ej.: `150.5`.
  final double? amountToRefund;
  /// Solo REFUND_BUYER: devolver también el costo de envío (delivery + recargo interciudad) del envío de la orden. Se devuelve una sola vez por envío y nunca si el envío fue entregado (p. ej. entrega fallida o devuelto a la tienda).
  final bool? refundDeliveryFee;
  /// Nota de resolución visible para el usuario en «Mis tickets». Ej.: `Producto dañado según fotos del comprador`.
  final String? resolutionNote;

  Json toJson() => {
        if (resolutionAction != null) 'resolutionAction': resolutionAction,
        if (amountToRefund != null) 'amountToRefund': amountToRefund,
        if (refundDeliveryFee != null) 'refundDeliveryFee': refundDeliveryFee,
        if (resolutionNote != null) 'resolutionNote': resolutionNote,
      };
}
