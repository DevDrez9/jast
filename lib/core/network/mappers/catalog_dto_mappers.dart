import '../../../features/catalog/presentation/models/catalog_models.dart';
import '../../../features/offers_ranking/domain/offer_model.dart';
import '../../constants/app_enums.dart';
import '../../constants/delivery_zones.dart';
import '../../constants/enum_codec.dart';
import '../../models/commerce_models.dart';
import 'commerce_dto_mappers.dart' show DeliveryZoneViewEntityMapper;
import '../../utils/status_labels.dart';
import '../dto/dto.dart';
import '../json_utils.dart';

// DTOs del catálogo → modelos de la app.

// ── Categorías ─────────────────────────────────────────────────────────

extension SubcategoryEntityMapper on SubcategoryEntity {
  Subcategory toDomain() => Subcategory(id: id, name: name, categoryId: categoryId, imageUrl: imageUrl ?? '', measurementFields: measurementFields);
}

extension CategoryWithSubcategoriesDtoMapper on CategoryWithSubcategoriesDto {
  Category toDomain() => Category(
        id: id,
        name: name,
        imageUrl: imageUrl ?? '',
        requiresMeasurements: requiresMeasurements,
        subcategories: [for (final s in subcategories) s.toDomain()],
      );
}

/// Etiquetas de las medidas que acepta el backend (`allowed`).
const Map<String, String> kMeasurementLabels = {
  'largo': 'Largo',
  'ancho': 'Ancho',
  'ancho_pecho': 'Ancho de pecho',
  'busto': 'Busto',
  'hombros': 'Hombros',
  'largo_manga': 'Largo de manga',
  'ancho_manga': 'Ancho de manga',
  'contorno_cuello': 'Contorno de cuello',
  'cintura': 'Cintura',
  'cadera': 'Cadera',
  'tiro': 'Tiro',
  'entrepierna': 'Entrepierna',
  'ancho_pierna': 'Ancho de pierna',
  'ancho_basta': 'Ancho de basta',
  'largo_pie': 'Largo del pie',
};

MeasurementField measurementField(String key) {
  final text = key.replaceAll('_', ' ');
  return MeasurementField(key: key, label: kMeasurementLabels[key] ?? (text.isEmpty ? key : '${text[0].toUpperCase()}${text.substring(1)}'));
}

extension MeasurementFieldsDtoMapper on MeasurementFieldsDto {
  List<MeasurementField> toDomain() => [for (final k in requiredFields) measurementField(k)];
}

// ── Productos ──────────────────────────────────────────────────────────

/// `measurements` del backend: `{ unit, sizes: { talla: { campo: cm } }, notes }`.
ProductMeasurements? measurementsFromJson(Json? json) {
  if (json == null) return null;
  final raw = asJson(json['sizes']);
  if (raw.isEmpty) return null;
  return ProductMeasurements(
    unit: asString(json['unit'], 'cm'),
    notes: asStringOrNull(json['notes']),
    sizes: {
      for (final e in raw.entries) e.key: {for (final f in asJson(e.value).entries) f.key: asDouble(f.value)},
    },
  );
}

Json? measurementsToJson(ProductMeasurements? m) {
  if (m == null || m.isEmpty) return null;
  return {
    'unit': m.unit,
    'sizes': m.sizes,
    if (m.notes != null && m.notes!.trim().isNotEmpty) 'notes': m.notes,
  };
}

/// Precio con la primera oferta ACTIVE: PERCENTAGE → price × (1 − v/100);
/// FIXED_AMOUNT → price − v; mínimo 1 Bs (igual que el backend).
OfferDetails? activeOfferFrom(double price, List<OfferEntity> offers) {
  for (final o in offers) {
    if (o.status != OfferStatus.active) continue;
    var finalPrice = o.discountType == OfferDiscountType.percentage ? price * (1 - o.discountValue / 100) : price - o.discountValue;
    if (finalPrice < 1) finalPrice = 1;
    return OfferDetails(
      offerPrice: (finalPrice * 100).roundToDouble() / 100,
      endDate: o.endsAt,
      isPercentage: o.discountType == OfferDiscountType.percentage,
    );
  }
  return null;
}

Product _product({
  int? sellerFollowersCount,
  bool hasWhatsapp = false,
  required String id,
  required String title,
  required String description,
  String? chatGreeting,
  required double price,
  required int stockAvailable,
  required List<String> imageUrls,
  required Json? measurements,
  required DateTime? publishedAt,
  required DateTime? createdAt,
  required int viewCount,
  required BolivianDepartment? department,
  required String city,
  required ProductStatus status,
  required String sellerId,
  required String subcategoryId,
  String? audience,
  required String categoryId,
  required List<OfferEntity> offers,
  double? costPrice,
  double? commissionPercentage,
}) {
  final m = measurementsFromJson(measurements);
  final created = createdAt ?? publishedAt;
  return Product(
    sellerFollowersCount: sellerFollowersCount,
    hasWhatsapp: hasWhatsapp,
    id: id,
    title: title,
    description: description,
    chatGreeting: chatGreeting,
    price: price,
    imageUrls: imageUrls,
    sellerId: sellerId,
    subcategoryId: subcategoryId,
    audience: audience,
    categoryId: categoryId,
    department: (department ?? BolivianDepartment.laPaz).label,
    city: city,
    stockAvailable: stockAvailable,
    status: status,
    activeOffer: activeOfferFrom(price, offers),
    measurements: m,
    variants: m == null ? const [] : m.sizes.keys.toList(),
    publishedAt: publishedAt,
    viewCount: viewCount,
    isNew: created != null && DateTime.now().difference(created).inDays < 14,
    costPrice: costPrice,
    commissionPercentage: commissionPercentage,
  );
}

/// Producto mínimo cuando la respuesta solo trae un resumen
/// (`PurchaseProductDto`, `SaleProductDto`, `QuoteItemDto`…). Los
/// listados de productos (catálogo, tienda, favoritos) usan `productFromJson`
/// de `features/catalog/data/catalog_mappers.dart`, que lee la tarjeta. Si el catálogo ya tiene el producto completo,
/// conviene usar ese.
Product productStub({
  required String id,
  required String title,
  double price = 0,
  List<String> imageUrls = const [],
  String sellerId = '',
  int stockAvailable = 0,
  BolivianDepartment? department,
  String city = '',
  ProductStatus status = ProductStatus.active,
  List<OfferEntity> offers = const [],
}) =>
    _product(
      id: id, title: title, description: '', price: price, stockAvailable: stockAvailable, imageUrls: imageUrls,
      measurements: null, publishedAt: null, createdAt: null, viewCount: 0, department: department, city: city,
      status: status, sellerId: sellerId, subcategoryId: '', categoryId: '', offers: offers,
    ).copyWith(isSummary: true);

extension OrderProductDtoMapper on OrderProductDto {
  Product toDomain() => _product(
        id: id, title: title, description: description, price: price, stockAvailable: stockAvailable, imageUrls: imageUrls,
        measurements: measurements, publishedAt: publishedAt, createdAt: createdAt, viewCount: viewCount, department: department,
        city: city, status: status, sellerId: sellerId, subcategoryId: subcategoryId, categoryId: '', offers: const [],
      );
}

/// Portada (`GET /home/featured`, v3): cada ítem es un producto o una tienda
/// según `type`. `sponsored` = destacado pagado vigente.
extension HomeFeaturedItemDtoMapper on HomeFeaturedItemDto {
  /// Solo con `type=products`.
  Product toProduct() => _product(
        id: id, title: title ?? '', description: '', price: price ?? 0, stockAvailable: stockAvailable ?? 0,
        imageUrls: imageUrls ?? const [], measurements: null, publishedAt: publishedAt, createdAt: publishedAt,
        viewCount: viewCount, department: department, city: city ?? '', status: ProductStatus.active,
        sellerId: sellerId ?? '', subcategoryId: '', categoryId: '', offers: offers ?? const [],
      ).copyWith(isSummary: true, purchasable: purchasable, unavailableReason: unavailableReason);

  /// Solo con `type=stores`.
  SellerData toStore() => SellerData(
        sellerId: id,
        storeName: storeName ?? '',
        storeIconUrl: logoUrl ?? '',
        bannerUrl: bannerUrl,
        rating: 0,
        reviewsCount: 0,
        city: city ?? '',
        isOfficial: isVerified ?? false,
      );
}

extension ProductDetailDtoMapper on ProductDetailDto {
  Product toDomain() => _product(
        sellerFollowersCount: seller.followersCount,
        hasWhatsapp: seller.hasWhatsapp,
        audience: audience,
        id: id, title: title, description: description, chatGreeting: chatGreeting, price: price, stockAvailable: stockAvailable, imageUrls: imageUrls,
        measurements: measurements, publishedAt: publishedAt, createdAt: createdAt, viewCount: viewCount, department: department,
        city: city, status: status, sellerId: sellerId, subcategoryId: subcategoryId, categoryId: subcategory.categoryId, offers: offers,
      );
}

/// `GET /products/mine`: trae `costPrice` y la comisión del plan actual
/// (`unitNet`, `unitProfit` y `marginPercent` se recalculan con
/// `Product.profitWith`, con la misma fórmula que el backend).
extension OwnProductDtoMapper on OwnProductDto {
  Product toDomain() => _product(
        id: id, title: title, description: description, chatGreeting: chatGreeting, price: price, stockAvailable: stockAvailable, imageUrls: imageUrls,
        audience: audience,
        measurements: measurements, publishedAt: publishedAt, createdAt: createdAt, viewCount: viewCount, department: department,
        city: city, status: status, sellerId: sellerId, subcategoryId: subcategoryId, categoryId: subcategory.categoryId, offers: offers,
        costPrice: costPrice, commissionPercentage: commissionPercentage,
      );
}

/// Respuesta de `DELETE /products/:id` y `PATCH /products/:id/status`.
extension ProductWithSubcategoryDtoMapper on ProductWithSubcategoryDto {
  Product toDomain() => _product(
        id: id, title: title, description: description, chatGreeting: chatGreeting, price: price, stockAvailable: stockAvailable, imageUrls: imageUrls,
        audience: audience,
        measurements: measurements, publishedAt: publishedAt, createdAt: createdAt, viewCount: viewCount, department: department,
        city: city, status: status, sellerId: sellerId, subcategoryId: subcategoryId, categoryId: subcategory.categoryId, offers: const [],
      );
}

/// v4: respuesta de `POST /products` y `PATCH /products/:id` (dueño: con
/// `costPrice` y la ganancia por unidad).
extension OwnerProductDtoMapper on OwnerProductDto {
  Product toDomain() => _product(
        id: id, title: title, description: description, chatGreeting: chatGreeting, price: price, stockAvailable: stockAvailable, imageUrls: imageUrls,
        audience: audience,
        measurements: measurements, publishedAt: publishedAt, createdAt: createdAt, viewCount: viewCount, department: department,
        city: city, status: status, sellerId: sellerId, subcategoryId: subcategoryId, categoryId: subcategory.categoryId, offers: const [],
        costPrice: costPrice, commissionPercentage: commissionPercentage,
      );
}

extension ProductVariantMapper on ProductVariantDto {
  ProductVariant toDomain() => ProductVariant(id: id, size: size, price: price, stockAvailable: stockAvailable);
}

ProductVariantDto productVariantDtoFrom(ProductVariant variant, {bool includeId = true}) =>
    ProductVariantDto(id: includeId ? variant.id : null, size: variant.size,
        price: variant.price, stockAvailable: variant.stockAvailable);

/// Producto (de la app) → CreateProductDto.
CreateProductDto createProductDtoFrom(Product p) => CreateProductDto(
      title: p.title,
      description: p.description,
      chatGreeting: p.chatGreeting,
      price: p.price,
      stockAvailable: p.stockAvailable,
      department: _departmentFromLabel(p.department),
      city: p.city,
      subcategoryId: p.subcategoryId,
      audience: p.audience,
      imageUrls: p.imageUrls,
      measurements: measurementsToJson(p.measurements),
      costPrice: p.costPrice,
      variants: [for (final variant in p.productVariants) productVariantDtoFrom(variant, includeId: false)],
    );

/// Producto (de la app) → `UpdateProductDto` (manda todos los campos editables).
UpdateProductDto updateProductDtoFrom(Product p) => UpdateProductDto(
      clearChatGreeting: p.chatGreeting == null,
      title: p.title,
      description: p.description,
      chatGreeting: p.chatGreeting,
      price: p.price,
      stockAvailable: p.stockAvailable,
      department: _departmentFromLabel(p.department),
      city: p.city,
      subcategoryId: p.subcategoryId,
      audience: p.audience,
      imageUrls: p.imageUrls,
      measurements: measurementsToJson(p.measurements),
      costPrice: p.costPrice,
      variants: [for (final variant in p.productVariants) productVariantDtoFrom(variant)],
    );

/// Body de `PATCH /products/:id`. Si el dueño borró el valor de compra se
/// manda `costPrice: null` explícito (`toJson` omite los nulos).
Json updateProductBodyFrom(Product p, {bool clearCostPrice = false}) {
  final body = updateProductDtoFrom(p).toJson();
  if (clearCostPrice) body['costPrice'] = null;
  return body;
}

BolivianDepartment _departmentFromLabel(String label) {
  for (final d in BolivianDepartment.values) {
    if (d.label == label || d.api == label) return d;
  }
  return BolivianDepartment.laPaz;
}

// ── Ofertas ────────────────────────────────────────────────────────────

extension OfferEntityMapper on OfferEntity {
  Offer toDomain() => Offer(
        id: id,
        productId: productId,
        discountType: discountType,
        value: discountValue,
        endDate: endsAt ?? startsAt.add(const Duration(days: 30)),
        unitLimit: salesLimit,
        soldUnits: unitsSold,
        status: status,
      );
}

/// Oferta (de la app) → `CreateOfferDto`.
CreateOfferDto createOfferDtoFrom(Offer o) => CreateOfferDto(
      productId: o.productId,
      discountType: o.discountType,
      // v3: `discountValue` entero (porcentaje 1 a 90 o monto fijo en Bs).
      discountValue: o.value.round(),
      endsAt: o.endDate,
      salesLimit: o.unitLimit,
    );

// ── Tiendas ────────────────────────────────────────────────────────────

extension PublicStoreDtoMapper on PublicStoreDto {
  /// [pickup]: dirección de recojo (la ficha pública no la trae). Trae
  /// `description` («Sobre la tienda») y `viewCount` (visitas).
  SellerData toDomain({StorePickup? pickup, List<StoreBusiness> businesses = const []}) => SellerData(
        businesses: businesses,
        sellerId: id,
        storeName: storeName,
        storeIconUrl: logoUrl ?? '',
        bannerUrl: bannerUrl,
        followersCount: followersCount,
        rating: averageRating,
        reviewsCount: totalReviews,
        city: city ?? '',
        about: description ?? '',
        address: pickup?.oneLine ?? '',
        publicPoint: mapSettings.point,
        publicAddress: mapSettings.publicAddress,
        hasWhatsapp: hasWhatsapp,
        isOfficial: isVerified,
        viewCount: viewCount,
      );
}

extension TopRatedStoreDtoMapper on TopRatedStoreDto {
  SellerData toDomain() => SellerData(
        sellerId: sellerId,
        storeName: storeName,
        storeIconUrl: logoUrl ?? '',
        bannerUrl: bannerUrl,
        rating: averageRating,
        reviewsCount: totalReviews,
        city: city ?? '',
        isOfficial: true, // el ranking solo incluye tiendas con KYC aprobado
      );
}

extension RiderPickupStoreDtoMapper on RiderPickupStoreDto {
  /// Recojo de la tienda (v4: zona + pin). null si todavía no configuró nada.
  StorePickup? toPickup() {
    if (pickupZone == null && pickupLat == null) return null;
    return StorePickup(
      department: department ?? pickupZone?.department ?? BolivianDepartment.laPaz,
      city: DeliveryZones.normalizeCity(city ?? pickupZone?.city ?? ''),
      pickupZone: pickupZone?.toDomain(),
      lat: pickupLat,
      lng: pickupLng,
      reference: pickupReference,
      phone: pickupPhone,
      hours: pickupHours,
    );
  }
}

/// Recojo (de la app) → campos `pickup*` de `UpdateStoreProfileDto` (v4:
/// `pickupZoneId` + `pickupLat` + `pickupLng`, sin dirección escrita).
UpdateStoreProfileDto storePickupDtoFrom(StorePickup p) => UpdateStoreProfileDto(
      department: p.department,
      city: p.city,
      pickupZoneId: p.pickupZone?.id,
      pickupLat: p.lat,
      pickupLng: p.lng,
      pickupReference: p.reference,
      pickupPhone: p.phone,
      pickupHours: p.hours,
    );

extension BankDetailsMaskedDtoMapper on BankDetailsMaskedDto {
  BankDetail? toDomain() {
    if (bankName == null || accountNumber == null) return null;
    return BankDetail(bankName: bankName!, bankCode: bankCode ?? '', accountNumber: accountNumber!, bankAccount: bankAccount);
  }
}
