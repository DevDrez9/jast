import 'store_banner_fixture.dart';
import '../../network/json_utils.dart';
import '../../network/mappers/people.dart';
import '../mock_clock.dart';
import 'v4_fixtures.dart';

/// Usuarios y direcciones con la forma del backend v3.
///
/// v3 guarda `displayName` (nombre visible). Si el usuario no lo indicó, el
/// backend lo deriva del correo (`daniela.rojas@…` → «Daniela Rojas»); por
/// eso solo algunos usuarios del mock lo traen explícito.
abstract final class AccountFixtures {
  static Json _user(String id, String email, String phone, List<String> roles,
          {String status = 'ACTIVE', int strikes = 0, int daysAgo = 120, String? name}) =>
      {
        'id': id,
        'email': email,
        'displayName': name ?? displayNameFromEmail(email, phone: phone),
        'phone': phone,
        'roles': roles,
        'status': status,
        'strikes': strikes,
        'createdAt': ago(days: daysAgo),
      };

  /// `GET /admin/users` → `AdminUserListItemDto[]`.
  static final List<Json> users = [
    _user('user_1', 'daniela.rojas@gmail.com', '+591 71234567', ['BUYER', 'SELLER'], daysAgo: 420),
    _user('user_7', 'marcelo.vargas.terrazas@gmail.com', '+591 76011223', ['BUYER']),
    _user('user_9', 'lucia.fernandez.vaca@gmail.com', '+591 70012345', ['BUYER']),
    _user('user_12', 'carla.gutierrez@gmail.com', '+591 70451122', ['BUYER']),
    _user('user_15', 'wilfredo.condori@gmail.com', '+591 69900112', ['BUYER'], strikes: 1),
    _user('user_19', 'jhonny.choque@gmail.com', '+591 71455820', ['BUYER']),
    _user('user_20', 'ximena.salazar@hotmail.com', '+591 77755120', ['BUYER', 'SELLER'], status: 'BANNED', strikes: 3),
    _user('user_22', 'carla.mendoza@gmail.com', '+591 73344556', ['BUYER']),
    _user('user_23', 'paola.arancibia@gmail.com', '+591 72200991', ['BUYER']),
    _user('user_31', 'gabriela.rios@gmail.com', '+591 72234981', ['BUYER', 'SELLER']),
    _user('user_40', 'mauricio.paz@gmail.com', '+591 76633210', ['BUYER']),
    _user('user_44', 'ventas@chaco.bo', '+591 33112244', ['BUYER', 'SELLER'], name: 'Marco Antonio Vaca'),
    _user('user_45', 'ventas@maccenter.bo', '+591 22771234', ['BUYER', 'SELLER'], daysAgo: 300, name: 'Jorge Luna'),
    _user('user_46', 'sportline.cbba@gmail.com', '+591 44221100', ['BUYER', 'SELLER'], daysAgo: 210, name: 'Fernando Rocha'),
    _user('user_47', 'tejidos.illimani@gmail.com', '+591 72011223', ['BUYER', 'SELLER'], daysAgo: 160, name: 'Rosario Mamani'),
    _user('user_48', 'casa.chiquitana@gmail.com', '+591 33558877', ['BUYER', 'SELLER'], daysAgo: 95, name: 'Ana Lucía Suárez'),
    _user('user_51', 'javier.quispe@jast.bo', '+591 77001122', ['BUYER', 'DELIVERY'], daysAgo: 60),
    _user('user_52', 'esteban.mamani@jast.bo', '+591 69912004', ['BUYER', 'DELIVERY'], daysAgo: 60),
    _user('user_53', 'roxana.cespedes@jast.bo', '+591 70188345', ['BUYER', 'DELIVERY'], daysAgo: 45),
    // v4: repartidor PRIORITARIO de La Paz y operador del depósito LPZ.
    _user('user_54', 'leonel.choque@jast.bo', '+59170000006', ['BUYER', 'DELIVERY'], daysAgo: 30, name: 'Leonel Choque'),
    _user('user_56', 'deposito@jast.test', '+59170000009', ['WAREHOUSE_OPERATOR'], daysAgo: 20, name: 'Óscar Limachi'),
    _user('user_60', 'rodrigo.aliaga@techzone.bo', '+591 70000004', ['BUYER', 'STORE_MANAGER'], daysAgo: 40),
    _user('user_61', 'valeria.gutierrez@gmail.com', '+591 70321456', ['BUYER', 'STORE_MANAGER'], daysAgo: 12),
    _user('user_63', 'carlos.arteaga@gmail.com', '+591 76540012', ['BUYER']),
    _user('user_64', 'roberto.suarez@gmail.com', '+591 70987112', ['BUYER']),
  ];

  static Json? userById(String id) {
    for (final u in users) {
      if (u['id'] == id) return u;
    }
    return null;
  }

  static Json _seller(String id, String userId, String storeName, String kyc, {String? dept, String? city, int ocrFails = 0}) => {
        'id': id,
        'userId': userId,
        'storeName': storeName,
        'logoUrl': null,
        'bannerUrl': mockStoreBannerUrl,
        'description': null,
        'storeCategoryId': null,
        'storeSubcategoryId': null,
        'department': dept,
        'city': city,
        'kycStatus': kyc,
        'kycCiNumber': null,
        'kycPhotoUrl': null,
        'kycOcrFails': ocrFails,
        'bankName': null,
        'bankAccount': null,
        'bankCode': null,
        'accountNumber': null,
        'pickupZoneId': null,
        'pickupReference': null,
        'pickupLat': null,
        'pickupLng': null,
        'pickupPhone': null,
        'pickupHours': null,
        'autoReplyEnabled': false,
        'autoReplyTemplate': null,
        'viewCount': 0,
        'planId': 'plan_basico',
        'createdAt': seedCreatedAt,
        'updatedAt': seedCreatedAt,
        'deletedAt': null,
        'user': {'email': userById(userId)?['email'] ?? ''},
      };

  /// Perfiles de vendedor con su KYC (forma de `PendingKycItemDto`:
  /// `SellerProfile` + `user.email`). `GET /admin/kyc-pending` devuelve solo
  /// los PENDING / MANUAL_REVIEW.
  static final List<Json> sellerProfiles = [
    _seller('seller_1', 'user_1', 'TechZone Bolivia', 'APPROVED', dept: 'SANTA_CRUZ', city: 'Santa Cruz'),
    _seller('seller_2', 'user_45', 'MacCenter BO', 'APPROVED', dept: 'LA_PAZ', city: 'La Paz'),
    _seller('seller_3', 'user_46', 'SportLine Cochabamba', 'APPROVED', dept: 'COCHABAMBA', city: 'Cochabamba'),
    _seller('seller_4', 'user_47', 'Tejidos Illimani', 'APPROVED', dept: 'LA_PAZ', city: 'La Paz'),
    _seller('seller_5', 'user_48', 'Casa Chiquitana', 'APPROVED', dept: 'SANTA_CRUZ', city: 'Santa Cruz'),
    _seller('seller_20', 'user_20', 'Tienda-8f2a91c0', 'REJECTED', ocrFails: 3),
    _seller('seller_31', 'user_31', 'Dulces Gaby', 'MANUAL_REVIEW', dept: 'LA_PAZ', city: 'La Paz', ocrFails: 2),
    _seller('seller_44', 'user_44', 'Importadora Chaco SRL', 'MANUAL_REVIEW', dept: 'TARIJA', city: 'Yacuiba', ocrFails: 2),
  ];

  // ── Direcciones (`BuyerAddressEntity`) del comprador user_1 ───────────────
  // v4: zona + pin + referencia corta (sin dirección escrita). addr_3 es una
  // dirección vieja (`needsUpdate`) y addr_4 usa una zona que el admin
  // desactivó: las dos hacen fallar el checkout con el mensaje del backend.

  static Json _address(String id, String label, String? zoneId, String phone,
      {String? reference, bool isDefault = false, int daysAgo = 90, String? from, String? to, String? dept, String? city,
      double dLat = 0, double dLng = 0}) {
    final zone = V4Fixtures.zoneView(zoneId);
    final pin = zoneId == null ? null : V4Fixtures.pinIn(zoneId, dLat: dLat, dLng: dLng);
    return {
      'id': id,
      'buyerId': 'user_1',
      'label': label,
      'department': zone?['department'] ?? dept ?? 'LA_PAZ',
      'city': zone?['city'] ?? city ?? 'La Paz',
      'zoneId': zoneId,
      'zone': zone,
      'reference': reference,
      'lat': pin?.lat.toStringAsFixed(6),
      'lng': pin?.lng.toStringAsFixed(6),
      'phone': phone,
      'receptionFrom': from,
      'receptionTo': to,
      'needsUpdate': zoneId == null || pin == null,
      'isDefault': isDefault,
      'createdAt': ago(days: daysAgo),
      'updatedAt': ago(days: daysAgo),
    };
  }

  /// `GET /users/me/addresses`.
  static final List<Json> addresses = [
    _address('addr_1', 'Casa', 'zone_lpz_sop', '+591 71234567',
        reference: 'Edificio Illimani, piso 3', isDefault: true, daysAgo: 200, from: '15:00', to: '19:00', dLat: 0.0012, dLng: -0.0008),
    _address('addr_2', 'Oficina', 'zone_alt_sat', '+591 71234567',
        reference: 'Frente al mercado Satélite', daysAgo: 120, dLat: -0.001, dLng: 0.0015),
    _address('addr_3', 'Casa de mamá', null, '+591 76543210',
        reference: 'Calle Los Pinos #45 (dirección vieja)', dept: 'SANTA_CRUZ', city: 'Santa Cruz', daysAgo: 30),
    _address('addr_4', 'Depa de Obrajes', 'zone_lpz_obr', '+591 71234567', reference: 'Calle 15, casa verde', daysAgo: 400),
  ];
}
