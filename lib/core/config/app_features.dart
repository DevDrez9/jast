import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api/app_config_api.dart';
import '../network/dto/app_config.dart';

/// Cache de configuraci?n durante la vida del ProviderScope.
final appConfigProvider = FutureProvider<AppConfigDto>((ref) async {
  try {
    return await ref.watch(appConfigApiProvider).fetch();
  } catch (_) {
    return AppConfigDto.defaults;
  }
});

abstract final class AppFeatures {
  static final deliveryEnabled = Provider<bool>((ref) =>
      const bool.fromEnvironment('DELIVERY_ENABLED') ||
      (ref.watch(appConfigProvider).value?.deliveryEnabled ?? false));
}

bool isDeliveryRoute(String path) =>
    const [
      '/rider', '/warehouse', '/tracking', '/scan',
      '/admin/warehouses', '/admin/zones', '/admin/shifts', '/admin/runs',
      '/admin/shipments', '/admin/live-map', '/admin/logistics', '/admin/delivery',
      '/auth/seller-courier-signup',
    ].any((prefix) => path == prefix || path.startsWith('$prefix/')) ||
    RegExp(r'^/orders/[^/]+/label(?:/|$)').hasMatch(path);

String? deliveryRedirect(String path, {required bool deliveryEnabled}) =>
    !deliveryEnabled && isDeliveryRoute(path) ? '/' : null;
