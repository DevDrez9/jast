// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
part of 'dto.dart';

// Cuenta: `/users/me`, direcciones.

class BuyerAddressEntity {
  const BuyerAddressEntity({
    required this.id,
    required this.buyerId,
    this.label,
    required this.department,
    required this.city,
    this.zoneId,
    this.zone,
    this.reference,
    this.lat,
    this.lng,
    required this.phone,
    this.receptionFrom,
    this.receptionTo,
    required this.needsUpdate,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BuyerAddressEntity.fromJson(Json json) => BuyerAddressEntity(
        id: asString(json['id']),
        buyerId: asString(json['buyerId']),
        label: asStringOrNull(json['label']),
        department: enumFromApi(BolivianDepartment.values, json['department'], BolivianDepartment.values.first),
        city: asString(json['city']),
        zoneId: asStringOrNull(json['zoneId']),
        zone: json['zone'] is Map ? DeliveryZoneViewEntity.fromJson(asJson(json['zone'])) : null,
        reference: asStringOrNull(json['reference']),
        lat: _dblN(json['lat']),
        lng: _dblN(json['lng']),
        phone: asString(json['phone']),
        receptionFrom: asStringOrNull(json['receptionFrom']),
        receptionTo: asStringOrNull(json['receptionTo']),
        needsUpdate: asBool(json['needsUpdate']),
        isDefault: asBool(json['isDefault']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String buyerId;
  /// Ej.: `Casa`.
  final String? label;
  /// Copiado de la zona. Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Copiado de la zona. Ej.: `La Paz`.
  final String city;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String? zoneId;
  final DeliveryZoneViewEntity? zone;
  /// Ej.: `Portón negro, frente a la farmacia`.
  final String? reference;
  /// (Decimal: llega como string.) Ej.: `-16.510300`.
  final double? lat;
  /// (Decimal: llega como string.) Ej.: `-68.126700`.
  final double? lng;
  /// Ej.: `70000000`.
  final String phone;
  /// Desde qué hora puede recibir. Ej.: `15:00`.
  final String? receptionFrom;
  /// Hasta qué hora puede recibir. Ej.: `18:00`.
  final String? receptionTo;
  /// Dirección vieja sin zona o sin pin: hay que completarla antes de comprar. Ej.: `False`.
  final bool needsUpdate;
  /// Ej.: `True`.
  final bool isDefault;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;

  Json toJson() => {
        'id': id,
        'buyerId': buyerId,
        'label': label,
        'department': department.api,
        'city': city,
        'zoneId': zoneId,
        'zone': zone?.toJson(),
        'reference': reference,
        'lat': _money(lat),
        'lng': _money(lng),
        'phone': phone,
        'receptionFrom': receptionFrom,
        'receptionTo': receptionTo,
        'needsUpdate': needsUpdate,
        'isDefault': isDefault,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
      };
}

class ContactChangeConfirmedDto {
  const ContactChangeConfirmedDto({
    required this.id,
    required this.email,
    required this.displayName,
    required this.phone,
    required this.roles,
    required this.status,
    this.profilePictureUrl,
    required this.strikes,
    required this.isTwoFactorEnabled,
    required this.createdAt,
    this.buyerProfile,
    this.sellerProfile,
    this.deliveryProfile,
    this.staffMembership,
    required this.accessToken,
  });

  factory ContactChangeConfirmedDto.fromJson(Json json) => ContactChangeConfirmedDto(
        id: asString(json['id']),
        email: asString(json['email']),
        displayName: asString(json['displayName']),
        phone: asString(json['phone']),
        roles: asStringList(json['roles']),
        status: enumFromApi(AccountStatus.values, json['status'], AccountStatus.values.first),
        profilePictureUrl: asStringOrNull(json['profilePictureUrl']),
        strikes: asInt(json['strikes']),
        isTwoFactorEnabled: asBool(json['isTwoFactorEnabled']),
        createdAt: _date(json['createdAt']),
        buyerProfile: json['buyerProfile'] is Map ? MeBuyerProfileDto.fromJson(asJson(json['buyerProfile'])) : null,
        sellerProfile: json['sellerProfile'] is Map ? MeSellerProfileDto.fromJson(asJson(json['sellerProfile'])) : null,
        deliveryProfile: json['deliveryProfile'] is Map ? DeliveryProfileEntity.fromJson(asJson(json['deliveryProfile'])) : null,
        staffMembership: json['staffMembership'] is Map ? MeStaffMembershipDto.fromJson(asJson(json['staffMembership'])) : null,
        accessToken: asString(json['accessToken']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `user@market.com`.
  final String email;
  /// Nombre visible; editable con PATCH /users/me. Ej.: `Daniela Rojas`.
  final String displayName;
  /// Ej.: `+59177777777`.
  final String phone;
  final List<String> roles;
  /// Ej.: `ACTIVE`.
  final AccountStatus status;
  final String? profilePictureUrl;
  /// Infracciones del chat (3 = baneo) Ej.: `0`.
  final int strikes;
  /// Ej.: `False`.
  final bool isTwoFactorEnabled;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  final MeBuyerProfileDto? buyerProfile;
  final MeSellerProfileDto? sellerProfile;
  /// Solo repartidores
  final DeliveryProfileEntity? deliveryProfile;
  /// Solo encargados de tienda
  final MeStaffMembershipDto? staffMembership;
  /// Token NUEVO: los anteriores (incluido el que hizo esta llamada) ya no valen. Ej.: `eyJhbGciOi...`.
  final String accessToken;

  Json toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'phone': phone,
        'roles': roles,
        'status': status.api,
        'profilePictureUrl': profilePictureUrl,
        'strikes': strikes,
        'isTwoFactorEnabled': isTwoFactorEnabled,
        'createdAt': _dateOut(createdAt),
        'buyerProfile': buyerProfile?.toJson(),
        'sellerProfile': sellerProfile?.toJson(),
        'deliveryProfile': deliveryProfile?.toJson(),
        'staffMembership': staffMembership?.toJson(),
        'accessToken': accessToken,
      };
}

class ContactChangeRequestedDto {
  const ContactChangeRequestedDto({
    required this.changeId,
    required this.channel,
    required this.sentTo,
    required this.expiresAt,
  });

  factory ContactChangeRequestedDto.fromJson(Json json) => ContactChangeRequestedDto(
        changeId: asString(json['changeId']),
        channel: asString(json['channel']),
        sentTo: asString(json['sentTo']),
        expiresAt: _date(json['expiresAt']),
      );

  /// Usar en POST /users/me/contact-change/:changeId/confirm. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String changeId;
  /// Por dónde se envió el código (hoy siempre EMAIL: no hay proveedor de SMS) Ej.: `EMAIL`.
  final String channel;
  /// Correo (enmascarado) al que se envió el código: el nuevo si cambia el correo, el de la cuenta si cambia el celular. Ej.: `nu***@correo.com`.
  final String sentTo;
  /// 10 minutos. Ej.: `2026-10-15T18:00:00.000Z`.
  final DateTime expiresAt;

  Json toJson() => {
        'changeId': changeId,
        'channel': channel,
        'sentTo': sentTo,
        'expiresAt': _dateOut(expiresAt),
      };
}

class DeliveryProfileEntity {
  const DeliveryProfileEntity({
    required this.id,
    required this.userId,
    required this.isVerified,
    required this.isActive,
    this.department,
    this.city,
    this.vehicleType,
    this.licensePlate,
    required this.riderType,
    required this.createdAt,
  });

  factory DeliveryProfileEntity.fromJson(Json json) => DeliveryProfileEntity(
        id: asString(json['id']),
        userId: asString(json['userId']),
        isVerified: asBool(json['isVerified']),
        isActive: asBool(json['isActive']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
        vehicleType: asStringOrNull(json['vehicleType']),
        licensePlate: asStringOrNull(json['licensePlate']),
        riderType: enumFromApi(RiderType.values, json['riderType'], RiderType.values.first),
        createdAt: _date(json['createdAt']),
      );

  /// DeliveryProfile.id (repartidor) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `True`.
  final bool isVerified;
  /// Ej.: `True`.
  final bool isActive;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `La Paz`.
  final String? city;
  /// Ej.: `Moto`.
  final String? vehicleType;
  /// Ej.: `1234ABC`.
  final String? licensePlate;
  /// PRIORITY: toma envíos prioritarios del pool (tienda → comprador). STANDARD: acepta rutas de recojo/entrega del depósito. Ej.: `STANDARD`.
  final RiderType riderType;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'isVerified': isVerified,
        'isActive': isActive,
        'department': department?.api,
        'city': city,
        'vehicleType': vehicleType,
        'licensePlate': licensePlate,
        'riderType': riderType.api,
        'createdAt': _dateOut(createdAt),
      };
}

class ExportBuyerProfileDto {
  const ExportBuyerProfileDto({
    required this.id,
    required this.userId,
    required this.tierLevel,
    required this.monthlySpentAmount,
    this.preferredDepartment,
    this.preferredCity,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.orders,
  });

  factory ExportBuyerProfileDto.fromJson(Json json) => ExportBuyerProfileDto(
        id: asString(json['id']),
        userId: asString(json['userId']),
        tierLevel: enumFromApi(BuyerTier.values, json['tierLevel'], BuyerTier.values.first),
        monthlySpentAmount: asDouble(json['monthlySpentAmount']),
        preferredDepartment: enumFromApiOrNull(BolivianDepartment.values, json['preferredDepartment']),
        preferredCity: asStringOrNull(json['preferredCity']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        orders: [for (final e in asJsonList(json['orders'])) OrderTicketEntity.fromJson(e)],
      );

  /// buyerId (≠ userId) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String userId;
  /// Ej.: `FRECUENTE`.
  final BuyerTier tierLevel;
  /// Decimal serializado como string (Decimal: llega como string.) Ej.: `0`.
  final double monthlySpentAmount;
  final BolivianDepartment? preferredDepartment;
  final String? preferredCity;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final List<OrderTicketEntity> orders;

  Json toJson() => {
        'id': id,
        'userId': userId,
        'tierLevel': tierLevel.api,
        'monthlySpentAmount': _money(monthlySpentAmount),
        'preferredDepartment': preferredDepartment?.api,
        'preferredCity': preferredCity,
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'orders': [for (final e in orders) e.toJson()],
      };
}

class ExportSellerProfileDto {
  const ExportSellerProfileDto({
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
    required this.products,
  });

  factory ExportSellerProfileDto.fromJson(Json json) => ExportSellerProfileDto(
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
        products: [for (final e in asJsonList(json['products'])) ProductEntity.fromJson(e)],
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
  final List<ProductEntity> products;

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
        'products': [for (final e in products) e.toJson()],
      };
}

class FavoriteDto {
  const FavoriteDto({
    required this.id,
    required this.productId,
    required this.createdAt,
    required this.product,
  });

  factory FavoriteDto.fromJson(Json json) => FavoriteDto(
        id: asString(json['id']),
        productId: asString(json['productId']),
        createdAt: _date(json['createdAt']),
        product: FavoriteProductDto.fromJson(asJson(json['product'])),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String productId;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  final FavoriteProductDto product;

  Json toJson() => {
        'id': id,
        'productId': productId,
        'createdAt': _dateOut(createdAt),
        'product': product.toJson(),
      };
}

class FavoriteIdsDto {
  const FavoriteIdsDto({
    required this.productIds,
  });

  factory FavoriteIdsDto.fromJson(Json json) => FavoriteIdsDto(
        productIds: asStringList(json['productIds']),
      );

  final List<String> productIds;

  Json toJson() => {
        'productIds': productIds,
      };
}

class FavoriteProductDto {
  const FavoriteProductDto({
    required this.id,
    required this.title,
    required this.price,
    required this.imageUrls,
    required this.status,
    required this.stockAvailable,
    required this.department,
    required this.city,
    required this.sellerId,
    required this.seller,
    required this.offers,
  });

  factory FavoriteProductDto.fromJson(Json json) => FavoriteProductDto(
        id: asString(json['id']),
        title: asString(json['title']),
        price: asDouble(json['price']),
        imageUrls: asStringList(json['imageUrls']),
        status: enumFromApi(ProductStatus.values, json['status'], ProductStatus.values.first),
        stockAvailable: asInt(json['stockAvailable']),
        department: enumFromApi(BolivianDepartment.values, json['department'], BolivianDepartment.values.first),
        city: asString(json['city']),
        sellerId: asString(json['sellerId']),
        seller: StoreMiniDto.fromJson(asJson(json['seller'])),
        offers: [for (final e in asJsonList(json['offers'])) OfferEntity.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Polera oversize`.
  final String title;
  /// (Decimal: llega como string.) Ej.: `100`.
  final double price;
  final List<String> imageUrls;
  /// Ej.: `ACTIVE`.
  final ProductStatus status;
  /// Ej.: `5`.
  final int stockAvailable;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment department;
  /// Ej.: `La Paz`.
  final String city;
  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  final StoreMiniDto seller;
  /// Oferta vigente (0 o 1)
  final List<OfferEntity> offers;

  Json toJson() => {
        'id': id,
        'title': title,
        'price': _money(price),
        'imageUrls': imageUrls,
        'status': status.api,
        'stockAvailable': stockAvailable,
        'department': department.api,
        'city': city,
        'sellerId': sellerId,
        'seller': seller.toJson(),
        'offers': [for (final e in offers) e.toJson()],
      };
}

class MeBuyerProfileDto {
  const MeBuyerProfileDto({
    required this.id,
    required this.tierLevel,
    required this.monthlySpentAmount,
    this.preferredDepartment,
    this.preferredCity,
  });

  factory MeBuyerProfileDto.fromJson(Json json) => MeBuyerProfileDto(
        id: asString(json['id']),
        tierLevel: enumFromApi(BuyerTier.values, json['tierLevel'], BuyerTier.values.first),
        monthlySpentAmount: asDouble(json['monthlySpentAmount']),
        preferredDepartment: enumFromApiOrNull(BolivianDepartment.values, json['preferredDepartment']),
        preferredCity: asStringOrNull(json['preferredCity']),
      );

  /// buyerId. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `FRECUENTE`.
  final BuyerTier tierLevel;
  /// (Decimal: llega como string.) Ej.: `0`.
  final double monthlySpentAmount;
  final BolivianDepartment? preferredDepartment;
  final String? preferredCity;

  Json toJson() => {
        'id': id,
        'tierLevel': tierLevel.api,
        'monthlySpentAmount': _money(monthlySpentAmount),
        'preferredDepartment': preferredDepartment?.api,
        'preferredCity': preferredCity,
      };
}

class MePlanDto {
  const MePlanDto({
    required this.id,
    required this.code,
    required this.name,
    this.salesLimitPerPeriod,
    this.activeProductsLimit,
    required this.hasEarningsReport,
    required this.hasLivesWithoutVerification,
    this.featuredEverySales,
    required this.featuredRewardDays,
    required this.benefits,
  });

  factory MePlanDto.fromJson(Json json) => MePlanDto(
        id: asString(json['id']),
        code: asString(json['code']),
        name: asString(json['name']),
        salesLimitPerPeriod: _intN(json['salesLimitPerPeriod']),
        activeProductsLimit: _intN(json['activeProductsLimit']),
        hasEarningsReport: asBool(json['hasEarningsReport']),
        hasLivesWithoutVerification: asBool(json['hasLivesWithoutVerification']),
        featuredEverySales: _intN(json['featuredEverySales']),
        featuredRewardDays: asInt(json['featuredRewardDays']),
        benefits: [for (final e in asJsonList(json['benefits'])) PlanBenefitDto.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `PARTICULAR`.
  final String code;
  /// Ej.: `Particular`.
  final String name;
  /// Ej.: `10`.
  final int? salesLimitPerPeriod;
  /// Ej.: `20`.
  final int? activeProductsLimit;
  /// Ej.: `False`.
  final bool hasEarningsReport;
  /// Ej.: `False`.
  final bool hasLivesWithoutVerification;
  final int? featuredEverySales;
  /// Ej.: `7`.
  final int featuredRewardDays;
  /// Beneficios del plan vigente
  final List<PlanBenefitDto> benefits;

  Json toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'salesLimitPerPeriod': salesLimitPerPeriod,
        'activeProductsLimit': activeProductsLimit,
        'hasEarningsReport': hasEarningsReport,
        'hasLivesWithoutVerification': hasLivesWithoutVerification,
        'featuredEverySales': featuredEverySales,
        'featuredRewardDays': featuredRewardDays,
        'benefits': [for (final e in benefits) e.toJson()],
      };
}

class MeResponseDto {
  const MeResponseDto({
    required this.id,
    required this.email,
    required this.displayName,
    required this.phone,
    required this.roles,
    required this.status,
    this.profilePictureUrl,
    required this.strikes,
    required this.isTwoFactorEnabled,
    required this.createdAt,
    this.buyerProfile,
    this.sellerProfile,
    this.deliveryProfile,
    this.staffMembership,
  });

  factory MeResponseDto.fromJson(Json json) => MeResponseDto(
        id: asString(json['id']),
        email: asString(json['email']),
        displayName: asString(json['displayName']),
        phone: asString(json['phone']),
        roles: asStringList(json['roles']),
        status: enumFromApi(AccountStatus.values, json['status'], AccountStatus.values.first),
        profilePictureUrl: asStringOrNull(json['profilePictureUrl']),
        strikes: asInt(json['strikes']),
        isTwoFactorEnabled: asBool(json['isTwoFactorEnabled']),
        createdAt: _date(json['createdAt']),
        buyerProfile: json['buyerProfile'] is Map ? MeBuyerProfileDto.fromJson(asJson(json['buyerProfile'])) : null,
        sellerProfile: json['sellerProfile'] is Map ? MeSellerProfileDto.fromJson(asJson(json['sellerProfile'])) : null,
        deliveryProfile: json['deliveryProfile'] is Map ? DeliveryProfileEntity.fromJson(asJson(json['deliveryProfile'])) : null,
        staffMembership: json['staffMembership'] is Map ? MeStaffMembershipDto.fromJson(asJson(json['staffMembership'])) : null,
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `user@market.com`.
  final String email;
  /// Nombre visible; editable con PATCH /users/me. Ej.: `Daniela Rojas`.
  final String displayName;
  /// Ej.: `+59177777777`.
  final String phone;
  final List<String> roles;
  /// Ej.: `ACTIVE`.
  final AccountStatus status;
  final String? profilePictureUrl;
  /// Infracciones del chat (3 = baneo) Ej.: `0`.
  final int strikes;
  /// Ej.: `False`.
  final bool isTwoFactorEnabled;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  final MeBuyerProfileDto? buyerProfile;
  final MeSellerProfileDto? sellerProfile;
  /// Solo repartidores
  final DeliveryProfileEntity? deliveryProfile;
  /// Solo encargados de tienda
  final MeStaffMembershipDto? staffMembership;

  Json toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'phone': phone,
        'roles': roles,
        'status': status.api,
        'profilePictureUrl': profilePictureUrl,
        'strikes': strikes,
        'isTwoFactorEnabled': isTwoFactorEnabled,
        'createdAt': _dateOut(createdAt),
        'buyerProfile': buyerProfile?.toJson(),
        'sellerProfile': sellerProfile?.toJson(),
        'deliveryProfile': deliveryProfile?.toJson(),
        'staffMembership': staffMembership?.toJson(),
      };
}

class MeSellerProfileDto {
  const MeSellerProfileDto({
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
    required this.id,
    required this.storeName,
    this.logoUrl,
    this.bannerUrl,
    this.description,
    required this.hasPickupLocation,
    required this.hasPickupAddress,
    required this.viewCount,
    required this.createdAt,
    this.department,
    this.city,
    required this.kycStatus,
    required this.kycOcrFails,
    this.bankName,
    required this.hasBankAccount,
    this.storeCategory,
    this.storeSubcategory,
    required this.plan,
    this.planTerms,
  });

  factory MeSellerProfileDto.fromJson(Json json) => MeSellerProfileDto(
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
        id: asString(json['id']),
        storeName: asString(json['storeName']),
        logoUrl: asStringOrNull(json['logoUrl']),
        bannerUrl: asStringOrNull(json['bannerUrl']),
        description: asStringOrNull(json['description']),
        hasPickupLocation: asBool(json['hasPickupLocation']),
        hasPickupAddress: asBool(json['hasPickupAddress']),
        viewCount: asInt(json['viewCount']),
        createdAt: _date(json['createdAt']),
        department: enumFromApiOrNull(BolivianDepartment.values, json['department']),
        city: asStringOrNull(json['city']),
        kycStatus: enumFromApi(KycStatus.values, json['kycStatus'], KycStatus.values.first),
        kycOcrFails: asInt(json['kycOcrFails']),
        bankName: asStringOrNull(json['bankName']),
        hasBankAccount: asBool(json['hasBankAccount']),
        storeCategory: json['storeCategory'] is Map ? IdNameDto.fromJson(asJson(json['storeCategory'])) : null,
        storeSubcategory: json['storeSubcategory'] is Map ? IdNameDto.fromJson(asJson(json['storeSubcategory'])) : null,
        plan: MePlanDto.fromJson(asJson(json['plan'])),
        planTerms: json['planTerms'] is Map ? SellerTermsDto.fromJson(asJson(json['planTerms'])) : null,
      );

  /// Zona de recojo (GET /delivery-zones). Con el pin, obligatoria para vender
  final String? pickupZoneId;
  final DeliveryZoneViewEntity? pickupZone;
  /// Ej.: `Galería Central, planta baja`.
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
  /// Ej.: `¡Hola! Gracias por escribir a {tienda}.`.
  final String? autoReplyTemplate;
  /// sellerId. Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `Tienda Don Pepe`.
  final String storeName;
  final String? logoUrl;
  final String? bannerUrl;
  /// «Sobre la tienda»
  final String? description;
  /// Tiene zona de recojo + pin (checklist de onboarding). Sin esto sus productos no se pueden comprar. Ej.: `True`.
  final bool hasPickupLocation;
  /// OBSOLETO: alias de hasPickupLocation. Ej.: `True`.
  final bool hasPickupAddress;
  /// Ej.: `340`.
  final int viewCount;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `LA_PAZ`.
  final BolivianDepartment? department;
  /// Ej.: `La Paz`.
  final String? city;
  /// Ej.: `APPROVED`.
  final KycStatus kycStatus;
  /// Ej.: `0`.
  final int kycOcrFails;
  /// Ej.: `Banco Nacional de Bolivia`.
  final String? bankName;
  /// Si ya configuró la cuenta destino de los payouts (requisito para publicar) Ej.: `True`.
  final bool hasBankAccount;
  final IdNameDto? storeCategory;
  final IdNameDto? storeSubcategory;
  final MePlanDto plan;
  final SellerTermsDto? planTerms;

  Json toJson() => {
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
        'id': id,
        'storeName': storeName,
        'logoUrl': logoUrl,
        'bannerUrl': bannerUrl,
        'description': description,
        'hasPickupLocation': hasPickupLocation,
        'hasPickupAddress': hasPickupAddress,
        'viewCount': viewCount,
        'createdAt': _dateOut(createdAt),
        'department': department?.api,
        'city': city,
        'kycStatus': kycStatus.api,
        'kycOcrFails': kycOcrFails,
        'bankName': bankName,
        'hasBankAccount': hasBankAccount,
        'storeCategory': storeCategory?.toJson(),
        'storeSubcategory': storeSubcategory?.toJson(),
        'plan': plan.toJson(),
        'planTerms': planTerms?.toJson(),
      };
}

class MeStaffMembershipDto {
  const MeStaffMembershipDto({
    required this.id,
    required this.sellerId,
    required this.isActive,
    required this.canPrepareOrders,
  });

  factory MeStaffMembershipDto.fromJson(Json json) => MeStaffMembershipDto(
        id: asString(json['id']),
        sellerId: asString(json['sellerId']),
        isActive: asBool(json['isActive']),
        canPrepareOrders: asBool(json['canPrepareOrders']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Tienda que atiende (sellerId) Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String sellerId;
  /// Ej.: `True`.
  final bool isActive;
  /// Ej.: `False`.
  final bool canPrepareOrders;

  Json toJson() => {
        'id': id,
        'sellerId': sellerId,
        'isActive': isActive,
        'canPrepareOrders': canPrepareOrders,
      };
}

class ProductEntity {
  const ProductEntity({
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
  });

  factory ProductEntity.fromJson(Json json) => ProductEntity(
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
      };
}

class UserDeviceEntity {
  const UserDeviceEntity({
    required this.id,
    required this.token,
    required this.platform,
    required this.lastSeenAt,
    required this.createdAt,
  });

  factory UserDeviceEntity.fromJson(Json json) => UserDeviceEntity(
        id: asString(json['id']),
        token: asString(json['token']),
        platform: enumFromApi(DevicePlatform.values, json['platform'], DevicePlatform.values.first),
        lastSeenAt: _date(json['lastSeenAt']),
        createdAt: _date(json['createdAt']),
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `fcm-token...`.
  final String token;
  /// Ej.: `ANDROID`.
  final DevicePlatform platform;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime lastSeenAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;

  Json toJson() => {
        'id': id,
        'token': token,
        'platform': platform.api,
        'lastSeenAt': _dateOut(lastSeenAt),
        'createdAt': _dateOut(createdAt),
      };
}

class UserExportDto {
  const UserExportDto({
    required this.id,
    required this.email,
    this.displayName,
    required this.phone,
    required this.roles,
    required this.status,
    this.profilePictureUrl,
    required this.strikes,
    required this.isTwoFactorEnabled,
    required this.failedLoginAttempts,
    this.lockedUntil,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.buyerProfile,
    this.sellerProfile,
    required this.notifications,
  });

  factory UserExportDto.fromJson(Json json) => UserExportDto(
        id: asString(json['id']),
        email: asString(json['email']),
        displayName: asStringOrNull(json['displayName']),
        phone: asString(json['phone']),
        roles: asStringList(json['roles']),
        status: enumFromApi(AccountStatus.values, json['status'], AccountStatus.values.first),
        profilePictureUrl: asStringOrNull(json['profilePictureUrl']),
        strikes: asInt(json['strikes']),
        isTwoFactorEnabled: asBool(json['isTwoFactorEnabled']),
        failedLoginAttempts: asInt(json['failedLoginAttempts']),
        lockedUntil: asDate(json['lockedUntil']),
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
        deletedAt: asDate(json['deletedAt']),
        buyerProfile: json['buyerProfile'] is Map ? ExportBuyerProfileDto.fromJson(asJson(json['buyerProfile'])) : null,
        sellerProfile: json['sellerProfile'] is Map ? ExportSellerProfileDto.fromJson(asJson(json['sellerProfile'])) : null,
        notifications: [for (final e in asJsonList(json['notifications'])) NotificationEntity.fromJson(e)],
      );

  /// Ej.: `3f1c2a9e-8b7d-4c6e-9a1f-2b3c4d5e6f70`.
  final String id;
  /// Ej.: `user@market.com`.
  final String email;
  /// Nombre visible. Las cuentas antiguas se completan con el derivado del correo. Ej.: `Daniela Rojas`.
  final String? displayName;
  /// Ej.: `+59177777777`.
  final String phone;
  final List<String> roles;
  /// Ej.: `ACTIVE`.
  final AccountStatus status;
  final String? profilePictureUrl;
  /// Infracciones del filtro de chat. 3 = baneo automático. Ej.: `0`.
  final int strikes;
  /// Ej.: `False`.
  final bool isTwoFactorEnabled;
  /// Ej.: `0`.
  final int failedLoginAttempts;
  final DateTime? lockedUntil;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime createdAt;
  /// Ej.: `2026-09-30T14:00:00.000Z`.
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final ExportBuyerProfileDto? buyerProfile;
  final ExportSellerProfileDto? sellerProfile;
  final List<NotificationEntity> notifications;

  Json toJson() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'phone': phone,
        'roles': roles,
        'status': status.api,
        'profilePictureUrl': profilePictureUrl,
        'strikes': strikes,
        'isTwoFactorEnabled': isTwoFactorEnabled,
        'failedLoginAttempts': failedLoginAttempts,
        'lockedUntil': _dateOut(lockedUntil),
        'createdAt': _dateOut(createdAt),
        'updatedAt': _dateOut(updatedAt),
        'deletedAt': _dateOut(deletedAt),
        'buyerProfile': buyerProfile?.toJson(),
        'sellerProfile': sellerProfile?.toJson(),
        'notifications': [for (final e in notifications) e.toJson()],
      };
}

/// Body de request: `toJson` omite los campos nulos.
class AddFavoriteDto {
  const AddFavoriteDto({
    required this.productId,
  });

  /// Product.id
  final String productId;

  Json toJson() => {
        'productId': productId,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class ConfirmContactChangeDto {
  const ConfirmContactChangeDto({
    required this.code,
  });

  /// Código de 6 dígitos recibido. Ej.: `123456`.
  final String code;

  Json toJson() => {
        'code': code,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class CreateAddressDto {
  const CreateAddressDto({
    this.label,
    required this.zoneId,
    required this.lat,
    required this.lng,
    this.reference,
    required this.phone,
    this.receptionFrom,
    this.receptionTo,
    this.isDefault,
    this.department,
    this.city,
    this.nullFields = const {},
  });

  /// Ej.: `Casa`.
  final String? label;
  /// Zona de reparto (GET /delivery-zones). Define departamento y ciudad.
  final String zoneId;
  /// Pin de entrega. Ej.: `-16.5103`.
  final double lat;
  /// Ej.: `-68.1267`.
  final double lng;
  /// Referencia corta para encontrar el lugar. Ej.: `Portón negro, frente a la farmacia`.
  final String? reference;
  /// Teléfono de contacto para la entrega. Ej.: `70000000`.
  final String phone;
  /// Desde qué hora puede recibir (hora de Bolivia). Junto con receptionTo; null = cualquier hora del reparto. Ej.: `15:00`.
  final String? receptionFrom;
  /// Hasta qué hora puede recibir. Ej.: `18:00`.
  final String? receptionTo;
  final bool? isDefault;
  /// Obsoleto: se toma de la zona (se ignora)
  final BolivianDepartment? department;
  /// Obsoleto: se toma de la zona (se ignora)
  final String? city;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `receptionFrom`, `receptionTo`.
  final Set<String> nullFields;

  Json toJson() => {
        if (label != null) 'label': label,
        'zoneId': zoneId,
        'lat': lat,
        'lng': lng,
        if (reference != null) 'reference': reference,
        'phone': phone,
        if (receptionFrom != null) 'receptionFrom': receptionFrom else if (nullFields.contains('receptionFrom')) 'receptionFrom': null,
        if (receptionTo != null) 'receptionTo': receptionTo else if (nullFields.contains('receptionTo')) 'receptionTo': null,
        if (isDefault != null) 'isDefault': isDefault,
        if (department != null) 'department': department!.api,
        if (city != null) 'city': city,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class RegisterDeviceDto {
  const RegisterDeviceDto({
    required this.token,
    required this.platform,
  });

  /// Token de Firebase Cloud Messaging del dispositivo. Ej.: `dQw4w9WgXcQ:APA91bH...`.
  final String token;
  /// Ej.: `ANDROID`.
  final DevicePlatform platform;

  Json toJson() => {
        'token': token,
        'platform': platform.api,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class RequestContactChangeDto {
  const RequestContactChangeDto({
    this.email,
    this.phone,
    required this.currentPassword,
  });

  /// Correo nuevo. Enviar este O `phone`, no los dos. Ej.: `nuevo@correo.com`.
  final String? email;
  /// Celular nuevo en formato internacional (+591...). Es el usuario del login. Ej.: `+59171234567`.
  final String? phone;
  /// Contraseña actual. Ej.: `Password123!`.
  final String currentPassword;

  Json toJson() => {
        if (email != null) 'email': email,
        if (phone != null) 'phone': phone,
        'currentPassword': currentPassword,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class SyncFavoritesDto {
  const SyncFavoritesDto({
    required this.productIds,
  });

  /// Favoritos guardados en el teléfono para subir al servidor (se suman, no reemplazan)
  final List<String> productIds;

  Json toJson() => {
        'productIds': productIds,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateAddressDto {
  const UpdateAddressDto({
    this.label,
    this.zoneId,
    this.lat,
    this.lng,
    this.reference,
    this.phone,
    this.receptionFrom,
    this.receptionTo,
    this.isDefault,
    this.department,
    this.city,
    this.nullFields = const {},
  });

  /// Ej.: `Casa`.
  final String? label;
  /// Zona de reparto (GET /delivery-zones). Define departamento y ciudad.
  final String? zoneId;
  /// Pin de entrega. Ej.: `-16.5103`.
  final double? lat;
  /// Ej.: `-68.1267`.
  final double? lng;
  /// Referencia corta para encontrar el lugar. Ej.: `Portón negro, frente a la farmacia`.
  final String? reference;
  /// Teléfono de contacto para la entrega. Ej.: `70000000`.
  final String? phone;
  /// Desde qué hora puede recibir (hora de Bolivia). Junto con receptionTo; null = cualquier hora del reparto. Ej.: `15:00`.
  final String? receptionFrom;
  /// Hasta qué hora puede recibir. Ej.: `18:00`.
  final String? receptionTo;
  final bool? isDefault;
  /// Obsoleto: se toma de la zona (se ignora)
  final BolivianDepartment? department;
  /// Obsoleto: se toma de la zona (se ignora)
  final String? city;
  /// Campos que se mandan como `null` explícito (el backend lo usa para borrar): `receptionFrom`, `receptionTo`.
  final Set<String> nullFields;

  Json toJson() => {
        if (label != null) 'label': label,
        if (zoneId != null) 'zoneId': zoneId,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (reference != null) 'reference': reference,
        if (phone != null) 'phone': phone,
        if (receptionFrom != null) 'receptionFrom': receptionFrom else if (nullFields.contains('receptionFrom')) 'receptionFrom': null,
        if (receptionTo != null) 'receptionTo': receptionTo else if (nullFields.contains('receptionTo')) 'receptionTo': null,
        if (isDefault != null) 'isDefault': isDefault,
        if (department != null) 'department': department!.api,
        if (city != null) 'city': city,
      };
}

/// Body de request: `toJson` omite los campos nulos.
class UpdateMeDto {
  const UpdateMeDto({
    this.displayName,
    this.profilePictureUrl,
    this.preferredDepartment,
    this.preferredCity,
  });

  /// Nombre visible (chat, reseñas, órdenes) Ej.: `Daniela Rojas`.
  final String? displayName;
  /// Subir antes con POST /storage/upload (context=profiles) Ej.: `http://localhost:3003/uploads/profiles/uuid.webp`.
  final String? profilePictureUrl;
  /// Departamento preferido del comprador. Ej.: `LA_PAZ`.
  final BolivianDepartment? preferredDepartment;
  /// Ej.: `La Paz`.
  final String? preferredCity;

  Json toJson() => {
        if (displayName != null) 'displayName': displayName,
        if (profilePictureUrl != null) 'profilePictureUrl': profilePictureUrl,
        if (preferredDepartment != null) 'preferredDepartment': preferredDepartment!.api,
        if (preferredCity != null) 'preferredCity': preferredCity,
      };
}
