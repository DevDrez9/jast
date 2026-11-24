import '../../../../core/config/app_env.dart';
import '../../../catalog/presentation/widgets/store_banner.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/jota_pressable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/home_location_provider.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/providers/store_provider.dart';
import '../../../../core/providers/featured_provider.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';
import '../../../catalog/presentation/models/catalog_models.dart';

final _searchBannerProvider = FutureProvider.autoDispose.family<String?, String>((ref, sellerId) async {
  if (AppEnv.useMock) return CatalogMockData.sellerOf(sellerId)?.bannerUrl;
  return (await ref.read(productsProvider.notifier).fetchStoreProfile(sellerId)).bannerUrl;
});

/// Carrusel de tiendas destacadas: `GET /stores/top-rated?city=` (tiendas
/// con KYC aprobado y ≥ 3 reseñas). Rompe el ritmo del grid del home.
class FeaturedStoresWidget extends ConsumerWidget {
  const FeaturedStoresWidget({super.key, this.query = '', this.resultSellerIds = const {}});

  final String query;
  final Set<String> resultSellerIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `city` es obligatorio en el ranking: ciudad preferida del comprador
    // (GET /users/me), si no la de su tienda, si no La Paz.
    // La ciudad del inicio (GPS o elegida); con «Todo Bolivia», la
    // preferida del comprador o La Paz.
    final location = ref.watch(homeLocationProvider);
    final city = location.national ? (Session.preferredCity ?? 'La Paz') : location.city;
    final ranked = ref.watch(topRatedStoresProvider(city)).value ?? const <SellerData>[];
    // `GET /home/featured?type=stores`: primero las tiendas con destacado
    // pagado vigente, luego el ranking.
    final sponsoredIds = ref.watch(sponsoredStoreIdsProvider);
    final candidates = <String, SellerData>{
      for (final id in sponsoredIds)
        if (CatalogMockData.sellerOf(id) case final s?) id: s,
      for (final s in ranked)
        if (!sponsoredIds.contains(s.sellerId)) s.sellerId: s,
      for (final id in resultSellerIds)
        if (!sponsoredIds.contains(id))
          if (CatalogMockData.sellerOf(id) case final s?) id: s,
    };
    final term = query.trim().toLowerCase();
    final stores = candidates.values.where((store) =>
        term.isEmpty || store.storeName.toLowerCase().contains(term) ||
        resultSellerIds.contains(store.sellerId)).toList();
    if (stores.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.margin, 0, AppSpacing.margin, AppSpacing.sm),
          child: Text(term.isEmpty ? 'Tiendas destacadas' : 'Tiendas', style: textTheme.headlineSmall),
        ),
        SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
            itemCount: stores.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (context, index) {
              final store = stores[index];
              return JotaPressable(
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    context.push('/store-profile/${store.sellerId}');
                  },
                semanticLabel: store.storeName,
                child: Container(
                  width: 124,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Consumer(builder: (context, ref, _) {
                        final banner = term.isEmpty
                            ? null
                            : store.bannerUrl ?? ref.watch(_searchBannerProvider(store.sellerId)).value;
                        if (banner == null || banner.isEmpty) {
                          return ClipOval(
                            child: AppNetworkImage(url: store.bannerUrl ?? store.storeIconUrl, width: 48, height: 48, iconSize: 20),
                          );
                        }
                        return SizedBox(
                          height: 48,
                          child: Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              child: StoreBanner(url: banner),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              store.storeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelMedium,
                            ),
                          ),
                          if (store.isOfficial) ...[
                            const SizedBox(width: 2),
                            const Icon(Icons.verified, size: 12, color: AppColors.primary),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      if (sponsoredIds.contains(store.sellerId))
                        Text('Destacada', style: textTheme.bodySmall?.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.w700))
                      else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.star_rounded, size: 13, color: AppColors.star),
                          Text(
                            ' ${formatRating(store.rating)}',
                            style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
