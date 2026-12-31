import '../../features/catalog/presentation/models/catalog_models.dart';
import '../../features/chat/domain/models/chat_session_model.dart';
import '../../features/notifications/domain/models/notification_model.dart';
import '../../features/offers_ranking/domain/offer_model.dart';
import '../../features/reviews/domain/review_model.dart';
import '../constants/app_enums.dart';
import '../constants/enum_codec.dart';
import '../models/commerce_models.dart';
import '../network/dto/dto.dart';
import '../network/json_utils.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../network/mappers/mappers.dart';
import '../providers/admin_provider.dart';
import '../providers/featured_provider.dart';
import '../providers/staff_provider.dart';
import '../providers/support_provider.dart';
import 'fixtures/account_fixtures.dart';
import 'fixtures/lives_fixtures.dart';
import 'fixtures/catalog_fixtures.dart';
import 'fixtures/store_discovery_fixtures.dart';
import '../../features/catalog/data/catalog_mappers.dart' show productFromJson;
import 'fixtures/delivery_fixtures.dart';
import 'fixtures/orders_fixtures.dart';
import 'fixtures/social_fixtures.dart';
import 'fixtures/store_fixtures.dart';

/// Datos semilla del mock: **fixtures con la forma del backend** →
/// `Dto.fromJson` → mappers → modelos de la app. Es el mismo camino que
/// seguirán las respuestas reales al conectar la API.
abstract final class MockSeeds {
  static List<LiveDetailDto> get lives => LivesFixtures.lives;
  static bool ownsLive(LiveDto live) => live.store.id == CatalogMockData.currentSellerId;
  static GiftsCatalogDto get liveGifts => LivesFixtures.gifts;
  static List<CoinPackageDto> get coinPackages => LivesFixtures.packages;
  static CoinWalletDto get coinWallet => LivesFixtures.wallet;
  static CoinHistoryDto get coinHistory => LivesFixtures.history;
  static LiveEarningsDto get liveEarnings => LivesFixtures.earnings;
  static GiftSummaryDto get liveGiftSummary => LivesFixtures.summary;
  /// `User.id` del comprador logueado en el mock.
  static const String currentUserId = 'user_1';

  static double? _dbl(Object? v) => v == null ? null : asDouble(v);

  // ── Directorio ─────────────────────────────────────────────────────

  /// `displayName` de un usuario (v3; el backend nunca lo manda vacío).
  static String userName(String userId) {
    final u = AccountFixtures.userById(userId);
    if (u == null) return 'Usuario';
    return (u['displayName'] as String?) ?? displayNameFromEmail(u['email'] as String?, phone: u['phone'] as String?);
  }

  static final Map<String, Rider> _ridersById = {for (final r in riders()) r.id: r};

  static String? riderName(String deliveryProfileId) => _ridersById[deliveryProfileId]?.name;

  // ── Catálogo ───────────────────────────────────────────────────────

  static List<Category> categories() =>
      [for (final j in CatalogFixtures.categories) CategoryWithSubcategoriesDto.fromJson(j).toDomain()];

  /// Medidas exigidas por subcategoría (`measurementFields` de cada una).
  static Map<String, List<MeasurementField>> measurementFields() => {
        for (final c in categories())
          for (final s in c.subcategories)
            if (s.measurementFields.isNotEmpty) s.id: [for (final k in s.measurementFields) measurementField(k)],
      };

  /// Productos del catálogo. Los de la tienda propia traen además
  /// `costPrice` (privado del dueño: en la API solo llega en
  /// `GET /products/mine`; las pantallas públicas no lo muestran).
  static List<Product> products() => [
        for (final j in CatalogFixtures.products)
          // Mismo mapper que la API (lee tarjeta y producto completo).
          productFromJson(j, registerSeller: false).copyWith(
            costPrice: _dbl(CatalogFixtures.costPrices[j['id']]),
            hasWhatsapp: StoreFixtures.whatsappPhone(j['sellerId'] as String) != null,
          ),
      ];

  /// Ofertas de la tienda del usuario (`GET /offers/mine`).
  static List<Offer> myOffers(String sellerId) => [
        for (final j in CatalogFixtures.offers)
          if (j['sellerId'] == sellerId) OfferEntity.fromJson(j).toDomain(),
      ];

  static Map<String, StorePickup> storePickups() {
    final out = <String, StorePickup>{};
    for (final j in CatalogFixtures.pickups) {
      final pickup = RiderPickupStoreDto.fromJson(j).toPickup();
      if (pickup != null) out[j['id'] as String] = pickup;
    }
    return out;
  }

  static Map<String, SellerData> sellers() {
    final pickups = storePickups();
    return {
      for (final j in CatalogFixtures.stores)
        j['id'] as String: PublicStoreDto.fromJson({
          ...j,
          ...?StoreDiscoveryFixtures.publicLocations[j['id']]?.toJson(),
          'hasWhatsapp': StoreFixtures.whatsappPhone(j['id'] as String) != null,
        }).toDomain(
          pickup: pickups[j['id']],
          businesses: j['id'] == 'seller_1' ? CatalogFixtures.businesses.map(StoreBusiness.fromJson).toList() : const [],
        ),
    };
  }

  static List<BankDetail> bankDetails() {
    final b = BankDetailsMaskedDto.fromJson(CatalogFixtures.bankDetails).toDomain();
    return b == null ? [] : [b];
  }

  // ── Cuenta y logística ─────────────────────────────────────────────

  static List<Address> addresses() => [for (final j in AccountFixtures.addresses) BuyerAddressEntity.fromJson(j).toDomain()];

  static List<DeliveryRate> deliveryRates() => [for (final j in DeliveryFixtures.rates) DeliveryRateEntity.fromJson(j).toDomain()];

  static List<IntercityRate> intercityRates() =>
      [for (final j in DeliveryFixtures.intercityRates) IntercityRateEntity.fromJson(j).toDomain()];

  static List<Rider> riders() => [for (final j in DeliveryFixtures.riders) AdminRiderDto.fromJson(j).toDomain()];

  static List<AdminUser> adminUsers() {
    final kyc = <String, KycStatus>{
      for (final s in AccountFixtures.sellerProfiles)
        s['userId'] as String: enumFromApi(KycStatus.values, s['kycStatus'], KycStatus.unverified),
    };
    return [
      for (final j in AccountFixtures.users)
        AdminUserListItemDto.fromJson(j).toDomain(kycStatus: kyc[j['id']] ?? KycStatus.unverified),
    ];
  }

  // ── Compras ────────────────────────────────────────────────────────

  static List<PaymentIntentEntity> get _intentDtos =>
      [for (final j in OrdersFixtures.paymentIntents) PaymentIntentEntity.fromJson(j)];

  static List<ShipmentEntity> get _shipmentDtos => [for (final j in OrdersFixtures.shipments) ShipmentEntity.fromJson(j)];

  static List<SupportTicketEntity> get _ticketDtos =>
      [for (final j in SocialFixtures.supportTickets) SupportTicketEntity.fromJson(j)];

  /// v3: el QR trae `buyerId` (o `sellerId` en destacados), `createdAt`,
  /// `paidAt` y `refundedAmount`: ya no se estiman.
  static List<PaymentIntent> paymentIntents() {
    final tickets = _ticketDtos;
    final placements = [for (final j in StoreFixtures.featuredPlacements) FeaturedPlacementEntity.fromJson(j)];
    return [
      for (final dto in _intentDtos)
        dto.toDomain(
          reportTicketId: tickets
              .where((t) => t.entityType == 'PAYMENT' && t.relatedEntityId == dto.id && _isOpen(t.status))
              .map((t) => t.id)
              .firstOrNull,
          featuredPlacementId: placements.where((p) => p.paymentIntentId == dto.id).map((p) => p.id).firstOrNull,
        ),
    ];
  }

  static bool _isOpen(SupportTicketStatus s) => s == SupportTicketStatus.open || s == SupportTicketStatus.inProgress;

  /// v3: el envío trae `createdAt` y los repartidores (`pickupRider` /
  /// `dropoffRider`).
  static List<Shipment> shipments() {
    final codes = {
      for (final j in OrdersFixtures.deliveryCodes) DeliveryCodeDto.fromJson(j).shipmentId: DeliveryCodeDto.fromJson(j).code,
    };
    return [
      for (final dto in _shipmentDtos)
        dto.toDomain(
          buyerName: userName(dto.buyerId),
          riderName: riderName,
          deliveryCode: codes[dto.id],
        ),
    ];
  }

  static List<Order> orders() {
    final byId = {for (final p in products()) p.id: p};
    final intents = {for (final i in _intentDtos) i.id: i.status};
    final deliveryTypes = {for (final s in _shipmentDtos) s.id: s.deliveryType};
    final disputes = {
      for (final t in _ticketDtos)
        if (t.entityType == 'ORDER' && _isOpen(t.status)) t.relatedEntityId: t.reason,
    };
    return [
      for (final j in OrdersFixtures.orders)
        if (byId[j['productId']] != null)
          OrderTicketEntity.fromJson(j).toDomain(
            product: byId[j['productId']]!,
            buyerName: userName(j['buyerId'] as String),
            intentStatus: intents[j['paymentIntentId']],
            disputeReason: disputes[j['id']],
            readyBy: j['readyById'] == null ? null : userName(j['readyById'] as String),
            unitCost: _dbl(j['unitCost']),
            deliveryType: deliveryTypes[j['shipmentId']] ?? DeliveryType.standard,
            // El dueño recibe unitCost/costAmount/profit en my-sales.
            showProfit: j['productId'] != null && byId[j['productId']]!.sellerId == CatalogMockData.currentSellerId,
          ),
    ];
  }

  // ── Tienda ─────────────────────────────────────────────────────────

  static List<FeaturedRate> featuredRates() =>
      [for (final j in StoreFixtures.featuredRates) FeaturedRateEntity.fromJson(j).toDomain()];

  static List<FeaturedPlacement> featuredPlacements() => [
        for (final j in StoreFixtures.featuredPlacements)
          FeaturedPlacementEntity.fromJson(j).toDomain(
            fallbackDepartment: enumFromApi(
              BolivianDepartment.values,
              CatalogFixtures.storeById(j['sellerId'] as String)?['department'],
              BolivianDepartment.laPaz,
            ),
          ),
      ];

  static List<StaffMember> staff() => [for (final j in StoreFixtures.staff) StoreStaffEntity.fromJson(j).toDomain()];

  // ── Chat, notificaciones, reseñas y soporte ────────────────────────

  static Map<String, List<ChatMessage>> chatMessages() {
    final out = <String, List<ChatMessage>>{};
    for (final j in SocialFixtures.chatMessages) {
      final dto = MessageEntity.fromJson(j);
      out.putIfAbsent(dto.chatSessionId, () => []).add(dto.toDomain(
            myUserId: currentUserId,
            senderName: dto.senderId == null ? null : userName(dto.senderId!).split(' ').first,
          ));
    }
    return out;
  }

  /// v3: la bandeja trae `lastMessage`, `unreadCount` y `myRole`.
  static List<ChatSessionModel> chatSessions() => [
        for (final j in SocialFixtures.chatSessions)
          ChatSessionListItemDto.fromJson(j).toDomain(myUserId: currentUserId).copyWith(
            canReview: j['canReview'] == true,
          ),
      ];

  static List<NotificationModel> notifications() =>
      [for (final j in SocialFixtures.notifications) NotificationEntity.fromJson(j).toDomain()];

  static List<Review> reviews() {
    final byId = {for (final p in products()) p.id: p};
    return [
      for (final j in SocialFixtures.reviews)
        () {
          final dto = ReviewEntity.fromJson(j);
          final productId = SocialFixtures.reviewedOrderProducts[dto.orderId] ?? '';
          return dto.toDomain(
            productId: productId,
            productTitle: byId[productId]?.title ?? 'Producto',
            authorName: userName(dto.buyerId),
          );
        }(),
    ];
  }

  static List<SupportTicket> supportTickets() {
    final ordersById = {for (final o in orders()) o.id: o};
    final stores = sellers();
    return [
      for (final dto in _ticketDtos)
        () {
          final order = dto.entityType == 'ORDER' ? ordersById[dto.relatedEntityId] : null;
          final extra = dto.entityType == 'ORDER' ? SocialFixtures.ticketOrders[dto.relatedEntityId] : null;
          final sellerId = order?.sellerId ?? extra?.sellerId;
          // GENERAL: el admin ve con quién hablar (`related`: correo y celular).
          final user = dto.entityType == 'GENERAL' ? AccountFixtures.userById(dto.creatorId) : null;
          return dto.toDomain(
            userName: userName(dto.creatorId),
            shopName: sellerId == null ? (dto.creatorId == 'user_45' && user != null ? stores['seller_2']?.storeName : null) : stores[sellerId]?.storeName,
            amount: order?.totalAmount ?? extra?.amount,
            userContact: user == null ? null : [user['email'], user['phone']].whereType<String>().join(' · '),
          );
        }(),
    ];
  }
}
