import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/dto/store_discovery.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/skeleton.dart';

double storeDiscoveryCardHeight(BuildContext context) =>
    132 + MediaQuery.textScalerOf(context).scale(72);

class StoreDiscoveryCard extends StatelessWidget {
  const StoreDiscoveryCard({super.key, required this.store});

  final StoreWallItemDto store;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final city = store.city?.trim();
    final followers = NumberFormat.decimalPattern(
      'es_BO',
    ).format(store.followersCount);

    return JotaPressable(
      onTap: () =>
          context.push('/store-profile/${Uri.encodeComponent(store.id)}'),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.cardShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _StoreCover(store: store),
                    if (store.isLive)
                      Positioned(
                        top: AppSpacing.sm,
                        left: AppSpacing.sm,
                        right: AppSpacing.sm,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(
                                AppRadius.full,
                              ),
                            ),
                            child: Text(
                              'En vivo',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelSmall?.copyWith(
                                color: AppColors.textInverse,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StoreDiscoveryLogo(url: store.logoUrl, size: 32),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            store.storeName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall,
                          ),
                        ),
                        if (store.isVerified)
                          const Padding(
                            padding: EdgeInsets.only(left: AppSpacing.xs),
                            child: Icon(
                              Icons.verified,
                              size: 16,
                              color: AppColors.successDark,
                              semanticLabel: 'Tienda verificada',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (city != null && city.isNotEmpty)
                      Text(
                        city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    Text(
                      store.followersCount == 1
                          ? '1 seguidor'
                          : '$followers seguidores',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textTertiary,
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
  }
}

class _StoreCover extends StatelessWidget {
  const _StoreCover({required this.store});

  final StoreWallItemDto store;

  @override
  Widget build(BuildContext context) {
    final banner = store.bannerUrl;
    if (banner != null && banner.isNotEmpty)
      return AppNetworkImage(url: banner);
    final images = store.previewImages;
    if (images.isEmpty) {
      return const ColoredBox(
        color: AppColors.surfaceContainerLow,
        child: Icon(Icons.storefront_outlined, color: AppColors.textTertiary),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < images.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(child: AppNetworkImage(url: images[i])),
        ],
      ],
    );
  }
}

class StoreDiscoveryLogo extends StatelessWidget {
  const StoreDiscoveryLogo({super.key, this.url, required this.size});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
    child: SizedBox.square(
      dimension: size,
      child: url == null || url!.isEmpty
          ? const ColoredBox(
              color: AppColors.surfaceContainerLow,
              child: Icon(
                Icons.storefront_outlined,
                size: 20,
                color: AppColors.textTertiary,
              ),
            )
          : AppNetworkImage(url: url, iconSize: 18),
    ),
  );
}

class StoreDiscoveryCardSkeleton extends StatelessWidget {
  const StoreDiscoveryCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: SizedBox(
          width: double.infinity,
          child: SkeletonBox(radius: AppRadius.lg),
        ),
      ),
      Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SkeletonBox(width: 32, height: 32, radius: AppRadius.full),
                SizedBox(width: AppSpacing.sm),
                Expanded(child: SkeletonBox(height: AppSpacing.md)),
              ],
            ),
            SizedBox(height: AppSpacing.sm),
            SkeletonBox(width: 64, height: AppSpacing.md),
            SizedBox(height: AppSpacing.xs),
            SkeletonBox(width: 88, height: AppSpacing.md),
          ],
        ),
      ),
    ],
  );
}
