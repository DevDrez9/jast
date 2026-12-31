import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/config/app_features.dart';
import '../../../core/providers/catalog_provider.dart';
import '../../../core/providers/featured_provider.dart';
import '../../../core/providers/home_banner_provider.dart';
import '../../../core/providers/home_location_provider.dart';
import '../../../core/providers/store_provider.dart';
import '../../lives/application/live_discovery.dart';
import '../../lives/application/lives_providers.dart';

void refreshHomeCatalog(WidgetRef ref) {
  ref.read(homeScrollProvider).userRefresh = true;
  ref.invalidate(catalogFeedProvider);
  ref.invalidate(homeBannerProvider);
  ref.invalidate(homeOffersProvider);
  if (AppEnv.useApi) {
    ref.invalidate(homeFeaturedProductsProvider);
    ref.invalidate(homeFeaturedStoresProvider);
  }

  final query = ref.read(searchQueryProvider).trim();
  final browsing = query.isEmpty &&
      ref.read(selectedCategoryProvider) == 'Todos' &&
      ref.read(catalogAudienceProvider) == null;
  if (browsing) {
    final location = ref.read(homeLocationProvider);
    ref.invalidate(topRatedStoresProvider(location.national ? null : location.city));
    if (AppFeatures.livesEnabled) ref.invalidate(livesFeedProvider);
  } else if (AppFeatures.livesEnabled && query.isNotEmpty) {
    ref.invalidate(recommendedLiveCardsProvider(query));
  }
}
