import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/network/mappers/catalog_dto_mappers.dart';
import '../../../../core/providers/analytics_provider.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/featured_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/status_badge.dart';
import '../models/catalog_mock_data.dart';
import '../models/catalog_models.dart';

final homeFeaturedApiItemsProvider =
    Provider<List<({Product product, bool sponsored})>>((ref) {
  final items = ref.watch(homeFeaturedProductsProvider).value ?? [];
  return [
    for (final item in items)
      if (!item.isStore && item.sponsored)
        (product: item.toProduct(), sponsored: true),
    for (final item in items)
      if (!item.isStore && !item.sponsored)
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
    if (items.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, 0, AppSpacing.margin, AppSpacing.sm),
            child: Text('Destacados y más vistos', style: textTheme.headlineSmall),
          ),
          SizedBox(
            height: 120 + 120 * MediaQuery.textScalerOf(context).scale(1),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, i) => _MiniCard(
                product: items[i].product,
                sponsored: items[i].sponsored,
              ),
            ),
          ),
        ],
      ),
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

class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.product, required this.sponsored});
  final Product product;
  final bool sponsored;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return JotaPressable(
      onTap: () => context.push('/product/${product.id}', extra: 'featured'),
      semanticLabel: product.title,
      child: Container(
        width: 140,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Opacity(
                  opacity: product.purchasable ? 1 : 0.5,
                  child: AppNetworkImage(url: product.coverImage, width: 140, height: 120, iconSize: 24),
                ),
                if (!product.purchasable)
                  const Positioned(left: AppSpacing.xs, top: AppSpacing.xs, child: StatusBadge(text: 'No disponible', type: BadgeType.neutral))
                else if (sponsored)
                  const Positioned(left: AppSpacing.xs, top: AppSpacing.xs, child: StatusBadge(text: 'Destacado', type: BadgeType.info)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${product.viewCount} vistas', maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.bodySmall),
                  Text(product.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.bodySmall),
                  const SizedBox(height: 2),
                  Text(formatBs(product.finalPrice), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
                  Text(
                    CatalogMockData.sellerOf(product.sellerId)?.storeName ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
