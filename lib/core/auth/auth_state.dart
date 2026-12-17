import '../constants/app_enums.dart';

abstract class AuthState {}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthUnauthenticated extends AuthState {}

class AuthAuthenticated extends AuthState {
  final List<String> roles; // ej. ['BUYER', 'SELLER']
  final AccountStatus status;
  /// Nombre para mostrar. El backend no tiene "nombre" en el registro:
  /// se usa el nombre de la tienda o la parte local del email.
  final String name;
  final String? profilePictureUrl;
  final String email;
  final String phone;
  final KycStatus kycStatus;
  final AppRole activeRole;
  final bool twoFactorEnabled;

  /// Encargado: puede marcar pedidos como listos (`canPrepareOrders`).
  final bool canPrepareOrders;

  AuthAuthenticated({
    required this.roles,
    this.status = AccountStatus.active,
    this.name = '',
    this.profilePictureUrl,
    this.email = '',
    this.phone = '',
    this.kycStatus = KycStatus.unverified,
    this.activeRole = AppRole.buyer,
    this.twoFactorEnabled = false,
    this.canPrepareOrders = false,
  });

  AuthAuthenticated copyWith({
    List<String>? roles,
    AccountStatus? status,
    String? name,
    String? email,
    String? phone,
    KycStatus? kycStatus,
    AppRole? activeRole,
    bool? twoFactorEnabled,
    bool? canPrepareOrders,
  }) {
    return AuthAuthenticated(
      roles: roles ?? this.roles,
      status: status ?? this.status,
      name: name ?? this.name,
      profilePictureUrl: profilePictureUrl,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      kycStatus: kycStatus ?? this.kycStatus,
      activeRole: activeRole ?? this.activeRole,
      twoFactorEnabled: twoFactorEnabled ?? this.twoFactorEnabled,
      canPrepareOrders: canPrepareOrders ?? this.canPrepareOrders,
    );
  }

  bool get isBuyer => roles.contains('BUYER');
  bool get isSeller => roles.contains('SELLER');
  bool get isAdmin => roles.contains('ADMIN');
  bool get isStoreManager => roles.contains('STORE_MANAGER');
  bool get isDelivery => roles.contains('DELIVERY');

  /// v4: operador del depósito.
  bool get isWarehouseOperator => roles.contains('WAREHOUSE_OPERATOR');

  /// Modos que puede usar según sus roles.
  List<AppRole> get availableModes => [
        if (isBuyer) AppRole.buyer,
        if (isSeller) AppRole.seller,
        if (isStoreManager) AppRole.storeManager,
        if (isDelivery) AppRole.delivery,
        if (isWarehouseOperator) AppRole.warehouseOperator,
      ];

  /// El encargado o el dueño (o el admin) atienden la tienda.
  bool get canPrepare => activeRole == AppRole.seller || (activeRole == AppRole.storeManager && canPrepareOrders);
}

/// Login correcto pero la cuenta tiene 2FA: el backend devuelve un
/// tempToken y hay que pedir el código de 6 dígitos (POST /auth/2fa/verify).
class AuthTwoFactorRequired extends AuthState {
  final String tempToken;
  final String phone;
  AuthTwoFactorRequired({required this.tempToken, required this.phone});
}

class AuthError extends AuthState {
  final String message;
  AuthError(this.message);
}
