import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/jota_pressable.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../application/shared_video_service.dart';
import '../../lives/presentation/widgets/live_like_icon.dart';
import '../application/video_feedback.dart';
import '../application/videos_providers.dart';
import '../data/video_models.dart';
import 'video_upload_sheet.dart';

class MyVideosScreen extends ConsumerStatefulWidget {
  const MyVideosScreen({super.key, this.sharedVideo, this.openUpload = false});

  final SharedVideo? sharedVideo;
  final bool openUpload;

  @override
  ConsumerState<MyVideosScreen> createState() => _MyVideosScreenState();
}

class _MyVideosScreenState extends ConsumerState<MyVideosScreen> {
  final _deleting = <String>{};

  @override
  void initState() {
    super.initState();
    final video = widget.sharedVideo;
    if (video == null && !widget.openUpload) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        video?.closeSheet();
      } else if (video == null) {
        unawaited(_openUpload());
      } else if (video.claimSheet()) {
        unawaited(_openSharedVideo(video));
      }
    });
  }

  Future<void> _openSharedVideo(SharedVideo video) async {
    try {
      await _openUpload(sharedVideo: video);
    } finally {
      video.closeSheet();
    }
  }

  Future<void> _openUpload({SharedVideo? sharedVideo}) =>
      showVideoUploadSheet(context, sharedVideo: sharedVideo);

  Future<void> _delete(PrivateVideo video) async {
    final hasStore = ref.read(videoLimitsProvider).value?.canTag ??
        video.authorType == VideoAuthorType.seller;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar video?'),
        content: Text(hasStore ? 'Se quitará de tu tienda.' : 'Se quitará de Jast.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || !_deleting.add(video.id)) return;
    setState(() {});
    try {
      await ref.read(videosRepositoryProvider).delete(video.id);
      if (mounted) {
        ref.invalidate(myVideosProvider);
        ref.invalidate(videoLimitsProvider);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(videoErrorMessage(error))));
      }
    } finally {
      if (mounted) setState(() => _deleting.remove(video.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final videos = ref.watch(myVideosProvider);
    final upload = ref.watch(videoUploadProvider);
    final uploading = upload.phase == VideoUploadPhase.sending;
    final processing = upload.phase == VideoUploadPhase.processing;
    final uploadFailed = upload.phase == VideoUploadPhase.error;
    final busy = uploading || processing;
    final limitsState = ref.watch(videoLimitsProvider);
    final limits = limitsState.value;
    final canUpload = !busy && !limitsState.hasError && limits?.atLimit == false;
    final atLimit = limits?.atLimit ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis videos'),
        actions: [
          IconButton(
            tooltip: 'Actualizar videos',
            onPressed: videos.isLoading
                ? null
                : () {
                    ref.invalidate(myVideosProvider);
                    ref.invalidate(videoLimitsProvider);
                  },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          if (limits != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                AppSpacing.sm,
                AppSpacing.margin,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  const Expanded(child: Text('Videos activos')),
                  Text('${limits.activeCount} de ${limits.maxActive}', style: AppTypography.mono),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
            child: Text(
              'Tus videos se publican durante ${limits?.days ?? 7} días.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (limitsState.hasError)
            TextButton(
              onPressed: () => ref.invalidate(videoLimitsProvider),
              child: const Text('Reintentar carga de límites'),
            ),
          if (busy || uploadFailed || upload.phase == VideoUploadPhase.finished)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                0,
                AppSpacing.margin,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    upload.message ??
                        (uploading ? 'Subiendo video' : 'Procesando video'),
                    style: uploadFailed
                        ? Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.errorDark,
                          )
                        : null,
                  ),
                  if (busy) ...[
                    const SizedBox(height: AppSpacing.xs),
                    LinearProgressIndicator(
                      value: upload.progress,
                      semanticsLabel: uploading
                          ? 'Subiendo video'
                          : 'Procesando video',
                    ),
                  ],
                ],
              ),
            ),
          Expanded(
            child: videos.when(
              loading: () => const SkeletonPulse(child: _VideoGrid()),
              error: (error, _) => ErrorState(
                message: videoErrorMessage(error),
                isThrottled: error is AppException && error.statusCode == 429,
                onRetry: () => ref.invalidate(myVideosProvider),
              ),
              data: (items) => items.isEmpty
                  ? const EmptyState(
                      icon: Icons.video_library_outlined,
                      title: 'Aún no tienes videos',
                      message:
                          'Sube un video para compartirlo en Jast.',
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        try {
                          await Future.wait([
                            ref.refresh(myVideosProvider.future),
                            ref.refresh(videoLimitsProvider.future),
                          ]);
                        } catch (_) {
                          // El estado de error se muestra en la pantalla.
                        }
                      },
                      child: _VideoGrid(
                        videos: items,
                        deleting: _deleting,
                        onDelete: _delete,
                      ),
                    ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (atLimit) ...[
                const Text('Borra un video para subir otro.'),
                const SizedBox(height: AppSpacing.sm),
              ],
              PrimaryButton(
                text: 'Subir video',
                icon: Icons.video_call_outlined,
                onPressed: canUpload ? _openUpload : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoGrid extends StatelessWidget {
  const _VideoGrid({this.videos, this.deleting = const {}, this.onDelete});

  final List<PrivateVideo>? videos;
  final Set<String> deleting;
  final ValueChanged<PrivateVideo>? onDelete;

  @override
  Widget build(BuildContext context) {
    final items = videos;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth =
            (constraints.maxWidth -
                2 * (AppSpacing.margin + AppSpacing.gutter)) /
            3;
        final posterHeight = cellWidth * 4 / 3;
        final textScaler = MediaQuery.textScalerOf(context);
        return GridView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.margin),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: AppSpacing.gutter,
            mainAxisSpacing: AppSpacing.lg,
            mainAxisExtent:
                posterHeight + textScaler.scale(12) * 8 + AppSpacing.md,
          ),
          itemCount: items?.length ?? 6,
          itemBuilder: (context, index) {
            if (items == null) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: posterHeight, radius: AppRadius.lg),
                  const SizedBox(height: AppSpacing.sm),
                  SkeletonBox(width: cellWidth * .7, height: AppSpacing.md),
                  const SizedBox(height: AppSpacing.xs),
                  SkeletonBox(width: cellWidth * .85, height: AppSpacing.md),
                ],
              );
            }
            final video = items[index];
            return _VideoTile(
              key: ValueKey(video.id),
              video: video,
              posterHeight: posterHeight,
              onDelete: deleting.contains(video.id)
                  ? null
                  : () => onDelete?.call(video),
            );
          },
        );
      },
    );
  }
}

class _VideoTile extends StatelessWidget {
  const _VideoTile({
    super.key,
    required this.video,
    required this.posterHeight,
    this.onDelete,
  });

  final PrivateVideo video;
  final double posterHeight;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final days = videoDaysRemaining(video.expiresAt, DateTime.now());
    final style = Theme.of(context).textTheme.bodySmall;
    final (label, color) = switch (video.status) {
      VideoStatus.uploading ||
      VideoStatus.processing => ('Procesando', AppColors.warningDark),
      VideoStatus.failed => ('Falló', AppColors.errorDark),
      VideoStatus.ready when days == 0 => ('Vencido', AppColors.textSecondary),
      VideoStatus.ready => ('Publicado', AppColors.successDark),
    };
    final duration = video.durationMs;
    final caption = video.caption;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: SizedBox(
            height: posterHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                JotaPressable(
                  semanticLabel: 'Ver video',
                  onTap: video.status == VideoStatus.ready && days != 0
                      ? () => context.push('/videos/${video.id}')
                      : null,
                  child: AppNetworkImage(
                    url: video.posterUrl ?? video.product?.imageUrl,
                  ),
                ),
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: IconButton.filledTonal(
                    tooltip: 'Borrar video',
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
                if (duration != null)
                  PositionedDirectional(
                    bottom: AppSpacing.xs,
                    start: AppSpacing.xs,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.scrim,
                        borderRadius: BorderRadius.circular(AppRadius.normal),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: AppSpacing.xs,
                        ),
                        child: Text(
                          videoTimeLabel(duration),
                          style: style?.copyWith(color: AppColors.textInverse),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (caption != null && caption.isNotEmpty)
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                const Icon(
                  Icons.visibility_outlined,
                  size: 14,
                  semanticLabel: 'Vistas',
                ),
                const SizedBox(width: AppSpacing.xs),
                Text('${video.viewCount}', style: style),
                const SizedBox(width: AppSpacing.sm),
                const LiveLikeIcon(size: 14),
                const SizedBox(width: AppSpacing.xs),
                Text('${video.likesCount}', semanticsLabel: '${video.likesCount} me gusta', style: style),
              ],
            ),
          ),
        ),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: style?.copyWith(color: color, fontWeight: FontWeight.w700),
        ),
        if (video.status == VideoStatus.failed)
          Text(
            video.failReason?.label ?? 'No se pudo procesar',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        if (days != null)
          Text(
            switch (days) {
              0 => 'Se borra hoy',
              1 => 'Se borra en 1 día',
              _ => 'Se borra en $days días',
            },
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style?.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }
}
