// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Administración.

class AdminModeratedProductDto {
  const AdminModeratedProductDto({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.stockAvailable,
    required this.stockReserved,
    required this.imageUrls,
    this.measurements,
    this.publishedAt,
    required this.viewCount,
    required this.department,
    required this.city,
    required this.status,
    required this.sellerId,
    required this.subcategoryId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.moderationReason,
  });

  factory AdminModeratedProductDto.fromJson(Json json) => AdminModeratedProductDto(
        id: asString(json['id']),
        title: asString(json['title']),
        description: asString(json['description']),
        price: asDouble(json['price']),
        stockAvailable: asInt(json['stockAvailable']),
        stockReserved: asInt(json['stockReserved']),
        imageUrls: asStringList(json['imageUrls']),
        measurements: asJsonOrNull(json['measurements']),
        publishedAt: asDate(json['publishedAt']),
        viewCount: asInt(json['viewCount']),
        department: enumFromApi(BolivianDepartment.values, json['department'], BolivianDepartment.values.first),
        city: asString(json['city']),
        status: enumFromApi(ProductStatus.values, json['status'], ProductStatus.values.first),
        sellerId: asString(json['sellerId']),
        subcategoryId: asString(json['subcategoryId']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        moderationReason: asString(json['moderationReason']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Samsung Galaxy S23`.
  final String title;
  /// Ej.: `Teléfono nuevo de 256GB`.
  final String description;
  /// Precio base en Bs (Decimal como string). Si hay oferta activa, el precio final se calcula con offers[0] (Decimal: llega como string.) Ej.: `5500.5`.
  final double price;
  /// Ej.: `10`.
  final int stockAvailable;
  /// Unidades apartadas por órdenes esperando pago (AWAITING_QR) Ej.: `0`.
  final int stockReserved;
  final List<String> imageUrls;
  /// Medidas de ropa por talla (obligatorio si la categoría de la tienda requiere medidas)
  final Json? measurements;
  /// Primera vez que quedó ACTIVE; ordena el catálogo. Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime? publishedAt;
  /// Vistas acumuladas. Ej.: `120`.
  final int viewCount;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Ej.: `El Alto`.
  final String city;
  /// Ej.: `ACTIVE`.
  final ProductStatus status;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String subcategoryId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  /// Motivo enviado a la tienda. Ej.: `Las fotos muestran un número de contacto`.
  final String moderationReason;

  Json toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'price': _money(price),
        'stockAvailable': stockAvailable,
        'stockReserved': stockReserved,
        'imageUrls': imageUrls,
        'measurements': measurements,
        'publishedAt': _dateOut(publishedAt),
        'viewCount': viewCount,
        'department': department.api,
        'city': city,
        'status': status.api,
        'sellerId': sellerId,
        'subcategoryId': subcategoryId,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'moderationReason': moderationReason,
      };
}

class AdminOrderBuyerDto {
  const AdminOrderBuyerDto({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.email,
    required this.phone,
  });

  factory AdminOrderBuyerDto.fromJson(Json json) => AdminOrderBuyerDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        displayName: asString(json['displayName']),
        email: asString(json['email']),
        phone: asString(json['phone']),
      );

  /// BuyerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `Daniela Rojas`.
  final String displayName;
  /// Ej.: `comprador@mail.com`.
  final String email;
  /// Ej.: `+59170000003`.
  final String phone;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'displayName': displayName,
        'email': email,
        'phone': phone,
      };
}

class AdminOrderDetailDto {
  const AdminOrderDetailDto({
    required this.id,
    required this.totalAmount,
    required this.quantity,
    this.size,
    this.commissionPercentage,
    required this.deliveryStatus,
    required this.paymentStatus,
    this.confirmationDeadline,
    this.payoutAttempt,
    this.payoutFailedAt,
    this.payoutFailureCode,
    this.payoutFailureReason,
    this.readyAt,
    this.readyById,
    this.pickedUpAt,
    required this.paymentIntentId,
    required this.shipmentId,
    required this.buyerId,
    required this.productId,
    this.offerId,
    required this.serviceFeeAmount,
    this.warehouseId,
    this.shelfCode,
    this.receivedAtWarehouseAt,
    this.pickupStopId,
    required this.labelVersion,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.product,
    required this.buyer,
    required this.shipment,
    required this.paymentIntent,
    this.readyBy,
    required this.tickets,
  });

  factory AdminOrderDetailDto.fromJson(Json json) => AdminOrderDetailDto(
        id: asString(json['id']),
        totalAmount: asDouble(json['totalAmount']),
        quantity: asInt(json['quantity']),
        size: asStringOrNull(json['size']),
        commissionPercentage: _dblN(json['commissionPercentage']),
        deliveryStatus: enumFromApi(DeliveryStatus.values, json['deliveryStatus'], DeliveryStatus.values.first),
        paymentStatus: enumFromApi(PaymentStatus.values, json['paymentStatus'], PaymentStatus.values.first),
        confirmationDeadline: asDate(json['confirmationDeadline']),
        payoutAttempt: _intN(json['payoutAttempt']),
        payoutFailedAt: asDate(json['payoutFailedAt']),
        payoutFailureCode: enumFromApiOrNull(PayoutFailureCode.values, json['payoutFailureCode']),
        payoutFailureReason: asStringOrNull(json['payoutFailureReason']),
        readyAt: asDate(json['readyAt']),
        readyById: asStringOrNull(json['readyById']),
        pickedUpAt: asDate(json['pickedUpAt']),
        paymentIntentId: asString(json['paymentIntentId']),
        shipmentId: asString(json['shipmentId']),
        buyerId: asString(json['buyerId']),
        productId: asString(json['productId']),
        offerId: asStringOrNull(json['offerId']),
        serviceFeeAmount: asDouble(json['serviceFeeAmount']),
        warehouseId: asStringOrNull(json['warehouseId']),
        shelfCode: asStringOrNull(json['shelfCode']),
        receivedAtWarehouseAt: asDate(json['receivedAtWarehouseAt']),
        pickupStopId: asStringOrNull(json['pickupStopId']),
        labelVersion: asInt(json['labelVersion']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        product: OrderProductDto.fromJson(asJson(json['product'])),
        buyer: OrderBuyerDto.fromJson(asJson(json['buyer'])),
        shipment: ShipmentEntity.fromJson(asJson(json['shipment'])),
        paymentIntent: PaymentIntentEntity.fromJson(asJson(json['paymentIntent'])),
        readyBy: json['readyBy'] is Map ? UserNameDto.fromJson(asJson(json['readyBy'])) : null,
        tickets: [for (final e in asJsonList(json['tickets'])) SupportTicketEntity.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Solo el producto: precio efectivo × cantidad. El envío está en shipment (Decimal: llega como string.) Ej.: `200`.
  final double totalAmount;
  /// Ej.: `2`.
  final int quantity;
  /// Talla elegida (clave de product.measurements.sizes); null si el producto no tiene tallas. Ej.: `M`.
  final String? size;
  /// % de comisión del plan de la tienda al comprar (Decimal como string). null en órdenes antiguas: se usa el plan vigente (Decimal: llega como string.) Ej.: `5`.
  final double? commissionPercentage;
  /// Ej.: `AWAITING_STORE`.
  final DeliveryStatus deliveryStatus;
  /// Ej.: `AWAITING_QR`.
  final PaymentStatus paymentStatus;
  /// Se fija al entregar (+24 h). Al vencer, el escrow libera el pago al vendedor
  final DateTime? confirmationDeadline;
  /// Intento del pago a la tienda (sube solo tras un rechazo del banco) Ej.: `1`.
  final int? payoutAttempt;
  /// El pago a la tienda falló: la orden queda HELD_IN_ESCROW hasta que la tienda cargue/corrija su cuenta o el admin lo reintente
  final DateTime? payoutFailedAt;
  final PayoutFailureCode? payoutFailureCode;
  final String? payoutFailureReason;
  final DateTime? readyAt;
  /// User.id de quien marcó la orden lista (dueño o encargado)
  final String? readyById;
  final DateTime? pickedUpAt;
  /// QR con el que se paga (compartido por todo el checkout) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String paymentIntentId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String shipmentId;
  /// BuyerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String buyerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String productId;
  /// Oferta aplicada al precio (si había una activa al comprar)
  final String? offerId;
  /// Tarifa de servicio: 1 en la primera orden de cada producto del checkout, 0 en las demás (Decimal: llega como string.) Ej.: `1`.
  final double serviceFeeAmount;
  /// Depósito donde está el paquete (estándar)
  final String? warehouseId;
  /// Estante en el depósito. Ej.: `LPZ-SOP-1A2B3C`.
  final String? shelfCode;
  final DateTime? receivedAtWarehouseAt;
  /// Parada de la ruta de recojo que lo levanta
  final String? pickupStopId;
  /// Versión de la etiqueta QR (sube al reimprimir) Ej.: `1`.
  final int labelVersion;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final OrderProductDto product;
  final OrderBuyerDto buyer;
  /// Con pickupRider / dropoffRider ({ id, displayName, phone, vehicleType, licensePlate })
  final ShipmentEntity shipment;
  /// qrCodeUrl solo para el comprador
  final PaymentIntentEntity paymentIntent;
  /// Quién marcó la orden lista
  final UserNameDto? readyBy;
  /// Tickets ORDER de la orden (disputas), más recientes primero
  final List<SupportTicketEntity> tickets;

  Json toJson() => {
        'id': id,
        'totalAmount': _money(totalAmount),
        'quantity': quantity,
        'size': size,
        'commissionPercentage': _money(commissionPercentage),
        'deliveryStatus': deliveryStatus.api,
        'paymentStatus': paymentStatus.api,
        'confirmationDeadline': _dateOut(confirmationDeadline),
        'payoutAttempt': payoutAttempt,
        'payoutFailedAt': _dateOut(payoutFailedAt),
        'payoutFailureCode': payoutFailureCode?.api,
        'payoutFailureReason': payoutFailureReason,
        'readyAt': _dateOut(readyAt),
        'readyById': readyById,
        'pickedUpAt': _dateOut(pickedUpAt),
        'paymentIntentId': paymentIntentId,
        'shipmentId': shipmentId,
        'buyerId': buyerId,
        'productId': productId,
        'offerId': offerId,
        'serviceFeeAmount': _money(serviceFeeAmount),
        'warehouseId': warehouseId,
        'shelfCode': shelfCode,
        'receivedAtWarehouseAt': _dateOut(receivedAtWarehouseAt),
        'pickupStopId': pickupStopId,
        'labelVersion': labelVersion,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'product': product.toJson(),
        'buyer': buyer.toJson(),
        'shipment': shipment.toJson(),
        'paymentIntent': paymentIntent.toJson(),
        'readyBy': readyBy?.toJson(),
        'tickets': [for (final e in tickets) e.toJson()],
      };
}

class AdminOrderIntentDto {
  const AdminOrderIntentDto({
    required this.id,
    required this.status,
    required this.totalAmount,
    this.paidAt,
    required this.qrExpiresAt,
  });

  factory AdminOrderIntentDto.fromJson(Json json) => AdminOrderIntentDto(
        id: asString(json['id']),
        status: enumFromApi(IntentStatus.values, json['status'], IntentStatus.values.first),
        totalAmount: asDouble(json['totalAmount']),
        paidAt: asDate(json['paidAt']),
        qrExpiresAt: _date(json['qrExpiresAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  final IntentStatus status;
  /// (Decimal: llega como string.) Ej.: `216`.
  final double totalAmount;
  final DateTime? paidAt;
  /// Ej.: `2026-10-15T18:00:00.000Z`.
  final DateTime qrExpiresAt;

  Json toJson() => {
        'id': id,
        'status': status.api,
        'totalAmount': _money(totalAmount),
        'paidAt': _dateOut(paidAt),
        'qrExpiresAt': _dateOut(qrExpiresAt),
      };
}

class AdminOrderListItemDto {
  const AdminOrderListItemDto({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.totalAmount,
    required this.quantity,
    this.size,
    required this.serviceFeeAmount,
    this.commissionPercentage,
    required this.deliveryStatus,
    required this.paymentStatus,
    this.confirmationDeadline,
    required this.payoutAttempt,
    this.payoutFailedAt,
    this.payoutFailureCode,
    this.payoutFailureReason,
    required this.paymentIntentId,
    required this.shipmentId,
    required this.product,
    required this.seller,
    required this.buyer,
    required this.shipment,
    required this.paymentIntent,
    this.openTicketId,
  });

  factory AdminOrderListItemDto.fromJson(Json json) => AdminOrderListItemDto(
        id: asString(json['id']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        totalAmount: asDouble(json['totalAmount']),
        quantity: asInt(json['quantity']),
        size: asStringOrNull(json['size']),
        serviceFeeAmount: asDouble(json['serviceFeeAmount']),
        commissionPercentage: _dblN(json['commissionPercentage']),
        deliveryStatus: enumFromApi(DeliveryStatus.values, json['deliveryStatus'], DeliveryStatus.values.first),
        paymentStatus: enumFromApi(PaymentStatus.values, json['paymentStatus'], PaymentStatus.values.first),
        confirmationDeadline: asDate(json['confirmationDeadline']),
        payoutAttempt: asInt(json['payoutAttempt']),
        payoutFailedAt: asDate(json['payoutFailedAt']),
        payoutFailureCode: enumFromApiOrNull(PayoutFailureCode.values, json['payoutFailureCode']),
        payoutFailureReason: asStringOrNull(json['payoutFailureReason']),
        paymentIntentId: asString(json['paymentIntentId']),
        shipmentId: asString(json['shipmentId']),
        product: AdminOrderProductDto.fromJson(asJson(json['product'])),
        seller: AdminOrderSellerDto.fromJson(asJson(json['seller'])),
        buyer: AdminOrderBuyerDto.fromJson(asJson(json['buyer'])),
        shipment: AdminOrderShipmentDto.fromJson(asJson(json['shipment'])),
        paymentIntent: AdminOrderIntentDto.fromJson(asJson(json['paymentIntent'])),
        openTicketId: asStringOrNull(json['openTicketId']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `2026-10-15T18:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-10-15T18:00:00.000Z`.
  final DateTime updatedAt;
  /// (Decimal: llega como string.) Ej.: `200`.
  final double totalAmount;
  /// Ej.: `1`.
  final int quantity;
  /// Ej.: `M`.
  final String? size;
  /// (Decimal: llega como string.) Ej.: `1`.
  final double serviceFeeAmount;
  /// (Decimal: llega como string.) Ej.: `5`.
  final double? commissionPercentage;
  final DeliveryStatus deliveryStatus;
  final PaymentStatus paymentStatus;
  final DateTime? confirmationDeadline;
  /// Intento del pago a la tienda (sube solo tras un rechazo del banco) Ej.: `1`.
  final int payoutAttempt;
  /// El pago a la tienda falló (la orden queda retenida y el cron no la reintenta)
  final DateTime? payoutFailedAt;
  final PayoutFailureCode? payoutFailureCode;
  final String? payoutFailureReason;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String paymentIntentId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String shipmentId;
  final AdminOrderProductDto product;
  final AdminOrderSellerDto seller;
  final AdminOrderBuyerDto buyer;
  final AdminOrderShipmentDto shipment;
  final AdminOrderIntentDto paymentIntent;
  /// Ticket de disputa abierto de la orden
  final String? openTicketId;

  Json toJson() => {
        'id': id,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'totalAmount': _money(totalAmount),
        'quantity': quantity,
        'size': size,
        'serviceFeeAmount': _money(serviceFeeAmount),
        'commissionPercentage': _money(commissionPercentage),
        'deliveryStatus': deliveryStatus.api,
        'paymentStatus': paymentStatus.api,
        'confirmationDeadline': _dateOut(confirmationDeadline),
        'payoutAttempt': payoutAttempt,
        'payoutFailedAt': _dateOut(payoutFailedAt),
        'payoutFailureCode': payoutFailureCode?.api,
        'payoutFailureReason': payoutFailureReason,
        'paymentIntentId': paymentIntentId,
        'shipmentId': shipmentId,
        'product': product.toJson(),
        'seller': seller.toJson(),
        'buyer': buyer.toJson(),
        'shipment': shipment.toJson(),
        'paymentIntent': paymentIntent.toJson(),
        'openTicketId': openTicketId,
      };
}

class AdminOrderPageDto {
  const AdminOrderPageDto({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory AdminOrderPageDto.fromJson(Json json) => AdminOrderPageDto(
        data: [for (final e in asJsonList(json['data'])) AdminOrderListItemDto.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<AdminOrderListItemDto> data;
  /// Ej.: `1`.
  final int total;
  /// Ej.: `1`.
  final int page;
  /// Ej.: `20`.
  final int limit;

  Json toJson() => {
        'data': [for (final e in data) e.toJson()],
        'total': total,
        'page': page,
        'limit': limit,
      };
}

class AdminOrderProductDto {
  const AdminOrderProductDto({
    required this.id,
    required this.title,
    this.imageUrl,
    required this.status,
  });

  factory AdminOrderProductDto.fromJson(Json json) => AdminOrderProductDto(
        id: asString(json['id']),
        title: asString(json['title']),
        imageUrl: asStringOrNull(json['imageUrl']),
        status: enumFromApi(ProductStatus.values, json['status'], ProductStatus.values.first),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Polera oversize`.
  final String title;
  final String? imageUrl;
  /// Ej.: `ACTIVE`.
  final ProductStatus status;

  Json toJson() => {
        'id': id,
        'title': title,
        'imageUrl': imageUrl,
        'status': status.api,
      };
}

class AdminOrderSellerDto {
  const AdminOrderSellerDto({
    required this.id,
    required this.storeName,
    this.logoUrl,
    this.email,
    this.phone,
  });

  factory AdminOrderSellerDto.fromJson(Json json) => AdminOrderSellerDto(
        id: asString(json['id']),
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
        email: asStringOrNull(json['email']),
        phone: asStringOrNull(json['phone']),
      );

  /// SellerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  final String? logoUrl;
  /// Ej.: `tienda@mail.com`.
  final String? email;
  /// Ej.: `+59170000001`.
  final String? phone;

  Json toJson() => {
        'id': id,
        'storeName': storeName,
        'logoUrl': logoUrl,
        'email': email,
        'phone': phone,
      };
}

class AdminOrderShipmentDto {
  const AdminOrderShipmentDto({
    required this.id,
    required this.status,
    required this.deliveryType,
    required this.isIntercity,
    required this.deliveryFee,
    required this.intercityFee,
    this.deliveredAt,
    required this.destCity,
  });

  factory AdminOrderShipmentDto.fromJson(Json json) => AdminOrderShipmentDto(
        id: asString(json['id']),
        status: enumFromApi(DeliveryStatus.values, json['status'], DeliveryStatus.values.first),
        deliveryType: enumFromApi(DeliveryType.values, json['deliveryType'], DeliveryType.values.first),
        isIntercity: asBool(json['isIntercity']),
        deliveryFee: asDouble(json['deliveryFee']),
        intercityFee: asDouble(json['intercityFee']),
        deliveredAt: asDate(json['deliveredAt']),
        destCity: asString(json['destCity']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  final DeliveryStatus status;
  final DeliveryType deliveryType;
  /// Ej.: `False`.
  final bool isIntercity;
  /// (Decimal: llega como string.) Ej.: `15`.
  final double deliveryFee;
  /// (Decimal: llega como string.) Ej.: `0`.
  final double intercityFee;
  final DateTime? deliveredAt;
  /// Ej.: `La Paz`.
  final String destCity;

  Json toJson() => {
        'id': id,
        'status': status.api,
        'deliveryType': deliveryType.api,
        'isIntercity': isIntercity,
        'deliveryFee': _money(deliveryFee),
        'intercityFee': _money(intercityFee),
        'deliveredAt': _dateOut(deliveredAt),
        'destCity': destCity,
      };
}

class AdminUserListItemDto {
  const AdminUserListItemDto({
    required this.id,
    required this.email,
    required this.displayName,
    this.sellerProfile,
    required this.phone,
    required this.roles,
    required this.status,
    required this.strikes,
    required this.createdAt,
  });

  factory AdminUserListItemDto.fromJson(Json json) => AdminUserListItemDto(
        id: asString(json['id']),
        email: asString(json['email']),
        displayName: asString(json['displayName']),
        sellerProfile: json['sellerProfile'] is Map ? AdminUserSellerDto.fromJson(asJson(json['sellerProfile'])) : null,
        phone: asString(json['phone']),
        roles: asStringList(json['roles']),
        status: enumFromApi(AccountStatus.values, json['status'], AccountStatus.values.first),
        strikes: asInt(json['strikes']),
        createdAt: _date(json['createdAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `user@market.com`.
  final String email;
  /// Ej.: `Daniela Rojas`.
  final String displayName;
  /// Solo vendedores
  final AdminUserSellerDto? sellerProfile;
  /// Ej.: `+59177777777`.
  final String phone;
  final List<String> roles;
  /// Ej.: `ACTIVE`.
  final AccountStatus status;
  /// Ej.: `0`.
  final int strikes;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;

  Json toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'sellerProfile': sellerProfile?.toJson(),
        'phone': phone,
        'roles': roles,
        'status': status.api,
        'strikes': strikes,
        'createdAt': _dateOut(createdAt),
      };
}

class AdminUserSellerDto {
  const AdminUserSellerDto({
    required this.id,
    required this.storeName,
    required this.kycStatus,
  });

  factory AdminUserSellerDto.fromJson(Json json) => AdminUserSellerDto(
        id: asString(json['id']),
        storeName: asString(json['storeName']),
        kycStatus: enumFromApi(KycStatus.values, json['kycStatus'], KycStatus.values.first),
      );

  /// sellerId. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  /// Ej.: `PENDING`.
  final KycStatus kycStatus;

  Json toJson() => {
        'id': id,
        'storeName': storeName,
        'kycStatus': kycStatus.api,
      };
}

class AuditLogEntity {
  const AuditLogEntity({
    required this.id,
    required this.entity,
    required this.entityId,
    required this.action,
    this.changedBy,
    this.oldData,
    this.newData,
    required this.createdAt,
  });

  factory AuditLogEntity.fromJson(Json json) => AuditLogEntity(
        id: asString(json['id']),
        entity: asString(json['entity']),
        entityId: asString(json['entityId']),
        action: asString(json['action']),
        changedBy: asStringOrNull(json['changedBy']),
        oldData: asJsonOrNull(json['oldData']),
        newData: asJsonOrNull(json['newData']),
        createdAt: _date(json['createdAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Primer segmento de la URL en mayúsculas (o el segundo si es /admin/...) Ej.: `PRODUCTS`.
  final String entity;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String entityId;
  /// CREATE (POST) | UPDATE (PUT/PATCH) | DELETE. Ej.: `UPDATE`.
  final String action;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? changedBy;
  /// Estado previo (datos sensibles enmascarados con ***)
  final Json? oldData;
  /// Body enviado (sensibles con ***); incluye _error/_status si la operación falló
  final Json? newData;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;

  Json toJson() => {
        'id': id,
        'entity': entity,
        'entityId': entityId,
        'action': action,
        'changedBy': changedBy,
        'oldData': oldData,
        'newData': newData,
        'createdAt': _dateOut(createdAt),
      };
}

class PendingKycItemDto {
  const PendingKycItemDto({
    required this.id,
    required this.userId,
    required this.storeName,
    this.logoUrl,
    this.bannerUrl,
    this.description,
    this.storeCategoryId,
    this.storeSubcategoryId,
    this.department,
    this.city,
    required this.kycStatus,
    this.kycCiNumber,
    this.kycPhotoUrl,
    required this.kycOcrFails,
    this.bankName,
    this.bankAccount,
    this.bankCode,
    this.accountNumber,
    this.pickupZoneId,
    this.pickupZone,
    this.pickupReference,
    this.pickupLat,
    this.pickupLng,
    this.pickupPhone,
    this.pickupHours,
    required this.autoReplyEnabled,
    this.autoReplyTemplate,
    required this.viewCount,
    required this.planId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.user,
  });

  factory PendingKycItemDto.fromJson(Json json) => PendingKycItemDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
        bannerUrl: asStringOrNull(json['bannerUrl']),
        description: asStringOrNull(json['description']),
        storeCategoryId: asStringOrNull(json['storeCategoryId']),
        storeSubcategoryId: asStringOrNull(json['storeSubcategoryId']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
        kycStatus: enumFromApi(KycStatus.values, json['kycStatus'], KycStatus.values.first),
        kycCiNumber: asStringOrNull(json['kycCiNumber']),
        kycPhotoUrl: asStringOrNull(json['kycPhotoUrl']),
        kycOcrFails: asInt(json['kycOcrFails']),
        bankName: asStringOrNull(json['bankName']),
        bankAccount: asStringOrNull(json['bankAccount']),
        bankCode: asStringOrNull(json['bankCode']),
        accountNumber: asStringOrNull(json['accountNumber']),
        pickupZoneId: asStringOrNull(json['pickupZoneId']),
        pickupZone: json['pickupZone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['pickupZone'])) : null,
        pickupReference: asStringOrNull(json['pickupReference']),
        pickupLat: _dblN(json['pickupLat']),
        pickupLng: _dblN(json['pickupLng']),
        pickupPhone: asStringOrNull(json['pickupPhone']),
        pickupHours: asStringOrNull(json['pickupHours']),
        autoReplyEnabled: asBool(json['autoReplyEnabled']),
        autoReplyTemplate: asStringOrNull(json['autoReplyTemplate']),
        viewCount: asInt(json['viewCount']),
        planId: asString(json['planId']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        user: UserEmailDto.fromJson(asJson(json['user'])),
      );

  /// sellerId — es el id que usan /reviews/seller/:sellerId, /stores/pickup/seller/:sellerId, etc. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// id del User dueño. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `Tienda-4821`.
  final String storeName;
  final String? logoUrl;
  final String? bannerUrl;
  /// «Sobre la tienda». Ej.: `Ropa urbana importada. Envíos a todo el país.`.
  final String? description;
  final String? storeCategoryId;
  final String? storeSubcategoryId;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `Por definir`.
  final String? city;
  /// Ej.: `UNVERIFIED`.
  final KycStatus kycStatus;
  /// CI cifrado (no legible)
  final String? kycCiNumber;
  final String? kycPhotoUrl;
  /// Ej.: `0`.
  final int kycOcrFails;
  final String? bankName;
  /// Cifrado
  final String? bankAccount;
  /// Cifrado
  final String? bankCode;
  /// Cifrado
  final String? accountNumber;
  /// Zona de recojo (GET /delivery-zones). Con el pin, obligatoria para vender
  final String? pickupZoneId;
  final DeliveryZoneViewEntity? pickupZone;
  final String? pickupReference;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-16.495700`.
  final double? pickupLat;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-68.133600`.
  final double? pickupLng;
  /// Ej.: `70000000`.
  final String? pickupPhone;
  /// Ej.: `Lun a Sáb 9:00–19:00`.
  final String? pickupHours;
  /// Ej.: `True`.
  final bool autoReplyEnabled;
  final String? autoReplyTemplate;
  /// Ej.: `0`.
  final int viewCount;
  /// Plan vigente de la tienda. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String planId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final UserEmailDto user;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'storeName': storeName,
        'logoUrl': logoUrl,
        'bannerUrl': bannerUrl,
        'description': description,
        'storeCategoryId': storeCategoryId,
        'storeSubcategoryId': storeSubcategoryId,
        'department': department?.api,
        'city': city,
        'kycStatus': kycStatus.api,
        'kycCiNumber': kycCiNumber,
        'kycPhotoUrl': kycPhotoUrl,
        'kycOcrFails': kycOcrFails,
        'bankName': bankName,
        'bankAccount': bankAccount,
        'bankCode': bankCode,
        'accountNumber': accountNumber,
        'pickupZoneId': pickupZoneId,
        'pickupZone': pickupZone?.toJson(),
        'pickupReference': pickupReference,
        'pickupLat': _money(pickupLat),
        'pickupLng': _money(pickupLng),
        'pickupPhone': pickupPhone,
        'pickupHours': pickupHours,
        'autoReplyEnabled': autoReplyEnabled,
        'autoReplyTemplate': autoReplyTemplate,
        'viewCount': viewCount,
        'planId': planId,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'user': user.toJson(),
      };
}

class UserEmailDto {
  const UserEmailDto({
    required this.email,
  });

  factory UserEmailDto.fromJson(Json json) => UserEmailDto(
        email: asString(json['email']),
      );

  /// Ej.: `vendedor@market.com`.
  final String email;

  Json toJson() => {
        'email': email,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class AdminKycStatusBody {
  const AdminKycStatusBody({
    required this.status,
  });

  /// Ej.: `APPROVED`.
  final KycStatus status;

  Json toJson() => {
        'status': status.api,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class AdminProductStatusDto {
  const AdminProductStatusDto({
    required this.status,
    required this.reason,
  });

  /// BANNED = bajar la publicación; ACTIVE = restituirla. Ej.: `BANNED`.
  final ProductStatus status;
  /// Motivo (se envía a la tienda y queda en la auditoría) Ej.: `Las fotos muestran un número de contacto`.
  final String reason;

  Json toJson() => {
        'status': status.api,
        'reason': reason,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class AdminResolveDisputeBody {
  const AdminResolveDisputeBody({
    required this.action,
  });

  /// Ej.: `RELEASE_TO_SELLER`.
  final String action;

  Json toJson() => {
        'action': action,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class AdminUserStatusBody {
  const AdminUserStatusBody({
    required this.status,
  });

  /// Cualquier valor distinto de ACTIVE bloquea el acceso (401) en ≤ 60 s. Ej.: `BANNED`.
  final AccountStatus status;

  Json toJson() => {
        'status': status.api,
      };
}
