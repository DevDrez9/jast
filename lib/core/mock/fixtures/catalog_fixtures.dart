import 'store_banner_fixture.dart';
import '../../network/json_utils.dart';
import '../mock_clock.dart';
import 'v4_fixtures.dart';

/// Catálogo con la forma exacta del backend v2:
/// - `GET /categories` → `CategoryWithSubcategoriesDto[]` (Ropa y Calzado con
///   las medidas reales de la API en vivo).
/// - `GET /products` → `ProductListItemDto` (con `seller`, `subcategory.category`
///   y `offers`).
/// - `GET /offers/mine` → `OfferEntity[]`.
/// - `GET /stores/:id` → `PublicStoreDto`.
/// - Dirección de recojo de cada tienda: forma de `RiderStoreDto`.
/// - `GET /stores/bank-details` → `BankDetailsMaskedDto`.
abstract final class CatalogFixtures {
  static Json _sub(String id, String categoryId, String name, [List<String> fields = const []]) => {
        'id': id,
        'measurementFields': fields,
        'name': name,
        'imageUrl': null,
        'categoryId': categoryId,
        'createdAt': seedCreatedAt,
        'updatedAt': seedCreatedAt,
        'deletedAt': null,
      };

  static Json _cat(String id, String name, String? imageUrl, bool requiresMeasurements, List<Json> subs) => {
        'id': id,
        'requiresMeasurements': requiresMeasurements,
        'name': name,
        'imageUrl': imageUrl,
        'createdAt': seedCreatedAt,
        'updatedAt': seedCreatedAt,
        'deletedAt': null,
        'subcategories': subs,
      };

  /// `GET /categories`.
  static final List<Json> categories = [
    _cat('c1', 'Electrónica', 'https://images.unsplash.com/photo-1498049794561-7780e7231661?w=200&h=200&fit=crop', false, [
      _sub('sub_elec_1', 'c1', 'Celulares'),
      _sub('sub_elec_2', 'c1', 'Laptops'),
      _sub('sub_elec_3', 'c1', 'Audífonos'),
      _sub('sub_elec_4', 'c1', 'Parlantes'),
    ]),
    _cat('c2', 'Ropa', 'https://images.unsplash.com/photo-1445205170230-053b83016050?w=200&h=200&fit=crop', true, [
      _sub('sub_ropa_1', 'c2', 'Poleras', ['largo', 'ancho_pecho', 'hombros', 'largo_manga']),
      _sub('sub_ropa_2', 'c2', 'Chamarras y abrigos', ['largo', 'ancho_pecho', 'hombros', 'largo_manga']),
      _sub('sub_ropa_3', 'c2', 'Camisas', ['largo', 'ancho_pecho', 'hombros', 'largo_manga', 'contorno_cuello']),
      _sub('sub_ropa_4', 'c2', 'Pantalones y jeans', ['largo', 'cintura', 'cadera', 'tiro', 'entrepierna', 'ancho_basta']),
      _sub('sub_ropa_5', 'c2', 'Shorts', ['largo', 'cintura', 'cadera', 'tiro']),
      _sub('sub_ropa_6', 'c2', 'Vestidos', ['largo', 'busto', 'cintura', 'cadera']),
      _sub('sub_ropa_7', 'c2', 'Faldas', ['largo', 'cintura', 'cadera']),
    ]),
    _cat('c3', 'Hogar', 'https://images.unsplash.com/photo-1556228453-efd6c1ff04f6?w=200&h=200&fit=crop', false, [
      _sub('sub_hogar_1', 'c3', 'Cocina'),
      _sub('sub_hogar_2', 'c3', 'Textiles y decoración'),
    ]),
    _cat('c4', 'Deportes', 'https://images.unsplash.com/photo-1517649763962-0c623066013b?w=200&h=200&fit=crop', false, [
      _sub('sub_sport_2', 'c4', 'Balones y accesorios'),
    ]),
    _cat('c5', 'Calzado', 'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=200&h=200&fit=crop', true, [
      _sub('sub_calzado_1', 'c5', 'Zapatillas', ['largo_pie']),
    ]),
  ];

  /// Medidas aceptadas por el backend (`allowed` de measurement-fields).
  static const List<String> allowedMeasurements = [
    'largo', 'ancho', 'ancho_pecho', 'busto', 'hombros', 'largo_manga', 'ancho_manga', 'contorno_cuello', //
    'cintura', 'cadera', 'tiro', 'entrepierna', 'ancho_pierna', 'ancho_basta', 'largo_pie',
  ];

  /// `GET /categories/subcategories/:id/measurement-fields`.
  static Json measurementFields(String subcategoryId) {
    for (final c in categories) {
      for (final s in asJsonList(c['subcategories'])) {
        if (s['id'] == subcategoryId) {
          return {
            'subcategoryId': subcategoryId,
            'categoryId': c['id'],
            'requiresMeasurements': c['requiresMeasurements'],
            'unit': 'cm',
            'required': s['measurementFields'],
            'allowed': allowedMeasurements,
          };
        }
      }
    }
    return {'subcategoryId': subcategoryId, 'categoryId': '', 'requiresMeasurements': false, 'unit': 'cm', 'required': <String>[], 'allowed': allowedMeasurements};
  }

  // ── Ofertas (`OfferEntity`) ──────────────────────────────────────────

  static Json _offer(String id, String productId, String sellerId, String type, String value,
          {required String endsAt, int? salesLimit, int unitsSold = 0, String status = 'ACTIVE', String? startsAt}) =>
      {
        'id': id,
        'productId': productId,
        'sellerId': sellerId,
        'discountType': type,
        'discountValue': value,
        'startsAt': startsAt ?? ago(days: 2),
        'endsAt': endsAt,
        'salesLimit': salesLimit,
        'unitsSold': unitsSold,
        'status': status,
        'createdAt': startsAt ?? ago(days: 2),
        'updatedAt': ago(hours: 3),
        'deletedAt': null,
      };

  static final List<Json> offers = [
    _offer('of1', 'p1', 'seller_1', 'FIXED_AMOUNT', '1000', endsAt: ahead(days: 6), salesLimit: 20, unitsSold: 12),
    _offer('of2', 'p3', 'seller_1', 'FIXED_AMOUNT', '240', endsAt: ahead(days: 3), unitsSold: 7),
    _offer('of3', 'p5', 'seller_1', 'FIXED_AMOUNT', '161.5', endsAt: ahead(days: 10), salesLimit: 15, unitsSold: 2),
    _offer('of0', 'p3', 'seller_1', 'PERCENTAGE', '15',
        startsAt: ago(days: 30), endsAt: ago(days: 12), salesLimit: 10, unitsSold: 10, status: 'SOLD_OUT'),
    _offer('of4', 'p8', 'seller_5', 'FIXED_AMOUNT', '77', endsAt: ahead(days: 4)),
  ];

  // ── Tiendas (`PublicStoreDto`) ───────────────────────────────────────

  static Json _store(String id, String name, String logo, String dept, String city,
          {required bool verified, required double rating, required int reviews, required int products, required int views, required String createdAt, String? categoryId}) =>
      {
        'id': id,
        'storeName': name,
        'logoUrl': logo,
        'bannerUrl': id == 'seller_1' ? mockStoreBannerUrl : null,
        'description': _descriptions[id],
        'department': dept,
        'city': city,
        'createdAt': createdAt,
        'storeCategory': categoryId == null ? null : {'id': categoryId, 'name': _categoryName(categoryId)},
        'storeSubcategory': null,
        'isVerified': verified,
        'averageRating': rating,
        'totalReviews': reviews,
        'activeProducts': products,
        'viewCount': views,
      };

  /// «Sobre la tienda» (`description`, v3).
  static const Map<String, String> _descriptions = {
    'seller_1': 'Tecnología original con garantía: celulares, laptops y accesorios. Te asesoramos por el chat antes de comprar.',
    'seller_2': 'Distribuidor de productos Apple en La Paz. Equipos sellados, factura y garantía de 12 meses.',
    'seller_4': 'Prendas de alpaca tejidas a mano por artesanas de El Alto. Cada pieza es única.',
  };

  static String _categoryName(String id) {
    for (final c in categories) {
      if (c['id'] == id) return c['name'] as String;
    }
    return '';
  }

  /// Negocios de la tienda demo (`businesses` de `GET /stores/:id`).
  static const List<Json> businesses = [
    {'id': 'biz_1', 'name': 'TechZone Celulares', 'color': 'blue', 'icon': 'phone', 'productsCount': 1},
    {'id': 'biz_2', 'name': 'TechZone Audio', 'color': 'purple', 'icon': 'sparkles', 'productsCount': 2},
  ];
  static const Map<String, int> _businessOf = {'p1': 0, 'p3': 1, 'p5': 1};

  static final List<Json> stores = [
    _store('seller_1', 'TechZone Bolivia', 'https://images.unsplash.com/photo-1573804633927-bfcbcd909acd?w=100&h=100&fit=crop',
        'SANTA_CRUZ', 'Santa Cruz', verified: true, rating: 4.7, reviews: 124, products: 3, views: 3851, createdAt: ago(days: 420), categoryId: 'c1'),
    _store('seller_2', 'MacCenter BO', 'https://images.unsplash.com/photo-1563986768609-322da13575f3?w=100&h=100&fit=crop',
        'LA_PAZ', 'La Paz', verified: true, rating: 4.6, reviews: 89, products: 1, views: 2106, createdAt: ago(days: 300), categoryId: 'c1'),
    _store('seller_3', 'SportLine Cochabamba', 'https://images.unsplash.com/photo-1552346154-21d32810baa3?w=100&h=100&fit=crop',
        'COCHABAMBA', 'Cochabamba', verified: false, rating: 4.3, reviews: 42, products: 1, views: 954, createdAt: ago(days: 210), categoryId: 'c4'),
    _store('seller_4', 'Tejidos Illimani', 'https://picsum.photos/seed/jota-illimani/100/100',
        'LA_PAZ', 'La Paz', verified: false, rating: 4.8, reviews: 57, products: 2, views: 1473, createdAt: ago(days: 160), categoryId: 'c2'),
    _store('seller_5', 'Casa Chiquitana', 'https://picsum.photos/seed/jota-chiquitana/100/100',
        'SANTA_CRUZ', 'Santa Cruz', verified: false, rating: 4.4, reviews: 33, products: 2, views: 618, createdAt: ago(days: 95), categoryId: 'c3'),
  ];

  static Json? storeById(String id) {
    for (final s in stores) {
      if (s['id'] == id) return s;
    }
    return null;
  }

  /// Recojo de cada tienda (`RiderPickupStoreDto`, v4: zona + pin). seller_5
  /// (Casa Chiquitana) todavía no configuró su ubicación: sirve para probar
  /// el error del checkout.
  static final List<Json> pickups = [
    _pickup('seller_1', 'SANTA_CRUZ', 'Santa Cruz', 'zone_scz_eqp',
        reference: 'Torre Equipetrol, planta baja', phone: '+591 33445566', hours: 'Lun a sáb, 9:00 a 19:00', dLat: 0.0006, dLng: 0.0009),
    _pickup('seller_2', 'LA_PAZ', 'La Paz', 'zone_lpz_sur', reference: 'Calle 21 de Calacoto, local 4', phone: '+591 22771234',
        hours: 'Lun a vie, 10:00 a 19:00', dLat: -0.0015, dLng: 0.002),
    _pickup('seller_3', 'COCHABAMBA', 'Cochabamba', 'zone_cbb_cen', reference: 'Av. Heroínas, casi Ayacucho', phone: '+591 44221100'),
    _pickup('seller_4', 'LA_PAZ', 'El Alto', 'zone_alt_sat',
        reference: 'Taller con portón azul', phone: '+591 72011223', hours: 'Lun a sáb, 8:30 a 18:00', dLat: 0.002, dLng: -0.001),
    _pickup('seller_5', 'SANTA_CRUZ', 'Santa Cruz', null),
  ];

  static Json _pickup(String sellerId, String dept, String city, String? zoneId,
      {String? reference, String? phone, String? hours, double dLat = 0, double dLng = 0}) {
    final store = storeById(sellerId)!;
    final pin = zoneId == null ? null : V4Fixtures.pinIn(zoneId, dLat: dLat, dLng: dLng);
    return {
      'id': sellerId,
      'storeName': store['storeName'],
      'department': dept,
      'city': city,
      'pickupZoneId': zoneId,
      'pickupZone': V4Fixtures.zoneView(zoneId),
      'pickupReference': reference,
      'pickupPhone': phone,
      'pickupHours': hours,
      'pickupLat': pin?.lat.toStringAsFixed(6),
      'pickupLng': pin?.lng.toStringAsFixed(6),
    };
  }

  /// `GET /stores/bank-details` de la tienda del usuario (seller_1).
  static const Json bankDetails = {
    'bankName': 'Banco Mercantil Santa Cruz',
    'bankAccount': '*********6789',
    'bankCode': '1003',
    'accountNumber': '*********6789',
  };

  // ── Productos (`ProductListItemDto`) ─────────────────────────────────

  static Json _subcategoryWithCategory(String subId) {
    for (final c in categories) {
      for (final s in asJsonList(c['subcategories'])) {
        if (s['id'] == subId) {
          final category = Map<String, dynamic>.of(c)..remove('subcategories');
          return {...s, 'category': category};
        }
      }
    }
    throw ArgumentError('Subcategoría desconocida: $subId');
  }

  static Json _product(
    String id, {
    required String title,
    required String price,
    required List<String> images,
    required String sellerId,
    required String subcategoryId,
    required String department,
    required String city,
    required int stock,
    required String description,
    required String publishedAt,
    required int views,
    String status = 'ACTIVE',
    Json? measurements,
    int reserved = 0,
  }) =>
      {
        'id': id,
        'title': title,
        'description': description,
        if (id == 'p6') ...{
          'chatGreeting': '¡Hola! Cuéntame qué talla buscas y coordinamos la entrega.',
          'variants': [
            {'id': 'mock-p6-m', 'size': 'M', 'stockAvailable': stock},
          ],
        },
        'price': price,
        'stockAvailable': stock,
        'stockReserved': reserved,
        'imageUrls': images,
        'measurements': measurements,
        'publishedAt': publishedAt,
        'viewCount': views,
        'department': department,
        'city': city,
        'status': status,
        'sellerId': sellerId,
        if (_businessOf[id] != null) 'business': businesses[_businessOf[id]!],
        'subcategoryId': subcategoryId,
        'createdAt': publishedAt,
        'updatedAt': publishedAt,
        'deletedAt': null,
        'seller': {'storeName': storeById(sellerId)?['storeName'] ?? ''},
        'subcategory': _subcategoryWithCategory(subcategoryId),
        'offers': [
          for (final o in offers)
            if (o['productId'] == id && o['status'] == 'ACTIVE') o,
        ],
      };

  /// Valor de compra por unidad de los productos de TechZone (seller_1).
  /// Privado del dueño: la API solo lo devuelve en `GET /products/mine` y al
  /// crear/editar. p5 (JBL) no lo tiene: sirve para el aviso «sin costo».
  static const Map<String, String> costPrices = {'p1': '10200', 'p3': '1650'};

  static final List<Json> products = [
    _product('p1',
        title: 'iPhone 15 Pro Max 256GB Titanio Natural',
        price: '12490',
        images: [
          'https://images.unsplash.com/photo-1696446701796-da61225697cc?w=500&h=500&fit=crop',
          'https://images.unsplash.com/photo-1695048133142-1a20484d2569?w=500&h=500&fit=crop',
        ],
        sellerId: 'seller_1',
        subcategoryId: 'sub_elec_1',
        department: 'SANTA_CRUZ',
        city: 'Santa Cruz',
        stock: 15,
        reserved: 1,
        description: 'Forjado en titanio, con chip A17 Pro, botón de Acción personalizable y el sistema de cámaras más potente en un iPhone. Garantía local de 12 meses.',
        publishedAt: ago(days: 1, hours: 3),
        views: 2140),
    _product('p2',
        title: 'MacBook Air M2 13,6" 8GB RAM 256GB SSD',
        price: '8475',
        images: ['https://images.unsplash.com/photo-1611186871348-b1ce696e52c9?w=500&h=500&fit=crop'],
        sellerId: 'seller_2',
        subcategoryId: 'sub_elec_2',
        department: 'LA_PAZ',
        city: 'La Paz',
        stock: 4,
        description: 'Delgada, silenciosa y con batería para todo el día. Chip M2, pantalla Liquid Retina de 13,6 pulgadas y carcasa de aluminio.',
        publishedAt: ago(days: 1, hours: 6),
        views: 1580),
    _product('p3',
        title: 'AirPods Pro (2.ª generación) con estuche MagSafe USB-C',
        price: '2389',
        images: ['https://images.unsplash.com/photo-1600294037681-c80b4cb5b434?w=500&h=500&fit=crop'],
        sellerId: 'seller_1',
        subcategoryId: 'sub_elec_3',
        department: 'SANTA_CRUZ',
        city: 'Santa Cruz',
        stock: 23,
        description: 'Cancelación activa de ruido hasta 2 veces mejor, modo Transparencia adaptable y audio espacial personalizado.',
        publishedAt: ago(days: 3, hours: 9),
        views: 960),
    _product('p4',
        title: 'Zapatillas Nike Air Max 270 hombre',
        price: '849',
        images: ['https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=500&h=500&fit=crop'],
        sellerId: 'seller_3',
        subcategoryId: 'sub_calzado_1',
        department: 'COCHABAMBA',
        city: 'Cochabamba',
        stock: 0,
        status: 'PAUSED',
        measurements: {
          'unit': 'cm',
          'sizes': {
            '39': {'largo_pie': 25},
            '40': {'largo_pie': 25.5},
            '41': {'largo_pie': 26.5},
            '42': {'largo_pie': 27},
          },
        },
        description: 'Inspiradas en las Air Max 180 y 93, con la unidad Air en el talón más grande de Nike. Cómodas para el día a día.',
        publishedAt: ago(days: 9, hours: 1),
        views: 210),
    _product('p5',
        title: 'Parlante JBL Flip 6 resistente al agua',
        price: '1149',
        images: ['https://picsum.photos/seed/jota-jbl-flip/500/500'],
        sellerId: 'seller_1',
        subcategoryId: 'sub_elec_4',
        department: 'SANTA_CRUZ',
        city: 'Santa Cruz',
        stock: 9,
        description: 'Sonido potente con graves profundos, 12 horas de batería y certificación IP67 contra agua y polvo.',
        publishedAt: ago(days: 3, hours: 4),
        views: 430),
    _product('p6',
        title: 'Chompa de alpaca tejida a mano, cuello alto',
        price: '389.5',
        images: ['https://picsum.photos/seed/jota-alpaca/500/500'],
        sellerId: 'seller_4',
        subcategoryId: 'sub_ropa_2',
        department: 'LA_PAZ',
        city: 'La Paz',
        stock: 7,
        measurements: {
          'unit': 'cm',
          'sizes': {
            'S': {'largo': 64, 'ancho_pecho': 48, 'hombros': 42, 'largo_manga': 60},
            'M': {'largo': 67, 'ancho_pecho': 51, 'hombros': 44, 'largo_manga': 62},
            'L': {'largo': 70, 'ancho_pecho': 54, 'hombros': 46, 'largo_manga': 64},
          },
          'notes': 'Medidas tomadas con la prenda plana. Horma holgada.',
        },
        description: 'Tejida en fibra de alpaca 100% por artesanas de Achacachi. Abriga sin pesar y no pica.',
        publishedAt: ago(hours: 7),
        views: 320),
    _product('p7',
        title: 'Chaqueta impermeable Andina con capucha',
        price: '520',
        images: ['https://picsum.photos/seed/jota-chaqueta/500/500'],
        sellerId: 'seller_4',
        subcategoryId: 'sub_ropa_2',
        department: 'LA_PAZ',
        city: 'El Alto',
        stock: 3,
        measurements: {
          'unit': 'cm',
          'sizes': {
            'M': {'largo': 72, 'ancho_pecho': 56, 'hombros': 45, 'largo_manga': 63},
            'L': {'largo': 75, 'ancho_pecho': 59, 'hombros': 47, 'largo_manga': 65},
            'XL': {'largo': 78, 'ancho_pecho': 62, 'hombros': 49, 'largo_manga': 67},
          },
        },
        description: 'Cortaviento y lluvia, forro polar desmontable. Ideal para el altiplano y trekking.',
        publishedAt: ago(hours: 10),
        views: 190),
    _product('p8',
        title: 'Juego de ollas de acero inoxidable 7 piezas',
        price: '689',
        images: ['https://picsum.photos/seed/jota-ollas/500/500'],
        sellerId: 'seller_5',
        subcategoryId: 'sub_hogar_1',
        department: 'SANTA_CRUZ',
        city: 'Santa Cruz',
        stock: 12,
        description: 'Fondo triple para calor parejo, tapas de vidrio templado. Apto para inducción y gas.',
        publishedAt: ago(days: 5, hours: 2),
        views: 275),
    _product('p9',
        title: 'Hamaca chiquitana de algodón, 2 plazas',
        price: '245',
        images: ['https://picsum.photos/seed/jota-hamaca/500/500'],
        sellerId: 'seller_5',
        subcategoryId: 'sub_hogar_2',
        department: 'SANTA_CRUZ',
        city: 'San José de Chiquitos',
        stock: 18,
        description: 'Tejida en telar por artesanos de la Chiquitania. Resistente hasta 180 kg.',
        publishedAt: ago(days: 12, hours: 5),
        views: 140),
    _product('p10',
        title: 'Pelota de fútbol Molten F5 N.º 5',
        price: '185',
        images: ['https://picsum.photos/seed/jota-pelota/500/500'],
        sellerId: 'seller_3',
        subcategoryId: 'sub_sport_2',
        department: 'COCHABAMBA',
        city: 'Cochabamba',
        stock: 31,
        description: 'Pelota termosellada de alta durabilidad, bote uniforme en césped natural y sintético.',
        publishedAt: ago(hours: 8),
        views: 88),
  ];

  static Json? productById(String id) {
    for (final p in products) {
      if (p['id'] == id) return p;
    }
    return null;
  }
}
