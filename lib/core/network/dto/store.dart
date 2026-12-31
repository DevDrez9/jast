// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

List<IdNameDto> storeCategoriesFromJson(Json json) {
  final items = asJsonList(json['categories']);
  if (items.isEmpty && json['storeCategory'] is Map) {
    return [IdNameDto.fromJson(asJson(json['storeCategory']))];
  }
  return items.map(IdNameDto.fromJson).toList();
}

// Tienda: perfil, plan, banco, encargados, catálogo público, payouts.

class BankDetailsMaskedDto {
  const BankDetailsMaskedDto({
    this.bankName,
    this.bankAccount,
    this.bankCode,
    this.accountNumber,
  });

  factory BankDetailsMaskedDto.fromJson(Json json) => BankDetailsMaskedDto(
        bankName: asStringOrNull(json['bankName']),
        bankAccount: asStringOrNull(json['bankAccount']),
        bankCode: asStringOrNull(json['bankCode']),
        accountNumber: asStringOrNull(json['accountNumber']),
      );

  /// Ej.: `Banco Nacional de Bolivia`.
  final String? bankName;
  /// Ej.: `****4321`.
  final String? bankAccount;
  /// Ej.: `****1001`.
  final String? bankCode;
  /// Ej.: `****4321`.
  final String? accountNumber;

  Json toJson() => {
        'bankName': bankName,
        'bankAccount': bankAccount,
        'bankCode': bankCode,
        'accountNumber': accountNumber,
      };
}

class BankDetailsUpdatedDto {
  const BankDetailsUpdatedDto({
    required this.id,
    required this.bankName,
    required this.bankAccount,
  });

  factory BankDetailsUpdatedDto.fromJson(Json json) => BankDetailsUpdatedDto(
        id: asString(json['id']),
        bankName: asString(json['bankName']),
        bankAccount: asString(json['bankAccount']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Banco Nacional de Bolivia`.
  final String bankName;
  /// Valor cifrado (no legible). Para mostrar, usar GET /stores/bank-details. Ej.: `a1b2c3...`.
  final String bankAccount;

  Json toJson() => {
        'id': id,
        'bankName': bankName,
        'bankAccount': bankAccount,
      };
}

class CatalogGroupDto {
  const CatalogGroupDto({
    required this.date,
    required this.products,
  });

  factory CatalogGroupDto.fromJson(Json json) => CatalogGroupDto(
        date: asString(json['date']),
        products: [for (final e in asJsonList(json['products'])) CatalogProductDto.fromJson(e)],
      );

  /// Día de publicación (hora de Bolivia) Ej.: `2026-09-28`.
  final String date;
  final List<CatalogProductDto> products;

  Json toJson() => {
        'date': date,
        'products': [for (final e in products) e.toJson()],
      };
}

class CatalogProductDto {
  final String? audience;
  const CatalogProductDto({
    this.audience,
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
    required this.subcategory,
    required this.offers,
  });

  factory CatalogProductDto.fromJson(Json json) => CatalogProductDto(
        audience: asStringOrNull(json['audience']),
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
        subcategory: CatalogSubcategoryDto.fromJson(asJson(json['subcategory'])),
        offers: [for (final e in asJsonList(json['offers'])) OfferEntity.fromJson(e)],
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
  final CatalogSubcategoryDto subcategory;
  /// Oferta vigente (0 o 1)
  final List<OfferEntity> offers;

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
        if (audience != null) 'audience': audience,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'subcategory': subcategory.toJson(),
        'offers': [for (final e in offers) e.toJson()],
      };
}

class CatalogSubcategoryDto {
  const CatalogSubcategoryDto({
    required this.id,
    required this.name,
    required this.categoryId,
  });

  factory CatalogSubcategoryDto.fromJson(Json json) => CatalogSubcategoryDto(
        id: asString(json['id']),
        name: asString(json['name']),
        categoryId: asString(json['categoryId']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Poleras`.
  final String name;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String categoryId;

  Json toJson() => {
        'id': id,
        'name': name,
        'categoryId': categoryId,
      };
}

class EarningsByStatusDto {
  const EarningsByStatusDto({
    required this.released,
    required this.held,
    required this.disputed,
  });

  factory EarningsByStatusDto.fromJson(Json json) => EarningsByStatusDto(
        released: EarningsTotalsDto.fromJson(asJson(json['released'])),
        held: EarningsTotalsDto.fromJson(asJson(json['held'])),
        disputed: EarningsTotalsDto.fromJson(asJson(json['disputed'])),
      );

  /// Ya liberado a la tienda (RELEASED_TO_SELLER)
  final EarningsTotalsDto released;
  /// Retenido en escrow o en proceso de pago (HELD_IN_ESCROW, PROCESSING_PAYOUT)
  final EarningsTotalsDto held;
  /// En disputa (DISPUTED)
  final EarningsTotalsDto disputed;

  Json toJson() => {
        'released': released.toJson(),
        'held': held.toJson(),
        'disputed': disputed.toJson(),
      };
}

class EarningsProductDto {
  const EarningsProductDto({
    required this.orders,
    required this.units,
    required this.grossSales,
    required this.commission,
    required this.netAmount,
    required this.costAmount,
    this.profit,
    this.marginPercent,
    required this.ordersWithoutCost,
    required this.netWithoutCost,
    required this.id,
    required this.title,
    this.imageUrl,
  });

  factory EarningsProductDto.fromJson(Json json) => EarningsProductDto(
        orders: asInt(json['orders']),
        units: asInt(json['units']),
        grossSales: asDouble(json['grossSales']),
        commission: asDouble(json['commission']),
        netAmount: asDouble(json['netAmount']),
        costAmount: asDouble(json['costAmount']),
        profit: _dblN(json['profit']),
        marginPercent: _dblN(json['marginPercent']),
        ordersWithoutCost: asInt(json['ordersWithoutCost']),
        netWithoutCost: asDouble(json['netWithoutCost']),
        id: asString(json['id']),
        title: asString(json['title']),
        imageUrl: asStringOrNull(json['imageUrl']),
      );

  /// Ventas (órdenes) pagadas en el rango. Ej.: `42`.
  final int orders;
  /// Unidades vendidas. Ej.: `57`.
  final int units;
  /// Ventas brutas: suma de totalAmount (productos, con ofertas aplicadas; sin delivery) (Decimal: llega como string.) Ej.: `8400`.
  final double grossSales;
  /// Comisión de la plataforma (grossSales − netAmount) (Decimal: llega como string.) Ej.: `420`.
  final double commission;
  /// Ingreso neto de la tienda (después de la comisión) (Decimal: llega como string.) Ej.: `7980`.
  final double netAmount;
  /// Inversión / valor de compra de lo vendido (solo ventas con costo cargado) (Decimal: llega como string.) Ej.: `5100`.
  final double costAmount;
  /// Ganancia real = neto − inversión, sobre las ventas con costo cargado. null si ninguna tiene costo (Decimal: llega como string.) Ej.: `2690`.
  final double? profit;
  /// profit / neto de las ventas con costo × 100 (Decimal: llega como string.) Ej.: `34.53`.
  final double? marginPercent;
  /// Ventas sin valor de compra (no entran en profit): cargar costPrice en el producto. Ej.: `3`.
  final int ordersWithoutCost;
  /// Ingreso neto de esas ventas sin costo (Decimal: llega como string.) Ej.: `190`.
  final double netWithoutCost;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Samsung Galaxy S23`.
  final String title;
  final String? imageUrl;

  Json toJson() => {
        'orders': orders,
        'units': units,
        'grossSales': _money(grossSales),
        'commission': _money(commission),
        'netAmount': _money(netAmount),
        'costAmount': _money(costAmount),
        'profit': _money(profit),
        'marginPercent': _money(marginPercent),
        'ordersWithoutCost': ordersWithoutCost,
        'netWithoutCost': _money(netWithoutCost),
        'id': id,
        'title': title,
        'imageUrl': imageUrl,
      };
}

class EarningsResponseDto {
  const EarningsResponseDto({
    required this.from,
    required this.to,
    required this.groupBy,
    required this.timezone,
    required this.currency,
    required this.totals,
    required this.byStatus,
    required this.series,
    required this.topProducts,
  });

  factory EarningsResponseDto.fromJson(Json json) => EarningsResponseDto(
        from: _date(json['from']),
        to: _date(json['to']),
        groupBy: asString(json['groupBy']),
        timezone: asString(json['timezone']),
        currency: asString(json['currency']),
        totals: EarningsTotalsDto.fromJson(asJson(json['totals'])),
        byStatus: EarningsByStatusDto.fromJson(asJson(json['byStatus'])),
        series: [for (final e in asJsonList(json['series'])) EarningsSeriesItemDto.fromJson(e)],
        topProducts: [for (final e in asJsonList(json['topProducts'])) EarningsProductDto.fromJson(e)],
      );

  /// Ej.: `2026-10-01T04:00:00.000Z`.
  final DateTime from;
  /// Ej.: `2026-11-01T03:59:59.999Z`.
  final DateTime to;
  /// Ej.: `day`.
  final String groupBy;
  /// Ej.: `America/La_Paz`.
  final String timezone;
  /// Ej.: `BOB`.
  final String currency;
  final EarningsTotalsDto totals;
  final EarningsByStatusDto byStatus;
  /// Solo los períodos con ventas, en orden
  final List<EarningsSeriesItemDto> series;
  /// Top 10 por ganancia (los sin costo al final, por ingreso neto)
  final List<EarningsProductDto> topProducts;

  Json toJson() => {
        'from': _dateOut(from),
        'to': _dateOut(to),
        'groupBy': groupBy,
        'timezone': timezone,
        'currency': currency,
        'totals': totals.toJson(),
        'byStatus': byStatus.toJson(),
        'series': [for (final e in series) e.toJson()],
        'topProducts': [for (final e in topProducts) e.toJson()],
      };
}

class EarningsSeriesItemDto {
  const EarningsSeriesItemDto({
    required this.orders,
    required this.units,
    required this.grossSales,
    required this.commission,
    required this.netAmount,
    required this.costAmount,
    this.profit,
    this.marginPercent,
    required this.ordersWithoutCost,
    required this.netWithoutCost,
    required this.period,
  });

  factory EarningsSeriesItemDto.fromJson(Json json) => EarningsSeriesItemDto(
        orders: asInt(json['orders']),
        units: asInt(json['units']),
        grossSales: asDouble(json['grossSales']),
        commission: asDouble(json['commission']),
        netAmount: asDouble(json['netAmount']),
        costAmount: asDouble(json['costAmount']),
        profit: _dblN(json['profit']),
        marginPercent: _dblN(json['marginPercent']),
        ordersWithoutCost: asInt(json['ordersWithoutCost']),
        netWithoutCost: asDouble(json['netWithoutCost']),
        period: asString(json['period']),
      );

  /// Ventas (órdenes) pagadas en el rango. Ej.: `42`.
  final int orders;
  /// Unidades vendidas. Ej.: `57`.
  final int units;
  /// Ventas brutas: suma de totalAmount (productos, con ofertas aplicadas; sin delivery) (Decimal: llega como string.) Ej.: `8400`.
  final double grossSales;
  /// Comisión de la plataforma (grossSales − netAmount) (Decimal: llega como string.) Ej.: `420`.
  final double commission;
  /// Ingreso neto de la tienda (después de la comisión) (Decimal: llega como string.) Ej.: `7980`.
  final double netAmount;
  /// Inversión / valor de compra de lo vendido (solo ventas con costo cargado) (Decimal: llega como string.) Ej.: `5100`.
  final double costAmount;
  /// Ganancia real = neto − inversión, sobre las ventas con costo cargado. null si ninguna tiene costo (Decimal: llega como string.) Ej.: `2690`.
  final double? profit;
  /// profit / neto de las ventas con costo × 100 (Decimal: llega como string.) Ej.: `34.53`.
  final double? marginPercent;
  /// Ventas sin valor de compra (no entran en profit): cargar costPrice en el producto. Ej.: `3`.
  final int ordersWithoutCost;
  /// Ingreso neto de esas ventas sin costo (Decimal: llega como string.) Ej.: `190`.
  final double netWithoutCost;
  /// Día YYYY-MM-DD o mes YYYY-MM (hora de Bolivia, por fecha de pago) Ej.: `2026-10-05`.
  final String period;

  Json toJson() => {
        'orders': orders,
        'units': units,
        'grossSales': _money(grossSales),
        'commission': _money(commission),
        'netAmount': _money(netAmount),
        'costAmount': _money(costAmount),
        'profit': _money(profit),
        'marginPercent': _money(marginPercent),
        'ordersWithoutCost': ordersWithoutCost,
        'netWithoutCost': _money(netWithoutCost),
        'period': period,
      };
}

class EarningsTotalsDto {
  const EarningsTotalsDto({
    required this.orders,
    required this.units,
    required this.grossSales,
    required this.commission,
    required this.netAmount,
    required this.costAmount,
    this.profit,
    this.marginPercent,
    required this.ordersWithoutCost,
    required this.netWithoutCost,
  });

  factory EarningsTotalsDto.fromJson(Json json) => EarningsTotalsDto(
        orders: asInt(json['orders']),
        units: asInt(json['units']),
        grossSales: asDouble(json['grossSales']),
        commission: asDouble(json['commission']),
        netAmount: asDouble(json['netAmount']),
        costAmount: asDouble(json['costAmount']),
        profit: _dblN(json['profit']),
        marginPercent: _dblN(json['marginPercent']),
        ordersWithoutCost: asInt(json['ordersWithoutCost']),
        netWithoutCost: asDouble(json['netWithoutCost']),
      );

  /// Ventas (órdenes) pagadas en el rango. Ej.: `42`.
  final int orders;
  /// Unidades vendidas. Ej.: `57`.
  final int units;
  /// Ventas brutas: suma de totalAmount (productos, con ofertas aplicadas; sin delivery) (Decimal: llega como string.) Ej.: `8400`.
  final double grossSales;
  /// Comisión de la plataforma (grossSales − netAmount) (Decimal: llega como string.) Ej.: `420`.
  final double commission;
  /// Ingreso neto de la tienda (después de la comisión) (Decimal: llega como string.) Ej.: `7980`.
  final double netAmount;
  /// Inversión / valor de compra de lo vendido (solo ventas con costo cargado) (Decimal: llega como string.) Ej.: `5100`.
  final double costAmount;
  /// Ganancia real = neto − inversión, sobre las ventas con costo cargado. null si ninguna tiene costo (Decimal: llega como string.) Ej.: `2690`.
  final double? profit;
  /// profit / neto de las ventas con costo × 100 (Decimal: llega como string.) Ej.: `34.53`.
  final double? marginPercent;
  /// Ventas sin valor de compra (no entran en profit): cargar costPrice en el producto. Ej.: `3`.
  final int ordersWithoutCost;
  /// Ingreso neto de esas ventas sin costo (Decimal: llega como string.) Ej.: `190`.
  final double netWithoutCost;

  Json toJson() => {
        'orders': orders,
        'units': units,
        'grossSales': _money(grossSales),
        'commission': _money(commission),
        'netAmount': _money(netAmount),
        'costAmount': _money(costAmount),
        'profit': _money(profit),
        'marginPercent': _money(marginPercent),
        'ordersWithoutCost': ordersWithoutCost,
        'netWithoutCost': _money(netWithoutCost),
      };
}

class OrderAmountDto {
  const OrderAmountDto({
    required this.id,
    required this.totalAmount,
  });

  factory OrderAmountDto.fromJson(Json json) => OrderAmountDto(
        id: asString(json['id']),
        totalAmount: asDouble(json['totalAmount']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// (Decimal: llega como string.) Ej.: `11001`.
  final double totalAmount;

  Json toJson() => {
        'id': id,
        'totalAmount': _money(totalAmount),
      };
}

class PayoutLogDto {
  const PayoutLogDto({
    required this.id,
    this.orderId,
    this.sellerId,
    this.subscriptionPlanId,
    required this.eventType,
    required this.amount,
    this.providerRef,
    this.idempotencyKey,
    this.rawPayload,
    required this.createdAt,
    required this.order,
  });

  factory PayoutLogDto.fromJson(Json json) => PayoutLogDto(
        id: asString(json['id']),
        orderId: asStringOrNull(json['orderId']),
        sellerId: asStringOrNull(json['sellerId']),
        subscriptionPlanId: asStringOrNull(json['subscriptionPlanId']),
        eventType: asString(json['eventType']),
        amount: asDouble(json['amount']),
        providerRef: asStringOrNull(json['providerRef']),
        idempotencyKey: asStringOrNull(json['idempotencyKey']),
        rawPayload: asJsonOrNull(json['rawPayload']),
        createdAt: _date(json['createdAt']),
        order: OrderAmountDto.fromJson(asJson(json['order'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? orderId;
  final String? sellerId;
  final String? subscriptionPlanId;
  /// PAYMENT_RECEIVED | PAYOUT_INITIATED | PAYOUT_COMPLETED | PAYOUT_FAILED | REFUND_COMPLETED | PARTIAL_REFUND_COMPLETED | SUBSCRIPTION_PENDING | SUBSCRIPTION_COMPLETED | SUBSCRIPTION_EXPIRED. Ej.: `PAYOUT_COMPLETED`.
  final String eventType;
  /// Decimal serializado como string (Decimal: llega como string.) Ej.: `10450.95`.
  final double amount;
  /// Ej.: `BNB-REF-0001`.
  final String? providerRef;
  /// Ej.: `payout-<orderId>`.
  final String? idempotencyKey;
  /// Payload crudo de la pasarela
  final Json? rawPayload;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  final OrderAmountDto order;

  Json toJson() => {
        'id': id,
        'orderId': orderId,
        'sellerId': sellerId,
        'subscriptionPlanId': subscriptionPlanId,
        'eventType': eventType,
        'amount': _money(amount),
        'providerRef': providerRef,
        'idempotencyKey': idempotencyKey,
        'rawPayload': rawPayload,
        'createdAt': _dateOut(createdAt),
        'order': order.toJson(),
      };
}

class PublicStoreDto {
  const PublicStoreDto({
    required this.id,
    required this.storeName,
    this.logoUrl,
    this.bannerUrl,
    this.description,
    this.department,
    this.city,
    required this.createdAt,
    this.storeCategory,
    this.categories = const [],
    this.storeSubcategory,
    required this.isVerified,
    required this.averageRating,
    required this.totalReviews,
    required this.activeProducts,
    required this.viewCount,
    this.followersCount,
    this.hasWhatsapp = false,
    this.mapSettings = const StoreMapSettingsDto(),
  });

  factory PublicStoreDto.fromJson(Json json) => PublicStoreDto(
        hasWhatsapp: asBool(json['hasWhatsapp']),
        mapSettings: StoreMapSettingsDto.fromJson(json),
        id: asString(json['id']),
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
        bannerUrl: asStringOrNull(json['bannerUrl']),
        description: asStringOrNull(json['description']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
        createdAt: _date(json['createdAt']),
        categories: storeCategoriesFromJson(json),
        storeCategory: json['storeCategory'] is Map ? IdNameDto.fromJson(asJson(json['storeCategory'])) : null,
        storeSubcategory: json['storeSubcategory'] is Map ? IdNameDto.fromJson(asJson(json['storeSubcategory'])) : null,
        isVerified: asBool(json['isVerified']),
        averageRating: asDouble(json['averageRating']),
        totalReviews: asInt(json['totalReviews']),
        activeProducts: asInt(json['activeProducts']),
        viewCount: asInt(json['viewCount']),
        followersCount: asIntOrNull(json['followersCount']),
      );

  /// sellerId. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  final String? logoUrl;
  final String? bannerUrl;
  /// «Sobre la tienda» (null = ocultar la sección) Ej.: `Ropa urbana importada.`.
  final String? description;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `La Paz`.
  final String? city;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  final IdNameDto? storeCategory;
  final List<IdNameDto> categories;
  final IdNameDto? storeSubcategory;
  /// KYC aprobado (identidad verificada) Ej.: `True`.
  final bool isVerified;
  /// Ej.: `4.6`.
  final double averageRating;
  /// Ej.: `25`.
  final int totalReviews;
  /// Ej.: `14`.
  final int activeProducts;
  /// Vistas acumuladas de la tienda. Ej.: `340`.
  final int viewCount;
  final int? followersCount;
  final bool hasWhatsapp;
  final StoreMapSettingsDto mapSettings;

  Json toJson() => {
        'hasWhatsapp': hasWhatsapp,
        ...mapSettings.toJson(),
        'followersCount': followersCount,
        'id': id,
        'storeName': storeName,
        'logoUrl': logoUrl,
        'bannerUrl': bannerUrl,
        'description': description,
        'department': department?.api,
        'city': city,
        'createdAt': _dateOut(createdAt),
        'storeCategory': storeCategory?.toJson(),
        'categories': [for (final c in categories) c.toJson()],
        'storeSubcategory': storeSubcategory?.toJson(),
        'isVerified': isVerified,
        'averageRating': averageRating,
        'totalReviews': totalReviews,
        'activeProducts': activeProducts,
        'viewCount': viewCount,
      };
}

class PublicSubscriptionPlanDto {
  const PublicSubscriptionPlanDto({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.isActive,
    required this.isPublic,
    required this.isDefault,
    this.salesLimitPerPeriod,
    this.activeProductsLimit,
    this.fallbackPlanId,
    required this.hasEarningsReport,
    required this.hasLivesWithoutVerification,
    this.featuredEverySales,
    required this.featuredRewardDays,
    required this.sortOrder,
    required this.options,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.benefits,
  });

  factory PublicSubscriptionPlanDto.fromJson(Json json) => PublicSubscriptionPlanDto(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
        description: asStringOrNull(json['description']),
        isActive: asBool(json['isActive']),
        isPublic: asBool(json['isPublic']),
        isDefault: asBool(json['isDefault']),
        salesLimitPerPeriod: _intN(json['salesLimitPerPeriod']),
        activeProductsLimit: _intN(json['activeProductsLimit']),
        fallbackPlanId: asStringOrNull(json['fallbackPlanId']),
        hasEarningsReport: asBool(json['hasEarningsReport']),
        hasLivesWithoutVerification: asBool(json['hasLivesWithoutVerification']),
        featuredEverySales: _intN(json['featuredEverySales']),
        featuredRewardDays: asInt(json['featuredRewardDays']),
        sortOrder: asInt(json['sortOrder']),
        options: [for (final e in asJsonList(json['options'])) PlanOptionEntity.fromJson(e)],
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        benefits: [for (final e in asJsonList(json['benefits'])) PlanBenefitDto.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Código estable del plan. Ej.: `PRO`.
  final String code;
  /// Ej.: `Tienda Pro`.
  final String name;
  final String? description;
  /// Ej.: `True`.
  final bool isActive;
  /// Visible para que las tiendas lo elijan. Ej.: `True`.
  final bool isPublic;
  /// Plan de toda tienda sin suscripción. Ej.: `False`.
  final bool isDefault;
  /// Ventas por mes (null = sin límite) Ej.: `50`.
  final int? salesLimitPerPeriod;
  /// null = ilimitado
  final int? activeProductsLimit;
  /// Plan al que pasa la tienda al vencer (null = plan por defecto)
  final String? fallbackPlanId;
  /// Beneficio: reporte de ganancias (GET /stores/me/earnings) Ej.: `True`.
  final bool hasEarningsReport;
  /// Beneficio PRÓXIMAMENTE: lives sin verificación (solo se muestra) Ej.: `False`.
  final bool hasLivesWithoutVerification;
  /// Beneficio: 1 destacado gratis cada N ventas (null = sin el beneficio) Ej.: `100`.
  final int? featuredEverySales;
  /// Días del destacado de premio. Ej.: `7`.
  final int featuredRewardDays;
  /// Ej.: `0`.
  final int sortOrder;
  final List<PlanOptionEntity> options;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  /// Beneficios listos para mostrar
  final List<PlanBenefitDto> benefits;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'description': description,
        'isActive': isActive,
        'isPublic': isPublic,
        'isDefault': isDefault,
        'salesLimitPerPeriod': salesLimitPerPeriod,
        'activeProductsLimit': activeProductsLimit,
        'fallbackPlanId': fallbackPlanId,
        'hasEarningsReport': hasEarningsReport,
        'hasLivesWithoutVerification': hasLivesWithoutVerification,
        'featuredEverySales': featuredEverySales,
        'featuredRewardDays': featuredRewardDays,
        'sortOrder': sortOrder,
        'options': [for (final e in options) e.toJson()],
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'benefits': [for (final e in benefits) e.toJson()],
      };
}

class StaffMetricsBucketDto {
  const StaffMetricsBucketDto({
    required this.bucket,
    required this.replies,
    required this.answeredChats,
    this.avgResponseSec,
  });

  factory StaffMetricsBucketDto.fromJson(Json json) => StaffMetricsBucketDto(
        bucket: asString(json['bucket']),
        replies: asInt(json['replies']),
        answeredChats: asInt(json['answeredChats']),
        avgResponseSec: _intN(json['avgResponseSec']),
      );

  /// Inicio de la hora (UTC) o día YYYY-MM-DD (hora de Bolivia) Ej.: `2026-10-01T15:00:00.000Z`.
  final String bucket;
  /// Ej.: `14`.
  final int replies;
  /// Ej.: `5`.
  final int answeredChats;
  /// Ej.: `95`.
  final int? avgResponseSec;

  Json toJson() => {
        'bucket': bucket,
        'replies': replies,
        'answeredChats': answeredChats,
        'avgResponseSec': avgResponseSec,
      };
}

class StaffMetricsItemDto {
  const StaffMetricsItemDto({
    required this.staffUserId,
    required this.email,
    required this.displayName,
    required this.role,
    required this.totals,
    required this.series,
  });

  factory StaffMetricsItemDto.fromJson(Json json) => StaffMetricsItemDto(
        staffUserId: asString(json['staffUserId']),
        email: asString(json['email']),
        displayName: asString(json['displayName']),
        role: asString(json['role']),
        totals: StaffMetricsTotalsDto.fromJson(asJson(json['totals'])),
        series: [for (final e in asJsonList(json['series'])) StaffMetricsBucketDto.fromJson(e)],
      );

  /// User.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String staffUserId;
  /// Ej.: `encargado@tienda.com`.
  final String email;
  /// Ej.: `Lucía Quispe`.
  final String displayName;
  /// Ej.: `STAFF`.
  final String role;
  final StaffMetricsTotalsDto totals;
  final List<StaffMetricsBucketDto> series;

  Json toJson() => {
        'staffUserId': staffUserId,
        'email': email,
        'displayName': displayName,
        'role': role,
        'totals': totals.toJson(),
        'series': [for (final e in series) e.toJson()],
      };
}

class StaffMetricsResponseDto {
  const StaffMetricsResponseDto({
    required this.from,
    required this.to,
    required this.granularity,
    required this.timezone,
    required this.items,
  });

  factory StaffMetricsResponseDto.fromJson(Json json) => StaffMetricsResponseDto(
        from: _date(json['from']),
        to: _date(json['to']),
        granularity: asString(json['granularity']),
        timezone: asString(json['timezone']),
        items: [for (final e in asJsonList(json['items'])) StaffMetricsItemDto.fromJson(e)],
      );

  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime from;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime to;
  /// Ej.: `hour`.
  final String granularity;
  /// Ej.: `UTC`.
  final String timezone;
  /// Un ítem por encargado (y el dueño), más mensajes primero
  final List<StaffMetricsItemDto> items;

  Json toJson() => {
        'from': _dateOut(from),
        'to': _dateOut(to),
        'granularity': granularity,
        'timezone': timezone,
        'items': [for (final e in items) e.toJson()],
      };
}

class StaffMetricsTotalsDto {
  const StaffMetricsTotalsDto({
    required this.replies,
    required this.answeredChats,
    this.avgResponseSec,
    required this.activeHours,
    required this.repliesPerActiveHour,
    required this.maxRepliesInAnHour,
  });

  factory StaffMetricsTotalsDto.fromJson(Json json) => StaffMetricsTotalsDto(
        replies: asInt(json['replies']),
        answeredChats: asInt(json['answeredChats']),
        avgResponseSec: _intN(json['avgResponseSec']),
        activeHours: asInt(json['activeHours']),
        repliesPerActiveHour: asDouble(json['repliesPerActiveHour']),
        maxRepliesInAnHour: asInt(json['maxRepliesInAnHour']),
      );

  /// Mensajes enviados. Ej.: `120`.
  final int replies;
  /// Conversaciones atendidas (colas del comprador respondidas) Ej.: `40`.
  final int answeredChats;
  /// Tiempo medio de respuesta (s) Ej.: `80`.
  final int? avgResponseSec;
  /// Horas con actividad. Ej.: `9`.
  final int activeHours;
  /// Ej.: `13.3`.
  final double repliesPerActiveHour;
  /// Ej.: `25`.
  final int maxRepliesInAnHour;

  Json toJson() => {
        'replies': replies,
        'answeredChats': answeredChats,
        'avgResponseSec': avgResponseSec,
        'activeHours': activeHours,
        'repliesPerActiveHour': repliesPerActiveHour,
        'maxRepliesInAnHour': maxRepliesInAnHour,
      };
}

class StoreCatalogResponseDto {
  const StoreCatalogResponseDto({
    this.data,
    this.groups,
    this.nextCursor,
  });

  factory StoreCatalogResponseDto.fromJson(Json json) => StoreCatalogResponseDto(
        data: json['data'] is List ? [for (final e in asJsonList(json['data'])) CatalogProductDto.fromJson(e)] : null,
        groups: json['groups'] is List ? [for (final e in asJsonList(json['groups'])) CatalogGroupDto.fromJson(e)] : null,
        nextCursor: asStringOrNull(json['nextCursor']),
      );

  /// Sin groupBy
  final List<CatalogProductDto>? data;
  /// Con groupBy=day
  final List<CatalogGroupDto>? groups;
  /// Cursor de la página siguiente (null = no hay más)
  final String? nextCursor;

  Json toJson() => {
        'data': data?.map((e) => e.toJson()).toList(),
        'groups': groups?.map((e) => e.toJson()).toList(),
        'nextCursor': nextCursor,
      };
}

class StoreProfileDto {
  const StoreProfileDto({
    required this.id,
    required this.storeName,
    this.logoUrl,
    this.bannerUrl,
    this.description,
    this.department,
    this.city,
    required this.createdAt,
    this.storeCategory,
    this.categories = const [],
    this.storeSubcategory,
    required this.kycStatus,
    required this.viewCount,
    this.pickupZoneId,
    this.pickupZone,
    this.pickupReference,
    this.pickupPhone,
    this.pickupHours,
    this.pickupLat,
    this.pickupLng,
    this.mapSettings = const StoreMapSettingsDto(),
    this.showWhatsapp = true,
    required this.autoReplyEnabled,
    this.autoReplyTemplate,
  });

  factory StoreProfileDto.fromJson(Json json) => StoreProfileDto(
        id: asString(json['id']),
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
        bannerUrl: asStringOrNull(json['bannerUrl']),
        description: asStringOrNull(json['description']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
        createdAt: _date(json['createdAt']),
        categories: storeCategoriesFromJson(json),
        storeCategory: json['storeCategory'] is Map ? IdNameDto.fromJson(asJson(json['storeCategory'])) : null,
        storeSubcategory: json['storeSubcategory'] is Map ? IdNameDto.fromJson(asJson(json['storeSubcategory'])) : null,
        kycStatus: enumFromApi(KycStatus.values, json['kycStatus'], KycStatus.values.first),
        viewCount: asInt(json['viewCount']),
        pickupZoneId: asStringOrNull(json['pickupZoneId']),
        pickupZone: json['pickupZone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['pickupZone'])) : null,
        pickupReference: asStringOrNull(json['pickupReference']),
        pickupPhone: asStringOrNull(json['pickupPhone']),
        pickupHours: asStringOrNull(json['pickupHours']),
        pickupLat: _dblN(json['pickupLat']),
        pickupLng: _dblN(json['pickupLng']),
        mapSettings: StoreMapSettingsDto.fromJson(json),
        showWhatsapp: asBool(json['showWhatsapp'], true),
        autoReplyEnabled: asBool(json['autoReplyEnabled']),
        autoReplyTemplate: asStringOrNull(json['autoReplyTemplate']),
      );

  /// sellerId. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  final String? logoUrl;
  final String? bannerUrl;
  /// «Sobre la tienda» (null = ocultar la sección) Ej.: `Ropa urbana importada.`.
  final String? description;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `La Paz`.
  final String? city;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  final IdNameDto? storeCategory;
  final List<IdNameDto> categories;
  final IdNameDto? storeSubcategory;
  /// Ej.: `APPROVED`.
  final KycStatus kycStatus;
  /// Ej.: `340`.
  final int viewCount;
  /// Zona de recojo (GET /delivery-zones). Con el pin, obligatoria para vender
  final String? pickupZoneId;
  final DeliveryZoneViewEntity? pickupZone;
  final String? pickupReference;
  /// Ej.: `70000000`.
  final String? pickupPhone;
  /// Ej.: `Lun a Sáb 9:00–19:00`.
  final String? pickupHours;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-16.495700`.
  final double? pickupLat;
  /// Decimal como string (Decimal: llega como string.) Ej.: `-68.133600`.
  final double? pickupLng;
  final StoreMapSettingsDto mapSettings;
  final bool showWhatsapp;
  /// Ej.: `True`.
  final bool autoReplyEnabled;
  final String? autoReplyTemplate;

  Json toJson() => {
        'id': id,
        'storeName': storeName,
        'logoUrl': logoUrl,
        'bannerUrl': bannerUrl,
        'description': description,
        'department': department?.api,
        'city': city,
        'createdAt': _dateOut(createdAt),
        'storeCategory': storeCategory?.toJson(),
        'categories': [for (final c in categories) c.toJson()],
        'storeSubcategory': storeSubcategory?.toJson(),
        'kycStatus': kycStatus.api,
        'viewCount': viewCount,
        'pickupZoneId': pickupZoneId,
        'pickupZone': pickupZone?.toJson(),
        'pickupReference': pickupReference,
        'pickupPhone': pickupPhone,
        'pickupHours': pickupHours,
        'pickupLat': _money(pickupLat),
        'pickupLng': _money(pickupLng),
        ...mapSettings.toJson(),
        'showWhatsapp': showWhatsapp,
        'autoReplyEnabled': autoReplyEnabled,
        'autoReplyTemplate': autoReplyTemplate,
      };
}

class StoreStaffEntity {
  const StoreStaffEntity({
    required this.id,
    required this.sellerId,
    required this.userId,
    required this.isActive,
    required this.canPrepareOrders,
    required this.createdAt,
    required this.user,
  });

  factory StoreStaffEntity.fromJson(Json json) => StoreStaffEntity(
        id: asString(json['id']),
        sellerId: asString(json['sellerId']),
        userId: asString(json['userId']),
        isActive: asBool(json['isActive']),
        canPrepareOrders: asBool(json['canPrepareOrders']),
        createdAt: _date(json['createdAt']),
        user: StoreStaffUserDto.fromJson(asJson(json['user'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// SellerProfile.id. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `True`.
  final bool isActive;
  /// Ej.: `False`.
  final bool canPrepareOrders;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  final StoreStaffUserDto user;

  Json toJson() => {
        'id': id,
        'sellerId': sellerId,
        'userId': userId,
        'isActive': isActive,
        'canPrepareOrders': canPrepareOrders,
        'createdAt': _dateOut(createdAt),
        'user': user.toJson(),
      };
}

class StoreStaffUserDto {
  const StoreStaffUserDto({
    required this.id,
    required this.email,
    required this.displayName,
    required this.phone,
    this.profilePictureUrl,
    required this.status,
  });

  factory StoreStaffUserDto.fromJson(Json json) => StoreStaffUserDto(
        id: asString(json['id']),
        email: asString(json['email']),
        displayName: asString(json['displayName']),
        phone: asString(json['phone']),
        profilePictureUrl: asStringOrNull(json['profilePictureUrl']),
        status: enumFromApi(AccountStatus.values, json['status'], AccountStatus.values.first),
      );

  /// User.id del encargado. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `encargado@tienda.com`.
  final String email;
  /// Ej.: `Lucía Quispe`.
  final String displayName;
  /// Ej.: `70000002`.
  final String phone;
  final String? profilePictureUrl;
  /// Ej.: `ACTIVE`.
  final AccountStatus status;

  Json toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'phone': phone,
        'profilePictureUrl': profilePictureUrl,
        'status': status.api,
      };
}

class TopRatedStoreDto {
  const TopRatedStoreDto({
    required this.sellerId,
    required this.storeName,
    this.logoUrl,
    this.categories = const [],
    this.bannerUrl,
    this.city,
    this.department,
    required this.averageRating,
    required this.totalReviews,
  });

  factory TopRatedStoreDto.fromJson(Json json) => TopRatedStoreDto(
        sellerId: asString(json['sellerId']),
        storeName: asString(json['storeName']),
        categories: storeCategoriesFromJson(json),
        logoUrl: asStringOrNull(json['logoUrl']),
        bannerUrl: asStringOrNull(json['bannerUrl']),
        city: asStringOrNull(json['city']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        averageRating: asDouble(json['averageRating']),
        totalReviews: asInt(json['totalReviews']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  final String? logoUrl;
  final List<IdNameDto> categories;
  final String? bannerUrl;
  /// Ej.: `La Paz`.
  final String? city;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Promedio de rating (number) Ej.: `4.7`.
  final double averageRating;
  /// Solo aparecen tiendas con ≥ 3 reseñas. Ej.: `12`.
  final int totalReviews;

  Json toJson() => {
        'sellerId': sellerId,
        'storeName': storeName,
        'logoUrl': logoUrl,
        'categories': [for (final c in categories) c.toJson()],
        'bannerUrl': bannerUrl,
        'city': city,
        'department': department?.api,
        'averageRating': averageRating,
        'totalReviews': totalReviews,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateStaffDto {
  const CreateStaffDto({
    required this.email,
    this.phone,
    this.password,
    this.displayName,
    this.canPrepareOrders,
  });

  /// Si ya existe una cuenta con este correo, se vincula como encargado. Ej.: `encargado@tienda.com`.
  final String email;
  /// Obligatorio si la cuenta es nueva. Ej.: `70000002`.
  final String? phone;
  /// Contraseña inicial (obligatoria si la cuenta es nueva). El encargado debería cambiarla. Ej.: `ClaveInicial123`.
  final String? password;
  /// Nombre visible si la cuenta es nueva (por defecto, derivado del correo) Ej.: `Lucía Quispe`.
  final String? displayName;
  /// Puede marcar pedidos como listos para el repartidor
  final bool? canPrepareOrders;

  Json toJson() => {
        'email': email,
        if (phone != null) 'phone': phone,
        if (password != null) 'password': password,
        if (displayName != null) 'displayName': displayName,
        if (canPrepareOrders != null) 'canPrepareOrders': canPrepareOrders,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateBankDetailsDto {
  const UpdateBankDetailsDto({
    required this.bankName,
    required this.bankAccount,
    required this.bankCode,
    required this.accountNumber,
  });

  /// Ej.: `Banco Nacional de Bolivia`.
  final String bankName;
  /// Se guarda cifrado. Ej.: `1000123456789`.
  final String bankAccount;
  /// Código del banco para la transferencia. Se guarda cifrado. Ej.: `1001`.
  final String bankCode;
  /// Cuenta destino de los payouts. Obligatoria antes de publicar productos. Se guarda cifrada. Ej.: `1000123456789`.
  final String accountNumber;

  Json toJson() => {
        'bankName': bankName,
        'bankAccount': bankAccount,
        'bankCode': bankCode,
        'accountNumber': accountNumber,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateStaffDto {
  const UpdateStaffDto({
    this.isActive,
    this.canPrepareOrders,
  });

  final bool? isActive;
  final bool? canPrepareOrders;

  Json toJson() => {
        if (isActive != null) 'isActive': isActive,
        if (canPrepareOrders != null) 'canPrepareOrders': canPrepareOrders,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateStoreProfileDto {
  const UpdateStoreProfileDto({
    this.storeName,
    this.logoUrl,
    this.bannerUrl,
    this.description,
    this.storeCategoryId,
    this.categoryIds,
    this.storeSubcategoryId,
    this.department,
    this.city,
    this.pickupZoneId,
    this.pickupReference,
    this.pickupLat,
    this.pickupLng,
    this.pickupPhone,
    this.pickupHours,
    this.autoReplyEnabled,
    this.autoReplyTemplate,
    this.mapSettings,
    this.showWhatsapp,
  });

  /// Nombre público de la tienda (único) Ej.: `Tienda Don Pepe`.
  final String? storeName;
  /// Subir antes con POST /storage/upload (context=profiles) Ej.: `http://localhost:3003/uploads/profiles/logo.webp`.
  final String? logoUrl;
  /// Ej.: `http://localhost:3003/uploads/profiles/banner.webp`.
  final String? bannerUrl;
  /// «Sobre la tienda» (perfil público). Cadena vacía = quitarla. Ej.: `Ropa urbana importada. Envíos a todo el país.`.
  final String? description;
  /// Categoría principal de la tienda
  final String? storeCategoryId;
  final List<String>? categoryIds;
  /// Subcategoría principal; debe pertenecer a storeCategoryId
  final String? storeSubcategoryId;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ciudad de la tienda (la usa el ranking de tiendas por ciudad) Ej.: `La Paz`.
  final String? city;
  /// Zona de recojo (GET /delivery-zones). Fija también department y city de la tienda
  final String? pickupZoneId;
  /// Referencia corta para el repartidor. Ej.: `Galería Central, planta baja, puesto 12`.
  final String? pickupReference;
  /// Pin de recojo (obligatorio para vender) Ej.: `-16.4957`.
  final double? pickupLat;
  /// Ej.: `-68.1336`.
  final double? pickupLng;
  /// Ej.: `70000000`.
  final String? pickupPhone;
  /// Ej.: `Lun a Sáb 9:00–19:00`.
  final String? pickupHours;
  /// Enviar un mensaje automático con los detalles del producto al iniciar una conversación
  final bool? autoReplyEnabled;
  /// Texto extra del mensaje automático. Variables: {tienda}, {producto}, {precio}. Ej.: `¡Hola! Gracias por escribir a {tienda}. Un encargado te responderá pronto.`.
  final String? autoReplyTemplate;
  final StoreMapSettingsDto? mapSettings;
  final bool? showWhatsapp;

  Json toJson() => {
        if (mapSettings != null) ...mapSettings!.toJson(),
        if (showWhatsapp != null) 'showWhatsapp': showWhatsapp,
        if (storeName != null) 'storeName': storeName,
        if (logoUrl != null) 'logoUrl': logoUrl,
        if (bannerUrl != null) 'bannerUrl': bannerUrl,
        if (description != null) 'description': description,
        if (storeCategoryId != null) 'storeCategoryId': storeCategoryId,
        if (categoryIds != null) 'categoryIds': categoryIds,
        if (storeSubcategoryId != null) 'storeSubcategoryId': storeSubcategoryId,
        if (department != null) 'department': department!.api,
        if (city != null) 'city': city,
        if (pickupZoneId != null) 'pickupZoneId': pickupZoneId,
        if (pickupReference != null) 'pickupReference': pickupReference,
        if (pickupLat != null) 'pickupLat': pickupLat,
        if (pickupLng != null) 'pickupLng': pickupLng,
        if (pickupPhone != null) 'pickupPhone': pickupPhone,
        if (pickupHours != null) 'pickupHours': pickupHours,
        if (autoReplyEnabled != null) 'autoReplyEnabled': autoReplyEnabled,
        if (autoReplyTemplate != null) 'autoReplyTemplate': autoReplyTemplate,
      };
}
