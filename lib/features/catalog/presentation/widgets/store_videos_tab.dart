import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/router/video_links.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../videos/application/videos_providers.dart';
import '../../../videos/data/video_models.dart';
import '../../../videos/presentation/video_player_screen.dart';
import '../models/catalog_mock_data.dart';

class StoreVideosTab extends ConsumerWidget {
  const StoreVideosTab({super.key, required this.sellerId, this.businessId});

  final String sellerId;
  final String? businessId;

  static const _grid = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 3,
    crossAxisSpacing: AppSpacing.xs,
    mainAxisSpacing: AppSpacing.xs,
    childAspectRatio: 9 / 16,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = (sellerId: sellerId, businessId: businessId);
    final provider = storeVideoPaginationProvider(target);
    final pagination = ref.watch(provider);
    final auth = ref.watch(authProvider);
    final isOwner =
        auth is AuthAuthenticated &&
        auth.isSeller &&
        sellerId == CatalogMockData.currentSellerId;

    return ListenableBuilder(
      listenable: pagination,
      builder: (context, _) {
        final videos = pagination.items;
        final error = pagination.error;
        if (videos.isEmpty) {
          if (pagination.loading) {
            return SkeletonPulse(
              child: GridView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: _grid,
                itemCount: 6,
                itemBuilder: (_, _) => const SkeletonBox(radius: AppRadius.md),
              ),
            );
          }
          if (error != null) {
            return ErrorState.fromError(error, onRetry: pagination.loadNext);
          }
          return EmptyState(
            icon: Icons.video_library_outlined,
            title: 'Esta tienda aún no tiene videos',
            message: '',
            actionText: isOwner ? 'Subir video' : null,
            onAction: isOwner
                ? () async {
                    await context.push('/store/videos');
                    if (context.mounted) ref.invalidate(provider);
                  }
                : null,
          );
        }

        return Column(
          children: [
            GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: _grid,
              itemCount: videos.length,
              itemBuilder: (context, index) {
                final video = videos[index];
                return _VideoPoster(
                  key: ValueKey(video.id),
                  video: video,
                  onTap: () => context.push(
                    videoLocation(video.id),
                    extra: StoreVideoPlaylist(videos, index),
                  ),
                );
              },
            ),
            if (error != null)
              ErrorState.fromError(error, onRetry: pagination.loadNext)
            else if (pagination.hasMore)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: OutlinedButton(
                  onPressed: pagination.loading ? null : pagination.loadNext,
                  child: Text(
                    pagination.loading ? 'Cargando…' : 'Ver más videos',
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _VideoPoster extends StatelessWidget {
  const _VideoPoster({super.key, required this.video, required this.onTap});

  final StoreVideo video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => JotaPressable(
    onTap: onTap,
    semanticLabel: video.caption ?? 'Reproducir video',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppNetworkImage(url: video.posterUrl),
          Positioned(
            left: AppSpacing.xs,
            right: AppSpacing.xs,
            bottom: AppSpacing.xs,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.scrim,
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.full),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        color: AppColors.textInverse,
                        size: 16,
                      ),
                      Flexible(
                        child: Text(
                          '${video.viewCount}',
                          semanticsLabel: '${video.viewCount} vistas',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppColors.textInverse),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
