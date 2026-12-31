import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/network/mappers/catalog_dto_mappers.dart';
import '../../../../core/providers/analytics_provider.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/featured_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/catalog_models.dart';
import 'home_product_carousel.dart';

final homeFeaturedApiItemsProvider =
    Provider<List<({Product product, bool sponsored})>>((ref) {
  final items = ref.watch(homeFeaturedProductsProvider).value ?? [];
  final deleted = ref.watch(deletedProductIdsProvider);
  return [
    for (final item in items)
      if (!item.isStore && item.sponsored && !deleted.contains(item.id))
        (product: item.toProduct(), sponsored: true),
    for (final item in items)
      if (!item.isStore && !item.sponsored && !deleted.contains(item.id))
        (product: item.toProduct(), sponsored: false),
  ];
});

/// Portada (`GET /home/featured?type=products`): primero los destacados
/// pagados vigentes (`sponsored: true`), luego los más vistos de 7 días.
class HomeFeaturedProducts extends ConsumerWidget {
  const HomeFeaturedProducts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = AppEnv.useMock
        ? _mockItems(ref)
        : ref.watch(homeFeaturedApiItemsProvider);
    return HomeProductCarousel(
      title: 'Destacados y más vistos',
      items: items,
    );
  }

  List<({Product product, bool sponsored})> _mockItems(WidgetRef ref) {
    final sponsoredIds = ref.watch(sponsoredProductIdsProvider);
    final views = ref.watch(viewsProvider);
    final products = ref.watch(catalogProvider).where((p) => p.canBuy).toList();
    final sponsored = [
      for (final id in sponsoredIds)
        if (products.where((p) => p.id == id).firstOrNull case final p?) p,
    ];
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    final popular = products
        .where((p) => !sponsoredIds.contains(p.id) && (p.publishedAt == null || p.publishedAt!.isAfter(weekAgo) || p.viewCount > 0))
        .toList()
      ..sort((a, b) => (b.viewCount + (views['product:${b.id}'] ?? 0)).compareTo(a.viewCount + (views['product:${a.id}'] ?? 0)));
    return [
      for (final product in sponsored) (product: product, sponsored: true),
      for (final product in popular.take(8)) (product: product, sponsored: false),
    ];
  }
}

class HomeOffers extends ConsumerWidget {
  const HomeOffers({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deleted = ref.watch(deletedProductIdsProvider);
    final products = ref.watch(homeOffersProvider).asData?.value
        .where((product) => !deleted.contains(product.id)).toList();
    if (products == null || products.isEmpty) {
      return const SizedBox.shrink();
    }
    return HomeProductCarousel(
      title: 'Ofertas',
      items: [for (final product in products) (product: product, sponsored: false)],
      showOffer: true,
    );
  }
}

/// Selector de orden del catálogo.
class CatalogSortBar extends ConsumerWidget {
  const CatalogSortBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(catalogSortProvider);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(AppSpacing.margin, 0, AppSpacing.margin, AppSpacing.sm),
      child: Row(
        children: [
          Text('Ordenar', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.textTertiary)),
          const SizedBox(width: AppSpacing.sm),
          ChoiceChip(
            label: const Text('Para ti'),
            selected: sort == CatalogSort.mix,
            onSelected: (_) => ref.read(catalogSortProvider.notifier).state = CatalogSort.mix,
          ),
          const SizedBox(width: AppSpacing.sm),
          ChoiceChip(
            label: const Text('Recientes'),
            selected: sort == CatalogSort.recent,
            onSelected: (_) => ref.read(catalogSortProvider.notifier).state = CatalogSort.recent,
          ),
          const SizedBox(width: AppSpacing.sm),
          ChoiceChip(
            label: const Text('Más vistos'),
            selected: sort == CatalogSort.popular,
            onSelected: (_) => ref.read(catalogSortProvider.notifier).state = CatalogSort.popular,
          ),
        ],
      ),
    );
  }
}
