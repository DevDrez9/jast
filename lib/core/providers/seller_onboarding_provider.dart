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
/// 2. KYC aprobado por un ADMIN (`POST /auth/kyc/upload` → `APPROVED`).
/// 3. Cuenta bancaria (`PATCH /stores/bank-details`).
class SellerReadiness {
  const SellerReadiness({
    required this.profileDone,
    required this.kycStatus,
    required this.hasBankAccount,
    this.hasPickupAddress = true,
  });

  final bool profileDone;

  /// Dirección de recojo configurada (la exige el checkout).
  final bool hasPickupAddress;
  final KycStatus kycStatus;
  final bool hasBankAccount;

  bool get kycApproved => kycStatus == KycStatus.approved;

  /// Requisitos del backend para publicar o reactivar productos.
  bool get canPublish => kycApproved && hasBankAccount;

  bool get isComplete => profileDone && hasPickupAddress && canPublish;

  int get totalSteps => 3;

  int get doneSteps => [profileDone && hasPickupAddress, kycApproved, hasBankAccount].where((d) => d).length;

  /// Aviso para la tienda: sin recojo nadie puede comprarle.
  String? get checkoutBlocker =>
      hasPickupAddress ? null : 'Configura tu ubicación de recojo (zona y punto en el mapa): sin ella los compradores no pueden pagar tus productos.';

  /// Mensaje exacto del backend (400) cuando falta un requisito, o null.
  String? get publishBlocker {
    if (!kycApproved) return 'Debes tener el KYC aprobado antes de publicar productos.';
    if (!hasBankAccount) return 'Debes configurar una cuenta bancaria antes de publicar productos.';
    return null;
  }
}

final sellerReadinessProvider = Provider<SellerReadiness>((ref) {
  final auth = ref.watch(authProvider);
  return SellerReadiness(
    profileDone: !ref.watch(storeProfileProvider).isProvisional,
    kycStatus: auth is AuthAuthenticated ? auth.kycStatus : KycStatus.unverified,
    hasBankAccount: ref.watch(hasBankAccountProvider),
    hasPickupAddress: !ref.watch(AppFeatures.deliveryEnabled) ||
        (ref.watch(storePickupProvider(CatalogMockData.currentSellerId))?.hasLocation ?? false),
  );
});
