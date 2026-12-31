import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import '../network/api/storage_api.dart';
import '../network/api_client.dart';
import '../network/json_utils.dart';
import '../network/storage_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/data/me_profile.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../app/app_restart.dart';
import '../config/app_env.dart';
import '../network/api/auth_api.dart';
import '../network/api/users_api.dart';
import '../network/dto/dto.dart';
import '../error/app_exception.dart';
import '../network/mappers/people.dart';
import '../network/api/devices_api.dart';
import '../network/api_call.dart';
import '../providers/devices_provider.dart';
import '../providers/favorites_provider.dart';
import '../storage/storage_provider.dart';
import '../storage/secure_storage_service.dart';
import '../constants/app_enums.dart';
import '../providers/admin_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/logistics_provider.dart';
import '../providers/orders_provider.dart';
import '../providers/store_provider.dart';
import '../realtime/socket_service.dart';
import 'auth_state.dart';

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});

typedef PendingContactChange = ({
  ContactChangeRequest request,
  String value,
  bool isPhone,
});

// El backend no expone una consulta del cambio pendiente.
final _pendingContactChange = StateProvider<PendingContactChange?>((ref) => null);
final pendingContactChangeProvider = Provider<PendingContactChange?>((ref) {
  final auth = ref.watch(authProvider);
  return auth is AuthAuthenticated ? ref.watch(_pendingContactChange) : null;
});

/// Usuario con sesión, para los providers con datos **del usuario**
/// (carrito, direcciones, compras, chats, notificaciones…): lo vigilan con
/// `ref.watch` y así se vacían y recargan de la API al entrar o salir otra
/// cuenta. En modo demo es constante (los datos de ejemplo no se reinician).
final sessionScopeProvider = Provider<String?>((ref) {
  if (AppEnv.useMock) return 'demo';
  final auth = ref.watch(authProvider);
  return auth is AuthAuthenticated ? Session.userId : null;
});

/// Mensajes exactos del backend que la UI muestra tal cual.
class AuthMessages {
  static const suspended = 'Tu cuenta está suspendida o fue eliminada. Contacta a soporte.';
  static const bannedByStrikes = 'Tu cuenta ha sido suspendida por infracciones repetidas.';
  static const sessionExpired = 'Tu sesión expiró. Inicia sesión de nuevo.';
}

/// Datos de la sesión que no viven en [AuthAuthenticated] (ids de perfiles).
class Session {
  static String? userId;
  static String? buyerId;

  /// `deliveryProfile.id` (repartidor).
  static String? deliveryProfileId;

  /// Tienda donde el usuario es encargado (`staffMembership.sellerId`).
  static String? staffSellerId;
  static String? preferredCity;

  /// Roles de `GET /users/me` (null = todavía no se sabe).
  static List<String>? roles;

  /// Carrito y «Mis compras» son solo de BUYER: el admin recibía 403 en
  /// `GET /cart` y `GET /orders/my-purchases` al abrir la app (L1).
  static bool get canBuy => roles == null || roles!.contains('BUYER');

  static void clear() {
    userId = null;
    roles = null;
    buyerId = null;
    deliveryProfileId = null;
    staffSellerId = null;
    preferredCity = null;
  }
}

/// Sesión (03-guia-frontend §2):
/// - Sin token → [AuthUnauthenticated] → login.
/// - Con token → `GET /users/me` → [AuthAuthenticated].
/// - El servidor fija la duración del JWT (90 días). Un 401 cierra la sesión.
///
/// Con `USE_MOCK=false` llama a la API; si no, usa el mock de siempre.
class AuthNotifier extends StateNotifier<AuthState> with WidgetsBindingObserver {
  final Ref ref;
  static const _retryDelays = [3, 6, 12, 24, 30];
  int _sessionVersion = 0;
  int _retryIndex = 0;
  Timer? _retryTimer;
  Timer? _splashTimer;
  VoidCallback? _retryNow;
  WidgetsBinding? _recoveryBinding;

  AuthNotifier(this.ref) : super(AuthInitial()) {
    checkAuthStatus();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  /// Perfil que devolvería `GET /users/me` (mock en memoria).
  AuthAuthenticated? _me;

  AuthAuthenticated _defaultProfile(String phone) => AuthAuthenticated(
        roles: ['BUYER', 'SELLER'],
        name: 'Daniela Rojas',
        email: 'daniela.rojas@gmail.com',
        phone: phone,
        kycStatus: KycStatus.approved,
        activeRole: AppRole.buyer,
      );

  String _message(Object e) => e is AppException ? e.message : 'Ocurrió un error inesperado';

  // ── API: sesión desde GET /users/me ──────────────────────────────────

  SecureStorageService get _storage => ref.read(secureStorageServiceProvider);

  AppRole? get _currentRole {
    final current = state;
    return current is AuthAuthenticated ? current.activeRole : null;
  }

  bool _isCurrent(int version) => mounted && version == _sessionVersion;

  Future<bool> _matchesSession(int version, String? token) async =>
      _isCurrent(version) && await _storage.getToken() == token && _isCurrent(version);

  Future<void> _cacheMe(String token, MeProfile me) async {
    final raw = me.rawJson;
    if (raw == null) return;
    try {
      await _storage.saveCachedMe(token, jsonEncode(raw));
    } catch (_) {}
  }

  void _publishMe(MeProfile me, String? token, {AppRole? keepRole}) {
    final profile = _authFromMe(me, keepRole: keepRole);
    if (token != null) unawaited(_cacheMe(token, me));
    state = profile;
  }

  /// Sesión a partir del perfil (`GET /users/me` o la respuesta de
  /// confirmar el cambio de correo/celular).
  AuthAuthenticated _authFromMe(MeProfile me, {AppRole? keepRole}) {
    if (me.status != AccountStatus.active) {
      throw AuthException(AuthMessages.suspended, statusCode: 401);
    }
    _applySession(me);
    final roleNames = me.roles;
    // Sin modo a mantener, el último que eligió en este celular (antes la
    // tienda volvía a «Comprar» cada vez que abría la app o entraba).
    final wanted = keepRole ?? _savedRole(me.id);
    final role = wanted != null && _hasMode(roleNames, wanted) ? wanted : _initialMode(roleNames);
    return AuthAuthenticated(
      roles: roleNames,
      profilePictureUrl: me.profilePictureUrl,
      status: me.status,
      // v3: `displayName` (nunca vacío; si falta, se deriva del correo).
      name: me.displayName.isNotEmpty ? me.displayName : displayNameFromEmail(me.email, phone: me.phone),
      email: me.email,
      phone: me.phone,
      kycStatus: me.seller?.kycStatus ?? KycStatus.unverified,
      activeRole: role,
      twoFactorEnabled: me.isTwoFactorEnabled,
      canPrepareOrders: me.staff?.canPrepareOrders ?? false,
    );
  }

  static bool _hasMode(List<String> roles, AppRole mode) => switch (mode) {
        AppRole.buyer => roles.contains('BUYER'),
        AppRole.seller => roles.contains('SELLER'),
        AppRole.storeManager => roles.contains('STORE_MANAGER'),
        AppRole.delivery => roles.contains('DELIVERY'),
        AppRole.admin => roles.contains('ADMIN'),
        AppRole.warehouseOperator => roles.contains('WAREHOUSE_OPERATOR'),
      };

  /// Modo con el que entra: el repartidor va a su pool y el encargado a la
  /// bandeja de la tienda; el resto, a la portada como comprador.
  static AppRole _initialMode(List<String> roles) {
    if (roles.contains('WAREHOUSE_OPERATOR') && !roles.contains('SELLER')) return AppRole.warehouseOperator;
    if (roles.contains('DELIVERY') && !roles.contains('SELLER')) return AppRole.delivery;
    if (roles.contains('STORE_MANAGER') && !roles.contains('SELLER')) return AppRole.storeManager;
    return AppRole.buyer;
  }

  void _applySession(MeProfile me) {
    Session.userId = me.id;
    Session.roles = List.of(me.roles);
    Session.buyerId = me.buyer?.id;
    Session.deliveryProfileId = me.delivery?.id;
    Session.staffSellerId = me.staff?.sellerId;
    Session.preferredCity = me.buyer?.preferredCity;
    final seller = me.seller;
    // El encargado trabaja sobre la tienda del dueño.
    CatalogMockData.currentSellerId = seller?.id ?? me.staff?.sellerId ?? '';
    final delivery = me.delivery;
    if (delivery != null) {
      // El repartidor no puede pedir `GET /admin/delivery/riders`: su ficha
      // sale de `deliveryProfile`.
      ref.read(ridersProvider.notifier).ensure(Rider(
            id: delivery.id,
            userId: me.id,
            name: me.displayName.isNotEmpty ? me.displayName : displayNameFromEmail(me.email, phone: me.phone, fallback: 'Repartidor'),
            phone: me.phone,
            email: me.email,
            department: delivery.department ?? BolivianDepartment.laPaz,
            city: delivery.city ?? '',
            vehicleType: delivery.vehicleType,
            licensePlate: delivery.licensePlate,
            isActive: delivery.isActive,
            isVerified: delivery.isVerified,
            riderType: delivery.riderType,
            employmentType: delivery.employmentType,
          ));
      ref.read(currentRiderIdProvider.notifier).state = delivery.id;
    }
    // Carrito, direcciones, compras, chats, etc. se cargan solos al cambiar
    // [sessionScopeProvider].
    if (seller == null) return;
    ref.read(storeProfileProvider.notifier).setFromSession(
          storeName: seller.storeName,
          storeCategoryId: seller.storeCategoryId,
          categories: seller.categories,
          department: seller.department,
          city: seller.city,
          logoUrl: seller.logoUrl,
          bannerUrl: seller.bannerUrl,
          description: seller.description,
          autoReplyEnabled: seller.autoReplyEnabled,
          autoReplyTemplate: seller.autoReplyTemplate,
          mapSettings: seller.mapSettings,
          showWhatsapp: seller.showWhatsapp,
          // v4: recojo = zona + pin (sin dirección escrita).
          pickup: seller.pickupZone == null && seller.pickupLat == null
              ? null
              : StorePickup(
                  department: seller.department ?? seller.pickupZone?.department ?? BolivianDepartment.laPaz,
                  city: seller.city ?? seller.pickupZone?.city ?? '',
                  pickupZone: seller.pickupZone,
                  lat: seller.pickupLat,
                  lng: seller.pickupLng,
                  reference: seller.pickupReference,
                  phone: seller.pickupPhone,
                  hours: seller.pickupHours,
                ),
        );
    // v4: plan (con beneficios) y comisión vigente (`plan` + `planTerms`).
    ref.read(storePlanFromSessionProvider.notifier).state = StorePlan(
      code: seller.planCode ?? 'BASICO',
      name: seller.planName ?? 'Particular',
      commission: seller.commissionPercentage ?? 7,
      productLimit: seller.activeProductsLimit,
      salesLimit: seller.salesLimitPerPeriod,
      benefits: seller.benefits,
    );
    final bank = ref.read(bankDetailsProvider.notifier);
    bank.setFromSession(hasAccount: seller.hasBankAccount, bankName: seller.bankName);
    if (seller.hasBankAccount) bank.load();
    ref.read(productsProvider.notifier).loadMine().catchError((_) {});
  }

  Future<void> _startSession(String accessToken, int version, {AppRole? role}) async {
    if (!_isCurrent(version)) return;
    await _storage.saveToken(accessToken);
    if (!_isCurrent(version)) return;
    final me = await _repo.me();
    if (!await _matchesSession(version, accessToken)) return;
    _publishMe(me, accessToken, keepRole: role);
    _afterLogin();
  }

  /// `GET /users/me` después de cambiar roles (upgrade a vendedor):
  /// el JWT queda desactualizado, el perfil manda.
  Future<void> refreshMe() async {
    final current = state;
    if (AppEnv.useMock) {
      if (current is AuthAuthenticated) _me = current;
      return;
    }
    if (current is! AuthAuthenticated) return;
    try {
      final version = _sessionVersion;
      final token = await _storage.getToken();
      if (!_isCurrent(version)) return;
      final me = await _repo.me();
      if (await _matchesSession(version, token)) _publishMe(me, token, keepRole: _currentRole);
    } catch (_) {}
  }

  Future<void> updateProfilePhoto(Uint8List? jpeg) async {
    final userId = Session.userId;
    final initial = state;
    if (initial is! AuthAuthenticated || AppEnv.useMock) return;
    final version = _sessionVersion;
    String? url;
    if (jpeg != null) {
      final upload = await ref.read(storageApiProvider).uploadFile(FormData.fromMap({
        'context': UploadContext.profiles.name,
        'file': MultipartFile.fromBytes(jpeg, filename: 'perfil.jpg',
            contentType: DioMediaType('image', 'jpeg')),
      }));
      url = upload.url.trim();
      if (url.isEmpty) throw const FormatException('Falta la URL de la foto');
    }
    if (!_isCurrent(version) || Session.userId != userId) return;
    final user = state;
    if (user is! AuthAuthenticated) return;
    // El DTO generado omite los nulos. Para quitar la foto hay que enviarlo.
    String? token;
    try {
      token = await _storage.getToken();
    } catch (_) {}
    if (!_isCurrent(version)) return;
    final result = await ref.read(apiClientProvider).patch('/users/me',
        data: {'profilePictureUrl': url});
    if (!_isCurrent(version) || Session.userId != userId) return;
    final current = state;
    if (current is AuthAuthenticated) {
      final me = MeProfile.fromJson(asJson(result));
      _publishMe(me, token, keepRole: current.activeRole);
    }
  }

  /// Al abrir la app: sin token va a login; con token pide el perfil.
  Future<void> checkAuthStatus() async {
    final version = _newSessionOperation();
    try {
      state = AuthLoading();
      final token = await _storage.getToken();
      if (!_isCurrent(version)) return;
      if (token == null) {
        state = AuthUnauthenticated();
        return;
      }
      if (AppEnv.useMock) {
        state = _me ?? _defaultProfile('+591 71234567');
        return;
      }
      final cached = await _readCachedMe(token);
      if (!_isCurrent(version)) return;
      _recoveryBinding = WidgetsBinding.instance..addObserver(this);
      await _checkStoredSession(version, token, cached);
    } catch (e) {
      if (_isCurrent(version)) state = AuthError(_message(e));
    }
  }

  Future<MeProfile?> _readCachedMe(String token) async {
    final storage = _storage;
    String? raw;
    try {
      raw = await storage.getCachedMe();
    } catch (_) {
      return null;
    }
    if (raw == null) return null;
    try {
      final json = asJson(jsonDecode(raw));
      final id = json['id'];
      final roles = json['roles'];
      if (id is String && id.trim().isNotEmpty && json['status'] == 'ACTIVE' &&
          roles is List && roles.isNotEmpty && roles.every((role) => role is String)) {
        return MeProfile.fromJson(json);
      }
    } catch (_) {}
    try {
      await storage.deleteCachedMe(token);
    } catch (_) {}
    return null;
  }

  static bool _isTransient(Object error) => error is NetworkException ||
      error is TimeoutException ||
      (error is AppException && (error.statusCode == 429 || (error.statusCode ?? 0) >= 500));

  Future<void> _checkStoredSession(int version, String token, MeProfile? cached) async {
    try {
      await _recoverStoredSession(version, token, cached);
    } catch (e) {
      if (!_isCurrent(version)) return;
      _stopRecovery();
      Session.clear();
      state = AuthError(_message(e));
    }
  }

  Future<void> _recoverStoredSession(int version, String token, MeProfile? cached) async {
    try {
      if (!await _matchesSession(version, token)) {
        if (_isCurrent(version)) _stopRecovery();
        return;
      }
      if (cached != null) {
        _splashTimer = Timer(const Duration(seconds: 6), () async {
          try {
            if (await _matchesSession(version, token) && _splashTimer != null && state is AuthLoading) {
              state = _authFromMe(cached);
            }
          } catch (_) {}
        });
      }
      late final MeProfile me;
      try {
        me = await _repo.me(sessionCheckToken: token, isSessionCheckCurrent: () => _isCurrent(version));
      } finally {
        if (_isCurrent(version)) {
          _splashTimer?.cancel();
          _splashTimer = null;
        }
      }
      if (!await _matchesSession(version, token)) {
        if (_isCurrent(version)) _stopRecovery();
        return;
      }
      _publishMe(me, token, keepRole: _currentRole);
      _stopRecovery();
    } catch (error) {
      if (!await _matchesSession(version, token)) {
        if (_isCurrent(version)) _stopRecovery();
        return;
      }
      final status = error is AppException ? error.statusCode : null;
      if (_isTransient(error)) {
        if (state is AuthLoading && cached != null) {
          state = _authFromMe(cached);
        } else if (state is AuthLoading) {
          state = AuthError(_message(error));
        }
        _scheduleRetry(version, token);
        return;
      }
      _stopRecovery();
      Session.clear();
      if (status == 401) {
        await _storage.deleteToken(ifToken: token);
        if (_isCurrent(version)) state = AuthUnauthenticated();
      } else {
        state = AuthError(_message(error));
        if (status == 403) {
          try {
            await _storage.deleteCachedMe(token);
          } catch (_) {}
        }
      }
    }
  }

  void _scheduleRetry(int version, String token) {
    if (!_isCurrent(version)) return;
    final delay = _retryDelays[_retryIndex];
    if (_retryIndex < _retryDelays.length - 1) _retryIndex++;
    void retry() {
      _retryTimer?.cancel();
      _retryTimer = null;
      _retryNow = null;
      unawaited(_checkStoredSession(version, token, null));
    }
    _retryNow = retry;
    _retryTimer = Timer(Duration(seconds: delay), retry);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _retryNow?.call();
  }

  void _stopRecovery() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryNow = null;
    _splashTimer?.cancel();
    _splashTimer = null;
    _recoveryBinding?.removeObserver(this);
    _recoveryBinding = null;
    _retryIndex = 0;
  }

  int _newSessionOperation() {
    _stopRecovery();
    return ++_sessionVersion;
  }

  /// POST /auth/login. Login por celular + contraseña.
  /// - Cuenta no activa → 401 con [AuthMessages.suspended].
  /// - Con 2FA (solo vendedores) → [AuthTwoFactorRequired] con tempToken (5 min).
  Future<void> login(String phone, String password) async {
    final version = _newSessionOperation();
    state = AuthLoading();
    if (AppEnv.useApi) {
      try {
        final result = await _repo.login(phone: phone, password: password);
        if (!_isCurrent(version)) return;
        if (result.tempToken != null) {
          await ref.read(secureStorageServiceProvider).saveTemp2faToken(result.tempToken!);
          if (!_isCurrent(version)) return;
          state = AuthTwoFactorRequired(tempToken: result.tempToken!, phone: phone);
          return;
        }
        await _startSession(result.accessToken!, version);
      } catch (e) {
        if (_isCurrent(version)) state = AuthError(_message(e));
      }
      return;
    }

    try {
      await Future.delayed(const Duration(seconds: 1));
      final blocked = ref.read(adminUsersProvider).any(
            (u) =>
                u.id == kCurrentBuyerId &&
                (u.status == AccountStatus.banned || u.status == AccountStatus.suspended),
          );
      if (blocked) {
        state = AuthError(AuthMessages.suspended);
        return;
      }

      if (_mockPassword != null && password != _mockPassword) {
        state = AuthError('Celular o contraseña incorrectos');
        return;
      }
      final testProfile = _testAccount(phone);
      if (testProfile != null) {
        await ref.read(secureStorageServiceProvider).saveToken('dummy_jwt_token');
        _me = testProfile;
        state = testProfile;
        _afterLogin();
        return;
      }
      final profile = (_me ?? _defaultProfile(phone)).copyWith(activeRole: AppRole.buyer);
      final secureStorage = ref.read(secureStorageServiceProvider);
      if (profile.twoFactorEnabled && profile.isSeller) {
        const tempToken = 'dummy_temp_2fa_token';
        await secureStorage.saveTemp2faToken(tempToken);
        _me = profile;
        state = AuthTwoFactorRequired(tempToken: tempToken, phone: profile.phone);
        return;
      }

      await secureStorage.saveToken('dummy_jwt_token');
      _me = profile;
      state = profile;
      _afterLogin();
    } catch (e) {
      state = AuthError('Celular o contraseña incorrectos');
    }
  }

  /// Al iniciar sesión: sube los favoritos que el teléfono tenía guardados
  /// (`POST /users/me/favorites/sync`) y registra el dispositivo para push
  /// (`POST /users/me/devices`).
  void _afterLogin() {
    // Con la API, favoritesProvider y devicesProvider dependen de la sesión
    // (sessionScopeProvider → authProvider): leerlos desde aquí lanzaba
    // CircularDependencyError y el login mostraba «Ocurrió un error
    // inesperado». Con la API lo hace MyApp (main.dart) al cambiar la sesión.
    if (AppEnv.useApi) return;
    ref.read(favoritesProvider.notifier).syncFromDevice();
    ref.read(devicesProvider.notifier).registerThisDevice();
  }

  /// Contraseña del mock: null = acepta cualquiera (como antes); después de
  /// `changePassword` el login exige la nueva.
  String? _mockPassword;
  final List<DateTime> _changePasswordAttempts = [];

  /// Cuentas de prueba (solo mock), alineadas con el seed de staging v4
  /// (`SEED_TEST_ACCOUNTS=true`, contraseña `Jota12345!` en staging):
  /// +59170000001 admin · …02 comprador · …03 tienda · …04 encargado ·
  /// …05 tienda Santa Cruz · …06 repartidor PRIORITARIO La Paz · …07
  /// repartidor ESTÁNDAR El Alto (rutas) · …08 repartidor ESTÁNDAR Santa Cruz
  /// · …09 operador del depósito LPZ. Cualquier otro celular entra como
  /// Daniela (comprador + tienda TechZone).
  AuthAuthenticated? _testAccount(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (!digits.contains('7000000')) return null;
    final last = digits.substring(digits.length - 1);
    switch (last) {
      case '1':
        return AuthAuthenticated(roles: ['BUYER', 'ADMIN'], name: 'Admin Jast', email: 'admin@jast.test', phone: phone);
      case '2':
        return AuthAuthenticated(roles: ['BUYER'], name: 'Daniela Rojas', email: 'comprador@jast.test', phone: phone);
      case '3':
      case '5':
        // El mock tiene una sola tienda propia (TechZone, La Paz).
        return AuthAuthenticated(
          roles: ['BUYER', 'SELLER'],
          name: 'Daniela Rojas',
          email: last == '3' ? 'tienda@jast.test' : 'tienda.scz@jast.test',
          phone: phone,
          kycStatus: KycStatus.approved,
          activeRole: AppRole.seller,
        );
      case '4':
        return AuthAuthenticated(
          roles: ['BUYER', 'STORE_MANAGER'],
          name: 'Rodrigo Aliaga',
          email: 'encargado@jast.test',
          phone: phone,
          activeRole: AppRole.storeManager,
          canPrepareOrders: true,
        );
      case '6':
        // Prioritario de La Paz: toma envíos del pool.
        ref.read(currentRiderIdProvider.notifier).state = 'rider_4';
        return AuthAuthenticated(roles: ['BUYER', 'DELIVERY'], name: 'Leonel Choque', phone: phone, activeRole: AppRole.delivery);
      case '7':
        // Estándar de El Alto (misma área que La Paz): trabaja por rutas.
        ref.read(currentRiderIdProvider.notifier).state = 'rider_1';
        return AuthAuthenticated(roles: ['BUYER', 'DELIVERY'], name: 'Esteban Mamani', phone: phone, activeRole: AppRole.delivery);
      case '8':
        ref.read(currentRiderIdProvider.notifier).state = 'rider_3';
        return AuthAuthenticated(roles: ['BUYER', 'DELIVERY'], name: 'Javier Quispe', phone: phone, activeRole: AppRole.delivery);
      case '9':
        // v4: operador del depósito LPZ.
        return AuthAuthenticated(
          roles: ['WAREHOUSE_OPERATOR'],
          name: 'Óscar Limachi',
          email: 'deposito@jast.test',
          phone: phone,
          activeRole: AppRole.warehouseOperator,
        );
    }
    return null;
  }

  /// PATCH /users/me { displayName }. El nombre visible es lo que ven las
  /// tiendas en el chat, las reseñas, las órdenes y las ventas.
  Future<String?> updateDisplayName(String displayName) async {
    final current = state;
    if (current is! AuthAuthenticated) return 'Inicia sesión de nuevo';
    final name = displayName.trim();
    if (name.length < 2) return 'Mínimo 2 caracteres';
    if (name.length > 60) return 'Máximo 60 caracteres';
    if (AppEnv.useApi) {
      try {
        await ref.read(usersApiProvider).updateMe(UpdateMeDto(displayName: name));
        state = current.copyWith(name: name);
        return null;
      } catch (e) {
        return _message(e);
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    state = current.copyWith(name: name);
    _me = state as AuthAuthenticated;
    return null;
  }

  /// POST /auth/change-password { currentPassword, newPassword } (5/min).
  /// El token actual sigue válido hasta vencer: no hace falta volver a
  /// iniciar sesión. Devuelve el error o null.
  Future<String?> changePassword({required String currentPassword, required String newPassword}) async {
    if (state is! AuthAuthenticated) return 'Inicia sesión de nuevo';
    final now = DateTime.now();
    _changePasswordAttempts.removeWhere((t) => now.difference(t) > const Duration(minutes: 1));
    if (_changePasswordAttempts.length >= 5) return 'Demasiados intentos, espera un momento';
    _changePasswordAttempts.add(now);
    if (AppEnv.useApi) {
      try {
        await ref.read(authApiProvider).changePassword(ChangePasswordDto(currentPassword: currentPassword, newPassword: newPassword));
        return null;
      } catch (e) {
        return _message(e);
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (currentPassword.isEmpty || (_mockPassword != null && currentPassword != _mockPassword)) {
      return 'La contraseña actual es incorrecta';
    }
    if (currentPassword == newPassword) return 'La nueva contraseña debe ser distinta de la actual';
    _mockPassword = newPassword;
    return null;
  }

  /// POST /auth/2fa/verify con Authorization: `Bearer <tempToken>`.
  /// Devuelve un mensaje de error o null si el código es correcto.
  Future<String?> verifyTwoFa(String code) async {
    final current = state;
    if (current is! AuthTwoFactorRequired) return 'La sesión expiró. Vuelve a iniciar sesión.';
    final version = _newSessionOperation();
    final secureStorage = ref.read(secureStorageServiceProvider);
    if (AppEnv.useApi) {
      try {
        final token = await _repo.verifyTwoFactor(tempToken: current.tempToken, code: code);
        if (!_isCurrent(version)) return null;
        await secureStorage.deleteTemp2faToken();
        await _startSession(token, version);
        return null;
      } on AppException catch (e) {
        // tempToken vencido (5 min) → volver a login.
        if (_isCurrent(version) && e.statusCode == 401 && e.message.toLowerCase().contains('token')) {
          state = AuthUnauthenticated();
        }
        return e.message;
      } catch (e) {
        return _message(e);
      }
    }
    await Future.delayed(const Duration(milliseconds: 800));
    if (code == '000000') return 'Código incorrecto. Revisa tu app autenticadora.';
    await secureStorage.deleteTemp2faToken();
    await secureStorage.saveToken('dummy_jwt_token');
    state = _me ?? AuthAuthenticated(roles: ['BUYER', 'SELLER'], phone: current.phone, twoFactorEnabled: true);
    return null;
  }

  /// POST /auth/2fa/generate → `{ secret, qrCode }`. Solo vendedores; con
  /// 2FA activo responde 400 (hay que desactivarlo primero).
  Future<({String secret, String qrCode})?> generateTwoFactor() async {
    if (AppEnv.useMock) return (secret: 'Jast-7F3K-Q9LM-2XWD', qrCode: '');
    return _repo.generateTwoFactor();
  }

  /// POST /auth/2fa/enable o /disable con el código de la app autenticadora.
  /// Devuelve el error o null.
  Future<String?> setTwoFactor(bool enabled, {String? code}) async {
    final current = state;
    if (current is! AuthAuthenticated || !current.isSeller) return 'La verificación en 2 pasos es solo para vendedores';
    if (AppEnv.useApi) {
      try {
        if (enabled) {
          await _repo.enableTwoFactor(code ?? '');
        } else {
          await _repo.disableTwoFactor(code ?? '');
        }
      } catch (e) {
        return _message(e);
      }
    }
    state = current.copyWith(twoFactorEnabled: enabled);
    if (AppEnv.useMock) _me = state as AuthAuthenticated;
    return null;
  }

  void cancelTwoFa() => state = AuthUnauthenticated();

  /// POST /users/export-data: copia de mis datos (JSON). Devuelve el JSON
  /// con sangría o el error.
  Future<({String? json, String? error})> exportData() async {
    if (AppEnv.useMock) {
      final current = state;
      final me = current is AuthAuthenticated ? current : null;
      return (
        json: const JsonEncoder.withIndent('  ').convert({
          'displayName': me?.name,
          'email': me?.email,
          'phone': me?.phone,
          'roles': me?.roles,
        }),
        error: null,
      );
    }
    try {
      final dto = await ref.read(usersApiProvider).exportData();
      return (json: const JsonEncoder.withIndent('  ').convert(dto.toJson()), error: null);
    } catch (e) {
      return (json: null, error: _message(e));
    }
  }

  /// POST /users/delete-account: baja de la cuenta y cierre de sesión.
  Future<String?> deleteAccount() async {
    if (AppEnv.useApi) {
      try {
        await ref.read(usersApiProvider).deleteAccount();
      } catch (e) {
        return _message(e);
      }
    }
    await logout();
    return null;
  }

  /// POST /auth/register con aceptación de términos y privacidad y `ci` opcional.
  /// Devuelve la sesión directamente (no hace falta login). Con `ci` el
  /// backend agrega el rol SELLER con una tienda provisional y KYC UNVERIFIED.
  /// Devuelve el error del backend (p. ej. 409 ya registrado) o null.
  Future<String?> register({
    String? displayName,
    required String email,
    required String phone,
    required String password,
    required bool acceptTerms,
    required bool acceptPrivacy,
    String? ci,
  }) async {
    final withCi = ci != null && ci.trim().isNotEmpty;
    if (AppEnv.useApi) {
      final version = _newSessionOperation();
      try {
        final name = displayName?.trim();
        final token = await _repo.register(
          email: email,
          phone: phone,
          password: password,
          acceptTerms: acceptTerms,
          acceptPrivacy: acceptPrivacy,
          ci: withCi ? ci.trim() : null,
          displayName: name == null || name.isEmpty ? null : name,
        );
        await _startSession(token, version, role: withCi ? AppRole.seller : null);
        return null;
      } catch (e) {
        return _message(e);
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 800));
    final profile = AuthAuthenticated(
      roles: ['BUYER', if (withCi) 'SELLER'],
      // `displayName` nunca llega vacío: si no lo indicó, se deriva del correo.
      name: displayName ?? displayNameFromEmail(email),
      email: email,
      phone: phone,
      kycStatus: KycStatus.unverified,
      activeRole: withCi ? AppRole.seller : AppRole.buyer,
    );
    await ref.read(secureStorageServiceProvider).saveToken('dummy_jwt_token');
    if (withCi) _newStore();
    _me = profile;
    state = profile;
    _afterLogin();
    return null;
  }

  /// Tienda nueva (mock): nombre provisional y sin cuenta bancaria.
  void _newStore() {
    ref.read(storeProfileProvider.notifier).resetProvisional();
    ref.read(bankDetailsProvider.notifier).reset();
  }

  /// POST /auth/forgot-password. Siempre "revisa tu correo". El correo trae
  /// un código de 6 dígitos (y el enlace) que vence en 15 minutos; pedir
  /// otro anula el anterior.
  Future<String?> forgotPassword(String email, {String? phone}) async {
    if (AppEnv.useMock) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      _mockReset = (email: email.trim().toLowerCase(), expiresAt: DateTime.now().add(const Duration(minutes: 15)), attempts: 0);
      return null;
    }
    try {
      await _repo.forgotPassword(email, phone: phone);
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  /// POST /auth/reset-password con el token del enlace (15 min).
  Future<String?> resetPassword({required String token, required String password}) async {
    if (AppEnv.useMock) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return null;
    }
    try {
      await _repo.resetPassword(token: token, password: password);
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  /// Mock: código de recuperación vigente (el demo usa [kDemoCode]).
  ({String email, DateTime expiresAt, int attempts})? _mockReset;

  /// POST /auth/reset-password `{ email, code, password }`. Errores del back
  /// (401, sin sesión): «Código inválido o vencido», «Demasiados intentos.
  /// Pide un código nuevo.».
  Future<String?> resetPasswordWithCode({required String email, required String code, required String password}) async {
    if (AppEnv.useApi) {
      try {
        await _repo.resetPasswordWithCode(email: email.trim(), code: code.trim(), password: password);
        return null;
      } catch (e) {
        return _message(e);
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final pending = _mockReset;
    if (pending == null || pending.email != email.trim().toLowerCase() || DateTime.now().isAfter(pending.expiresAt)) {
      return ContactChangeMessages.resetInvalid;
    }
    if (pending.attempts >= 5) return ContactChangeMessages.tooManyAttempts;
    if (code.trim() != kDemoCode) {
      _mockReset = (email: pending.email, expiresAt: pending.expiresAt, attempts: pending.attempts + 1);
      return _mockReset!.attempts >= 5 ? ContactChangeMessages.tooManyAttempts : ContactChangeMessages.resetInvalid;
    }
    _mockReset = null;
    _mockPassword = password;
    return null;
  }

  // ── Cambiar correo o celular (POST /users/me/contact-change) ─────────

  /// Mock: solicitud pendiente y límite de 3 por hora.
  _MockContactChange? _mockChange;
  final List<DateTime> _contactChangeRequests = [];
  int _mockChangeSeq = 1;
  Timer? _contactChangeExpiry;

  void _setPendingContactChange(PendingContactChange? pending) {
    _contactChangeExpiry?.cancel();
    final notifier = ref.read(_pendingContactChange.notifier);
    notifier.state = pending;
    if (pending != null) {
      final remaining = pending.request.expiresAt.difference(DateTime.now());
      _contactChangeExpiry = Timer(remaining, () => notifier.state = null);
    }
  }

  @override
  void dispose() {
    _stopRecovery();
    _contactChangeExpiry?.cancel();
    super.dispose();
  }

  Future<String?> cancelContactChange() async {
    if (state is! AuthAuthenticated) return 'Inicia sesión de nuevo';
    try {
      if (AppEnv.useApi) {
        await _repo.cancelContactChange();
      } else {
        _mockChange = null;
      }
      if (mounted) _setPendingContactChange(null);
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  /// Paso 1: pide el código. Mandar solo [email] o [phone] (`+591` + 8
  /// dígitos). Devuelve la solicitud o el error del back tal cual.
  Future<({ContactChangeRequest? request, String? error})> requestContactChange({
    String? email,
    String? phone,
    required String currentPassword,
  }) async {
    final current = state;
    if (current is! AuthAuthenticated) return (request: null, error: 'Inicia sesión de nuevo');
    if ((email == null) == (phone == null)) {
      return (request: null, error: 'Envía el correo o el celular nuevo (uno a la vez)');
    }
    final userId = Session.userId;
    void remember(ContactChangeRequest request) {
      if (!mounted || state is! AuthAuthenticated || Session.userId != userId) {
        return;
      }
      _setPendingContactChange((
        request: request,
        value: phone ?? email!.trim().toLowerCase(),
        isPhone: phone != null,
      ));
    }

    if (AppEnv.useApi) {
      try {
        final r = await _repo.requestContactChange(email: email, phone: phone, currentPassword: currentPassword);
        remember(r);
        return (request: r, error: null);
      } catch (e) {
        return (request: null, error: _message(e));
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted || state is! AuthAuthenticated) {
      return (request: null, error: 'Inicia sesión de nuevo');
    }
    if (currentPassword.isEmpty || (_mockPassword != null && currentPassword != _mockPassword)) {
      return (request: null, error: ContactChangeMessages.wrongPassword);
    }
    String digits(String v) => v.replaceAll(RegExp(r'[^0-9]'), '');
    if (email != null && email.trim().toLowerCase() == current.email.toLowerCase()) {
      return (request: null, error: 'El correo nuevo es igual al actual');
    }
    if (phone != null && digits(phone) == digits(current.phone)) {
      return (request: null, error: 'El celular nuevo es igual al actual');
    }
    final users = ref.read(adminUsersProvider);
    if (email != null && users.any((u) => u.contact.toLowerCase().contains(email.trim().toLowerCase()))) {
      return (request: null, error: 'El correo ya está en uso');
    }
    final newDigits = phone == null ? '' : digits(phone);
    final last8 = newDigits.length > 8 ? newDigits.substring(newDigits.length - 8) : newDigits;
    if (phone != null && last8.isNotEmpty && users.any((u) => digits(u.contact).endsWith(last8))) {
      return (request: null, error: 'El celular ya está en uso');
    }
    final now = DateTime.now();
    _contactChangeRequests.removeWhere((t) => now.difference(t) > const Duration(hours: 1));
    if (_contactChangeRequests.length >= 3) {
      return (request: null, error: 'Demasiadas solicitudes de cambio. Intenta de nuevo en una hora.');
    }
    _contactChangeRequests.add(now);
    // Celular: todavía sin SMS, el código va al correo de la cuenta.
    final to = email?.trim() ?? current.email;
    final change = _MockContactChange(
      id: 'cc_${_mockChangeSeq++}',
      email: email?.trim(),
      phone: phone,
      expiresAt: now.add(const Duration(minutes: 10)),
    );
    _mockChange = change;
    final request = ContactChangeRequest(
      changeId: change.id,
      channel: 'EMAIL',
      sentTo: maskEmail(to),
      expiresAt: change.expiresAt,
    );
    remember(request);
    return (request: request, error: null);
  }

  /// Paso 2: confirma con el código. El back cierra **todas** las sesiones
  /// (también esta) y devuelve el perfil + `accessToken`: se guarda el token
  /// nuevo, se reconecta el socket y se refresca el perfil.
  Future<String?> confirmContactChange(String changeId, String code) async {
    final current = state;
    if (current is! AuthAuthenticated) return 'Inicia sesión de nuevo';
    if (AppEnv.useApi) {
      try {
        final version = _sessionVersion;
        final token = await _storage.getToken();
        if (!_isCurrent(version)) return 'Inicia sesión de nuevo';
        final r = await _repo.confirmContactChange(changeId, code.trim());
        if (!await _matchesSession(version, token)) return 'Inicia sesión de nuevo';
        final newVersion = _newSessionOperation();
        await _storage.saveToken(r.accessToken);
        if (!await _matchesSession(newVersion, r.accessToken)) return 'Inicia sesión de nuevo';
        _publishMe(r.me, r.accessToken, keepRole: _currentRole);
        _setPendingContactChange(null);
        // El socket abierto usa el token viejo (el back lo cierra): se
        // vuelve a conectar con el nuevo.
        ref.invalidate(socketServiceProvider);
        return null;
      } catch (e) {
        final message = _message(e);
        if (mounted &&
            ref.read(_pendingContactChange)?.request.changeId == changeId &&
            (message == ContactChangeMessages.notCurrent ||
                message == ContactChangeMessages.notFound)) {
          _setPendingContactChange(null);
        }
        return message;
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final change = _mockChange;
    if (change == null) return 'Solicitud no encontrada';
    if (change.id != changeId || change.used) return ContactChangeMessages.notCurrent;
    if (DateTime.now().isAfter(change.expiresAt)) return ContactChangeMessages.expired;
    if (change.attempts >= 5) return ContactChangeMessages.tooManyAttempts;
    if (code.trim() != kDemoCode) {
      change.attempts++;
      return change.attempts >= 5 ? ContactChangeMessages.tooManyAttempts : ContactChangeMessages.wrongCode;
    }
    change.used = true;
    state = current.copyWith(email: change.email, phone: change.phone);
    _setPendingContactChange(null);
    _me = state as AuthAuthenticated;
    return null;
  }

  /// No hay endpoint de logout: se borra el token local y, si se registró
  /// push, `DELETE /users/me/devices/:token`.
  Future<void> logout() async {
    final version = _newSessionOperation();
    final current = state;
    if (AppEnv.useMock && current is AuthAuthenticated) _me = current;
    _mockChange = null;
    _setPendingContactChange(null);
    // Sin pasar por devicesProvider: depende de sessionScopeProvider → authProvider
    // y leerlo desde aquí lanzaba CircularDependencyError (logout trabado).
    final pushToken = DevicesNotifier.thisDeviceToken;
    if (pushToken != null && AppEnv.useApi) {
      final devicesApi = ref.read(devicesApiProvider);
      apiTry(() => devicesApi.remove(pushToken));
    }
    // favoritesProvider no se toca aquí: observa sessionScopeProvider y se
    // reconstruye solo al cerrar sesión (leerlo desde AuthNotifier es circular).
    state = AuthLoading();
    await ref.read(secureStorageServiceProvider).deleteToken();
    if (!_isCurrent(version)) return;
    Session.clear();
    if (AppEnv.useApi) {
      // Con la API no queda nada del usuario anterior en memoria: se
      // descarta el contenedor de Riverpod y la app vuelve al login.
      CatalogMockData.resetSession();
      AppRestart.restart();
      return;
    }
    state = AuthUnauthenticated();
  }

  /// 401 en un endpoint protegido (token vencido, revocado, baneo, cuenta
  /// eliminada): borra el token y va al login. El socket se cierra solo al
  /// quedar sin sesión ([sessionScopeProvider]). [message]: el del back
  /// (p. ej. «Tu sesión expiró. Inicia sesión de nuevo.»).
  Future<void> sessionExpired([String? message]) async {
    if (state is! AuthAuthenticated) return;
    final version = _newSessionOperation();
    _setPendingContactChange(null);
    await ref.read(secureStorageServiceProvider).deleteToken();
    if (!_isCurrent(version)) return;
    _me = null;
    Session.clear();
    final text = message == null || message.trim().isEmpty || message == 'Unauthorized' ? AuthMessages.sessionExpired : message;
    state = AuthError(text);
  }

  /// El chat desconecta al usuario al llegar a 3 strikes (cuenta BANNED).
  Future<void> bannedByStrikes() async {
    final version = _newSessionOperation();
    if (AppEnv.useMock) ref.read(adminUsersProvider.notifier).setBanned(kCurrentBuyerId, true);
    Session.clear();
    await ref.read(secureStorageServiceProvider).deleteToken();
    if (!_isCurrent(version)) return;
    _me = null;
    state = AuthError(AuthMessages.bannedByStrikes);
  }

  void toggleRole() {
    if (state is AuthAuthenticated) {
      final auth = state as AuthAuthenticated;
      final newRole = auth.activeRole == AppRole.buyer
          ? AppRole.seller
          : AppRole.buyer;
      _rememberRole(newRole);
      state = auth.copyWith(activeRole: newRole);
    }
  }

  /// v4 (mock): el admin aprobó una solicitud (p. ej. repartidor) y el
  /// usuario recibe el rol sin volver a iniciar sesión. Con la API se usa
  /// [refreshMe] (`GET /users/me`).
  void grantRole(String role) {
    final current = state;
    if (current is! AuthAuthenticated || current.roles.contains(role)) return;
    state = current.copyWith(roles: [...current.roles, role]);
    if (AppEnv.useMock) _me = state as AuthAuthenticated;
  }

  void updateKycStatus(KycStatus status) {
    if (state is AuthAuthenticated) {
      final auth = state as AuthAuthenticated;
      state = auth.copyWith(kycStatus: status);
      if (AppEnv.useMock) _me = state as AuthAuthenticated;
    }
  }

  /// POST /users/upgrade-to-seller. Crea la tienda provisional
  /// (`Tienda-xxxxxxxx`, plan PARTICULAR, KYC UNVERIFIED). Para vender
  /// falta: perfil de tienda → KYC aprobado → cuenta bancaria. Luego
  /// GET /users/me. Devuelve el error o null.
  Future<String?> upgradeToSeller({required String ci}) async {
    final current = state;
    if (current is! AuthAuthenticated || current.isSeller) return null;
    if (AppEnv.useApi) {
      try {
        final version = _sessionVersion;
        final token = await _storage.getToken();
        if (!_isCurrent(version)) return null;
        await _repo.upgradeToSeller(ci: ci);
        if (!_isCurrent(version)) return null;
        final me = await _repo.me();
        if (await _matchesSession(version, token)) _publishMe(me, token, keepRole: AppRole.seller);
        return null;
      } catch (e) {
        return _message(e);
      }
    }
    final roles = {...current.roles, 'SELLER'}.toList();
    _newStore();
    state = current.copyWith(roles: roles, activeRole: AppRole.seller, kycStatus: KycStatus.unverified);
    _me = state as AuthAuthenticated;
    return null;
  }

  /// Cambia el modo (comprar, mi tienda, encargado, repartidor). En modo
  /// pruebas se permite cualquiera aunque no tenga el rol.
  static String _roleKey(String userId) => 'activeRole:$userId';

  /// Último modo elegido por [userId] en este celular.
  AppRole? _savedRole(String userId) {
    try {
      final name = ref.read(sharedPreferencesProvider).getString(_roleKey(userId));
      return AppRole.values.where((r) => r.name == name).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  void _rememberRole(AppRole role) {
    final userId = Session.userId;
    if (userId == null || AppEnv.useMock) return;
    try {
      ref.read(sharedPreferencesProvider).setString(_roleKey(userId), role.name);
    } catch (_) {}
  }

  void setRole(AppRole role) {
    _rememberRole(role);
    if (state is AuthAuthenticated) {
      final auth = state as AuthAuthenticated;
      state = auth.copyWith(
        activeRole: role,
        canPrepareOrders: role == AppRole.storeManager && !auth.isStoreManager ? true : null,
      );
    }
  }
}


/// Código que acepta el modo demo (cambio de correo/celular y recuperar la
/// contraseña). Con el servidor llega por correo.
const kDemoCode = '123456';

/// Mensajes exactos del back para el cambio de contacto y la recuperación.
class ContactChangeMessages {
  static const wrongPassword = 'La contraseña actual no es correcta';
  static const wrongCode = 'Código incorrecto';
  static const expired = 'El código venció. Pide uno nuevo.';
  static const tooManyAttempts = 'Demasiados intentos. Pide un código nuevo.';
  static const notCurrent = 'La solicitud ya no está vigente. Pide un código nuevo.';
  static const notFound = 'Solicitud no encontrada';
  static const resetInvalid = 'Código inválido o vencido';

  /// Hay que volver al paso 1 (pedir otro código).
  static bool needsNewCode(String error) =>
      error == expired || error == tooManyAttempts || error == notCurrent || error == notFound ||
      error == resetInvalid || error.contains('ya está en uso');
}

/// `nuevo@correo.com` → `nu***@correo.com`.
String maskEmail(String email) {
  final at = email.indexOf('@');
  if (at <= 0) return email;
  final local = email.substring(0, at);
  final keep = local.length <= 2 ? local.substring(0, 1) : local.substring(0, 2);
  return '$keep***${email.substring(at)}';
}

class _MockContactChange {
  _MockContactChange({required this.id, this.email, this.phone, required this.expiresAt});
  final String id;
  final String? email;
  final String? phone;
  final DateTime expiresAt;
  int attempts = 0;
  bool used = false;
}
