import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api/app_config_api.dart';
import '../network/dto/app_config.dart';

/// Cache de configuración durante la vida del ProviderScope.
final appConfigProvider = FutureProvider<AppConfigDto>((ref) async {
  try {
    return await ref.watch(appConfigApiProvider).fetch();
  } catch (_) {
    return AppConfigDto.defaults;
  }
});

abstract final class AppFeatures {
  static const paymentsEnabled = bool.fromEnvironment('PAYMENTS_ENABLED');
  static const liveGiftsEnabled = bool.fromEnvironment('LIVE_GIFTS_ENABLED');
  static const deliveryAvailable = bool.fromEnvironment('DELIVERY_ENABLED');
  static const livesEnabled = bool.fromEnvironment('LIVES_ENABLED', defaultValue: true);
  static const liveFiltersEnabled = bool.fromEnvironment(
    'LIVE_FILTERS_ENABLED',
    defaultValue: true,
  );

  static final sellerIdentityRequired = Provider<bool>(
    (ref) {
      final config = ref.watch(appConfigProvider);
      return !config.isLoading && !config.hasError &&
          (config.asData?.value.sellerIdentityRequired ?? false);
    },
  );

  static final productMeasurementsRequired = Provider<bool>(
    (ref) => ref.watch(appConfigProvider).value?.productMeasurementsRequired ?? false,
  );

  static final deliveryEnabled = Provider<bool>((ref) => deliveryAvailable);
}

bool _matchesRoute(String path, String prefix) =>
    path == prefix || path.startsWith('$prefix/');

String? sellerIdentityRedirect(Uri uri, {required bool requiredForSeller}) {
  if (requiredForSeller) return null;
  final path = uri.path.toLowerCase().replaceFirst(RegExp(r'/+$'), '');
  if (path == '/identity' && uri.queryParameters['purpose'] == 'RIDER') return null;
  if (path == '/store/verify-identity') return '/store';
  if (path == '/identity' || path == '/identity/didit-return' || path == '/auth/kyc') {
    return '/home';
  }
  return null;
}

String? featureRedirect(String path) {
  if (!AppFeatures.paymentsEnabled &&
      const [
        '/checkout', '/cart/checkout', '/payments', '/subscriptions',
        '/store/featured', '/store/featured-credits', '/store/payments',
        '/store/bank-details', '/store/earnings', '/pending-handoff', '/purchases',
        '/admin/plans',
      ].any((prefix) => _matchesRoute(path, prefix))) {
    return '/';
  }
  if (!AppFeatures.liveGiftsEnabled &&
      const [
        '/lives/coins',
        '/store/lives/earnings',
        '/admin/lives/coins',
        '/admin/lives/gifts',
        '/admin/lives/gift-payouts',
      ].any((prefix) => _matchesRoute(path, prefix))) {
    return '/';
  }
  if (!AppFeatures.livesEnabled &&
      const ['/lives', '/store/lives', '/admin/lives']
          .any((prefix) => _matchesRoute(path, prefix))) {
    return '/';
  }
  return null;
}

bool isDeliveryRoute(String path) =>
    const [
      '/rider', '/warehouse', '/tracking', '/scan', '/account/addresses',
      '/admin/warehouses', '/admin/zones', '/admin/shifts', '/admin/runs',
      '/admin/shipments', '/admin/live-map', '/admin/logistics', '/admin/delivery',
    ].any((prefix) => _matchesRoute(path, prefix)) ||
    RegExp(r'^/orders/[^/]+/label(?:/|$)').hasMatch(path);

String? deliveryRedirect(String path, {required bool deliveryEnabled}) =>
    !deliveryEnabled && isDeliveryRoute(path) ? '/' : null;
