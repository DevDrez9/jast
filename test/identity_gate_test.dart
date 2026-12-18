import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/providers/seller_onboarding_provider.dart';

void main() {
  test('sin requisito, guardar tienda no deriva a verify-identity', () {
    for (final status in KycStatus.values) {
      final readiness = SellerReadiness(
        profileDone: true,
        kycStatus: status,
        hasBankAccount: true,
        sellerIdentityRequired: false,
      );
      expect(readiness.needsIdentity, isFalse);
      expect(readiness.canPublish, isTrue);
    }
  });

  test('bloquea entradas a Didit solo cuando no se exige al vendedor', () {
    for (final path in [
      '/store/verify-identity', '/auth/kyc', '/identity?purpose=SELLER',
      '/identity/didit-return', '/identity', '/auth/kyc?diditReturn=true',
    ]) {
      final uri = Uri.parse(path);
      expect(sellerIdentityRedirect(uri, requiredForSeller: false),
          path.startsWith('/store/') ? '/store' : '/home');
      expect(sellerIdentityRedirect(uri, requiredForSeller: true), isNull);
    }
    expect(sellerIdentityRedirect(Uri.parse('/identity?purpose=RIDER'),
        requiredForSeller: false), isNull);
  });
}
