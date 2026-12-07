import 'package:flutter/material.dart';

import '../../../../core/config/app_features.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import 'live_glass.dart';

class LiveCatalogPanel extends StatelessWidget {
  const LiveCatalogPanel({
    super.key,
    required this.products,
    required this.view,
    required this.buy,
  });
  final List<LiveProductDto> products;
  final ValueChanged<LiveProductDto> view;
  final ValueChanged<LiveProductDto>? buy;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const Center(child: Text('Aún no hay productos en este live.'));
    }
    final sorted = [...products]
      ..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return a.sortOrder.compareTo(b.sortOrder);
      });
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.sm),
      itemCount: sorted.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final product = sorted[index];
        final featured = product.pinned || index == 0;
        return LiveGlass(
          radius: AppRadius.lg,
          blur: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    LiveProductPhoto(product.imageUrl, size: 52),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: AppColors.textInverse),
                          ),
                          LivePrice(product),
                          if (product.isReserved)
                            const LiveReservedBadge()
                          else if (product.stockAvailable == 0)
                            const Text('Agotado')
                          else if (product.stockAvailable <= 5)
                            Text(
                              '¡Quedan ${product.stockAvailable}!',
                              style: const TextStyle(
                                color: AppColors.warningLight,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppSpacing.xs,
                  children: [
                    LiveButton('Ver', () => view(product), outlined: true),
                    if (buy != null && (!AppFeatures.paymentsEnabled || featured))
                      LiveButton(
                        '¡Mío!',
                        product.purchasable && product.stockAvailable > 0
                            ? () => buy!(product)
                            : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class LiveReservedBadge extends StatelessWidget {
  const LiveReservedBadge({super.key});

  @override
  Widget build(BuildContext context) => const Badge(label: Text('Reservado'));
}

class LivePrice extends StatelessWidget {
  const LivePrice(
    this.product, {
    super.key,
    this.normal = true,
    this.hero = false,
  });
  final LiveProductDto product;
  final bool normal;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final livePriceStyle = hero
        ? AppTypography.priceHero
        : normal
        ? AppTypography.price
        : AppTypography.priceSm;
    return Wrap(
      spacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          formatBs(product.currentPrice),
          style: livePriceStyle.copyWith(color: AppColors.primaryOnDark),
        ),
        if (product.price > product.currentPrice &&
            (normal || product.livePrice == product.currentPrice))
          Text(
            formatBs(product.price),
            style: AppTypography.priceSm.copyWith(
              color: AppColors.textInverseMuted,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        if (product.livePrice == product.currentPrice && product.price > product.currentPrice)
          const Badge(label: Text('Solo en este live')),
      ],
    );
  }
}

class LiveProductPhoto extends StatelessWidget {
  const LiveProductPhoto(this.url, {super.key, required this.size});
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.md),
    child: AppNetworkImage(url: url, width: size, height: size, iconSize: 20),
  );
}
