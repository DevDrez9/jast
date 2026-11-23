// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Compras: carrito, checkout, órdenes, QR y pagos vencidos.

class AdminIntentBuyerDto {
  const AdminIntentBuyerDto({
    required this.id,
    required this.userId,
    required this.user,
  });

  factory AdminIntentBuyerDto.fromJson(Json json) => AdminIntentBuyerDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        user: asJson(json['user']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  final Json user;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'user': user,
      };
}

class AdminIntentLogDto {
  const AdminIntentLogDto({
    required this.eventType,
    required this.amount,
    this.providerRef,
    required this.createdAt,
  });

  factory AdminIntentLogDto.fromJson(Json json) => AdminIntentLogDto(
        eventType: asString(json['eventType']),
        amount: asDouble(json['amount']),
        providerRef: asStringOrNull(json['providerRef']),
        createdAt: _date(json['createdAt']),
      );

  /// Ej.: `PAYMENT_RECEIVED`.
  final String eventType;
  /// (Decimal: llega como string.) Ej.: `225`.
  final double amount;
  /// Ej.: `BNB-889211`.
  final String? providerRef;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;

  Json toJson() => {
        'eventType': eventType,
        'amount': _money(amount),
        'providerRef': providerRef,
        'createdAt': _dateOut(createdAt),
      };
}

class AdminIntentOrderDto {
  const AdminIntentOrderDto({
    required this.id,
    required this.quantity,
    required this.totalAmount,
    required this.paymentStatus,
    required this.product,
  });

  factory AdminIntentOrderDto.fromJson(Json json) => AdminIntentOrderDto(
        id: asString(json['id']),
        quantity: asInt(json['quantity']),
        totalAmount: asDouble(json['totalAmount']),
        paymentStatus: enumFromApi(PaymentStatus.values, json['paymentStatus'], PaymentStatus.values.first),
        product: asJson(json['product']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `1`.
  final int quantity;
  /// (Decimal: llega como string.) Ej.: `200`.
  final double totalAmount;
  /// Ej.: `REFUNDED`.
  final PaymentStatus paymentStatus;
  /// Producto con su stock ACTUAL
  final Json product;

  Json toJson() => {
        'id': id,
        'quantity': quantity,
        'totalAmount': _money(totalAmount),
        'paymentStatus': paymentStatus.api,
        'product': product,
      };
}

class AdminIntentSellerDto {
  const AdminIntentSellerDto({
    required this.id,
    required this.userId,
    required this.storeName,
  });

  factory AdminIntentSellerDto.fromJson(Json json) => AdminIntentSellerDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        storeName: asString(json['storeName']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'storeName': storeName,
      };
}

class AdminPaymentIntentDetailDto {
  const AdminPaymentIntentDetailDto({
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
    this.providerRef,
    this.buyer,
    this.seller,
    required this.orders,
    this.featuredPlacement,
    required this.paymentLogs,
    required this.reports,
    required this.canRecover,
    required this.recoveryHours,
  });

  factory AdminPaymentIntentDetailDto.fromJson(Json json) => AdminPaymentIntentDetailDto(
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
        providerRef: asStringOrNull(json['providerRef']),
        buyer: json['buyer'] is Map ? AdminIntentBuyerDto.fromJson(asJson(json['buyer'])) : null,
        seller: json['seller'] is Map ? AdminIntentSellerDto.fromJson(asJson(json['seller'])) : null,
        orders: [for (final e in asJsonList(json['orders'])) AdminIntentOrderDto.fromJson(e)],
        featuredPlacement: json['featuredPlacement'] is Map ? IntentFeaturedDto.fromJson(asJson(json['featuredPlacement'])) : null,
        paymentLogs: [for (final e in asJsonList(json['paymentLogs'])) AdminIntentLogDto.fromJson(e)],
        reports: [for (final e in asJsonList(json['reports'])) SupportTicketEntity.fromJson(e)],
        canRecover: asBool(json['canRecover']),
        recoveryHours: asInt(json['recoveryHours']),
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
  /// Ej.: `BNB-889211`.
  final String? providerRef;
  final AdminIntentBuyerDto? buyer;
  final AdminIntentSellerDto? seller;
  final List<AdminIntentOrderDto> orders;
  final IntentFeaturedDto? featuredPlacement;
  final List<AdminIntentLogDto> paymentLogs;
  /// Reportes de pago (tickets PAYMENT) del usuario sobre este QR
  final List<SupportTicketEntity> reports;
  /// Si un pago verificado ahora recuperaría la compra. Ej.: `True`.
  final bool canRecover;
  /// Ej.: `48`.
  final int recoveryHours;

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
        'providerRef': providerRef,
        'buyer': buyer?.toJson(),
        'seller': seller?.toJson(),
        'orders': [for (final e in orders) e.toJson()],
        'featuredPlacement': featuredPlacement?.toJson(),
        'paymentLogs': [for (final e in paymentLogs) e.toJson()],
        'reports': [for (final e in reports) e.toJson()],
        'canRecover': canRecover,
        'recoveryHours': recoveryHours,
      };
}

class CartDetailDto {
  const CartDetailDto({
    required this.id,
    required this.buyerId,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CartDetailDto.fromJson(Json json) => CartDetailDto(
        id: asString(json['id']),
        buyerId: asString(json['buyerId']),
        items: [for (final e in asJsonList(json['items'])) CartItemDetailDto.fromJson(e)],
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// BuyerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String buyerId;
  final List<CartItemDetailDto> items;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'buyerId': buyerId,
        'items': [for (final e in items) e.toJson()],
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class CartItemDetailDto {
  const CartItemDetailDto({
    required this.id,
    required this.cartId,
    required this.productId,
    required this.quantity,
    this.size,
    required this.createdAt,
    required this.updatedAt,
    required this.product,
  });

  factory CartItemDetailDto.fromJson(Json json) => CartItemDetailDto(
        id: asString(json['id']),
        cartId: asString(json['cartId']),
        productId: asString(json['productId']),
        quantity: asInt(json['quantity']),
        size: asStringOrNull(json['size']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        product: CartProductDto.fromJson(asJson(json['product'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String cartId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String productId;
  /// Ej.: `1`.
  final int quantity;
  /// Talla elegida; null si el producto no tiene tallas. Ej.: `M`.
  final String? size;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final CartProductDto product;

  Json toJson() => {
        'id': id,
        'cartId': cartId,
        'productId': productId,
        'quantity': quantity,
        'size': size,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'product': product.toJson(),
      };
}

class CartItemEntity {
  const CartItemEntity({
    required this.id,
    required this.cartId,
    required this.productId,
    required this.quantity,
    this.size,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CartItemEntity.fromJson(Json json) => CartItemEntity(
        id: asString(json['id']),
        cartId: asString(json['cartId']),
        productId: asString(json['productId']),
        quantity: asInt(json['quantity']),
        size: asStringOrNull(json['size']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String cartId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String productId;
  /// Ej.: `1`.
  final int quantity;
  /// Talla elegida; null si el producto no tiene tallas. Ej.: `M`.
  final String? size;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'cartId': cartId,
        'productId': productId,
        'quantity': quantity,
        'size': size,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class CartProductDto {
  const CartProductDto({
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

  factory CartProductDto.fromJson(Json json) => CartProductDto(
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
        seller: SellerWithPlanDto.fromJson(asJson(json['seller'])),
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
  final SellerWithPlanDto seller;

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

class CheckoutQuoteResponseDto {
  const CheckoutQuoteResponseDto({
    required this.currency,
    this.fulfillmentMode = 'PLATFORM_DELIVERY',
    this.stores = const [],
    required this.deliveryType,
    this.deliveryError,
    required this.deliveryOptions,
    required this.itemsAmount,
    required this.deliveryAmount,
    required this.serviceFeeAmount,
    required this.serviceFeePerProduct,
    required this.totalAmount,
    this.dropoffZone,
    this.reception,
    required this.shipments,
    required this.items,
    required this.errors,
    required this.canCheckout,
  });

  factory CheckoutQuoteResponseDto.fromJson(Json json) => CheckoutQuoteResponseDto(
        currency: asString(json['currency']),
        fulfillmentMode: asStringOrNull(json['fulfillmentMode']) ?? 'PLATFORM_DELIVERY',
        stores: [for (final store in asJsonList(json['stores'])) CheckoutStoreDto.fromJson(store)],
        deliveryType: enumFromApiOrNull(DeliveryType.values, json['deliveryType']),
        deliveryError: asStringOrNull(json['deliveryError']),
        deliveryOptions: [for (final e in asJsonList(json['deliveryOptions'])) DeliveryOptionDto.fromJson(e)],
        itemsAmount: asDouble(json['itemsAmount']),
        deliveryAmount: asDouble(json['deliveryAmount']),
        serviceFeeAmount: asDouble(json['serviceFeeAmount']),
        serviceFeePerProduct: asDouble(json['serviceFeePerProduct']),
        totalAmount: asDouble(json['totalAmount']),
        dropoffZone: json['dropoffZone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['dropoffZone'])) : null,
        reception: json['reception'] is Map ? ReceptionWindowDto.fromJson(asJson(json['reception'])) : null,
        shipments: [for (final e in asJsonList(json['shipments'])) QuoteShipmentDto.fromJson(e)],
        items: [for (final e in asJsonList(json['items'])) QuoteItemDto.fromJson(e)],
        errors: [for (final e in asJsonList(json['errors'])) QuoteErrorDto.fromJson(e)],
        canCheckout: asBool(json['canCheckout']),
      );

  /// Ej.: `BOB`.
  final String currency;
  /// Tipo de delivery con el que salen los montos (STANDARD si el PRIORITY pedido no está disponible) Ej.: `STANDARD`.
  final DeliveryType? deliveryType;
  final String fulfillmentMode;
  final List<CheckoutStoreDto> stores;
  /// Si se pidió PRIORITY y no aplica, el motivo (y canCheckout=false)
  final String? deliveryError;
  /// Siempre [STANDARD, PRIORITY] con su total, para el selector del front
  final List<DeliveryOptionDto> deliveryOptions;
  /// Suma de los productos cotizables (Decimal: llega como string.) Ej.: `200`.
  final double itemsAmount;
  /// Suma de los envíos (Decimal: llega como string.) Ej.: `50`.
  final double deliveryAmount;
  /// Tarifa de servicio: 1 Bs por producto distinto (la cantidad y la talla no suman) (Decimal: llega como string.) Ej.: `2`.
  final double serviceFeeAmount;
  /// Bs por producto (SERVICE_FEE_PER_PRODUCT) Ej.: `1`.
  final double serviceFeePerProduct;
  /// Lo que costaría el QR si se paga ahora (productos + envío + tarifa) (Decimal: llega como string.) Ej.: `252`.
  final double totalAmount;
  /// Zona de la dirección de entrega
  final DeliveryZoneViewEntity? dropoffZone;
  /// Horario de recepción usado (el del checkout o el de la dirección; null = cualquier hora del reparto)
  final ReceptionWindowDto? reception;
  /// Un envío por zona de reparto de origen
  final List<QuoteShipmentDto> shipments;
  /// Productos que sí se pueden comprar
  final List<QuoteItemDto> items;
  /// Productos que hoy no se pueden comprar y por qué
  final List<QuoteErrorDto> errors;
  /// true si no hay errores y hay al menos un producto: el checkout debería pasar. Ej.: `True`.
  final bool canCheckout;

  Json toJson() => {
        'currency': currency,
        'deliveryType': deliveryType?.api,
        'fulfillmentMode': fulfillmentMode,
        'stores': [for (final store in stores) store.toJson()],
        'deliveryError': deliveryError,
        'deliveryOptions': [for (final e in deliveryOptions) e.toJson()],
        'itemsAmount': _money(itemsAmount),
        'deliveryAmount': _money(deliveryAmount),
        'serviceFeeAmount': _money(serviceFeeAmount),
        'serviceFeePerProduct': serviceFeePerProduct,
        'totalAmount': _money(totalAmount),
        'dropoffZone': dropoffZone?.toJson(),
        'reception': reception?.toJson(),
        'shipments': [for (final e in shipments) e.toJson()],
        'items': [for (final e in items) e.toJson()],
        'errors': [for (final e in errors) e.toJson()],
        'canCheckout': canCheckout,
      };
}

class CheckoutResponseDto {
  const CheckoutResponseDto({
    required this.paymentIntent,
    this.fulfillmentMode = 'PLATFORM_DELIVERY',
    required this.qrData,
    required this.shipments,
    required this.orders,
    required this.message,
  });

  factory CheckoutResponseDto.fromJson(Json json) => CheckoutResponseDto(
        fulfillmentMode: asStringOrNull(json['fulfillmentMode']) ?? 'PLATFORM_DELIVERY',
        paymentIntent: PaymentIntentEntity.fromJson(asJson(json['paymentIntent'])),
        qrData: QrDataDto.fromJson(asJson(json['qrData'])),
        shipments: [for (final e in asJsonList(json['shipments'])) ShipmentEntity.fromJson(e)],
        orders: [for (final e in asJsonList(json['orders'])) OrderTicketEntity.fromJson(e)],
        message: asString(json['message']),
      );

  /// Un solo QR para todo el checkout (productos + envíos)
  final PaymentIntentEntity paymentIntent;
  final String fulfillmentMode;
  final QrDataDto qrData;
  /// Un envío por zona de reparto de origen de las tiendas
  final List<ShipmentEntity> shipments;
  /// Una orden por producto
  final List<OrderTicketEntity> orders;
  /// Ej.: `Checkout exitoso`.
  final String message;

  Json toJson() => {
        'paymentIntent': paymentIntent.toJson(),
        'fulfillmentMode': fulfillmentMode,
        'qrData': qrData.toJson(),
        'shipments': [for (final e in shipments) e.toJson()],
        'orders': [for (final e in orders) e.toJson()],
        'message': message,
      };
}

class DeliveryCodeDto {
  const DeliveryCodeDto({
    required this.shipmentId,
    required this.code,
    required this.status,
  });

  factory DeliveryCodeDto.fromJson(Json json) => DeliveryCodeDto(
        shipmentId: asString(json['shipmentId']),
        code: asString(json['code']),
        status: enumFromApi(DeliveryStatus.values, json['status'], DeliveryStatus.values.first),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String shipmentId;
  /// PIN de 6 dígitos para dictar al repartidor. Ej.: `482913`.
  final String code;
  /// Ej.: `IN_TRANSIT`.
  final DeliveryStatus status;

  Json toJson() => {
        'shipmentId': shipmentId,
        'code': code,
        'status': status.api,
      };
}

class DeliveryOptionDto {
  const DeliveryOptionDto({
    required this.type,
    required this.available,
    this.reason,
    this.deliveryAmount,
    this.totalAmount,
  });

  factory DeliveryOptionDto.fromJson(Json json) => DeliveryOptionDto(
        type: enumFromApi(DeliveryType.values, json['type'], DeliveryType.values.first),
        available: asBool(json['available']),
        reason: asStringOrNull(json['reason']),
        deliveryAmount: _dblN(json['deliveryAmount']),
        totalAmount: _dblN(json['totalAmount']),
      );

  /// Ej.: `PRIORITY`.
  final DeliveryType type;
  /// Ej.: `True`.
  final bool available;
  /// Por qué no está disponible: "El delivery prioritario solo está disponible para envíos dentro de la misma ciudad" o "…no está disponible en esta ciudad"
  final String? reason;
  /// Suma de envíos con esta opción (null si no está disponible) (Decimal: llega como string.) Ej.: `25`.
  final double? deliveryAmount;
  /// Total del QR con esta opción (null si no está disponible) (Decimal: llega como string.) Ej.: `225`.
  final double? totalAmount;

  Json toJson() => {
        'type': type.api,
        'available': available,
        'reason': reason,
        'deliveryAmount': _money(deliveryAmount),
        'totalAmount': _money(totalAmount),
      };
}

class DisputeResponseDto {
  const DisputeResponseDto({
    required this.orderId,
    required this.status,
    required this.ticketId,
  });

  factory DisputeResponseDto.fromJson(Json json) => DisputeResponseDto(
        orderId: asString(json['orderId']),
        status: enumFromApi(PaymentStatus.values, json['status'], PaymentStatus.values.first),
        ticketId: asString(json['ticketId']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String orderId;
  /// Ej.: `DISPUTED`.
  final PaymentStatus status;
  /// Id del SupportTicket creado. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String ticketId;

  Json toJson() => {
        'orderId': orderId,
        'status': status.api,
        'ticketId': ticketId,
      };
}

class ExpiredIntentDto {
  const ExpiredIntentDto({
    required this.id,
    required this.purpose,
    required this.status,
    required this.totalAmount,
    required this.qrExpiresAt,
    required this.createdAt,
    required this.orders,
  });

  factory ExpiredIntentDto.fromJson(Json json) => ExpiredIntentDto(
        id: asString(json['id']),
        purpose: enumFromApi(PaymentPurpose.values, json['purpose'], PaymentPurpose.values.first),
        status: enumFromApi(IntentStatus.values, json['status'], IntentStatus.values.first),
        totalAmount: asDouble(json['totalAmount']),
        qrExpiresAt: _date(json['qrExpiresAt']),
        createdAt: _date(json['createdAt']),
        orders: [for (final e in asJsonList(json['orders'])) ExpiredOrderDto.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `CHECKOUT`.
  final PaymentPurpose purpose;
  /// Ej.: `EXPIRED`.
  final IntentStatus status;
  /// (Decimal: llega como string.) Ej.: `225`.
  final double totalAmount;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime qrExpiresAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  final List<ExpiredOrderDto> orders;

  Json toJson() => {
        'id': id,
        'purpose': purpose.api,
        'status': status.api,
        'totalAmount': _money(totalAmount),
        'qrExpiresAt': _dateOut(qrExpiresAt),
        'createdAt': _dateOut(createdAt),
        'orders': [for (final e in orders) e.toJson()],
      };
}

class ExpiredOrderDto {
  const ExpiredOrderDto({
    required this.id,
    required this.quantity,
    required this.product,
  });

  factory ExpiredOrderDto.fromJson(Json json) => ExpiredOrderDto(
        id: asString(json['id']),
        quantity: asInt(json['quantity']),
        product: IntentOrderProductDto.fromJson(asJson(json['product'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `1`.
  final int quantity;
  final IntentOrderProductDto product;

  Json toJson() => {
        'id': id,
        'quantity': quantity,
        'product': product.toJson(),
      };
}

class IntentFeaturedDto {
  const IntentFeaturedDto({
    required this.id,
    required this.target,
    required this.status,
    required this.days,
    required this.startsAt,
    required this.endsAt,
  });

  factory IntentFeaturedDto.fromJson(Json json) => IntentFeaturedDto(
        id: asString(json['id']),
        target: enumFromApi(FeaturedTarget.values, json['target'], FeaturedTarget.values.first),
        status: enumFromApi(PlacementStatus.values, json['status'], PlacementStatus.values.first),
        days: asInt(json['days']),
        startsAt: _date(json['startsAt']),
        endsAt: _date(json['endsAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `STORE`.
  final FeaturedTarget target;
  /// Ej.: `SCHEDULED`.
  final PlacementStatus status;
  /// Ej.: `7`.
  final int days;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime startsAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime endsAt;

  Json toJson() => {
        'id': id,
        'target': target.api,
        'status': status.api,
        'days': days,
        'startsAt': _dateOut(startsAt),
        'endsAt': _dateOut(endsAt),
      };
}

class IntentOrderDto {
  const IntentOrderDto({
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
    required this.product,
  });

  factory IntentOrderDto.fromJson(Json json) => IntentOrderDto(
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
        product: IntentOrderProductDto.fromJson(asJson(json['product'])),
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
  final IntentOrderProductDto product;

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
        'product': product.toJson(),
      };
}

class IntentOrderProductDto {
  const IntentOrderProductDto({
    required this.id,
    required this.title,
    required this.imageUrls,
    required this.price,
    required this.seller,
  });

  factory IntentOrderProductDto.fromJson(Json json) => IntentOrderProductDto(
        id: asString(json['id']),
        title: asString(json['title']),
        imageUrls: asStringList(json['imageUrls']),
        price: asDouble(json['price']),
        seller: StoreMiniDto.fromJson(asJson(json['seller'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Polera oversize`.
  final String title;
  final List<String> imageUrls;
  /// (Decimal: llega como string.) Ej.: `100`.
  final double price;
  final StoreMiniDto seller;

  Json toJson() => {
        'id': id,
        'title': title,
        'imageUrls': imageUrls,
        'price': _money(price),
        'seller': seller.toJson(),
      };
}

class IntentSummaryDto {
  const IntentSummaryDto({
    required this.id,
    required this.status,
    required this.itemsAmount,
    required this.deliveryAmount,
    required this.totalAmount,
    required this.qrExpiresAt,
    this.paidAt,
    required this.createdAt,
  });

  factory IntentSummaryDto.fromJson(Json json) => IntentSummaryDto(
        id: asString(json['id']),
        status: enumFromApi(IntentStatus.values, json['status'], IntentStatus.values.first),
        itemsAmount: asDouble(json['itemsAmount']),
        deliveryAmount: asDouble(json['deliveryAmount']),
        totalAmount: asDouble(json['totalAmount']),
        qrExpiresAt: _date(json['qrExpiresAt']),
        paidAt: asDate(json['paidAt']),
        createdAt: _date(json['createdAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `PAID`.
  final IntentStatus status;
  /// (Decimal: llega como string.) Ej.: `200`.
  final double itemsAmount;
  /// (Decimal: llega como string.) Ej.: `25`.
  final double deliveryAmount;
  /// (Decimal: llega como string.) Ej.: `225`.
  final double totalAmount;
  /// Ej.: `2026-09-30T14:15:00.000Z`.
  final DateTime qrExpiresAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime? paidAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;

  Json toJson() => {
        'id': id,
        'status': status.api,
        'itemsAmount': _money(itemsAmount),
        'deliveryAmount': _money(deliveryAmount),
        'totalAmount': _money(totalAmount),
        'qrExpiresAt': _dateOut(qrExpiresAt),
        'paidAt': _dateOut(paidAt),
        'createdAt': _dateOut(createdAt),
      };
}

class LastExpiredIntentDto {
  const LastExpiredIntentDto({
    this.intent,
    required this.canReport,
    this.reason,
  });

  factory LastExpiredIntentDto.fromJson(Json json) => LastExpiredIntentDto(
        intent: json['intent'] is Map ? ExpiredIntentDto.fromJson(asJson(json['intent'])) : null,
        canReport: asBool(json['canReport']),
        reason: asStringOrNull(json['reason']),
      );

  final ExpiredIntentDto? intent;
  /// Ej.: `True`.
  final bool canReport;
  /// Por qué no se puede reportar (null si se puede)
  final String? reason;

  Json toJson() => {
        'intent': intent?.toJson(),
        'canReport': canReport,
        'reason': reason,
      };
}

class MarkReadyResponseDto {
  const MarkReadyResponseDto({
    required this.message,
    required this.order,
    required this.shipmentReadyForPickup,
  });

  factory MarkReadyResponseDto.fromJson(Json json) => MarkReadyResponseDto(
        message: asString(json['message']),
        order: OrderTicketEntity.fromJson(asJson(json['order'])),
        shipmentReadyForPickup: asBool(json['shipmentReadyForPickup']),
      );

  /// Ej.: `Orden lista. El envío ya está disponible para los repartidores.`.
  final String message;
  /// La orden actualizada (READY_FOR_PICKUP, readyAt, readyById)
  final OrderTicketEntity order;
  /// true si con esta orden el envío completo quedó listo y entró al pool de repartidores. Ej.: `True`.
  final bool shipmentReadyForPickup;

  Json toJson() => {
        'message': message,
        'order': order.toJson(),
        'shipmentReadyForPickup': shipmentReadyForPickup,
      };
}

class OrderDetailDto {
  const OrderDetailDto({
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
    required this.product,
    required this.buyer,
    required this.shipment,
    required this.paymentIntent,
    this.readyBy,
  });

  factory OrderDetailDto.fromJson(Json json) => OrderDetailDto(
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
        product: OrderProductDto.fromJson(asJson(json['product'])),
        buyer: OrderBuyerDto.fromJson(asJson(json['buyer'])),
        shipment: json['shipment'] is Map ? ShipmentEntity.fromJson(asJson(json['shipment'])) : null,
        paymentIntent: PaymentIntentEntity.fromJson(asJson(json['paymentIntent'])),
        readyBy: json['readyBy'] is Map ? UserNameDto.fromJson(asJson(json['readyBy'])) : null,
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
  final OrderProductDto product;
  final OrderBuyerDto buyer;
  /// Con pickupRider / dropoffRider ({ id, displayName, phone, vehicleType, licensePlate })
  final ShipmentEntity? shipment;
  /// qrCodeUrl solo para el comprador
  final PaymentIntentEntity paymentIntent;
  /// Quién marcó la orden lista
  final UserNameDto? readyBy;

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
        'product': product.toJson(),
        'buyer': buyer.toJson(),
        'shipment': shipment?.toJson(),
        'paymentIntent': paymentIntent.toJson(),
        'readyBy': readyBy?.toJson(),
      };
}

class OrderWithQrDto {
  const OrderWithQrDto({
    required this.paymentIntent,
    this.fulfillmentMode = 'PLATFORM_DELIVERY',
    required this.qrData,
    required this.shipments,
    required this.orders,
  });

  factory OrderWithQrDto.fromSaleOfferJson(Json json) {
    if (json['orders'] is List) return OrderWithQrDto.fromJson(json);
    final intent = asJson(json['paymentIntent']);
    return OrderWithQrDto.fromJson({
      ...json,
      'fulfillmentMode': 'COORDINATED',
      'orders': [
        if (json['order'] is Map)
          {'fulfillmentMode': 'COORDINATED', ...asJson(json['order'])},
      ],
      'qrData': json['qrData'] ?? {
        'qrImageBase64': intent['qrCodeUrl'],
        'expirationDate': intent['qrExpiresAt'],
      },
    });
  }

  factory OrderWithQrDto.fromJson(Json json) => OrderWithQrDto(
        fulfillmentMode: asStringOrNull(json['fulfillmentMode']) ?? 'PLATFORM_DELIVERY',
        paymentIntent: PaymentIntentEntity.fromJson(asJson(json['paymentIntent'])),
        qrData: QrDataDto.fromJson(asJson(json['qrData'])),
        shipments: [for (final e in asJsonList(json['shipments'])) ShipmentEntity.fromJson(e)],
        orders: [for (final e in asJsonList(json['orders'])) OrderTicketEntity.fromJson(e)],
      );

  /// Un solo QR para todo el checkout (productos + envíos)
  final PaymentIntentEntity paymentIntent;
  final String fulfillmentMode;
  final QrDataDto qrData;
  /// Un envío por zona de reparto de origen de las tiendas
  final List<ShipmentEntity> shipments;
  /// Una orden por producto
  final List<OrderTicketEntity> orders;

  Json toJson() => {
        'paymentIntent': paymentIntent.toJson(),
        'fulfillmentMode': fulfillmentMode,
        'qrData': qrData.toJson(),
        'shipments': [for (final e in shipments) e.toJson()],
        'orders': [for (final e in orders) e.toJson()],
      };
}

class PaymentIntentDetailDto {
  const PaymentIntentDetailDto({
    required this.paymentIntent,
    this.qrData,
    required this.shipments,
    required this.orders,
    this.featuredPlacement,
  });

  factory PaymentIntentDetailDto.fromJson(Json json) => PaymentIntentDetailDto(
        paymentIntent: PaymentIntentEntity.fromJson(asJson(json['paymentIntent'])),
        qrData: json['qrData'] is Map ? QrDataDto.fromJson(asJson(json['qrData'])) : null,
        shipments: [for (final e in asJsonList(json['shipments'])) ShipmentEntity.fromJson(e)],
        orders: [for (final e in asJsonList(json['orders'])) IntentOrderDto.fromJson(e)],
        featuredPlacement: json['featuredPlacement'] is Map ? IntentFeaturedDto.fromJson(asJson(json['featuredPlacement'])) : null,
      );

  /// qrCodeUrl solo mientras se puede pagar
  final PaymentIntentEntity paymentIntent;
  /// Mismo formato que en el checkout; null si el QR ya no se puede pagar
  final QrDataDto? qrData;
  /// Envíos del checkout con sus repartidores
  final List<ShipmentEntity> shipments;
  /// Órdenes del checkout (una por producto y talla) con su tienda
  final List<IntentOrderDto> orders;
  /// Solo en pagos de destacados
  final IntentFeaturedDto? featuredPlacement;

  Json toJson() => {
        'paymentIntent': paymentIntent.toJson(),
        'qrData': qrData?.toJson(),
        'shipments': [for (final e in shipments) e.toJson()],
        'orders': [for (final e in orders) e.toJson()],
        'featuredPlacement': featuredPlacement?.toJson(),
      };
}

class PurchaseListItemDto {
  const PurchaseListItemDto({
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
    required this.product,
    required this.shipment,
    required this.paymentIntent,
    this.review,
  });

  factory PurchaseListItemDto.fromJson(Json json) => PurchaseListItemDto(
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
        product: PurchaseProductDto.fromJson(asJson(json['product'])),
        shipment: json['shipment'] is Map ? ShipmentEntity.fromJson(asJson(json['shipment'])) : null,
        paymentIntent: IntentSummaryDto.fromJson(asJson(json['paymentIntent'])),
        review: json['review'] is Map ? ReviewMiniDto.fromJson(asJson(json['review'])) : null,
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
  final PurchaseProductDto product;
  /// Con pickupRider / dropoffRider
  final ShipmentEntity? shipment;
  /// Resumen del QR del checkout (para agrupar por compra)
  final IntentSummaryDto paymentIntent;
  /// Mi reseña de esta orden, si ya la dejé
  final ReviewMiniDto? review;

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
        'product': product.toJson(),
        'shipment': shipment?.toJson(),
        'paymentIntent': paymentIntent.toJson(),
        'review': review?.toJson(),
      };
}

class PurchaseListResponseDto {
  const PurchaseListResponseDto({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory PurchaseListResponseDto.fromJson(Json json) => PurchaseListResponseDto(
        data: [for (final e in asJsonList(json['data'])) PurchaseListItemDto.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<PurchaseListItemDto> data;
  /// Ej.: `42`.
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

class PurchaseProductDto {
  const PurchaseProductDto({
    required this.title,
    required this.imageUrls,
    required this.price,
    required this.id,
    required this.seller,
  });

  factory PurchaseProductDto.fromJson(Json json) => PurchaseProductDto(
        title: asString(json['title']),
        imageUrls: asStringList(json['imageUrls']),
        price: asDouble(json['price']),
        id: asString(json['id']),
        seller: StoreMiniDto.fromJson(asJson(json['seller'])),
      );

  /// Ej.: `Samsung Galaxy S23`.
  final String title;
  final List<String> imageUrls;
  /// (Decimal: llega como string.) Ej.: `5500.5`.
  final double price;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Tienda que vende el producto
  final StoreMiniDto seller;

  Json toJson() => {
        'title': title,
        'imageUrls': imageUrls,
        'price': _money(price),
        'id': id,
        'seller': seller.toJson(),
      };
}

class QuoteErrorDto {
  const QuoteErrorDto({
    required this.productId,
    this.size,
    required this.message,
  });

  factory QuoteErrorDto.fromJson(Json json) => QuoteErrorDto(
        productId: asString(json['productId']),
        size: asStringOrNull(json['size']),
        message: asString(json['message']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String productId;
  final String? size;
  /// Ej.: `La tienda Tienda Don Pepe aún no configuró su ubicación de recojo (zona y pin en el mapa)`.
  final String message;

  Json toJson() => {
        'productId': productId,
        'size': size,
        'message': message,
      };
}

class QuoteItemDto {
  const QuoteItemDto({
    required this.productId,
    required this.sellerId,
    required this.storeName,
    required this.title,
    this.imageUrl,
    this.size,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    required this.serviceFee,
    this.offerId,
  });

  factory QuoteItemDto.fromJson(Json json) => QuoteItemDto(
        productId: asString(json['productId']),
        sellerId: asString(json['sellerId']),
        storeName: asString(json['storeName']),
        title: asString(json['title']),
        imageUrl: asStringOrNull(json['imageUrl']),
        size: asStringOrNull(json['size']),
        quantity: asInt(json['quantity']),
        unitPrice: asDouble(json['unitPrice']),
        lineTotal: asDouble(json['lineTotal']),
        serviceFee: asDouble(json['serviceFee']),
        offerId: asStringOrNull(json['offerId']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String productId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  /// Ej.: `Polera oversize`.
  final String title;
  /// Ej.: `http://localhost:3003/uploads/products/a.webp`.
  final String? imageUrl;
  /// Ej.: `M`.
  final String? size;
  /// Ej.: `2`.
  final int quantity;
  /// Precio unitario con la oferta vigente (Decimal: llega como string.) Ej.: `100`.
  final double unitPrice;
  /// (Decimal: llega como string.) Ej.: `200`.
  final double lineTotal;
  /// Tarifa de servicio de esta línea (1 en la primera línea de cada producto, 0 en las demás) (Decimal: llega como string.) Ej.: `1`.
  final double serviceFee;
  final String? offerId;

  Json toJson() => {
        'productId': productId,
        'sellerId': sellerId,
        'storeName': storeName,
        'title': title,
        'imageUrl': imageUrl,
        'size': size,
        'quantity': quantity,
        'unitPrice': _money(unitPrice),
        'lineTotal': _money(lineTotal),
        'serviceFee': _money(serviceFee),
        'offerId': offerId,
      };
}

class QuoteShipmentDto {
  const QuoteShipmentDto({
    required this.deliveryType,
    required this.originDepartment,
    required this.originCity,
    required this.originZone,
    required this.destDepartment,
    required this.destCity,
    required this.isIntercity,
    required this.deliveryFee,
    required this.intercityFee,
    required this.totalFee,
    required this.estimatedDays,
    this.estimatedDispatchDate,
    this.estimatedDeliveryDate,
    this.deliveryWindow,
    this.estimatedTravelMinutes,
    this.warehouseId,
    required this.sellerIds,
    required this.productIds,
  });

  factory QuoteShipmentDto.fromJson(Json json) => QuoteShipmentDto(
        deliveryType: enumFromApi(DeliveryType.values, json['deliveryType'], DeliveryType.values.first),
        originDepartment: enumFromApi(BolivianDepartment.values, json['originDepartment'], BolivianDepartment.values.first),
        originCity: asString(json['originCity']),
        originZone: asString(json['originZone']),
        destDepartment: enumFromApi(BolivianDepartment.values, json['destDepartment'], BolivianDepartment.values.first),
        destCity: asString(json['destCity']),
        isIntercity: asBool(json['isIntercity']),
        deliveryFee: asDouble(json['deliveryFee']),
        intercityFee: asDouble(json['intercityFee']),
        totalFee: asDouble(json['totalFee']),
        estimatedDays: asInt(json['estimatedDays']),
        estimatedDispatchDate: asStringOrNull(json['estimatedDispatchDate']),
        estimatedDeliveryDate: asStringOrNull(json['estimatedDeliveryDate']),
        deliveryWindow: json['deliveryWindow'] is Map ? ReceptionWindowDto.fromJson(asJson(json['deliveryWindow'])) : null,
        estimatedTravelMinutes: _intN(json['estimatedTravelMinutes']),
        warehouseId: asStringOrNull(json['warehouseId']),
        sellerIds: asStringList(json['sellerIds']),
        productIds: asStringList(json['productIds']),
      );

  /// Tipo de delivery con el que se cotizó este envío. Ej.: `STANDARD`.
  final DeliveryType deliveryType;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment originDepartment;
  /// Ej.: `La Paz`.
  final String originCity;
  /// Ej.: `LA_PAZ:la paz el alto`.
  final String originZone;
  /// Ej.: `SANTA_CRUZ`.
  final BolivianDepartment destDepartment;
  /// Ej.: `Santa Cruz de la Sierra`.
  final String destCity;
  /// Ej.: `True`.
  final bool isIntercity;
  /// Delivery (recojo + entrega local): tarifa normal o prioritaria (Decimal: llega como string.) Ej.: `15`.
  final double deliveryFee;
  /// Interciudad: envío + delivery extra en destino (0 si es local) (Decimal: llega como string.) Ej.: `35`.
  final double intercityFee;
  /// deliveryFee + intercityFee (Decimal: llega como string.) Ej.: `50`.
  final double totalFee;
  /// Días estimados del transporte interciudad (0 = local) Ej.: `2`.
  final int estimatedDays;
  /// Estándar: día del recojo (mañana, corte 13:00). null en prioritario (sale apenas la tienda lo deja listo) Ej.: `2026-10-15`.
  final String? estimatedDispatchDate;
  /// Estándar: día de entrega (mismo día en local; tras el viaje en interciudad) Ej.: `2026-10-15`.
  final String? estimatedDeliveryDate;
  /// Franja de entrega: reparto de la tarde ∩ horario del comprador
  final ReceptionWindowDto? deliveryWindow;
  /// Minutos estimados del último tramo (depósito o tienda → comprador) Ej.: `18`.
  final int? estimatedTravelMinutes;
  /// Depósito de origen (estándar) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? warehouseId;
  /// Tiendas (sellerId) que salen en este envío
  final List<String> sellerIds;
  final List<String> productIds;

  Json toJson() => {
        'deliveryType': deliveryType.api,
        'originDepartment': originDepartment.api,
        'originCity': originCity,
        'originZone': originZone,
        'destDepartment': destDepartment.api,
        'destCity': destCity,
        'isIntercity': isIntercity,
        'deliveryFee': _money(deliveryFee),
        'intercityFee': _money(intercityFee),
        'totalFee': _money(totalFee),
        'estimatedDays': estimatedDays,
        'estimatedDispatchDate': estimatedDispatchDate,
        'estimatedDeliveryDate': estimatedDeliveryDate,
        'deliveryWindow': deliveryWindow?.toJson(),
        'estimatedTravelMinutes': estimatedTravelMinutes,
        'warehouseId': warehouseId,
        'sellerIds': sellerIds,
        'productIds': productIds,
      };
}

class ReceptionWindowDto {
  const ReceptionWindowDto({
    required this.from,
    required this.to,
  });

  factory ReceptionWindowDto.fromJson(Json json) => ReceptionWindowDto(
        from: asString(json['from']),
        to: asString(json['to']),
      );

  /// HH:mm, hora de Bolivia. Ej.: `15:00`.
  final String from;
  /// Ej.: `18:00`.
  final String to;

  Json toJson() => {
        'from': from,
        'to': to,
      };
}

class RejectReportResponseDto {
  const RejectReportResponseDto({
    required this.message,
    required this.paymentIntentId,
    required this.closedTickets,
  });

  factory RejectReportResponseDto.fromJson(Json json) => RejectReportResponseDto(
        message: asString(json['message']),
        paymentIntentId: asString(json['paymentIntentId']),
        closedTickets: asInt(json['closedTickets']),
      );

  /// Ej.: `Reporte rechazado`.
  final String message;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String paymentIntentId;
  /// Ej.: `1`.
  final int closedTickets;

  Json toJson() => {
        'message': message,
        'paymentIntentId': paymentIntentId,
        'closedTickets': closedTickets,
      };
}

class ReportPaymentResponseDto {
  const ReportPaymentResponseDto({
    required this.ticketId,
    required this.paymentIntentId,
    required this.status,
  });

  factory ReportPaymentResponseDto.fromJson(Json json) => ReportPaymentResponseDto(
        ticketId: asString(json['ticketId']),
        paymentIntentId: asString(json['paymentIntentId']),
        status: enumFromApi(SupportTicketStatus.values, json['status'], SupportTicketStatus.values.first),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String ticketId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String paymentIntentId;
  /// Ej.: `OPEN`.
  final SupportTicketStatus status;

  Json toJson() => {
        'ticketId': ticketId,
        'paymentIntentId': paymentIntentId,
        'status': status.api,
      };
}

class ReviewMiniDto {
  const ReviewMiniDto({
    required this.id,
    required this.rating,
  });

  factory ReviewMiniDto.fromJson(Json json) => ReviewMiniDto(
        id: asString(json['id']),
        rating: asInt(json['rating']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `5`.
  final int rating;

  Json toJson() => {
        'id': id,
        'rating': rating,
      };
}

class SaleBuyerDto {
  const SaleBuyerDto({
    required this.id,
    required this.displayName,
    this.profilePictureUrl,
  });

  factory SaleBuyerDto.fromJson(Json json) => SaleBuyerDto(
        id: asString(json['id']),
        displayName: asString(json['displayName']),
        profilePictureUrl: asStringOrNull(json['profilePictureUrl']),
      );

  /// buyerId. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Daniela Rojas`.
  final String displayName;
  final String? profilePictureUrl;

  Json toJson() => {
        'id': id,
        'displayName': displayName,
        'profilePictureUrl': profilePictureUrl,
      };
}

class SaleListItemDto {
  const SaleListItemDto({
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
    required this.product,
    required this.buyer,
    this.readyBy,
    required this.netAmount,
    this.unitCost,
    this.costAmount,
    this.profit,
    required this.shipment,
  });

  factory SaleListItemDto.fromJson(Json json) => SaleListItemDto(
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
        product: SaleProductDto.fromJson(asJson(json['product'])),
        buyer: SaleBuyerDto.fromJson(asJson(json['buyer'])),
        readyBy: json['readyBy'] is Map ? UserNameDto.fromJson(asJson(json['readyBy'])) : null,
        netAmount: asDouble(json['netAmount']),
        unitCost: _dblN(json['unitCost']),
        costAmount: _dblN(json['costAmount']),
        profit: _dblN(json['profit']),
        shipment: json['shipment'] is Map ? SaleShipmentDto.fromJson(asJson(json['shipment'])) : null,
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
  final SaleProductDto product;
  /// A quién se le vendió (nombre visible, sin datos de contacto)
  final SaleBuyerDto buyer;
  /// Quién marcó la orden lista (dueño o encargado)
  final UserNameDto? readyBy;
  /// Lo que recibe la tienda: totalAmount − comisión (Decimal como string) (Decimal: llega como string.) Ej.: `190`.
  final double netAmount;
  /// SOLO DUEÑO. Valor de compra por unidad al momento de la venta (null = el producto no tenía costo) (Decimal: llega como string.) Ej.: `60`.
  final double? unitCost;
  /// SOLO DUEÑO. unitCost × quantity (Decimal: llega como string.) Ej.: `120`.
  final double? costAmount;
  /// SOLO DUEÑO. Ganancia real: netAmount − costAmount (null sin costo) (Decimal: llega como string.) Ej.: `70`.
  final double? profit;
  final SaleShipmentDto? shipment;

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
        'product': product.toJson(),
        'buyer': buyer.toJson(),
        'readyBy': readyBy?.toJson(),
        'netAmount': _money(netAmount),
        'unitCost': _money(unitCost),
        'costAmount': _money(costAmount),
        'profit': _money(profit),
        'shipment': shipment?.toJson(),
      };
}

class SaleProductDto {
  const SaleProductDto({
    required this.title,
    required this.imageUrls,
    required this.id,
  });

  factory SaleProductDto.fromJson(Json json) => SaleProductDto(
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

class SaleShipmentDto {
  const SaleShipmentDto({
    required this.id,
    required this.status,
    required this.isIntercity,
    required this.deliveryType,
    required this.destCity,
    required this.destDepartment,
    this.pickupDeliveryId,
    this.pickupRider,
    required this.createdAt,
  });

  factory SaleShipmentDto.fromJson(Json json) => SaleShipmentDto(
        id: asString(json['id']),
        status: enumFromApi(DeliveryStatus.values, json['status'], DeliveryStatus.values.first),
        isIntercity: asBool(json['isIntercity']),
        deliveryType: enumFromApi(DeliveryType.values, json['deliveryType'], DeliveryType.values.first),
        destCity: asString(json['destCity']),
        destDepartment: enumFromApi(BolivianDepartment.values, json['destDepartment'], BolivianDepartment.values.first),
        pickupDeliveryId: asStringOrNull(json['pickupDeliveryId']),
        pickupRider: json['pickupRider'] is Map ? RiderContactDto.fromJson(asJson(json['pickupRider'])) : null,
        createdAt: _date(json['createdAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `AWAITING_STORE`.
  final DeliveryStatus status;
  /// Ej.: `False`.
  final bool isIntercity;
  /// PRIORITY = delivery prioritario: prepararlo primero. Ej.: `PRIORITY`.
  final DeliveryType deliveryType;
  /// Ej.: `La Paz`.
  final String destCity;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment destDepartment;
  final String? pickupDeliveryId;
  /// Repartidor que recoge en la tienda
  final RiderContactDto? pickupRider;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;

  Json toJson() => {
        'id': id,
        'status': status.api,
        'isIntercity': isIntercity,
        'deliveryType': deliveryType.api,
        'destCity': destCity,
        'destDepartment': destDepartment.api,
        'pickupDeliveryId': pickupDeliveryId,
        'pickupRider': pickupRider?.toJson(),
        'createdAt': _dateOut(createdAt),
      };
}

class SalesListResponseDto {
  const SalesListResponseDto({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory SalesListResponseDto.fromJson(Json json) => SalesListResponseDto(
        data: [for (final e in asJsonList(json['data'])) SaleListItemDto.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<SaleListItemDto> data;
  /// Ej.: `42`.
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

class SellerPlanLimitDto {
  const SellerPlanLimitDto({
    required this.code,
    required this.name,
    this.salesLimitPerPeriod,
  });

  factory SellerPlanLimitDto.fromJson(Json json) => SellerPlanLimitDto(
        code: asString(json['code']),
        name: asString(json['name']),
        salesLimitPerPeriod: _intN(json['salesLimitPerPeriod']),
      );

  /// Ej.: `PARTICULAR`.
  final String code;
  /// Ej.: `Particular`.
  final String name;
  /// Ej.: `10`.
  final int? salesLimitPerPeriod;

  Json toJson() => {
        'code': code,
        'name': name,
        'salesLimitPerPeriod': salesLimitPerPeriod,
      };
}

class SellerWithPlanDto {
  const SellerWithPlanDto({
    required this.id,
    required this.userId,
    required this.storeName,
    this.logoUrl,
    this.department,
    this.city,
    required this.plan,
  });

  factory SellerWithPlanDto.fromJson(Json json) => SellerWithPlanDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
        plan: SellerPlanLimitDto.fromJson(asJson(json['plan'])),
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
  final SellerPlanLimitDto plan;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'storeName': storeName,
        'logoUrl': logoUrl,
        'department': department?.api,
        'city': city,
        'plan': plan.toJson(),
      };
}

class VerifyPaymentResponseDto {
  const VerifyPaymentResponseDto({
    required this.paymentIntentId,
    required this.result,
    required this.message,
    required this.intent,
  });

  factory VerifyPaymentResponseDto.fromJson(Json json) => VerifyPaymentResponseDto(
        paymentIntentId: asString(json['paymentIntentId']),
        result: asString(json['result']),
        message: asString(json['message']),
        intent: PaymentIntentEntity.fromJson(asJson(json['intent'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String paymentIntentId;
  /// Ej.: `RECOVERED`.
  final String result;
  /// Ej.: `Pago verificado: la compra vencida se recuperó`.
  final String message;
  /// Estado del QR después de verificar
  final PaymentIntentEntity intent;

  Json toJson() => {
        'paymentIntentId': paymentIntentId,
        'result': result,
        'message': message,
        'intent': intent.toJson(),
      };
}

class WebhookAckDto {
  const WebhookAckDto({
    required this.received,
  });

  factory WebhookAckDto.fromJson(Json json) => WebhookAckDto(
        received: asBool(json['received']),
      );

  /// Ej.: `True`.
  final bool received;

  Json toJson() => {
        'received': received,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class AddCartItemDto {
  const AddCartItemDto({
    required this.productId,
    required this.quantity,
    this.size,
  });

  /// Id del producto (debe estar ACTIVE) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String productId;
  /// Unidades a sumar. Si el producto ya está en el carrito, se SUMA a la cantidad existente. Ej.: `1`.
  final int quantity;
  /// Talla elegida. Obligatoria si el producto tiene tallas (claves de `measurements.sizes`); prohibida si no tiene. El mismo producto en otra talla es otro ítem del carrito. El stock es único por producto (suma todas las tallas) Ej.: `M`.
  final String? size;

  Json toJson() => {
        'productId': productId,
        'quantity': quantity,
        if (size != null) 'size': size,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CheckoutCartDto {
  const CheckoutCartDto({
    this.receptionFrom,
    this.receptionTo,
    this.addressId,
    this.deliveryType,
    this.nullFields = const {},
  });

  /// Horario en que el comprador puede recibir (hora de Bolivia, HH:mm). Si no se envía se usa el de la dirección. El delivery estándar se reparte en la tarde (por defecto 14:00–19:00): el horario debe coincidir al menos 1 h. Enviar ambos null = cualquier hora. Ej.: `15:00`.
  final String? receptionFrom;
  /// Ej.: `18:00`.
  final String? receptionTo;
  /// BuyerAddress.id (GET /users/me/addresses). Todo el carrito se paga con un solo QR (productos + envío).
  final String? addressId;
  /// Tipo de delivery para todos los envíos del checkout. `STANDARD` (por defecto) o `PRIORITY`: tarifa propia más alta, solo para envíos dentro de la misma ciudad/zona de reparto y en ciudades donde el admin la configuró. Los repartidores ven los prioritarios primero. Usar `deliveryOptions` de la cotización para mostrar ambos precios.
  final DeliveryType? deliveryType;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `receptionFrom`, `receptionTo`.
  final Set<String> nullFields;

  Json toJson() => {
        if (receptionFrom != null) 'receptionFrom': receptionFrom else if (nullFields.contains('receptionFrom')) 'receptionFrom': null,
        if (receptionTo != null) 'receptionTo': receptionTo else if (nullFields.contains('receptionTo')) 'receptionTo': null,
        if (addressId != null) 'addressId': addressId,
        if (deliveryType != null) 'deliveryType': deliveryType!.api,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateOrderDto {
  const CreateOrderDto({
    this.receptionFrom,
    this.receptionTo,
    required this.productId,
    required this.quantity,
    this.addressId,
    this.size,
    this.deliveryType,
    this.liveId,
    this.nullFields = const {},
  });

  /// Horario en que el comprador puede recibir (hora de Bolivia, HH:mm). Si no se envía se usa el de la dirección. El delivery estándar se reparte en la tarde (por defecto 14:00–19:00): el horario debe coincidir al menos 1 h. Enviar ambos null = cualquier hora. Ej.: `15:00`.
  final String? receptionFrom;
  /// Ej.: `18:00`.
  final String? receptionTo;
  /// Ej.: `uuid-del-producto`.
  final String productId;
  /// Ej.: `2`.
  final int quantity;
  /// BuyerAddress.id (GET /users/me/addresses) donde se entrega el pedido
  final String? addressId;
  /// Talla elegida. Obligatoria si el producto tiene tallas (claves de `measurements.sizes`) Ej.: `M`.
  final String? size;
  /// Tipo de delivery para todos los envíos del checkout. `STANDARD` (por defecto) o `PRIORITY`: tarifa propia más alta, solo para envíos dentro de la misma ciudad/zona de reparto y en ciudades donde el admin la configuró. Los repartidores ven los prioritarios primero. Usar `deliveryOptions` de la cotización para mostrar ambos precios.
  final DeliveryType? deliveryType;
  /// Live desde el que se compra el producto.
  final String? liveId;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `receptionFrom`, `receptionTo`.
  final Set<String> nullFields;

  Json toJson() => {
        if (receptionFrom != null) 'receptionFrom': receptionFrom else if (nullFields.contains('receptionFrom')) 'receptionFrom': null,
        if (receptionTo != null) 'receptionTo': receptionTo else if (nullFields.contains('receptionTo')) 'receptionTo': null,
        'productId': productId,
        'quantity': quantity,
        if (addressId != null) 'addressId': addressId,
        if (size != null) 'size': size,
        if (deliveryType != null) 'deliveryType': deliveryType!.api,
        if (liveId != null) 'liveId': liveId,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class DisputeOrderDto {
  const DisputeOrderDto({
    required this.reason,
  });

  /// Motivo de la disputa (se le quitan etiquetas HTML) Ej.: `El producto nunca llegó`.
  final String reason;

  Json toJson() => {
        'reason': reason,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class QuoteOrderDto {
  const QuoteOrderDto({
    this.receptionFrom,
    this.receptionTo,
    required this.productId,
    required this.quantity,
    this.addressId,
    this.size,
    this.deliveryType,
    this.nullFields = const {},
  });

  /// Horario en que el comprador puede recibir (hora de Bolivia, HH:mm). Si no se envía se usa el de la dirección. El delivery estándar se reparte en la tarde (por defecto 14:00–19:00): el horario debe coincidir al menos 1 h. Enviar ambos null = cualquier hora. Ej.: `15:00`.
  final String? receptionFrom;
  /// Ej.: `18:00`.
  final String? receptionTo;
  /// Ej.: `uuid-del-producto`.
  final String productId;
  /// Ej.: `2`.
  final int quantity;
  /// BuyerAddress.id (GET /users/me/addresses) donde se entrega el pedido
  final String? addressId;
  /// Talla elegida. Obligatoria si el producto tiene tallas (claves de `measurements.sizes`) Ej.: `M`.
  final String? size;
  /// Tipo de delivery para todos los envíos del checkout. `STANDARD` (por defecto) o `PRIORITY`: tarifa propia más alta, solo para envíos dentro de la misma ciudad/zona de reparto y en ciudades donde el admin la configuró. Los repartidores ven los prioritarios primero. Usar `deliveryOptions` de la cotización para mostrar ambos precios.
  final DeliveryType? deliveryType;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `receptionFrom`, `receptionTo`.
  final Set<String> nullFields;

  Json toJson() => {
        if (receptionFrom != null) 'receptionFrom': receptionFrom else if (nullFields.contains('receptionFrom')) 'receptionFrom': null,
        if (receptionTo != null) 'receptionTo': receptionTo else if (nullFields.contains('receptionTo')) 'receptionTo': null,
        'productId': productId,
        'quantity': quantity,
        if (addressId != null) 'addressId': addressId,
        if (size != null) 'size': size,
        if (deliveryType != null) 'deliveryType': deliveryType!.api,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class RejectPaymentReportDto {
  const RejectPaymentReportDto({
    required this.reason,
  });

  /// Ej.: `No hay ningún pago con esa referencia en la pasarela`.
  final String reason;

  Json toJson() => {
        'reason': reason,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class ReportPaymentDto {
  const ReportPaymentDto({
    this.reference,
    this.receiptUrl,
    this.note,
  });

  /// Número de operación / referencia del comprobante del banco. Ej.: `BNB-889211`.
  final String? reference;
  /// Foto del comprobante (subir antes con POST /storage/upload)
  final String? receiptUrl;
  /// Ej.: `Pagué a las 15:02 desde mi app del banco`.
  final String? note;

  Json toJson() => {
        if (reference != null) 'reference': reference,
        if (receiptUrl != null) 'receiptUrl': receiptUrl,
        if (note != null) 'note': note,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateCartItemDto {
  const UpdateCartItemDto({
    required this.quantity,
  });

  /// Nueva cantidad del ítem (reemplaza la anterior) Ej.: `2`.
  final int quantity;

  Json toJson() => {
        'quantity': quantity,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class VerifyPaymentDto {
  const VerifyPaymentDto({
    required this.reference,
    required this.amount,
    this.note,
    this.refundOnly,
  });

  /// Referencia del pago tal como figura en la pasarela. Ej.: `BNB-889211`.
  final String reference;
  /// Monto que muestra la pasarela (Bs) Ej.: `265`.
  final double amount;
  /// Ej.: `Verificado en el panel de la pasarela`.
  final String? note;
  /// true = no recuperar la compra: devolver el dinero directamente
  final bool? refundOnly;

  Json toJson() => {
        'reference': reference,
        'amount': amount,
        if (note != null) 'note': note,
        if (refundOnly != null) 'refundOnly': refundOnly,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class WebhookPaymentDto {
  const WebhookPaymentDto({
    required this.eventType,
    required this.transactionId,
    required this.bankReference,
    required this.status,
    this.details,
    required this.amount,
  });

  /// QR_PAYMENT_COMPLETED | PAYOUT_ACCEPTED | PAYOUT_REJECTED (otros se ignoran) Ej.: `QR_PAYMENT_COMPLETED`.
  final String eventType;
  /// Pago QR: id del PaymentIntent (checkout o destacado) o transactionId de la suscripción. Payout: `payout-{orderId}` (intento 1) o `payout-{orderId}-r{n}` (reintento tras un rechazo) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String transactionId;
  /// Ej.: `BNB-REF-0001`.
  final String bankReference;
  /// Para QR_PAYMENT_COMPLETED solo se procesa si es "EXITO". Ej.: `EXITO`.
  final String status;
  final Json? details;
  /// Debe coincidir EXACTAMENTE con totalAmount del PaymentIntent / costo del plan; si no, se ignora. Ej.: `11001`.
  final double amount;

  Json toJson() => {
        'eventType': eventType,
        'transactionId': transactionId,
        'bankReference': bankReference,
        'status': status,
        if (details != null) 'details': details,
        'amount': amount,
      };
}

class CheckoutStoreDto {
  const CheckoutStoreDto(this.sellerId, this.storeName, this.itemsAmount, this.serviceFeeAmount);

  factory CheckoutStoreDto.fromJson(Json json) => CheckoutStoreDto(
        asString(json['sellerId']),
        asString(json['storeName']),
        asDouble(json['itemsAmount']),
        asDouble(json['serviceFeeAmount']),
      );

  final String sellerId;
  final String storeName;
  final double itemsAmount;
  final double serviceFeeAmount;

  Json toJson() => {
        'sellerId': sellerId,
        'storeName': storeName,
        'itemsAmount': _money(itemsAmount),
        'serviceFeeAmount': _money(serviceFeeAmount),
      };
}
