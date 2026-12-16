import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../config/app_features.dart';
import '../constants/app_enums.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import 'logistics_provider.dart';
import 'store_provider.dart';

/// Pasos que exige el backend antes de `POST /products`
/// (se leen de `GET /users/me` → `sellerProfile`):
/// 1. Perfil de tienda (`PATCH /stores/profile`), con recojo si hay delivery.
///    Sin recojo se puede publicar, pero el checkout falla.
/// 2. Si se exige, KYC aprobado por un ADMIN (`POST /auth/kyc/upload` → `APPROVED`).
/// 3. Cuenta bancaria si están habilitados los pagos.
class SellerReadiness {
  const SellerReadiness({
    required this.profileDone,
    required this.kycStatus,
    required this.hasBankAccount,
    this.sellerIdentityRequired = false,
    this.hasPickupAddress = true,
    this.deliveryEnabled = AppFeatures.deliveryAvailable,
  });

  final bool profileDone;

  /// Dirección de recojo configurada (la exige el checkout).
  final bool hasPickupAddress;
  final bool deliveryEnabled;
  final bool sellerIdentityRequired;
  final KycStatus kycStatus;
  final bool hasBankAccount;

  bool get kycApproved => kycStatus == KycStatus.approved;

  bool get needsIdentity => sellerIdentityRequired && !kycApproved;

  /// Requisitos del backend para publicar o reactivar productos.
  bool get canPublish => publishBlocker == null;

  bool get storeSetupDone => profileDone && (!deliveryEnabled || hasPickupAddress);

  bool get isComplete => storeSetupDone && canPublish;

  int get totalSteps => 1 + (sellerIdentityRequired ? 1 : 0) + (AppFeatures.paymentsEnabled ? 1 : 0);

  int get doneSteps => [
    storeSetupDone,
    if (sellerIdentityRequired) kycApproved,
    if (AppFeatures.paymentsEnabled) hasBankAccount,
  ].where((done) => done).length;

  /// Aviso para la tienda: sin recojo nadie puede comprarle.
  String? get checkoutBlocker =>
      !deliveryEnabled || hasPickupAddress ? null : 'Configura tu ubicación de recojo (zona y punto en el mapa): sin ella los compradores no pueden pagar tus productos.';

  /// Mensaje para el vendedor cuando falta un requisito de publicación.
  String? get publishBlocker {
    if (needsIdentity) return 'Debes tener el KYC aprobado antes de publicar productos.';
    if (!AppFeatures.paymentsEnabled && !profileDone) {
      return 'Debes completar el perfil de tu tienda antes de publicar productos.';
    }
    if (AppFeatures.paymentsEnabled && !hasBankAccount) {
      return 'Debes configurar una cuenta bancaria antes de publicar productos.';
    }
    return null;
  }
}

final sellerReadinessProvider = Provider<SellerReadiness>((ref) {
  final auth = ref.watch(authProvider);
  final deliveryEnabled = ref.watch(AppFeatures.deliveryEnabled);
  return SellerReadiness(
    sellerIdentityRequired: ref.watch(AppFeatures.sellerIdentityRequired),
    profileDone: !ref.watch(storeProfileProvider).isProvisional,
    kycStatus: auth is AuthAuthenticated ? auth.kycStatus : KycStatus.unverified,
    hasBankAccount: ref.watch(hasBankAccountProvider),
    deliveryEnabled: deliveryEnabled,
    hasPickupAddress: deliveryEnabled &&
        (ref.watch(storePickupProvider(CatalogMockData.currentSellerId))?.hasLocation ?? false),
  );
});
