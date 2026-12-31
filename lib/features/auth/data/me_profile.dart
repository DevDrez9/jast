import '../../../core/network/dto/dto.dart' show IdNameDto, storeCategoriesFromJson;
import '../../../core/network/dto/store_discovery.dart' show StoreMapSettingsDto;
import '../../../core/constants/app_enums.dart';
import '../../../core/constants/enum_codec.dart';
import '../../../core/models/zone_models.dart';
import '../../../core/network/json_utils.dart';

/// `GET /users/me` (MeResponseDto). Fuente de verdad de roles y perfiles.
/// Ojo con los ids: `id` (userId) ≠ `buyer.id` ≠ `seller.id` ≠ `delivery.id`
/// (DeliveryProfile) ≠ `staff.id` (StoreStaff).
/// v3: `displayName` y, en la tienda, `description` y respuesta automática.
/// v4: recojo con zona + pin (`hasPickupLocation`), `plan` + `planTerms` y
/// `deliveryProfile.riderType`.
class MeProfile {
  const MeProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.phone,
    required this.roles,
    required this.status,
    required this.strikes,
    required this.isTwoFactorEnabled,
    this.profilePictureUrl,
    this.buyer,
    this.seller,
    this.delivery,
    this.staff,
    this.rawJson,
  });

  final String id;
  final String email;

  /// Nombre visible (nunca vacío: si el usuario no lo indicó, el backend lo
  /// deriva del correo).
  final String displayName;
  final String phone;
  final List<String> roles;
  final AccountStatus status;
  final String? profilePictureUrl;
  final int strikes;
  final bool isTwoFactorEnabled;
  final MeBuyer? buyer;
  final MeSeller? seller;
  /// Perfil de repartidor (rol DELIVERY).
  final MeDelivery? delivery;

  /// Membresía de encargado (rol STORE_MANAGER).
  final MeStaff? staff;
  final Json? rawJson;

  factory MeProfile.fromJson(Json j) => MeProfile(
        rawJson: j,
        id: asString(j['id']),
        email: asString(j['email']),
        displayName: asString(j['displayName']),
        phone: asString(j['phone']),
        roles: asStringList(j['roles']),
        status: enumFromApi(AccountStatus.values, j['status'], AccountStatus.active),
        profilePictureUrl: asStringOrNull(j['profilePictureUrl']),
        strikes: asInt(j['strikes']),
        isTwoFactorEnabled: asBool(j['isTwoFactorEnabled']),
        buyer: j['buyerProfile'] == null ? null : MeBuyer.fromJson(asJson(j['buyerProfile'])),
        seller: j['sellerProfile'] == null ? null : MeSeller.fromJson(asJson(j['sellerProfile'])),
        delivery: j['deliveryProfile'] == null ? null : MeDelivery.fromJson(asJson(j['deliveryProfile'])),
        staff: j['staffMembership'] == null ? null : MeStaff.fromJson(asJson(j['staffMembership'])),
      );
}

class MeBuyer {
  const MeBuyer({required this.id, required this.tier, this.preferredDepartment, this.preferredCity});
  final String id;
  final BuyerTier tier;
  final BolivianDepartment? preferredDepartment;
  final String? preferredCity;

  factory MeBuyer.fromJson(Json j) => MeBuyer(
        id: asString(j['id']),
        tier: enumFromApi(BuyerTier.values, j['tierLevel'], BuyerTier.frecuente),
        preferredDepartment: enumFromApiOrNull(BolivianDepartment.values, j['preferredDepartment']),
        preferredCity: asStringOrNull(j['preferredCity']),
      );
}

class MeSeller {
  const MeSeller({
    required this.id,
    required this.storeName,
    required this.kycStatus,
    required this.hasBankAccount,
    this.planId,
    this.planCode,
    this.planName,
    this.logoUrl,
    this.bannerUrl,
    this.department,
    this.city,
    this.bankName,
    this.storeCategoryId,
    this.categories = const [],
    this.activeProductsLimit,
    this.salesLimitPerPeriod,
    this.commissionPercentage,
    this.benefits = const [],
    this.description,
    this.hasPickupLocation = false,
    this.pickupZone,
    this.pickupReference,
    this.pickupPhone,
    this.pickupHours,
    this.pickupLat,
    this.pickupLng,
    this.autoReplyEnabled = false,
    this.autoReplyTemplate,
    this.viewCount = 0,
    this.mapSettings = const StoreMapSettingsDto(),
    this.showWhatsapp = true,
  });

  /// «Sobre la tienda».
  final String? description;

  /// v4: zona + pin de recojo configurados (`hasPickupLocation`). Sin ellos
  /// nadie puede comprarle: paso del onboarding.
  final bool hasPickupLocation;
  final DeliveryZone? pickupZone;
  final String? pickupReference;
  final String? pickupPhone;
  final String? pickupHours;
  final double? pickupLat;
  final double? pickupLng;

  /// Punto público del mapa de tiendas, distinto del recojo.
  final StoreMapSettingsDto mapSettings;

  /// «Mostrar mi WhatsApp» en la página pública de la tienda.
  final bool showWhatsapp;
  final bool autoReplyEnabled;
  final String? autoReplyTemplate;
  final int viewCount;

  final String id;
  final String storeName;
  final String? logoUrl;
  final String? bannerUrl;
  final BolivianDepartment? department;
  final String? city;
  final KycStatus kycStatus;
  final bool hasBankAccount;
  final String? bankName;
  final String? storeCategoryId;
  final List<IdNameDto> categories;

  /// v4: `sellerProfile.plan` (con beneficios) y `planTerms` (comisión vigente).
  final String? planId;
  final String? planCode;
  final String? planName;
  final int? activeProductsLimit;
  final int? salesLimitPerPeriod;
  final double? commissionPercentage;

  /// `plan.benefits[].code` (sin los «Próximamente»).
  final List<PlanBenefitCode> benefits;

  bool hasBenefit(PlanBenefitCode code) => benefits.contains(code);

  factory MeSeller.fromJson(Json j) {
    final plan = asJsonOrNull(j['plan']);
    final terms = asJsonOrNull(j['planTerms']);
    final zone = asJsonOrNull(j['pickupZone']);
    return MeSeller(
      id: asString(j['id']),
      storeName: asString(j['storeName']),
      showWhatsapp: asBool(j['showWhatsapp'], true),
      logoUrl: asStringOrNull(j['logoUrl']),
      bannerUrl: asStringOrNull(j['bannerUrl']),
      department: enumFromApiOrNull(BolivianDepartment.values, j['department']),
      city: asStringOrNull(j['city']),
      kycStatus: enumFromApi(KycStatus.values, j['kycStatus'], KycStatus.unverified),
      hasBankAccount: asBool(j['hasBankAccount']),
      bankName: asStringOrNull(j['bankName']),
      categories: storeCategoriesFromJson(j),
      storeCategoryId: asStringOrNull(j['storeCategoryId']) ??
          asStringOrNull(asJsonOrNull(j['storeCategory'])?['id']),
      planId: asStringOrNull(plan?['id']),
      planCode: asStringOrNull(plan?['code']),
      planName: asStringOrNull(plan?['name']),
      activeProductsLimit: plan?['activeProductsLimit'] == null ? null : asInt(plan!['activeProductsLimit']),
      salesLimitPerPeriod: plan?['salesLimitPerPeriod'] == null ? null : asInt(plan!['salesLimitPerPeriod']),
      commissionPercentage: terms?['commissionPercentage'] == null ? null : asDouble(terms!['commissionPercentage']),
      benefits: [
        for (final b in asJsonList(plan?['benefits']))
          if (b['comingSoon'] != true)
            if (enumFromApiOrNull(PlanBenefitCode.values, b['code']) case final code?) code,
      ],
      description: asStringOrNull(j['description']),
      hasPickupLocation: asBool(j['hasPickupLocation']),
      pickupZone: zone == null
          ? null
          : DeliveryZone(
              id: asString(zone['id']),
              name: asString(zone['name']),
              code: asString(zone['code']),
              color: asString(zone['color'], '#9E9E9E'),
              textColor: asString(zone['textColor'], '#FFFFFF'),
              city: asString(zone['city']),
              department: enumFromApi(BolivianDepartment.values, zone['department'], BolivianDepartment.laPaz),
            ),
      pickupReference: asStringOrNull(j['pickupReference']),
      pickupPhone: asStringOrNull(j['pickupPhone']),
      pickupHours: asStringOrNull(j['pickupHours']),
      mapSettings: StoreMapSettingsDto.fromJson(j),
      pickupLat: j['pickupLat'] == null ? null : asDouble(j['pickupLat']),
      pickupLng: j['pickupLng'] == null ? null : asDouble(j['pickupLng']),
      autoReplyEnabled: asBool(j['autoReplyEnabled']),
      autoReplyTemplate: asStringOrNull(j['autoReplyTemplate']),
      viewCount: asInt(j['viewCount']),
    );
  }
}

/// `deliveryProfile` (DeliveryProfileEntity).
class MeDelivery {
  const MeDelivery({
    required this.id,
    required this.isVerified,
    required this.isActive,
    this.department,
    this.city,
    this.vehicleType,
    this.licensePlate,
    this.riderType = RiderType.priority,
    this.employmentType = EmploymentType.staff,
  });

  /// v4: PRIORITY (moto: prioritarios asignados en turno) o STANDARD (rutas
  /// desde el depósito).
  final RiderType riderType;

  /// 05-11-2026: personal propio o asociado.
  final EmploymentType employmentType;
  final String id;
  final bool isVerified;
  final bool isActive;
  final BolivianDepartment? department;
  final String? city;
  final String? vehicleType;
  final String? licensePlate;

  factory MeDelivery.fromJson(Json j) => MeDelivery(
        id: asString(j['id']),
        isVerified: asBool(j['isVerified']),
        isActive: asBool(j['isActive']),
        department: enumFromApiOrNull(BolivianDepartment.values, j['department']),
        city: asStringOrNull(j['city']),
        vehicleType: asStringOrNull(j['vehicleType']),
        licensePlate: asStringOrNull(j['licensePlate']),
        riderType: enumFromApi(RiderType.values, j['riderType'], RiderType.priority),
        employmentType: enumFromApi(EmploymentType.values, j['employmentType'], EmploymentType.staff),
      );
}

/// `staffMembership` (MeStaffMembershipDto).
class MeStaff {
  const MeStaff({required this.id, required this.sellerId, required this.isActive, required this.canPrepareOrders});
  final String id;
  final String sellerId;
  final bool isActive;
  final bool canPrepareOrders;

  factory MeStaff.fromJson(Json j) => MeStaff(
        id: asString(j['id']),
        sellerId: asString(j['sellerId']),
        isActive: asBool(j['isActive']),
        canPrepareOrders: asBool(j['canPrepareOrders']),
      );
}
