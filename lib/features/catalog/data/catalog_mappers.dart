import '../../../core/constants/app_enums.dart';
import '../../../core/constants/enum_codec.dart';
import '../../../core/network/json_utils.dart';
import '../../../core/network/dto/store_discovery.dart';
import '../../../core/network/dto/dto.dart' show ProductVariantDto, storeCategoriesFromJson;
import '../../../core/network/mappers/catalog_dto_mappers.dart'
    show ProductVariantMapper, productVariantDtoFrom, measurementsFromJson, measurementsToJson;
import '../../../core/utils/status_labels.dart';
import '../presentation/models/catalog_mock_data.dart';
import '../presentation/models/catalog_models.dart';

/// Conversión JSON del backend → modelos de la app (catálogo y tiendas).

BolivianDepartment departmentFromLabel(String label) {
  for (final d in BolivianDepartment.values) {
    if (d.label == label || d.api == label) return d;
  }
  return BolivianDepartment.laPaz;
}

Subcategory subcategoryFromJson(Json j) => Subcategory(
      id: asString(j['id']),
      name: asString(j['name']),
      categoryId: asString(j['categoryId']),
      imageUrl: asString(j['imageUrl']),
      measurementFields: asStringList(j['measurementFields']),
    );

/// CategoryWithSubcategoriesDto / CategoryEntity.
Category categoryFromJson(Json j) => Category(
      id: asString(j['id']),
      name: asString(j['name']),
      imageUrl: asString(j['imageUrl']),
      subcategories: [for (final s in asJsonList(j['subcategories'])) subcategoryFromJson(s)],
      requiresMeasurements: asBool(j['requiresMeasurements']),
    );

/// Precio con la oferta activa (`offers[0]`): PERCENTAGE → price × (1 −
/// v/100); FIXED_AMOUNT → price − v; mínimo 1 Bs.
OfferDetails? _offerFrom(double price, List<Json> offers) {
  for (final o in offers) {
    if (asString(o['status'], 'ACTIVE') != 'ACTIVE') continue;
    final value = asDouble(o['discountValue']);
    final type = enumFromApi(OfferDiscountType.values, o['discountType'], OfferDiscountType.percentage);
    var finalPrice = type == OfferDiscountType.percentage ? price * (1 - value / 100) : price - value;
    if (finalPrice < 1) finalPrice = 1;
    finalPrice = (finalPrice * 100).roundToDouble() / 100;
    return OfferDetails(
      offerPrice: finalPrice,
      endDate: asDate(o['endsAt']),
      isPercentage: type == OfferDiscountType.percentage,
    );
  }
  return null;
}

/// Producto del backend → modelo de la app. Acepta los dos formatos:
///
/// * **Tarjeta** (`GET /products`, `/stores/:id/catalog`, favoritos; desde el
///   26-10): `imageUrl`, `offer` (con `discountPrice` ya calculado), `seller`
///   con `averageRating`/`totalReviews`/`isVerified`, `categoryId`, `hasSizes`.
///   No trae descripción ni medidas.
/// * **Completo** (`GET /products/:id`, `/products/mine`, crear/editar):
///   `imageUrls`, `offers[]`, `measurements`, `sizes`, `subcategory.category`.
///
/// Registra la tienda en el directorio (nombre, logo y calificación) para que
/// las tarjetas muestren su nombre y estrellas ([registerSeller] = false en
/// los datos del demo, que arman el directorio por su cuenta).
Product productFromJson(Json j, {bool registerSeller = true}) {
  final price = asDouble(j['price']);
  final seller = asJsonOrNull(j['seller']);
  final sellerId = asString(j['sellerId'] ?? seller?['id']);
  if (registerSeller && seller != null && seller['storeName'] != null && sellerId.isNotEmpty) {
    final known = CatalogMockData.sellerOf(sellerId);
    final hasRating = seller.containsKey('averageRating');
    CatalogMockData.registerSeller(SellerData(
      sellerId: sellerId,
      storeName: asString(seller['storeName']),
      categories: known?.categories ?? storeCategoriesFromJson(seller),
      storeIconUrl: asString(seller['logoUrl'], known?.storeIconUrl ?? ''),
      bannerUrl: asStringOrNull(seller['bannerUrl']) ?? known?.bannerUrl,
      rating: hasRating ? asDouble(seller['averageRating']) : (known?.rating ?? 0),
      reviewsCount: seller.containsKey('totalReviews') ? asInt(seller['totalReviews']) : (known?.reviewsCount ?? 0),
      city: asString(seller['city'], known?.city ?? ''),
      about: known?.about ?? '',
      address: known?.address ?? '',
      publicPoint: known?.publicPoint,
      publicAddress: known?.publicAddress,
      hasWhatsapp: seller.containsKey('hasWhatsapp')
          ? asBool(seller['hasWhatsapp'])
          : (known?.hasWhatsapp ?? false),
      userId: known?.userId,
      businesses: known?.businesses ?? const [],
      productsCount: known?.productsCount,
      createdAt: known?.createdAt,
      followersCount: asIntOrNull(seller['followersCount']) ?? known?.followersCount,
      isOfficial: seller.containsKey('isVerified') ? asBool(seller['isVerified']) : (known?.isOfficial ?? false),
      viewCount: known?.viewCount ?? 0,
    ));
  }
  final sub = asJsonOrNull(j['subcategory']);
  final publishedAt = asDate(j['publishedAt']);
  final createdAt = asDate(j['createdAt']) ?? publishedAt;
  final images = asStringList(j['imageUrls']);
  final cover = asStringOrNull(j['imageUrl']);
  final measurements = measurementsFromJson(asJsonOrNull(j['measurements']));
  final sizes = asStringList(j['sizes']);
  final cardOffer = asJsonOrNull(j['offer']);
  final business = asJsonOrNull(j['business']);
  return Product(
    hasWhatsapp: asBool(seller?['hasWhatsapp']),
    business: business == null ? null : StoreBusiness.fromJson(business),
    businessId: asStringOrNull(j['businessId'] ?? business?['id']),
    id: asString(j['id']),
    title: asString(j['title']),
    audience: asStringOrNull(j['audience']),
    description: asString(j['description']),
    chatGreeting: asStringOrNull(j['chatGreeting']),
    price: price,
    imageUrls: images.isNotEmpty ? images : [if (cover != null && cover.isNotEmpty) cover],
    sellerId: sellerId,
    subcategoryId: asString(j['subcategoryId'] ?? sub?['id']),
    categoryId: asString(j['categoryId'] ?? sub?['categoryId'] ?? asJsonOrNull(sub?['category'])?['id']),
    department: enumFromApi(BolivianDepartment.values, j['department'], BolivianDepartment.laPaz).label,
    city: asString(j['city']),
    stockAvailable: asInt(j['stockAvailable']),
    status: enumFromApi(ProductStatus.values, j['status'], ProductStatus.active),
    activeOffer: cardOffer != null ? _offerFromCard(price, cardOffer) : _offerFrom(price, asJsonList(j['offers'])),
    measurements: measurements,
    productVariants: [for (final v in asJsonList(j['variants'])) ProductVariantDto.fromJson(v).toDomain()],
    variants: sizes.isNotEmpty ? sizes : (measurements?.sizes.keys.toList() ?? const []),
    hasSizes: asBool(j['hasSizes']) || sizes.isNotEmpty || (measurements != null && !measurements.isEmpty),
    isSummary: !j.containsKey('description'),
    publishedAt: publishedAt,
    viewCount: asInt(j['viewCount']),
    isNew: createdAt != null && DateTime.now().difference(createdAt).inDays < 14,
    // Solo en /products/mine y al crear/editar (privado del dueño).
    costPrice: j['costPrice'] == null ? null : asDouble(j['costPrice']),
    commissionPercentage: j['commissionPercentage'] == null ? null : asDouble(j['commissionPercentage']),
    purchasable: j['purchasable'] == null ? true : asBool(j['purchasable']),
    unavailableReason: asStringOrNull(j['unavailableMessage']) ?? asStringOrNull(j['unavailableReason']),
  );
}

/// `offer` de la tarjeta: el back ya manda `discountPrice` con la misma
/// cuenta del checkout. Si faltara, se calcula con `discountType`/`discountValue`.
OfferDetails? _offerFromCard(double price, Json o) {
  final discount = o['discountPrice'];
  if (discount != null) {
    return OfferDetails(
      offerPrice: asDouble(discount),
      endDate: asDate(o['endsAt']),
      isPercentage: enumFromApi(OfferDiscountType.values, o['discountType'], OfferDiscountType.percentage) ==
          OfferDiscountType.percentage,
    );
  }
  return _offerFrom(price, [o]);
}

/// CreateProductDto / UpdateProductDto (solo campos declarados: el backend
/// rechaza propiedades de más). `costPrice` va si hay valor; con
/// [clearCostPrice] se manda `null` para borrarlo (PATCH).
Json productToJson(
  Product p, {
  bool clearCostPrice = false,
  bool clearAudience = false,
  bool includeVariantIds = true,
  bool clearChatGreeting = false,
  bool clearMeasurements = false,
}) => {
      if (p.productVariants.isNotEmpty) 'variants': [
        for (final variant in p.productVariants) productVariantDtoFrom(variant, includeId: includeVariantIds).toJson(),
      ],
      'title': p.title,
      if (p.audience != null || clearAudience) 'audience': p.audience,
      'description': p.description,
      if (p.chatGreeting != null || clearChatGreeting) 'chatGreeting': p.chatGreeting,
      'price': p.price,
      'stockAvailable': p.stockAvailable,
      'department': departmentFromLabel(p.department).api,
      'city': p.city,
      'subcategoryId': p.subcategoryId,
      if (p.businessId != null || p.clearBusiness) 'businessId': p.businessId,
      'imageUrls': p.imageUrls,
      if (measurementsToJson(p.measurements) case final m?) 'measurements': m
      else if (clearMeasurements) 'measurements': null,
      if (p.costPrice != null || clearCostPrice) 'costPrice': p.costPrice,
    };

/// PublicStoreDto → directorio de tiendas.
SellerData sellerFromPublicStore(Json j) => SellerData(
      hasWhatsapp: asBool(j['hasWhatsapp']),
      sellerId: asString(j['id']),
      userId: asStringOrNull(j['userId']),
      storeName: asString(j['storeName']),
      categories: storeCategoriesFromJson(j),
      storeIconUrl: asString(j['logoUrl']),
  bannerUrl: asStringOrNull(j['bannerUrl']),
      rating: asDouble(j['averageRating']),
      reviewsCount: asInt(j['totalReviews']),
      city: asString(j['city']),
      about: asString(j['description']),
      businesses: asJsonList(j['businesses']).map(StoreBusiness.fromJson).toList(),
      productsCount: asIntOrNull(j['productsCount'] ?? j['activeProducts']),
      followersCount: asIntOrNull(j['followersCount']),
      createdAt: asDate(j['createdAt']),
      address: asString(j['publicAddress']),
      publicPoint: StoreMapSettingsDto.fromJson(j).point,
      publicAddress: asStringOrNull(j['publicAddress']),
      isOfficial: asBool(j['isVerified']),
      viewCount: asInt(j['viewCount']),
    );

/// TopRatedStoreDto → directorio de tiendas.
SellerData sellerFromTopRated(Json j) => SellerData(
      sellerId: asString(j['sellerId']),
      storeName: asString(j['storeName']),
      categories: storeCategoriesFromJson(j),
      storeIconUrl: asString(j['logoUrl']),
  bannerUrl: asStringOrNull(j['bannerUrl']),
      rating: asDouble(j['averageRating']),
      reviewsCount: asInt(j['totalReviews']),
      city: asString(j['city']),
      isOfficial: true, // el ranking solo incluye tiendas con KYC aprobado
    );
