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
    this.scrollController,
    required this.products,
    required this.view,
    required this.buy,
  });
  final List<LiveProductDto> products;
  final ValueChanged<LiveProductDto> view;
  final ValueChanged<LiveProductDto>? buy;

  final ScrollController? scrollController;
  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return CustomScrollView(
        controller: scrollController,
        slivers: const [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: Text('Aún no hay productos en este live.')),
          ),
        ],
      );
    }
    final sorted = [...products]
      ..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return a.sortOrder.compareTo(b.sortOrder);
      });
    return ListView.separated(
      controller: scrollController,
      padding: const EdgeInsets.all(AppSpacing.sm),
      itemCount: sorted.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final product = sorted[index];
        final featured = product.pinned || index == 0;
        return GestureDetector(
          onTap: () => view(product),
          behavior: HitTestBehavior.opaque,
          child: LiveGlass(
            radius: AppRadius.lg,
            blur: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LiveProductPhoto(product.imageUrl, size: 48),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: AppColors.textInverse),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            formatBs(product.currentPrice),
                            style: AppTypography.priceSm.copyWith(
                              color: AppColors.textInverse,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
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
                        if (buy != null &&
                            (!AppFeatures.paymentsEnabled || featured))
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: LiveButton(
                              'Comprar',
                              product.purchasable && product.stockAvailable > 0
                                  ? () => buy!(product)
                                  : null,
                              icon: Icons.shopping_bag_outlined,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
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
        if (product.livePrice == product.currentPrice &&
            product.price > product.currentPrice)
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
    child: AppNetworkImage(
      url: url,
      width: size,
      height: size,
      iconSize: 20,
      cacheWidth: BuyerLiveStyle.of(context) == null
          ? null
          : (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
    ),
  );
}
