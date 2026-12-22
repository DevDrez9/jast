import 'package:flutter/material.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/review_model.dart';

/// Estrellas de 1 a 5 (solo lectura).
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.size = 14});
  final num rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            rating >= i
                ? Icons.star_rounded
                : rating >= i - 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded,
            size: size,
            color: AppColors.star,
          ),
      ],
    );
  }
}

/// Una reseña, con la respuesta del vendedor si la hay.
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review, this.showProduct = false, this.trailing});
  final Review review;
  final bool showProduct;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final avatarUrl = review.authorAvatarUrl?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primaryLight,
                foregroundImage: avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
                onForegroundImageError: avatarUrl.isEmpty ? null : (_, _) {},
                child: Text(
                  review.authorName.isEmpty ? '?' : review.authorName[0],
                  style: textTheme.labelMedium?.copyWith(color: AppColors.primaryDark),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.authorName, style: textTheme.labelLarge),
                    Wrap(
                      children: [
                        RatingStars(rating: review.rating, size: 13),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          formatRelative(review.createdAt),
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          if (showProduct) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              review.productTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
          ],
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(review.comment, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ],
          if (review.sellerReply != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Respuesta del vendedor', style: textTheme.labelMedium),
                  const SizedBox(height: 2),
                  Text(review.sellerReply!, style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lista de reseñas (detalle de producto, perfil de tienda).
class ReviewsListWidget extends StatelessWidget {
  const ReviewsListWidget({super.key, required this.reviews, this.limit, this.showProduct = false});
  final List<Review> reviews;
  final int? limit;
  final bool showProduct;

  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Text(
          AppFeatures.paymentsEnabled
              ? 'Todavía no hay reseñas. Las reseñas solo pueden dejarlas compradores con pedidos entregados.'
              : 'Todavía no hay reseñas.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textTertiary),
        ),
      );
    }
    final visible = limit == null ? reviews : reviews.take(limit!).toList();
    return Column(
      children: [
        for (var i = 0; i < visible.length; i++) ...[
          if (i > 0) const Divider(),
          ReviewTile(review: visible[i], showProduct: showProduct),
        ],
      ],
    );
  }
}
