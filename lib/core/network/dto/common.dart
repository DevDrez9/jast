// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Tipos compartidos por varios módulos (errores, órdenes, envíos, QR, productos).

class ApiErrorResponseDto {
  const ApiErrorResponseDto({
    required this.statusCode,
    this.message,
    this.error,
    this.code,
  });

  factory ApiErrorResponseDto.fromJson(Json json) => ApiErrorResponseDto(
        statusCode: asInt(json['statusCode']),
        message: json['message'],
        error: asStringOrNull(json['error']),
        code: asStringOrNull(json['code']),
      );

  /// Código HTTP (igual al status de la respuesta) Ej.: `400`.
  final int statusCode;
  /// String en errores de negocio; array de strings en errores de validación de DTO. Ej.: `Mensaje de error legible en español`.
  final Object? message;
  /// Texto del status HTTP. Ej.: `Bad Request`.
  final String? error;
  final String? code;

  Json toJson() => {
        'statusCode': statusCode,
        'message': message,
        'error': error,
        if (code != null) 'code': code,
      };

  /// `message` como texto (si es un array de validación, unido por saltos de línea).
  String get text => message is List ? (message as List).join('\n') : '${message ?? error ?? 'Error'}';
}

class ChatBuyerDto {
  const ChatBuyerDto({
    required this.user,
    this.userId,
  });

  factory ChatBuyerDto.fromJson(Json json) => ChatBuyerDto(
        user: ProfilePictureDto.fromJson(asJson(json['user'])),
        userId: asStringOrNull(json['userId']),
      );

  final ProfilePictureDto user;
  final String? userId;

  Json toJson() => {
        'user': user.toJson(),
        if (userId != null) 'userId': userId,
      };
}

class ContactWithPhotoDto {
  const ContactWithPhotoDto({
    required this.displayName,
    required this.email,
    required this.phone,
    this.profilePictureUrl,
  });

  factory ContactWithPhotoDto.fromJson(Json json) => ContactWithPhotoDto(
        displayName: asString(json['displayName']),
        email: asString(json['email']),
        phone: asString(json['phone']),
        profilePictureUrl: asStringOrNull(json['profilePictureUrl']),
      );

  /// Ej.: `Daniela Rojas`.
  final String displayName;
  /// Ej.: `user@market.com`.
  final String email;
  /// Ej.: `+59177777777`.
  final String phone;
  final String? profilePictureUrl;

  Json toJson() => {
        'displayName': displayName,
        'email': email,
        'phone': phone,
        'profilePictureUrl': profilePictureUrl,
      };
}

class DeliveryZoneViewEntity {
  const DeliveryZoneViewEntity({
    required this.id,
    required this.name,
    required this.code,
    required this.color,
    required this.textColor,
    required this.city,
    required this.department,
  });

  factory DeliveryZoneViewEntity.fromJson(Json json) => DeliveryZoneViewEntity(
        id: asString(json['id']),
        name: asString(json['name']),
        code: asString(json['code']),
        color: asString(json['color']),
        textColor: asString(json['textColor']),
        city: asString(json['city']),
        department: enumFromApi(BolivianDepartment.values, json['department'], BolivianDepartment.values.first),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Sopocachi`.
  final String name;
  /// Código corto impreso en la etiqueta. Ej.: `SOP`.
  final String code;
  /// Color de la zona (etiqueta QR, estantes, mapa) Ej.: `#E53935`.
  final String color;
  /// Color de texto legible sobre `color`. Ej.: `#FFFFFF`.
  final String textColor;
  /// Ej.: `La Paz`.
  final String city;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;

  Json toJson() => {
        'id': id,
        'name': name,
        'code': code,
        'color': color,
        'textColor': textColor,
        'city': city,
        'department': department.api,
      };
}

class IdNameDto {
  const IdNameDto({
    required this.id,
    required this.name,
  });

  factory IdNameDto.fromJson(Json json) => IdNameDto(
        id: asString(json['id']),
        name: asString(json['name']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Electrónica`.
  final String name;

  Json toJson() => {
        'id': id,
        'name': name,
      };
}

class MessageResponseDto {
  const MessageResponseDto({
    required this.message,
  });

  factory MessageResponseDto.fromJson(Json json) => MessageResponseDto(
        message: asString(json['message']),
      );

  /// Ej.: `Operación realizada`.
  final String message;

  Json toJson() => {
        'message': message,
      };
}

class NotificationEntity {
  const NotificationEntity({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.isRead,
    required this.type,
    this.link,
    required this.createdAt,
    required this.updatedAt,
  });

  factory NotificationEntity.fromJson(Json json) => NotificationEntity(
        id: asString(json['id']),
        userId: asString(json['userId']),
        title: asString(json['title']),
        message: asString(json['message']),
        isRead: asBool(json['isRead']),
        type: asString(json['type']),
        link: asStringOrNull(json['link']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `Pago exitoso`.
  final String title;
  /// Ej.: `Tu pago para el pedido ... ha sido confirmado.`.
  final String message;
  /// Ej.: `False`.
  final bool isRead;
  /// Ej.: `ORDER`.
  final String type;
  /// Ruta sugerida del front a la que navegar. Ej.: `/orders/3f1c2a9e-...`.
  final String? link;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'title': title,
        'message': message,
        'isRead': isRead,
        'type': type,
        'link': link,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class OfferEntity {
  const OfferEntity({
    required this.id,
    required this.productId,
    required this.sellerId,
    required this.discountType,
    required this.discountValue,
    required this.startsAt,
    this.endsAt,
    this.salesLimit,
    required this.unitsSold,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  factory OfferEntity.fromJson(Json json) => OfferEntity(
        id: asString(json['id']),
        productId: asString(json['productId']),
        sellerId: asString(json['sellerId']),
        discountType: enumFromApi(OfferDiscountType.values, json['discountType'], OfferDiscountType.values.first),
        discountValue: asDouble(json['discountValue']),
        startsAt: _date(json['startsAt']),
        endsAt: asDate(json['endsAt']),
        salesLimit: _intN(json['salesLimit']),
        unitsSold: asInt(json['unitsSold']),
        status: enumFromApi(OfferStatus.values, json['status'], OfferStatus.values.first),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String productId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `PERCENTAGE`.
  final OfferDiscountType discountType;
  /// Porcentaje (1–90) o monto fijo en Bs, según discountType (Decimal: llega como string.) Ej.: `15`.
  final double discountValue;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime startsAt;
  /// Ej.: `2026-10-15T23:59:59.000Z`.
  final DateTime? endsAt;
  /// Ej.: `50`.
  final int? salesLimit;
  /// Ej.: `0`.
  final int unitsSold;
  /// Ej.: `ACTIVE`.
  final OfferStatus status;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;

  Json toJson() => {
        'id': id,
        'productId': productId,
        'sellerId': sellerId,
        'discountType': discountType.api,
        'discountValue': _money(discountValue),
        'startsAt': _dateOut(startsAt),
        'endsAt': _dateOut(endsAt),
        'salesLimit': salesLimit,
        'unitsSold': unitsSold,
        'status': status.api,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
      };
}

class OrderBuyerDto {
  const OrderBuyerDto({
    required this.id,
    required this.userId,
    required this.user,
  });

  factory OrderBuyerDto.fromJson(Json json) => OrderBuyerDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        user: ContactWithPhotoDto.fromJson(asJson(json['user'])),
      );

  /// buyerId. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Contacto para coordinar la entrega
  final ContactWithPhotoDto user;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'user': user.toJson(),
      };
}

class OrderProductDto {
  const OrderProductDto({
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
    required this.seller,
  });

  factory OrderProductDto.fromJson(Json json) => OrderProductDto(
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
        seller: PublicSellerDto.fromJson(asJson(json['seller'])),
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
  final PublicSellerDto seller;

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
        'seller': seller.toJson(),
      };
}

class OrderTicketEntity {
  const OrderTicketEntity({
    required this.id,
    this.fulfillmentMode = 'PLATFORM_DELIVERY',
    this.sellerDeliveredAt,
    this.buyerConfirmedAt,
    this.sellerNotDeliveredAt,
    this.reviewRequestedAt,
    this.canRequestReview,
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
  });

  factory OrderTicketEntity.fromJson(Json json) => OrderTicketEntity(
        id: asString(json['id']),
        fulfillmentMode: asStringOrNull(json['fulfillmentMode']) ?? 'PLATFORM_DELIVERY',
        sellerDeliveredAt: asDate(json['sellerDeliveredAt']),
        buyerConfirmedAt: asDate(json['buyerConfirmedAt']),
        sellerNotDeliveredAt: asDate(json['sellerNotDeliveredAt']),
        reviewRequestedAt: asDate(json['reviewRequestedAt']),
        canRequestReview: json['canRequestReview'] as bool?,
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
        shipmentId: asStringOrNull(json['shipmentId']),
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
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String fulfillmentMode;
  final DateTime? sellerDeliveredAt;
  final DateTime? buyerConfirmedAt;
  final DateTime? sellerNotDeliveredAt;
  final DateTime? reviewRequestedAt;
  final bool? canRequestReview;
  bool get isCoordinated => fulfillmentMode == 'COORDINATED';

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
  final String? shipmentId;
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

  Json toJson() => {
        'id': id,
        'fulfillmentMode': fulfillmentMode,
        'sellerDeliveredAt': _dateOut(sellerDeliveredAt),
        'buyerConfirmedAt': _dateOut(buyerConfirmedAt),
        'sellerNotDeliveredAt': _dateOut(sellerNotDeliveredAt),
        'reviewRequestedAt': _dateOut(reviewRequestedAt),
        'canRequestReview': canRequestReview,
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
      };
}

class PaymentIntentEntity {
  const PaymentIntentEntity({
    required this.id,
    required this.purpose,
    this.buyerId,
    this.sellerId,
    required this.itemsAmount,
    required this.deliveryAmount,
    required this.serviceFeeAmount,
    required this.totalAmount,
    required this.refundedAmount,
    required this.status,
    this.qrCodeUrl,
    required this.qrExpiresAt,
    this.paidAt,
    this.subscriptionId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PaymentIntentEntity.fromJson(Json json) => PaymentIntentEntity(
        id: asString(json['id']),
        purpose: enumFromApi(PaymentPurpose.values, json['purpose'], PaymentPurpose.values.first),
        buyerId: asStringOrNull(json['buyerId']),
        sellerId: asStringOrNull(json['sellerId']),
        itemsAmount: asDouble(json['itemsAmount']),
        deliveryAmount: asDouble(json['deliveryAmount']),
        serviceFeeAmount: asDouble(json['serviceFeeAmount']),
        totalAmount: asDouble(json['totalAmount']),
        refundedAmount: asDouble(json['refundedAmount']),
        status: enumFromApi(IntentStatus.values, json['status'], IntentStatus.values.first),
        qrCodeUrl: asStringOrNull(json['qrCodeUrl']),
        qrExpiresAt: _date(json['qrExpiresAt']),
        paidAt: asDate(json['paidAt']),
        subscriptionId: asStringOrNull(json['subscriptionId']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// transactionId del QR (un QR por checkout o por compra de destacado) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `CHECKOUT`.
  final PaymentPurpose purpose;
  /// BuyerProfile.id (CHECKOUT); null en destacados. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? buyerId;
  /// SellerProfile.id (FEATURED); null en checkouts
  final String? sellerId;
  /// Suma de productos (Decimal: llega como string.) Ej.: `200`.
  final double itemsAmount;
  /// Suma de envíos (Decimal: llega como string.) Ej.: `25`.
  final double deliveryAmount;
  /// Tarifa de servicio: 1 Bs por producto distinto (no se devuelve en disputas) (Decimal: llega como string.) Ej.: `2`.
  final double serviceFeeAmount;
  /// Total del QR (productos + envíos + tarifa de servicio) (Decimal: llega como string.) Ej.: `227`.
  final double totalAmount;
  /// Monto ya devuelto al pagador (reembolsos totales o parciales) (Decimal: llega como string.) Ej.: `0`.
  final double refundedAmount;
  /// Ej.: `AWAITING_PAYMENT`.
  final IntentStatus status;
  /// Solo lo ve el dueño del QR mientras se puede pagar. Ej.: `data:image/png;base64,iVBORw0...`.
  final String? qrCodeUrl;
  /// Vence a los 15 min: el checkout queda EXPIRED y el stock se libera. Un pago que llegue después puede recuperar la compra (ver /payment-intents) Ej.: `2026-09-30T14:15:00.000Z`.
  final DateTime qrExpiresAt;
  /// Cuándo se confirmó el pago
  final DateTime? paidAt;
  /// SellerSubscription.id (purpose SUBSCRIPTION)
  final String? subscriptionId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'purpose': purpose.api,
        'buyerId': buyerId,
        'sellerId': sellerId,
        'itemsAmount': _money(itemsAmount),
        'deliveryAmount': _money(deliveryAmount),
        'serviceFeeAmount': _money(serviceFeeAmount),
        'totalAmount': _money(totalAmount),
        'refundedAmount': _money(refundedAmount),
        'status': status.api,
        'qrCodeUrl': qrCodeUrl,
        'qrExpiresAt': _dateOut(qrExpiresAt),
        'paidAt': _dateOut(paidAt),
        'subscriptionId': subscriptionId,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class PlanBenefitDto {
  const PlanBenefitDto({
    required this.code,
    required this.label,
    required this.comingSoon,
  });

  factory PlanBenefitDto.fromJson(Json json) => PlanBenefitDto(
        code: enumFromApi(PlanBenefitCode.values, json['code'], PlanBenefitCode.values.first),
        label: asString(json['label']),
        comingSoon: asBool(json['comingSoon']),
      );

  /// Ej.: `FEATURED_EVERY_SALES`.
  final PlanBenefitCode code;
  /// Ej.: `1 producto destacado gratis (7 días) cada 100 ventas`.
  final String label;
  /// true = se muestra pero todavía no funciona (lives) Ej.: `False`.
  final bool comingSoon;

  Json toJson() => {
        'code': code.api,
        'label': label,
        'comingSoon': comingSoon,
      };
}

class PlanOptionEntity {
  const PlanOptionEntity({
    required this.id,
    required this.planId,
    required this.billingPeriod,
    required this.price,
    required this.commissionPercentage,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PlanOptionEntity.fromJson(Json json) => PlanOptionEntity(
        id: asString(json['id']),
        planId: asString(json['planId']),
        billingPeriod: enumFromApi(BillingPeriod.values, json['billingPeriod'], BillingPeriod.values.first),
        price: asDouble(json['price']),
        commissionPercentage: asDouble(json['commissionPercentage']),
        isActive: asBool(json['isActive']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String planId;
  /// NONE = sin suscripción (solo comisión) Ej.: `MONTHLY`.
  final BillingPeriod billingPeriod;
  /// Precio del período en Bs (0 en NONE) (Decimal: llega como string.) Ej.: `49`.
  final double price;
  /// Comisión % por venta mientras rige esta opción (Decimal: llega como string.) Ej.: `4`.
  final double commissionPercentage;
  /// Ej.: `True`.
  final bool isActive;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'planId': planId,
        'billingPeriod': billingPeriod.api,
        'price': _money(price),
        'commissionPercentage': _money(commissionPercentage),
        'isActive': isActive,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class ProfilePictureDto {
  const ProfilePictureDto({
    required this.displayName,
    this.profilePictureUrl,
  });

  factory ProfilePictureDto.fromJson(Json json) => ProfilePictureDto(
        displayName: asString(json['displayName']),
        profilePictureUrl: asStringOrNull(json['profilePictureUrl']),
      );

  /// Nombre visible. Ej.: `Daniela Rojas`.
  final String displayName;
  final String? profilePictureUrl;

  Json toJson() => {
        'displayName': displayName,
        'profilePictureUrl': profilePictureUrl,
      };
}

class PublicSellerDto {
  const PublicSellerDto({
    required this.id,
    required this.userId,
    required this.storeName,
    this.logoUrl,
    this.department,
    this.city,
  });

  factory PublicSellerDto.fromJson(Json json) => PublicSellerDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
      );

  /// sellerId. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  final String? logoUrl;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `La Paz`.
  final String? city;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'storeName': storeName,
        'logoUrl': logoUrl,
        'department': department?.api,
        'city': city,
      };
}

class QrDataDto {
  const QrDataDto({
    required this.qrImageBase64,
    required this.expirationDate,
  });

  factory QrDataDto.fromJson(Json json) => QrDataDto(
        qrImageBase64: asString(json['qrImageBase64']),
        expirationDate: _date(json['expirationDate']),
      );

  /// Imagen PNG del QR en base64 (puede venir sin prefijo data:) Ej.: `iVBORw0KGgoAAAANSUhEUgAA...`.
  final String qrImageBase64;
  /// Vencimiento del QR (15 min) Ej.: `2026-09-30T14:15:00.000Z`.
  final DateTime expirationDate;

  Json toJson() => {
        'qrImageBase64': qrImageBase64,
        'expirationDate': _dateOut(expirationDate),
      };
}

class RiderContactDto {
  const RiderContactDto({
    required this.id,
    required this.displayName,
    required this.phone,
    this.vehicleType,
    this.licensePlate,
  });

  factory RiderContactDto.fromJson(Json json) => RiderContactDto(
        id: asString(json['id']),
        displayName: asString(json['displayName']),
        phone: asString(json['phone']),
        vehicleType: asStringOrNull(json['vehicleType']),
        licensePlate: asStringOrNull(json['licensePlate']),
      );

  /// DeliveryProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Carlos Mamani`.
  final String displayName;
  /// Ej.: `+59170000001`.
  final String phone;
  /// Ej.: `Moto`.
  final String? vehicleType;
  /// Ej.: `1234ABC`.
  final String? licensePlate;

  Json toJson() => {
        'id': id,
        'displayName': displayName,
        'phone': phone,
        'vehicleType': vehicleType,
        'licensePlate': licensePlate,
      };
}

class SellerProfileEntity {
  const SellerProfileEntity({
    required this.id,
    required this.userId,
    required this.storeName,
    this.logoUrl,
    this.bannerUrl,
    this.description,
    this.storeCategoryId,
    this.categories = const [],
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
  });

  factory SellerProfileEntity.fromJson(Json json) => SellerProfileEntity(
        id: asString(json['id']),
        userId: asString(json['userId']),
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
        bannerUrl: asStringOrNull(json['bannerUrl']),
        description: asStringOrNull(json['description']),
        storeCategoryId: asStringOrNull(json['storeCategoryId']),
        categories: storeCategoriesFromJson(json),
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
  final List<IdNameDto> categories;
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

  Json toJson() => {
        'id': id,
        'userId': userId,
        'storeName': storeName,
        'logoUrl': logoUrl,
        'bannerUrl': bannerUrl,
        'description': description,
        'storeCategoryId': storeCategoryId,
        'categories': [for (final c in categories) c.toJson()],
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
      };
}

class SellerTermsDto {
  const SellerTermsDto({
    required this.planId,
    required this.planCode,
    required this.planName,
    required this.commissionPercentage,
    this.salesLimitPerPeriod,
    this.activeProductsLimit,
    this.subscriptionId,
    this.subscriptionStatus,
    required this.billingPeriod,
    this.canSell = true,
  });

  factory SellerTermsDto.fromJson(Json json) => SellerTermsDto(
        planId: asString(json['planId']),
        planCode: asString(json['planCode']),
        planName: asString(json['planName']),
        commissionPercentage: asDouble(json['commissionPercentage']),
        salesLimitPerPeriod: _intN(json['salesLimitPerPeriod']),
        activeProductsLimit: _intN(json['activeProductsLimit']),
        subscriptionId: asStringOrNull(json['subscriptionId']),
        subscriptionStatus: enumFromApiOrNull(SellerSubscriptionStatus.values, json['subscriptionStatus']),
        billingPeriod: enumFromApi(BillingPeriod.values, json['billingPeriod'], BillingPeriod.values.first),
        canSell: asBool(json['canSell'], true),
      );

  /// La tienda puede vender (suscripción ACTIVE/GRACE o plan con canSell).
  /// Añadido a mano hasta volver a ejecutar el generador.
  final bool canSell;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String planId;
  /// Ej.: `PRO`.
  final String planCode;
  /// Ej.: `Tienda Pro`.
  final String planName;
  /// Comisión % que se aplica a las ventas nuevas (Decimal: llega como string.) Ej.: `3`.
  final double commissionPercentage;
  /// Ej.: `50`.
  final int? salesLimitPerPeriod;
  final int? activeProductsLimit;
  /// Suscripción que fija la comisión (null = solo comisión)
  final String? subscriptionId;
  /// Ej.: `ACTIVE`.
  final SellerSubscriptionStatus? subscriptionStatus;
  /// Ej.: `ANNUAL`.
  final BillingPeriod billingPeriod;

  Json toJson() => {
        'planId': planId,
        'planCode': planCode,
        'planName': planName,
        'commissionPercentage': _money(commissionPercentage),
        'salesLimitPerPeriod': salesLimitPerPeriod,
        'activeProductsLimit': activeProductsLimit,
        'subscriptionId': subscriptionId,
        'subscriptionStatus': subscriptionStatus?.api,
        'billingPeriod': billingPeriod.api,
        'canSell': canSell,
      };
}

class ShipmentEntity {
  const ShipmentEntity({
    required this.id,
    required this.paymentIntentId,
    required this.status,
    required this.isIntercity,
    required this.deliveryType,
    required this.originDepartment,
    required this.originCity,
    required this.destDepartment,
    required this.destCity,
    required this.originZone,
    required this.destZone,
    required this.buyerId,
    this.dropoffZoneId,
    this.dropoffZone,
    this.receptionFrom,
    this.receptionTo,
    this.dropoffReference,
    this.dropoffLat,
    this.dropoffLng,
    required this.dropoffPhone,
    this.pickupDeliveryId,
    this.dropoffDeliveryId,
    this.pickupRider,
    this.dropoffRider,
    this.carrierName,
    this.carrierTrackingCode,
    this.carrierReceiptUrl,
    required this.deliveryFee,
    required this.intercityFee,
    required this.estimatedDays,
    this.originWarehouseId,
    this.destWarehouseId,
    this.estimatedDispatchDate,
    this.estimatedDispatchLabel,
    required this.codeAttempts,
    this.assignedAt,
    this.pickedUpAt,
    this.dispatchedAt,
    this.arrivedAt,
    this.deliveredAt,
    this.failedReason,
    this.proofPhotoUrl,
    required this.deliveryFeeRefunded,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ShipmentEntity.fromJson(Json json) => ShipmentEntity(
        id: asString(json['id']),
        paymentIntentId: asString(json['paymentIntentId']),
        status: enumFromApi(DeliveryStatus.values, json['status'], DeliveryStatus.values.first),
        isIntercity: asBool(json['isIntercity']),
        deliveryType: enumFromApi(DeliveryType.values, json['deliveryType'], DeliveryType.values.first),
        originDepartment: enumFromApi(BolivianDepartment.values, json['originDepartment'], BolivianDepartment.values.first),
        originCity: asString(json['originCity']),
        destDepartment: enumFromApi(BolivianDepartment.values, json['destDepartment'], BolivianDepartment.values.first),
        destCity: asString(json['destCity']),
        originZone: asString(json['originZone']),
        destZone: asString(json['destZone']),
        buyerId: asString(json['buyerId']),
        dropoffZoneId: asStringOrNull(json['dropoffZoneId']),
        dropoffZone: json['dropoffZone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['dropoffZone'])) : null,
        receptionFrom: asStringOrNull(json['receptionFrom']),
        receptionTo: asStringOrNull(json['receptionTo']),
        dropoffReference: asStringOrNull(json['dropoffReference']),
        dropoffLat: _dblN(json['dropoffLat']),
        dropoffLng: _dblN(json['dropoffLng']),
        dropoffPhone: asString(json['dropoffPhone']),
        pickupDeliveryId: asStringOrNull(json['pickupDeliveryId']),
        dropoffDeliveryId: asStringOrNull(json['dropoffDeliveryId']),
        pickupRider: json['pickupRider'] is Map ? RiderContactDto.fromJson(asJson(json['pickupRider'])) : null,
        dropoffRider: json['dropoffRider'] is Map ? RiderContactDto.fromJson(asJson(json['dropoffRider'])) : null,
        carrierName: asStringOrNull(json['carrierName']),
        carrierTrackingCode: asStringOrNull(json['carrierTrackingCode']),
        carrierReceiptUrl: asStringOrNull(json['carrierReceiptUrl']),
        deliveryFee: asDouble(json['deliveryFee']),
        intercityFee: asDouble(json['intercityFee']),
        estimatedDays: asInt(json['estimatedDays']),
        originWarehouseId: asStringOrNull(json['originWarehouseId']),
        destWarehouseId: asStringOrNull(json['destWarehouseId']),
        estimatedDispatchDate: asDay(json['estimatedDispatchDate']),
        estimatedDispatchLabel: asStringOrNull(json['estimatedDispatchLabel']),
        codeAttempts: asInt(json['codeAttempts']),
        assignedAt: asDate(json['assignedAt']),
        pickedUpAt: asDate(json['pickedUpAt']),
        dispatchedAt: asDate(json['dispatchedAt']),
        arrivedAt: asDate(json['arrivedAt']),
        deliveredAt: asDate(json['deliveredAt']),
        failedReason: asStringOrNull(json['failedReason']),
        proofPhotoUrl: asStringOrNull(json['proofPhotoUrl']),
        deliveryFeeRefunded: asBool(json['deliveryFeeRefunded']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String paymentIntentId;
  /// Ej.: `AWAITING_STORE`.
  final DeliveryStatus status;
  /// true si la tienda está en otra zona de reparto (se suma envío + delivery extra) Ej.: `False`.
  final bool isIntercity;
  /// Delivery elegido en el checkout. PRIORITY = tarifa prioritaria (solo local): sale primero para los repartidores. Ej.: `STANDARD`.
  final DeliveryType deliveryType;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment originDepartment;
  /// Ej.: `La Paz`.
  final String originCity;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment destDepartment;
  /// Ej.: `La Paz`.
  final String destCity;
  /// Zona de reparto de origen (define qué repartidores ven el envío). La Paz y El Alto comparten zona. Ej.: `LA_PAZ:la paz el alto`.
  final String originZone;
  /// Zona de reparto de destino. Ej.: `LA_PAZ:la paz el alto`.
  final String destZone;
  /// BuyerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String buyerId;
  /// Zona de entrega (color en la etiqueta) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? dropoffZoneId;
  final DeliveryZoneViewEntity? dropoffZone;
  /// Horario de recepción del comprador (desde) Ej.: `15:00`.
  final String? receptionFrom;
  /// Horario de recepción del comprador (hasta) Ej.: `18:00`.
  final String? receptionTo;
  /// Ej.: `Edificio azul, piso 3`.
  final String? dropoffReference;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-16.510300`.
  final double? dropoffLat;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-68.126700`.
  final double? dropoffLng;
  /// Ej.: `70000000`.
  final String dropoffPhone;
  final String? pickupDeliveryId;
  final String? dropoffDeliveryId;
  /// Repartidor que recoge en la(s) tienda(s)
  final RiderContactDto? pickupRider;
  /// Repartidor que entrega al comprador (en un envío local es el mismo que recoge)
  final RiderContactDto? dropoffRider;
  final String? carrierName;
  final String? carrierTrackingCode;
  /// Foto del comprobante de la encomienda (interciudad)
  final String? carrierReceiptUrl;
  /// Costo de delivery cobrado: tarifa normal o prioritaria según deliveryType (Decimal: llega como string.) Ej.: `15`.
  final double deliveryFee;
  /// Interciudad: envío + delivery extra (Decimal: llega como string.) Ej.: `0`.
  final double intercityFee;
  /// Días estimados del transporte interciudad (0 = local) Ej.: `0`.
  final int estimatedDays;
  /// Estándar: depósito de origen (donde se consolida). null en prioritario
  final String? originWarehouseId;
  /// Interciudad: depósito de la ciudad destino
  final String? destWarehouseId;
  /// Estándar: día en que se recoge en la tienda y sale a reparto
  final DateTime? estimatedDispatchDate;
  /// 19-11: texto listo del back («hoy», «mañana», «el vie 20 nov»)
  final String? estimatedDispatchLabel;
  /// Intentos de PIN usados (máx. 5) Ej.: `0`.
  final int codeAttempts;
  final DateTime? assignedAt;
  final DateTime? pickedUpAt;
  final DateTime? dispatchedAt;
  final DateTime? arrivedAt;
  final DateTime? deliveredAt;
  final String? failedReason;
  /// Foto de la entrega que subió el repartidor
  final String? proofPhotoUrl;
  /// true si en una disputa se le devolvió al comprador el costo del envío. Ej.: `False`.
  final bool deliveryFeeRefunded;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'paymentIntentId': paymentIntentId,
        'status': status.api,
        'isIntercity': isIntercity,
        'deliveryType': deliveryType.api,
        'originDepartment': originDepartment.api,
        'originCity': originCity,
        'destDepartment': destDepartment.api,
        'destCity': destCity,
        'originZone': originZone,
        'destZone': destZone,
        'buyerId': buyerId,
        'dropoffZoneId': dropoffZoneId,
        'dropoffZone': dropoffZone?.toJson(),
        'receptionFrom': receptionFrom,
        'receptionTo': receptionTo,
        'dropoffReference': dropoffReference,
        'dropoffLat': _money(dropoffLat),
        'dropoffLng': _money(dropoffLng),
        'dropoffPhone': dropoffPhone,
        'pickupDeliveryId': pickupDeliveryId,
        'dropoffDeliveryId': dropoffDeliveryId,
        'pickupRider': pickupRider?.toJson(),
        'dropoffRider': dropoffRider?.toJson(),
        'carrierName': carrierName,
        'carrierTrackingCode': carrierTrackingCode,
        'carrierReceiptUrl': carrierReceiptUrl,
        'deliveryFee': _money(deliveryFee),
        'intercityFee': _money(intercityFee),
        'estimatedDays': estimatedDays,
        'originWarehouseId': originWarehouseId,
        'destWarehouseId': destWarehouseId,
        'estimatedDispatchDate': _dateOut(estimatedDispatchDate),
        'estimatedDispatchLabel': estimatedDispatchLabel,
        'codeAttempts': codeAttempts,
        'assignedAt': _dateOut(assignedAt),
        'pickedUpAt': _dateOut(pickedUpAt),
        'dispatchedAt': _dateOut(dispatchedAt),
        'arrivedAt': _dateOut(arrivedAt),
        'deliveredAt': _dateOut(deliveredAt),
        'failedReason': failedReason,
        'proofPhotoUrl': proofPhotoUrl,
        'deliveryFeeRefunded': deliveryFeeRefunded,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class StoreMiniDto {
  const StoreMiniDto({
    required this.id,
    required this.storeName,
    this.logoUrl,
  });

  factory StoreMiniDto.fromJson(Json json) => StoreMiniDto(
        id: asString(json['id']),
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
      );

  /// sellerId. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  final String? logoUrl;

  Json toJson() => {
        'id': id,
        'storeName': storeName,
        'logoUrl': logoUrl,
      };
}

class SupportTicketEntity {
  const SupportTicketEntity({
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
  });

  factory SupportTicketEntity.fromJson(Json json) => SupportTicketEntity(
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
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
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
      };
}

class TwoFactorRequiredDto {
  const TwoFactorRequiredDto({
    required this.message,
    required this.tempToken,
  });

  factory TwoFactorRequiredDto.fromJson(Json json) => TwoFactorRequiredDto(
        message: asString(json['message']),
        tempToken: asString(json['tempToken']),
      );

  /// Ej.: `2FA required`.
  final String message;
  /// Token temporal (5 min). Solo sirve para POST /auth/2fa/verify. Ej.: `eyJhbGciOi...`.
  final String tempToken;

  Json toJson() => {
        'message': message,
        'tempToken': tempToken,
      };
}

class UserNameDto {
  const UserNameDto({
    required this.id,
    required this.displayName,
  });

  factory UserNameDto.fromJson(Json json) => UserNameDto(
        id: asString(json['id']),
        displayName: asString(json['displayName']),
      );

  /// User.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Lucía Quispe`.
  final String displayName;

  Json toJson() => {
        'id': id,
        'displayName': displayName,
      };
}
