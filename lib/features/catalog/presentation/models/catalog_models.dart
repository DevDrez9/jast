import '../../../../core/constants/app_enums.dart';
import '../../../../core/models/zone_models.dart';
import '../../../../core/network/dto/dto.dart' show IdNameDto;
import '../../../../core/utils/formatters.dart';

const audienceLabels = {
  'WOMEN': 'Mujer',
  'MEN': 'Hombre',
  'KIDS': 'Niños',
  'UNISEX': 'Unisex',
};

class OfferDetails {
  final double offerPrice;
  final DateTime? endDate;

  /// La tienda cargó un porcentaje; si no, un monto fijo en Bs.
  final bool isPercentage;

  OfferDetails({
    required this.offerPrice,
    this.endDate,
    this.isPercentage = true,
  });
}

class StoreBusiness {
  const StoreBusiness({required this.id, required this.name, this.color='berry', this.icon='store', this.logoUrl, this.description, this.productsCount});
  final String id, name, color, icon;
  final String? logoUrl, description;
  final int? productsCount;
  factory StoreBusiness.fromJson(Map<String,dynamic> j) => StoreBusiness(
    id: j['id'] as String? ?? '', name: j['name'] as String? ?? '',
    color: j['color'] as String? ?? 'berry', icon: j['icon'] as String? ?? 'store',
    logoUrl: j['logoUrl'] as String?, description: j['description'] as String?,
    productsCount: (j['productsCount'] as num?)?.toInt(),
  );
}

class SellerData {
  final List<StoreBusiness> businesses;
  final int? productsCount;
  final DateTime? createdAt;
  final String sellerId;
  final String? userId;
  final String storeName;
  final List<IdNameDto> categories;
  final String storeIconUrl;
  final String? bannerUrl;
  final double rating;
  final int reviewsCount;
  final String city;
  final String about;
  final String address;
  final GeoPoint? publicPoint;
  final String? publicAddress;
  final bool hasWhatsapp;
  final bool isOfficial;

  /// Visitas a la tienda (`viewCount` de `GET /stores/:sellerId`).
  final int viewCount;

  final int? followersCount;

  SellerData({
    this.businesses = const [], this.productsCount, this.createdAt,
    this.followersCount,
    this.categories = const [],
    required this.sellerId,
    this.userId,
    required this.storeName,
    required this.storeIconUrl,
    this.bannerUrl,
    required this.rating,
    required this.reviewsCount,
    this.city = '',
    this.about = '',
    this.address = '',
    this.publicPoint,
    this.publicAddress,
    this.hasWhatsapp = false,
    this.isOfficial = false,
    this.viewCount = 0,
  });
}

/// Medidas por talla de ropa o calzado (`measurements`):
/// `{ unit: "cm", sizes: { "M": { "largo": 70 } }, notes }`. Valores en cm
/// (> 0 y ≤ 300), máximo 20 tallas, solo los campos de la subcategoría.
/// Tallas en orden lógico: XXS…XXXL, luego números de menor a mayor
/// (28, 30, 40…) y el resto como vienen. El back las manda en el orden en
/// que se cargaron («L, S, XS»; prueba 29-10).
List<String> sortSizes(Iterable<String> sizes) {
  const letters = ['XXXS', 'XXS', 'XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL', 'XXXXL'];
  int rank(String s) {
    final up = s.trim().toUpperCase().replaceAll(' ', '');
    final i = letters.indexOf(up == '2XL' ? 'XXL' : up == '3XL' ? 'XXXL' : up);
    if (i >= 0) return i;
    return 100;
  }
  final list = sizes.toList();
  final original = {for (var i = 0; i < list.length; i++) list[i]: i};
  list.sort((a, b) {
    final ra = rank(a), rb = rank(b);
    if (ra != rb) return ra.compareTo(rb);
    final na = double.tryParse(a.replaceAll(',', '.')), nb = double.tryParse(b.replaceAll(',', '.'));
    if (na != null && nb != null) return na.compareTo(nb);
    if (na != null) return -1;
    if (nb != null) return 1;
    return original[a]!.compareTo(original[b]!);
  });
  return list;
}

class ProductMeasurements {
  const ProductMeasurements({required this.sizes, this.unit = 'cm', this.notes});

  final String unit;
  final Map<String, Map<String, double>> sizes;
  final String? notes;

  static const int maxSizes = 20;
  static const double maxValue = 300;

  bool get isEmpty => sizes.isEmpty;

  /// Campos usados en alguna talla, en orden de aparición.
  List<String> get fields {
    final out = <String>[];
    for (final m in sizes.values) {
      for (final k in m.keys) {
        if (!out.contains(k)) out.add(k);
      }
    }
    return out;
  }
}

/// Campo de medida de una subcategoría
/// (`GET /categories/subcategories/:id/measurement-fields`).
class MeasurementField {
  const MeasurementField({required this.key, required this.label});
  final String key;
  final String label;
}

class Product {
  final StoreBusiness? business;
  final String? businessId;
  final bool clearBusiness;
  final int? sellerFollowersCount;
  final bool hasWhatsapp;
  final String id;
  final String title;
  final double price;
  final List<String> imageUrls;

  final String sellerId;
  final String categoryId;
  final String? audience;
  final String subcategoryId;
  final String department;
  final String city;
  final int stockAvailable;

  final ProductStatus status;
  final OfferDetails? activeOffer;

  final String description;
  final String? chatGreeting;
  final List<String> variants;
  final List<ProductVariant> productVariants;
  final bool isNew;

  /// Medidas por talla (solo ropa y calzado).
  final ProductMeasurements? measurements;

  /// Fecha de publicación (catálogo de la tienda agrupado por día).
  final DateTime? publishedAt;

  /// Vistas acumuladas (`POST /analytics/views`).
  final int viewCount;

  /// La tarjeta del listado (`hasSizes`) avisa que se vende por talla aunque
  /// todavía no tengamos las tallas (llegan con el detalle).
  final bool hasSizes;

  /// Vino de un listado (tarjeta): sin descripción ni medidas. El detalle
  /// (`GET /products/:id`) lo completa.
  final bool isSummary;

  /// Valor de compra / capital por unidad (`costPrice`). Privado del dueño:
  /// solo llega en `GET /products/mine` y en la respuesta de crear/editar.
  final double? costPrice;

  /// Comisión del plan actual de la tienda (%) que manda `/products/mine`.
  /// En mock se toma del plan propio (`storePlanProvider`).
  final double? commissionPercentage;

  /// `purchasable` del back: false si hoy no se puede comprar (tienda que
  /// llegó al límite de ventas de su plan, sin stock, pausado…).
  final bool purchasable;

  /// `unavailableReason`: texto para el comprador cuando no se puede comprar.
  final String? unavailableReason;

  /// Se puede comprar ahora (stock y `purchasable`).
  bool get canBuy => purchasable && !isOutOfStock;

  Product({
    this.business, this.businessId, this.clearBusiness = false,
    this.sellerFollowersCount,
    this.hasWhatsapp = false,
    required this.id,
    required this.title,
    required this.price,
    required this.imageUrls,
    required this.sellerId,
    required this.subcategoryId,
    required this.department,
    required this.city,
    required this.stockAvailable,
    this.categoryId = '',
    this.audience,
    this.status = ProductStatus.active,
    this.activeOffer,
    this.description = '',
    this.chatGreeting,
    this.variants = const [],
    this.productVariants = const [],
    this.isNew = false,
    this.measurements,
    this.publishedAt,
    this.viewCount = 0,
    this.hasSizes = false,
    this.isSummary = false,
    this.costPrice,
    this.commissionPercentage,
    this.purchasable = true,
    this.unavailableReason,
  });

  /// Ganancia por unidad al precio de lista (sin oferta), igual que el
  /// backend: `unitNet = price − comisión`, `unitProfit = unitNet − costPrice`,
  /// `marginPercent = unitProfit / price × 100`.
  ProductProfit profitWith(double commissionPercent) =>
      ProductProfit.calc(price: price, costPrice: costPrice, commissionPercent: commissionPercent);

  /// Precio que paga el comprador (oferta activa o precio de lista).
  double get finalPrice => activeOffer?.offerPrice ?? price;

  bool get hasOffer => activeOffer != null && activeOffer!.offerPrice < price;

  /// Descuento como lo cargó la tienda: `20%` o `Bs 5`. Vacío sin oferta.
  String get discountText => !hasOffer
      ? ''
      : activeOffer!.isPercentage
          ? '$discountPercent%'
          : formatBs(price - activeOffer!.offerPrice);

  /// Porcentaje de descuento redondeado (ej. 8 para 8%).
  int get discountPercent =>
      hasOffer ? (((price - activeOffer!.offerPrice) / price) * 100).round() : 0;

  /// Tallas que el comprador elige (claves de `measurements.sizes`). El
  /// stock es único para el producto: no hay stock por talla.
  List<String> get sizes {
    final m = measurements;
    if (m != null && !m.isEmpty) return sortSizes(m.sizes.keys);
    return sortSizes(variants);
  }

  /// `size` es obligatoria al comprar si el producto tiene tallas.
  bool get requiresSize => sizes.isNotEmpty || hasSizes;

  bool get isOutOfStock => stockAvailable <= 0;

  bool get isLowStock => stockAvailable > 0 && stockAvailable <= 5;

  String? get coverImage => imageUrls.isNotEmpty ? imageUrls.first : null;

  Product copyWith({
    String? id,
    String? title,
    double? price,
    List<String>? imageUrls,
    String? sellerId,
    String? categoryId,
    String? audience,
    String? subcategoryId,
    String? department,
    String? city,
    int? stockAvailable,
    ProductStatus? status,
    OfferDetails? activeOffer,
    bool clearOffer = false,
    String? description,
    String? chatGreeting,
    List<String>? variants,
    List<ProductVariant>? productVariants,
    bool? isNew,
    ProductMeasurements? measurements,
    bool clearMeasurements = false,
    DateTime? publishedAt,
    int? viewCount,
    bool? hasSizes,
    bool? isSummary,
    double? costPrice,
    bool clearCostPrice = false,
    double? commissionPercentage,
    bool? purchasable,
    String? unavailableReason,
    bool? hasWhatsapp,
  }) {
    return Product(
      business: business, businessId: businessId, clearBusiness: clearBusiness,
      sellerFollowersCount: sellerFollowersCount,
      hasWhatsapp: hasWhatsapp ?? this.hasWhatsapp,
      id: id ?? this.id,
      title: title ?? this.title,
      price: price ?? this.price,
      imageUrls: imageUrls ?? this.imageUrls,
      sellerId: sellerId ?? this.sellerId,
      categoryId: categoryId ?? this.categoryId,
      audience: audience ?? this.audience,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      department: department ?? this.department,
      city: city ?? this.city,
      stockAvailable: stockAvailable ?? this.stockAvailable,
      status: status ?? this.status,
      activeOffer: clearOffer ? null : (activeOffer ?? this.activeOffer),
      description: description ?? this.description,
      chatGreeting: chatGreeting ?? this.chatGreeting,
      variants: variants ?? this.variants,
      productVariants: productVariants ?? this.productVariants,
      isNew: isNew ?? this.isNew,
      measurements: clearMeasurements ? null : (measurements ?? this.measurements),
      publishedAt: publishedAt ?? this.publishedAt,
      viewCount: viewCount ?? this.viewCount,
      hasSizes: hasSizes ?? this.hasSizes,
      isSummary: isSummary ?? this.isSummary,
      costPrice: clearCostPrice ? null : (costPrice ?? this.costPrice),
      commissionPercentage: commissionPercentage ?? this.commissionPercentage,
      purchasable: purchasable ?? this.purchasable,
      unavailableReason: unavailableReason ?? this.unavailableReason,
    );
  }
}

/// `unitNet`, `unitProfit` y `marginPercent` de «Mis productos» y del
/// formulario («Ganas Bs X por unidad»).
class ProductProfit {
  const ProductProfit({
    required this.price,
    required this.commissionPercent,
    required this.unitNet,
    this.costPrice,
    this.unitProfit,
    this.marginPercent,
  });

  factory ProductProfit.calc({required double price, double? costPrice, required double commissionPercent}) {
    final net = _round2(price - price * commissionPercent / 100);
    final profit = costPrice == null ? null : _round2(net - costPrice);
    final margin = profit == null || price <= 0 ? null : _round2(profit / price * 100);
    return ProductProfit(
      price: price,
      commissionPercent: commissionPercent,
      unitNet: net,
      costPrice: costPrice,
      unitProfit: profit,
      marginPercent: margin,
    );
  }

  final double price;
  final double commissionPercent;
  final double? costPrice;

  /// Lo que recibe la tienda por unidad: `price − comisión`.
  final double unitNet;

  /// `unitNet − costPrice`; null sin costo cargado.
  final double? unitProfit;

  /// `unitProfit / price × 100`.
  final double? marginPercent;

  bool get hasCost => costPrice != null;

  /// Vende a pérdida.
  bool get isLoss => (unitProfit ?? 0) < 0;

  static double _round2(double v) => (v * 100).roundToDouble() / 100;
}

/// Cuenta bancaria de la tienda (una sola). `GET /stores/bank-details`
/// la devuelve enmascarada.
class BankDetail {
  final String bankName;
  final String bankCode;
  final String accountNumber;
  final String bankAccount;

  BankDetail({
    required this.bankName,
    required this.bankCode,
    required this.accountNumber,
    String? bankAccount,
  }) : bankAccount = bankAccount ?? accountNumber;

  String get maskedAccountNumber {
    if (accountNumber.contains('*')) return accountNumber; // ya viene enmascarada
    if (accountNumber.length <= 4) return accountNumber;
    return '**** **** **** ${accountNumber.substring(accountNumber.length - 4)}';
  }
}

class Subcategory {
  final String id;
  final String name;
  final String categoryId;
  final String imageUrl;

  /// Medidas obligatorias por talla (`measurementFields`), solo ropa y calzado.
  final List<String> measurementFields;

  const Subcategory({required this.id, required this.name, required this.categoryId, this.imageUrl = '', this.measurementFields = const []});
}

class Category {
  final String id;
  final String name;
  final String imageUrl;
  final List<Subcategory> subcategories;

  /// Los productos de esta categoría exigen medidas por talla (Ropa, Calzado).
  final bool requiresMeasurements;

  Category({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.subcategories = const [],
    this.requiresMeasurements = false,
  });
}

class ProductVariant {
  const ProductVariant({this.id, this.size, this.price, required this.stockAvailable});
  final String? id;
  final String? size;
  final double? price;
  final int stockAvailable;
}
