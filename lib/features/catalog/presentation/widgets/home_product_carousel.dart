import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/offer_price.dart';
import '../../../../core/widgets/status_badge.dart';
import '../models/catalog_mock_data.dart';
import '../models/catalog_models.dart';

class HomeProductCarousel extends StatelessWidget {
  const HomeProductCarousel({
    super.key,
    required this.title,
    required this.items,
    this.showOffer = false,
  });

  final String title;
  final List<({Product product, bool sponsored})> items;
  final bool showOffer;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, 0, AppSpacing.margin, AppSpacing.sm),
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: showOffer ? AppColors.primary : null,
                fontWeight: showOffer ? FontWeight.w800 : null,
              ),
            ),
          ),
          SizedBox(
            height: _HomeProductCard.imageHeight + 10 * MediaQuery.textScalerOf(context).scale(12),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none, // no recorta la sombra
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, i) => _HomeProductCard(
                product: items[i].product,
                sponsored: items[i].sponsored,
                showOffer: showOffer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeProductCard extends StatelessWidget {
  const _HomeProductCard({required this.product, required this.sponsored, required this.showOffer});

  static const double imageHeight = 120;
  static const double _width = 140;

  final Product product;
  final bool sponsored;
  final bool showOffer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // Las ofertas van sobre rojo: todo el texto pasa a blanco.
    final bodyStyle = textTheme.bodySmall?.copyWith(color: showOffer ? AppColors.textInverse : null);
    final priceStyle = AppTypography.priceSm;
    final badge = switch ((showOffer, product.purchasable, sponsored)) {
      (true, _, _) => StatusBadge(text: '-${product.discountText}', type: BadgeType.info),
      (_, false, _) => const StatusBadge(text: 'No disponible', type: BadgeType.neutral),
      (_, _, true) => const StatusBadge(text: 'Destacado', type: BadgeType.info),
      _ => null,
    };
    return JotaPressable(
      onTap: () => context.push('/product/${product.id}', extra: showOffer ? 'offers' : 'featured'),
      semanticLabel: product.title,
      child: Container(
        width: _width,
        decoration: BoxDecoration(
          color: showOffer ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: showOffer ? const Border.fromBorderSide(offerBorder) : Border.all(color: AppColors.border),
          boxShadow: AppColors.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Opacity(
                  opacity: product.purchasable ? 1 : 0.5,
                  child: AppNetworkImage(url: product.coverImage, width: _width, height: imageHeight, iconSize: AppSpacing.xl),
                ),
                if (badge != null)
                  Positioned(left: AppSpacing.xs, top: AppSpacing.xs, child: badge),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!showOffer || product.viewCount > 0)
                    Text('${product.viewCount} vistas', maxLines: 1, overflow: TextOverflow.ellipsis, style: bodyStyle),
                  Text(product.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: bodyStyle),
                  const SizedBox(height: AppSpacing.xs),
                  if (showOffer)
                    OfferPrice(product.finalPrice, inverted: true)
                  else
                    Text(
                      formatBs(product.finalPrice),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: priceStyle.copyWith(color: AppColors.textPrimary),
                    ),
                  if (showOffer)
                    Text(
                      formatBs(product.price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: priceStyle.copyWith(
                        color: AppColors.textInverse,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: AppColors.textInverse,
                      ),
                    ),
                  Text(
                    CatalogMockData.sellerOf(product.sellerId)?.storeName ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: bodyStyle?.copyWith(color: showOffer ? null : AppColors.textTertiary, fontSize: 11),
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
