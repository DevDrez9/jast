import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../auth/require_login.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../../features/catalog/presentation/models/catalog_models.dart';
import '../providers/favorites_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';
import 'app_network_image.dart';
import 'image_viewer.dart';
import 'favorite_button.dart';
import 'jota_pressable.dart';
import 'offer_price.dart';

/// Proporción ancho/alto de [ProductCard] en las grillas de 2 columnas.
/// Deja lugar para título de 2 líneas, precio tachado, precio y tienda
/// (con 0.62 se desbordaba en teléfonos de 360 dp).
const double kProductCardAspectRatio = 0.55;

/// Grilla de 2 columnas para [ProductCard]: la foto es cuadrada y el alto
/// de la parte de texto crece con el tamaño de letra del teléfono (con una
/// proporción fija se desbordaba «BOTTOM OVERFLOWED» si el usuario usa
/// letra grande).
SliverGridDelegate productGridDelegate(BuildContext context) =>
    _ProductGridDelegate(textScale: MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0).toDouble());

class _ProductGridDelegate extends SliverGridDelegate {
  const _ProductGridDelegate({required this.textScale});

  final double textScale;

  /// Título (2 líneas) + precio tachado + precio + tienda, sin padding.
  static const double _textBlock = 96;

  /// Padding vertical de la parte de texto + margen de seguridad.
  static const double _padding = 26;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    const gap = AppSpacing.gutter;
    final width = (constraints.crossAxisExtent - gap) / 2;
    final height = width + _padding + _textBlock * textScale;
    return SliverGridRegularTileLayout(
      crossAxisCount: 2,
      mainAxisStride: height + gap,
      crossAxisStride: width + gap,
      childMainAxisExtent: height,
      childCrossAxisExtent: width,
      reverseCrossAxis: axisDirectionIsReversed(constraints.crossAxisDirection),
    );
  }

  @override
  bool shouldRelayout(_ProductGridDelegate oldDelegate) => oldDelegate.textScale != textScale;
}

/// Tag del Hero de la imagen de producto (grid → detalle).
String productHeroTag(String productId, {String prefix = 'catalog'}) =>
    '$prefix-product-image-$productId';

/// Tarjeta de catálogo (grid 2 columnas). Un solo badge sobre la imagen
/// (arriba a la izquierda) y el favorito arriba a la derecha.
class ProductCard extends ConsumerWidget {
  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.showViews = false,
    this.heroPrefix = 'catalog',
  });

  final bool showViews;
  final Product product;
  final VoidCallback? onTap;
  final String heroPrefix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final seller = CatalogMockData.sellerOf(product.sellerId);
    // Sin cuenta no hay guardados (el corazón aparece vacío).
    final isFavorite = ref.watch(authProvider) is AuthAuthenticated &&
        ref.watch(favoritesProvider.select((ids) => ids.contains(product.id)));

    return JotaPressable(
      onTap: onTap,
      semanticLabel: '${product.title}, ${formatBs(product.finalPrice)}',
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: product.hasOffer ? const Border.fromBorderSide(offerBorder) : Border.all(color: AppColors.border),
          boxShadow: AppColors.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: productHeroTag(product.id, prefix: heroPrefix),
                    // `purchasable: false` (tienda en el límite de su plan u
                    // otro bloqueo): la foto se apaga y sale «No disponible».
                    child: Opacity(
                      opacity: product.purchasable ? 1 : 0.5,
                      child: ZoomImage(
                        urls: product.imageUrls,
                        child: AppNetworkImage(url: product.coverImage, iconSize: 40),
                      ),
                    ),
                  ),
                  if (heroPrefix == 'store' && product.business != null)
                    Positioned(top: AppSpacing.sm, left: AppSpacing.sm, right: 48,
                      child: Align(alignment: Alignment.centerLeft, child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm,vertical: AppSpacing.xs),
                        decoration: BoxDecoration(color: AppColors.business(product.business!.color),borderRadius: BorderRadius.circular(AppRadius.full)),
                        child: Text(product.business!.name,maxLines:1,overflow: TextOverflow.ellipsis,style: textTheme.labelSmall?.copyWith(color: AppColors.textInverse)),
                      )))
                  else if (_badge != null)
                    Positioned(top: AppSpacing.sm, left: AppSpacing.sm, child: _badge!),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: FavoriteButton(
                      isFavorite: isFavorite,
                      onToggle: () async {
                        if (await requireLogin(context, ref, reason: 'Inicia sesión para guardar productos y verlos después.')) {
                          ref.read(favoritesProvider.notifier).toggleFavorite(product.id);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(height: 1.25),
                    ),
                    const Spacer(),
                    if (product.hasOffer)
                      FittedBox(fit: BoxFit.scaleDown, child: Text(
                        formatBs(product.price),
                        style: AppTypography.priceSm.copyWith(
                          color: AppColors.textDisabled,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: AppColors.textDisabled,
                        ),
                      )),
                    if (product.hasOffer)
                      OfferPrice(product.finalPrice, style: AppTypography.price)
                    else
                      FittedBox(fit: BoxFit.scaleDown, child: Text(formatBs(product.finalPrice), style: AppTypography.price)),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Icon(showViews ? Icons.visibility_outlined : Icons.storefront_outlined, size: 12, color: AppColors.textTertiary),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            showViews ? '${product.viewCount} vistas' : seller?.storeName ?? 'Tienda',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                          ),
                        ),
                        if (!showViews && seller != null && seller.reviewsCount > 0) ...[
                          const Icon(Icons.star_rounded, size: 13, color: AppColors.star),
                          Text(
                            formatRating(seller.rating),
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget? get _badge {
    if (!product.purchasable) {
      return const _Badge(
        text: 'No disponible',
        background: AppColors.textPrimary,
        foreground: AppColors.textInverse,
      );
    }
    if (product.hasOffer) {
      return _Badge(
        text: '-${product.discountText}',
        background: AppColors.errorLight,
        foreground: AppColors.errorDark,
      );
    }
    final published = product.publishedAt;
    final age = published == null ? null : DateTime.now().difference(published);
    if (!showViews && product.isNew && age != null && !age.isNegative && age.inDays < 7) {
      return const _Badge(
        text: 'Nuevo',
        background: AppColors.primary,
        foreground: AppColors.textInverse,
      );
    }
    return null;
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
