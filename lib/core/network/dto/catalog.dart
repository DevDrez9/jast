// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Catálogo: categorías, productos, ofertas.

class CategoryEntity {
  const CategoryEntity({
    required this.id,
    required this.requiresMeasurements,
    required this.name,
    this.imageUrl,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  factory CategoryEntity.fromJson(Json json) => CategoryEntity(
        id: asString(json['id']),
        requiresMeasurements: asBool(json['requiresMeasurements']),
        name: asString(json['name']),
        imageUrl: asStringOrNull(json['imageUrl']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Si los productos de tiendas de esta categoría deben traer medidas. Ej.: `False`.
  final bool requiresMeasurements;
  /// Ej.: `Electrónica`.
  final String name;
  final String? imageUrl;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;

  Json toJson() => {
        'id': id,
        'requiresMeasurements': requiresMeasurements,
        'name': name,
        'imageUrl': imageUrl,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
      };
}

class CategoryWithSubcategoriesDto {
  const CategoryWithSubcategoriesDto({
    required this.id,
    required this.requiresMeasurements,
    required this.name,
    this.imageUrl,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.subcategories,
  });

  factory CategoryWithSubcategoriesDto.fromJson(Json json) => CategoryWithSubcategoriesDto(
        id: asString(json['id']),
        requiresMeasurements: asBool(json['requiresMeasurements']),
        name: asString(json['name']),
        imageUrl: asStringOrNull(json['imageUrl']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        subcategories: [for (final e in asJsonList(json['subcategories'])) SubcategoryEntity.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Si los productos de tiendas de esta categoría deben traer medidas. Ej.: `False`.
  final bool requiresMeasurements;
  /// Ej.: `Electrónica`.
  final String name;
  final String? imageUrl;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  /// Solo subcategorías no eliminadas
  final List<SubcategoryEntity> subcategories;

  Json toJson() => {
        'id': id,
        'requiresMeasurements': requiresMeasurements,
        'name': name,
        'imageUrl': imageUrl,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'subcategories': [for (final e in subcategories) e.toJson()],
      };
}

class MeasurementFieldsDto {
  const MeasurementFieldsDto({
    required this.subcategoryId,
    required this.categoryId,
    required this.requiresMeasurements,
    required this.unit,
    required this.requiredFields,
    required this.allowed,
  });

  factory MeasurementFieldsDto.fromJson(Json json) => MeasurementFieldsDto(
        subcategoryId: asString(json['subcategoryId']),
        categoryId: asString(json['categoryId']),
        requiresMeasurements: asBool(json['requiresMeasurements']),
        unit: asString(json['unit']),
        requiredFields: asStringList(json['required']),
        allowed: asStringList(json['allowed']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String subcategoryId;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String categoryId;
  /// Ej.: `True`.
  final bool requiresMeasurements;
  /// Ej.: `cm`.
  final String unit;
  /// Obligatorias por talla
  final List<String> requiredFields;
  /// Todas las aceptadas
  final List<String> allowed;

  Json toJson() => {
        'subcategoryId': subcategoryId,
        'categoryId': categoryId,
        'requiresMeasurements': requiresMeasurements,
        'unit': unit,
        'required': requiredFields,
        'allowed': allowed,
      };
}

class MyProductsResponseDto {
  const MyProductsResponseDto({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory MyProductsResponseDto.fromJson(Json json) => MyProductsResponseDto(
        data: [for (final e in asJsonList(json['data'])) OwnProductDto.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<OwnProductDto> data;
  /// Ej.: `12`.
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

class OwnProductDto {
  const OwnProductDto({
    required this.id,
    required this.title,
    required this.description,
    this.chatGreeting,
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
    this.audience,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.subcategory,
    required this.offers,
    this.costPrice,
    this.commissionPercentage,
    required this.unitNet,
    this.unitProfit,
    this.marginPercent,
  });

  factory OwnProductDto.fromJson(Json json) => OwnProductDto(
        id: asString(json['id']),
        title: asString(json['title']),
        description: asString(json['description']),
        chatGreeting: asStringOrNull(json['chatGreeting']),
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
        audience: asStringOrNull(json['audience']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        subcategory: SubcategoryWithCategoryDto.fromJson(asJson(json['subcategory'])),
        offers: [for (final e in asJsonList(json['offers'])) OfferEntity.fromJson(e)],
        costPrice: _dblN(json['costPrice']),
        commissionPercentage: _dblN(json['commissionPercentage']),
        unitNet: asDouble(json['unitNet']),
        unitProfit: _dblN(json['unitProfit']),
        marginPercent: _dblN(json['marginPercent']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Samsung Galaxy S23`.
  final String title;
  /// Ej.: `Teléfono nuevo de 256GB`.
  final String description;
  final String? chatGreeting;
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
  final String? audience;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SubcategoryWithCategoryDto subcategory;
  /// Oferta ACTIVE (0 o 1)
  final List<OfferEntity> offers;
  /// Valor de compra / capital por unidad (solo el dueño). null = sin cargar (Decimal: llega como string.) Ej.: `4200`.
  final double? costPrice;
  /// % de comisión del plan actual de la tienda (Decimal: llega como string.) Ej.: `5`.
  final double? commissionPercentage;
  /// Lo que recibe la tienda por unidad al precio de lista: price − comisión (Decimal: llega como string.) Ej.: `5225.48`.
  final double unitNet;
  /// Ganancia por unidad: unitNet − costPrice (negativa = vende a pérdida; null sin costo) (Decimal: llega como string.) Ej.: `1025.48`.
  final double? unitProfit;
  /// unitProfit / price × 100 (Decimal: llega como string.) Ej.: `18.64`.
  final double? marginPercent;

  Json toJson() => {
        'id': id,
        'title': title,
        'description': description,
        if (chatGreeting != null) 'chatGreeting': chatGreeting,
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
        'costPrice': _money(costPrice),
        'commissionPercentage': _money(commissionPercentage),
        'unitNet': _money(unitNet),
        'unitProfit': _money(unitProfit),
        'marginPercent': _money(marginPercent),
      };
}

class OwnerProductDto {
  const OwnerProductDto({
    required this.id,
    required this.title,
    required this.description,
    this.chatGreeting,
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
    this.audience,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.subcategory,
    this.costPrice,
    this.commissionPercentage,
    required this.unitNet,
    this.unitProfit,
    this.marginPercent,
  });

  factory OwnerProductDto.fromJson(Json json) => OwnerProductDto(
        id: asString(json['id']),
        title: asString(json['title']),
        description: asString(json['description']),
        chatGreeting: asStringOrNull(json['chatGreeting']),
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
        audience: asStringOrNull(json['audience']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        subcategory: SubcategoryEntity.fromJson(asJson(json['subcategory'])),
        costPrice: _dblN(json['costPrice']),
        commissionPercentage: _dblN(json['commissionPercentage']),
        unitNet: asDouble(json['unitNet']),
        unitProfit: _dblN(json['unitProfit']),
        marginPercent: _dblN(json['marginPercent']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Samsung Galaxy S23`.
  final String title;
  /// Ej.: `Teléfono nuevo de 256GB`.
  final String description;
  final String? chatGreeting;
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
  final String? audience;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SubcategoryEntity subcategory;
  /// Valor de compra / capital por unidad (solo el dueño). null = sin cargar (Decimal: llega como string.) Ej.: `4200`.
  final double? costPrice;
  /// % de comisión del plan actual de la tienda (Decimal: llega como string.) Ej.: `5`.
  final double? commissionPercentage;
  /// Lo que recibe la tienda por unidad al precio de lista: price − comisión (Decimal: llega como string.) Ej.: `5225.48`.
  final double unitNet;
  /// Ganancia por unidad: unitNet − costPrice (negativa = vende a pérdida; null sin costo) (Decimal: llega como string.) Ej.: `1025.48`.
  final double? unitProfit;
  /// unitProfit / price × 100 (Decimal: llega como string.) Ej.: `18.64`.
  final double? marginPercent;

  Json toJson() => {
        'id': id,
        'title': title,
        'description': description,
        if (chatGreeting != null) 'chatGreeting': chatGreeting,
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
        'costPrice': _money(costPrice),
        'commissionPercentage': _money(commissionPercentage),
        'unitNet': _money(unitNet),
        'unitProfit': _money(unitProfit),
        'marginPercent': _money(marginPercent),
      };
}

class ProductDetailDto {
  const ProductDetailDto({
    required this.id,
    required this.title,
    required this.description,
    this.chatGreeting,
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
    this.audience,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.seller,
    required this.subcategory,
    required this.offers,
  });

  factory ProductDetailDto.fromJson(Json json) => ProductDetailDto(
        id: asString(json['id']),
        title: asString(json['title']),
        description: asString(json['description']),
        chatGreeting: asStringOrNull(json['chatGreeting']),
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
        audience: asStringOrNull(json['audience']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        seller: SellerLocationDto.fromJson(asJson(json['seller'])),
        subcategory: SubcategoryWithCategoryDto.fromJson(asJson(json['subcategory'])),
        offers: [for (final e in asJsonList(json['offers'])) OfferEntity.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Samsung Galaxy S23`.
  final String title;
  /// Ej.: `Teléfono nuevo de 256GB`.
  final String description;
  final String? chatGreeting;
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
  final String? audience;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SellerLocationDto seller;
  final SubcategoryWithCategoryDto subcategory;
  /// Oferta activa vigente: array de 0 o 1 elemento
  final List<OfferEntity> offers;

  Json toJson() => {
        'id': id,
        'title': title,
        'description': description,
        if (chatGreeting != null) 'chatGreeting': chatGreeting,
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
        'seller': seller.toJson(),
        'subcategory': subcategory.toJson(),
        'offers': [for (final e in offers) e.toJson()],
      };
}

class ProductListItemDto {
  const ProductListItemDto({
    required this.id,
    required this.title,
    required this.description,
    this.chatGreeting,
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
    this.audience,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.seller,
    required this.subcategory,
    required this.offers,
  });

  factory ProductListItemDto.fromJson(Json json) => ProductListItemDto(
        id: asString(json['id']),
        title: asString(json['title']),
        description: asString(json['description']),
        chatGreeting: asStringOrNull(json['chatGreeting']),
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
        audience: asStringOrNull(json['audience']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        seller: SellerNameDto.fromJson(asJson(json['seller'])),
        subcategory: SubcategoryWithCategoryDto.fromJson(asJson(json['subcategory'])),
        offers: [for (final e in asJsonList(json['offers'])) OfferEntity.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Samsung Galaxy S23`.
  final String title;
  /// Ej.: `Teléfono nuevo de 256GB`.
  final String description;
  final String? chatGreeting;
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
  final String? audience;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SellerNameDto seller;
  final SubcategoryWithCategoryDto subcategory;
  /// Oferta activa vigente: array de 0 o 1 elemento
  final List<OfferEntity> offers;

  Json toJson() => {
        'id': id,
        'title': title,
        'description': description,
        if (chatGreeting != null) 'chatGreeting': chatGreeting,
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
        'seller': seller.toJson(),
        'subcategory': subcategory.toJson(),
        'offers': [for (final e in offers) e.toJson()],
      };
}

class ProductSearchResponseDto {
  const ProductSearchResponseDto({
    required this.data,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory ProductSearchResponseDto.fromJson(Json json) => ProductSearchResponseDto(
        data: [for (final e in asJsonList(json['data'])) ProductListItemDto.fromJson(e)],
        total: asInt(json['total']),
        page: asInt(json['page']),
        limit: asInt(json['limit']),
      );

  final List<ProductListItemDto> data;
  /// Total de resultados que cumplen los filtros (estimado si responde MeiliSearch) Ej.: `120`.
  final int total;
  /// Eco del page pedido (1 por defecto; no tiene significado cuando se usa cursor) Ej.: `1`.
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

class ProductWithSubcategoryDto {
  const ProductWithSubcategoryDto({
    required this.id,
    required this.title,
    required this.description,
    this.chatGreeting,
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
    this.audience,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.subcategory,
  });

  factory ProductWithSubcategoryDto.fromJson(Json json) => ProductWithSubcategoryDto(
        id: asString(json['id']),
        title: asString(json['title']),
        description: asString(json['description']),
        chatGreeting: asStringOrNull(json['chatGreeting']),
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
        audience: asStringOrNull(json['audience']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        subcategory: SubcategoryEntity.fromJson(asJson(json['subcategory'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Samsung Galaxy S23`.
  final String title;
  /// Ej.: `Teléfono nuevo de 256GB`.
  final String description;
  final String? chatGreeting;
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
  final String? audience;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SubcategoryEntity subcategory;

  Json toJson() => {
        'id': id,
        'title': title,
        'description': description,
        if (chatGreeting != null) 'chatGreeting': chatGreeting,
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
      };
}

class SellerLocationDto {
  final int? followersCount;
  final bool hasWhatsapp;

  const SellerLocationDto({
    this.followersCount,
    this.hasWhatsapp = false,
    required this.storeName,
    this.logoUrl,
    this.department,
    this.city,
  });

  factory SellerLocationDto.fromJson(Json json) => SellerLocationDto(
        hasWhatsapp: asBool(json['hasWhatsapp']),
        followersCount: asIntOrNull(json['followersCount']),
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
      );

  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  final String? logoUrl;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `La Paz`.
  final String? city;

  Json toJson() => {
        'hasWhatsapp': hasWhatsapp,
        'storeName': storeName,
        'logoUrl': logoUrl,
        'department': department?.api,
        'city': city,
      };
}

class SellerNameDto {
  const SellerNameDto({
    required this.storeName,
  });

  factory SellerNameDto.fromJson(Json json) => SellerNameDto(
        storeName: asString(json['storeName']),
      );

  /// Ej.: `Tienda Don Pepe`.
  final String storeName;

  Json toJson() => {
        'storeName': storeName,
      };
}

class ShareConfigDto {
  const ShareConfigDto({
    required this.enabled,
    this.baseUrl,
    this.productUrlTemplate,
    this.storeUrlTemplate,
    this.videoUrlTemplate,
    this.userUrlTemplate,
    this.androidPackage,
    this.androidStoreUrl,
    required this.iosAppIds,
    this.iosStoreUrl,
  });

  factory ShareConfigDto.fromJson(Json json) => ShareConfigDto(
        enabled: asBool(json['enabled']),
        baseUrl: asStringOrNull(json['baseUrl']),
        productUrlTemplate: asStringOrNull(json['productUrlTemplate']),
        storeUrlTemplate: asStringOrNull(json['storeUrlTemplate']),
        videoUrlTemplate: asStringOrNull(json['videoUrlTemplate']),
        userUrlTemplate: asStringOrNull(json['userUrlTemplate']),
        androidPackage: asStringOrNull(json['androidPackage']),
        androidStoreUrl: asStringOrNull(json['androidStoreUrl']),
        iosAppIds: asStringList(json['iosAppIds']),
        iosStoreUrl: asStringOrNull(json['iosStoreUrl']),
      );

  /// false = no mostrar «Compartir» (falta PUBLIC_WEB_URL) Ej.: `True`.
  final bool enabled;
  /// Ej.: `https://jota.bo`.
  final String? baseUrl;
  /// Ej.: `https://jota.bo/p/{productId}`.
  final String? productUrlTemplate;
  /// Ej.: `https://jota.bo/t/{sellerId}`.
  final String? storeUrlTemplate;
  final String? videoUrlTemplate;
  final String? userUrlTemplate;
  /// Ej.: `bo.jota.store`.
  final String? androidPackage;
  /// Ej.: `https://play.google.com/store/apps/details?id=bo.jota.store`.
  final String? androidStoreUrl;
  final List<String> iosAppIds;
  final String? iosStoreUrl;

  Json toJson() => {
        'enabled': enabled,
        'baseUrl': baseUrl,
        'productUrlTemplate': productUrlTemplate,
        'storeUrlTemplate': storeUrlTemplate,
        'videoUrlTemplate': videoUrlTemplate,
        'userUrlTemplate': userUrlTemplate,
        'androidPackage': androidPackage,
        'androidStoreUrl': androidStoreUrl,
        'iosAppIds': iosAppIds,
        'iosStoreUrl': iosStoreUrl,
      };
}

class SubcategoryEntity {
  const SubcategoryEntity({
    required this.id,
    required this.measurementFields,
    required this.name,
    this.imageUrl,
    required this.categoryId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  factory SubcategoryEntity.fromJson(Json json) => SubcategoryEntity(
        id: asString(json['id']),
        measurementFields: asStringList(json['measurementFields']),
        name: asString(json['name']),
        imageUrl: asStringOrNull(json['imageUrl']),
        categoryId: asString(json['categoryId']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Medidas de ropa obligatorias
  final List<String> measurementFields;
  /// Ej.: `Smartphones`.
  final String name;
  final String? imageUrl;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String categoryId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;

  Json toJson() => {
        'id': id,
        'measurementFields': measurementFields,
        'name': name,
        'imageUrl': imageUrl,
        'categoryId': categoryId,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
      };
}

class SubcategoryWithCategoryDto {
  const SubcategoryWithCategoryDto({
    required this.id,
    required this.measurementFields,
    required this.name,
    this.imageUrl,
    required this.categoryId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.category,
  });

  factory SubcategoryWithCategoryDto.fromJson(Json json) => SubcategoryWithCategoryDto(
        id: asString(json['id']),
        measurementFields: asStringList(json['measurementFields']),
        name: asString(json['name']),
        imageUrl: asStringOrNull(json['imageUrl']),
        categoryId: asString(json['categoryId']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        category: CategoryEntity.fromJson(asJson(json['category'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Medidas de ropa obligatorias
  final List<String> measurementFields;
  /// Ej.: `Smartphones`.
  final String name;
  final String? imageUrl;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String categoryId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final CategoryEntity category;

  Json toJson() => {
        'id': id,
        'measurementFields': measurementFields,
        'name': name,
        'imageUrl': imageUrl,
        'categoryId': categoryId,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'category': category.toJson(),
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateCategoryDto {
  const CreateCategoryDto({
    required this.name,
    this.imageUrl,
    this.requiresMeasurements,
  });

  /// Ej.: `Electrónica`.
  final String name;
  /// Ej.: `https://.../categories/uuid.webp`.
  final String? imageUrl;
  /// true para "Ropa": los productos de tiendas de esta categoría deben traer medidas por talla
  final bool? requiresMeasurements;

  Json toJson() => {
        'name': name,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (requiresMeasurements != null) 'requiresMeasurements': requiresMeasurements,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateOfferDto {
  const CreateOfferDto({
    required this.productId,
    required this.discountType,
    required this.discountValue,
    this.endsAt,
    this.salesLimit,
  });

  /// ID del producto (propio y ACTIVE) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String productId;
  /// Tipo de descuento (porcentaje o monto fijo) Ej.: `PERCENTAGE`.
  final OfferDiscountType discountType;
  /// PERCENTAGE: 1–90 (%) · FIXED_AMOUNT: Bs a descontar, menor al precio. Ej.: `15`.
  final int discountValue;
  /// Fecha de fin (ISO-8601). Se exige endsAt y/o salesLimit. Ej.: `2026-10-15T23:59:59.000Z`.
  final DateTime? endsAt;
  /// Límite de unidades vendidas con descuento. Al alcanzarlo la oferta pasa a SOLD_OUT. Ej.: `50`.
  final int? salesLimit;

  Json toJson() => {
        'productId': productId,
        'discountType': discountType.api,
        'discountValue': discountValue,
        if (endsAt != null) 'endsAt': _dateOut(endsAt),
        if (salesLimit != null) 'salesLimit': salesLimit,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateProductDto {
  const CreateProductDto({
    required this.title,
    required this.description,
    this.chatGreeting,
    required this.price,
    this.costPrice,
    required this.stockAvailable,
    required this.department,
    required this.city,
    required this.subcategoryId,
    this.audience,
    required this.imageUrls,
    this.measurements,
    this.variants = const [],
    this.nullFields = const {},
  });

  /// Ej.: `Samsung Galaxy S23`.
  final String title;
  /// Ej.: `Teléfono nuevo de 256GB`.
  final String description;
  final String? chatGreeting;
  /// Ej.: `5500.5`.
  final double price;
  /// Valor de compra / capital invertido por unidad (Bs). PRIVADO: solo lo ve el dueño de la tienda; no sale en el catálogo. Sirve para calcular la ganancia real (`GET /stores/me/earnings`, `GET /orders/my-sales`). Opcional; `null` lo borra. (Decimal: llega como string.) Ej.: `4200`.
  final double? costPrice;
  /// Ej.: `10`.
  final int stockAvailable;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Ej.: `El Alto`.
  final String city;
  /// Ej.: `uuid-subcategoria`.
  final String subcategoryId;
  final String? audience;
  final List<String> imageUrls;
  /// Medidas de ropa por talla, en cm. OBLIGATORIO si la categoría de la tienda requiere medidas (p. ej. Ropa). Las medidas exigidas dependen de la subcategoría: `GET /categories/subcategories/:id/measurement-fields`.
  final Json? measurements;
  final List<ProductVariantDto> variants;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `costPrice`.
  final Set<String> nullFields;

  Json toJson() => {
        'title': title,
        'description': description,
        if (chatGreeting != null) 'chatGreeting': chatGreeting,
        'price': price,
        if (costPrice != null) 'costPrice': _money(costPrice) else if (nullFields.contains('costPrice')) 'costPrice': null,
        'stockAvailable': stockAvailable,
        'department': department.api,
        'city': city,
        'subcategoryId': subcategoryId,
        if (audience != null) 'audience': audience,
        'imageUrls': imageUrls,
        if (measurements != null) 'measurements': measurements,
        if (variants.isNotEmpty) 'variants': [for (final variant in variants) variant.toJson()],
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateSubcategoryDto {
  const CreateSubcategoryDto({
    required this.name,
    this.imageUrl,
    this.measurementFields,
  });

  /// Ej.: `Smartphones`.
  final String name;
  /// Ej.: `https://.../categories/uuid.webp`.
  final String? imageUrl;
  /// Medidas obligatorias de esta prenda (en snake_case). Solo aplica si la categoría requiere medidas
  final List<String>? measurementFields;

  Json toJson() => {
        'name': name,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (measurementFields != null) 'measurementFields': measurementFields,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateCategoryDto {
  const UpdateCategoryDto({
    this.name,
    this.imageUrl,
    this.clearImageUrl = false,
    this.requiresMeasurements,
  });

  /// Ej.: `Electrónica`.
  final String? name;
  /// Ej.: `https://.../categories/uuid.webp`.
  final String? imageUrl;
  final bool clearImageUrl;
  /// true para "Ropa": los productos de tiendas de esta categoría deben traer medidas por talla
  final bool? requiresMeasurements;

  Json toJson() => {
        if (name != null) 'name': name,
        if (clearImageUrl || imageUrl != null) 'imageUrl': clearImageUrl ? null : imageUrl,
        if (requiresMeasurements != null) 'requiresMeasurements': requiresMeasurements,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateProductDto {
  const UpdateProductDto({
    this.title,
    this.description,
    this.chatGreeting,
    this.clearChatGreeting = false,
    this.price,
    this.costPrice,
    this.stockAvailable,
    this.department,
    this.city,
    this.subcategoryId,
    this.audience,
    this.imageUrls,
    this.measurements,
    this.variants = const [],
    this.nullFields = const {},
  });

  /// Ej.: `Samsung Galaxy S23`.
  final String? title;
  /// Ej.: `Teléfono nuevo de 256GB`.
  final String? description;
  final String? chatGreeting;
  final bool clearChatGreeting;
  /// Ej.: `5500.5`.
  final double? price;
  /// Valor de compra / capital invertido por unidad (Bs). PRIVADO: solo lo ve el dueño de la tienda; no sale en el catálogo. Sirve para calcular la ganancia real (`GET /stores/me/earnings`, `GET /orders/my-sales`). Opcional; `null` lo borra. (Decimal: llega como string.) Ej.: `4200`.
  final double? costPrice;
  /// Ej.: `10`.
  final int? stockAvailable;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `El Alto`.
  final String? city;
  /// Ej.: `uuid-subcategoria`.
  final String? subcategoryId;
  final String? audience;
  final List<String>? imageUrls;
  /// Medidas de ropa por talla, en cm. OBLIGATORIO si la categoría de la tienda requiere medidas (p. ej. Ropa). Las medidas exigidas dependen de la subcategoría: `GET /categories/subcategories/:id/measurement-fields`.
  final Json? measurements;
  final List<ProductVariantDto> variants;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `costPrice`.
  final Set<String> nullFields;

  Json toJson() => {
        if (title != null) 'title': title,
        if (description != null) 'description': description,
        if (chatGreeting != null || clearChatGreeting) 'chatGreeting': chatGreeting,
        if (price != null) 'price': price,
        if (costPrice != null) 'costPrice': _money(costPrice) else if (nullFields.contains('costPrice')) 'costPrice': null,
        if (stockAvailable != null) 'stockAvailable': stockAvailable,
        if (department != null) 'department': department!.api,
        if (city != null) 'city': city,
        if (subcategoryId != null) 'subcategoryId': subcategoryId,
        if (audience != null) 'audience': audience,
        if (imageUrls != null) 'imageUrls': imageUrls,
        if (measurements != null) 'measurements': measurements,
        if (variants.isNotEmpty) 'variants': [for (final variant in variants) variant.toJson()],
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateProductStatusDto {
  const UpdateProductStatusDto({
    required this.status,
  });

  /// ACTIVE = publicar/reactivar · PAUSED = ocultar temporalmente. Ej.: `PAUSED`.
  final ProductStatus status;

  Json toJson() => {
        'status': status.api,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateSubcategoryDto {
  const UpdateSubcategoryDto({
    this.name,
    this.imageUrl,
    this.measurementFields,
  });

  /// Ej.: `Smartphones`.
  final String? name;
  /// Ej.: `https://.../categories/uuid.webp`.
  final String? imageUrl;
  /// Medidas obligatorias de esta prenda (en snake_case). Solo aplica si la categoría requiere medidas
  final List<String>? measurementFields;

  Json toJson() => {
        if (name != null) 'name': name,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (measurementFields != null) 'measurementFields': measurementFields,
      };
}

class ProductVariantDto {
  const ProductVariantDto({this.id, this.size, this.price, required this.stockAvailable});

  factory ProductVariantDto.fromJson(Json json) => ProductVariantDto(
    id: asStringOrNull(json['id']),
    size: asStringOrNull(json['size']),
    price: _dblN(json['price']),
    stockAvailable: asInt(json['stockAvailable']),
  );

  final String? id;
  final String? size;
  final double? price;
  final int stockAvailable;

  Json toJson() => {
    if (id != null) 'id': id,
    if (size != null) 'size': size,
    if (price != null) 'price': price,
    'stockAvailable': stockAvailable,
  };
}
