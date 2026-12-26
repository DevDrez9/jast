import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/config/app_env.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/network/dto/live_programming.dart';
import '../../../core/providers/share_provider.dart';
import '../../../core/router/video_links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/jota_pressable.dart';
import '../../../core/widgets/report_sheet.dart';
import '../../../core/widgets/share_store_sheet.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/user_block_actions.dart';
import '../../lives/presentation/widgets/follow_button.dart';
import '../application/video_feedback.dart';
import '../application/videos_providers.dart';
import '../data/video_models.dart';
import '../data/videos_repository.dart';

enum _Action { report, block }

class VideoAuthorProfileScreen extends ConsumerWidget {
  const VideoAuthorProfileScreen({super.key, required this.userId});

  final String userId;

  Future<void> _moderate(
    BuildContext context,
    WidgetRef ref,
    _Action action,
  ) async {
    switch (action) {
      case _Action.report:
        await showReportSheet(
          context,
          ref,
          entityType: SupportEntityType.user,
          relatedEntityId: userId,
        );
      case _Action.block:
        final blocked = await changeUserBlock(
          context,
          ref,
          userId: userId,
          block: true,
        );
        if (blocked && context.mounted) {
          ref.invalidate(videoAuthorProfileProvider(userId));
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = videoAuthorProfileProvider(userId);
    final result = ref.watch(provider);
    final profile = result.asData?.value;
    final auth = ref.watch(authProvider);
    final sessionId = ref.watch(sessionScopeProvider);
    final own = auth is AuthAuthenticated &&
        userId == (AppEnv.useMock ? MockVideosRepository.demoUserId : sessionId);
    final sellerId = profile?.sellerId;
    // El enlace público de un admin responde «no disponible».
    final shareLink = profile != null && sellerId == null && !(own && auth.isAdmin)
        ? ref.watch(
            shareLinkProvider((productId: null, sellerId: null, userId: userId)),
          )
        : null;
    if (sellerId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted &&
            ModalRoute.isCurrentOf(context) == true &&
            ref.read(provider).asData?.value.sellerId == sellerId) {
          context.replace(
            '/store-profile/${Uri.encodeComponent(sellerId)}',
          );
        }
      });
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Perfil de videos'),
        actions: [
          if (profile != null && shareLink != null)
            IconButton(
              icon: const Icon(Icons.share_outlined),
              tooltip: 'Compartir perfil',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => showShareProfileSheet(
                context,
                ref,
                userId: userId,
                name: profile.name,
                avatarUrl: profile.avatarUrl,
              ),
            ),
          if (profile != null && sellerId == null && !own)
            PopupMenuButton<_Action>(
              tooltip: 'Más opciones',
              onSelected: (action) => _moderate(context, ref, action),
              itemBuilder: (_) => const [
                PopupMenuItem(value: _Action.report, child: Text('Reportar')),
                PopupMenuItem(value: _Action.block, child: Text('Bloquear')),
              ],
            ),
        ],
      ),
      body: result.when(
        skipLoadingOnRefresh: false,
        loading: () => const CustomScrollView(slivers: [
          SliverToBoxAdapter(child: _ProfileHeaderSkeleton()),
          _GridSkeleton(),
        ]),
        error: (error, _) => ErrorState.fromError(
          error,
          onRetry: () => ref.invalidate(provider),
        ),
        data: (profile) => profile.sellerId == null
            ? _AuthorVideos(profile: profile)
            : const _ProfileHeaderSkeleton(),
      ),
    );
  }
}

const _grid = SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: 3,
  crossAxisSpacing: AppSpacing.xs,
  mainAxisSpacing: AppSpacing.xs,
  childAspectRatio: 9 / 16,
);

class _AuthorVideos extends ConsumerWidget {
  const _AuthorVideos({required this.profile});

  final VideoAuthorProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pagination = ref.watch(videoAuthorPaginationProvider(profile.userId));
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: pagination,
      builder: (context, _) {
        final videos = pagination.items;
        final error = pagination.error;
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.margin),
                child: Row(
                  spacing: AppSpacing.md,
                  children: [
                    ClipOval(
                      child: AppNetworkImage(url: profile.avatarUrl, width: 64, height: 64),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.xs,
                        children: [
                          Text(profile.name, style: text.titleLarge),
                          Text(
                            'Comprador',
                            style: text.labelMedium?.copyWith(color: AppColors.textTertiary),
                          ),
                          Text(
                            profile.videosCount == 1 ? '1 video' : '${profile.videosCount} videos',
                            style: text.bodyMedium,
                          ),
                          PersonFollowButton(
                            userId: profile.userId,
                            initialStatus: FollowStatusDto(profile.isFollowing, profile.followersCount),
                            showCount: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (videos.isEmpty && pagination.loading)
              const _GridSkeleton()
            else if (videos.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
                sliver: SliverGrid.builder(
                  gridDelegate: _grid,
                  itemCount: videos.length,
                  itemBuilder: (context, index) => _AuthorVideoPoster(video: videos[index]),
                ),
              ),
            if (error != null)
              SliverToBoxAdapter(child: ErrorState.fromError(error, onRetry: pagination.loadNext))
            else if (videos.isEmpty && !pagination.loading)
              const SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.video_library_outlined,
                  title: 'Aún no hay videos',
                  message: '',
                ),
              )
            else if (videos.isNotEmpty && pagination.hasMore)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.margin),
                  child: Center(
                    child: OutlinedButton(
                      onPressed: pagination.loading ? null : pagination.loadNext,
                      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                      child: Text(pagination.loading ? 'Cargando…' : 'Ver más videos'),
                    ),
                  ),
                ),
              ),
            const SliverToBoxAdapter(
              child: SafeArea(top: false, child: SizedBox(height: AppSpacing.md)),
            ),
          ],
        );
      },
    );
  }
}

class _AuthorVideoPoster extends StatelessWidget {
  const _AuthorVideoPoster({required this.video});

  final StoreVideo video;

  @override
  Widget build(BuildContext context) => JotaPressable(
    onTap: () => context.push<void>(videoLocation(video.id)),
    semanticLabel: video.caption ?? 'Reproducir video',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppNetworkImage(url: video.posterUrl),
          if (video.durationMs case final duration?)
            PositionedDirectional(
              end: AppSpacing.xs,
              bottom: AppSpacing.xs,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.scrim,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Text(
                    videoTimeLabel(duration),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textInverse),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _ProfileHeaderSkeleton extends StatelessWidget {
  const _ProfileHeaderSkeleton();

  @override
  Widget build(BuildContext context) => const SkeletonPulse(
    child: Padding(
      padding: EdgeInsets.all(AppSpacing.margin),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          SkeletonBox(width: 64, height: 64, radius: AppRadius.full),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [SkeletonBox(width: 120, height: 16), SkeletonBox(width: 72, height: 12)],
          ),
        ],
      ),
    ),
  );
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();

  @override
  Widget build(BuildContext context) => const SliverToBoxAdapter(
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      child: SkeletonPulse(
        child: Row(
          spacing: AppSpacing.xs,
          children: [_placeholder, _placeholder, _placeholder],
        ),
      ),
    ),
  );

  static const _placeholder = Expanded(
    child: AspectRatio(
      aspectRatio: 9 / 16,
      child: SkeletonBox(radius: AppRadius.md),
    ),
  );
}
