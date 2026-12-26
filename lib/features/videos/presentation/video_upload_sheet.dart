import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/providers/catalog_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../../catalog/presentation/screens/businesses_screen.dart';
import '../application/shared_video_service.dart';
import '../application/video_feedback.dart';
import '../application/video_uploader.dart';
import '../application/videos_providers.dart';
import '../data/video_models.dart';

Future<void> showVideoUploadSheet(
  BuildContext context, {
  SharedVideo? sharedVideo,
  bool official = false,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  sheetAnimationStyle: AppMotion.reduced(context)
      ? AnimationStyle.noAnimation
      : AppMotion.sheetStyle,
  builder: (_) => VideoUploadSheet(sharedVideo: sharedVideo, official: official),
);

final _loadProductsProvider = FutureProvider.autoDispose<void>(
  (ref) => ref.watch(productsProvider.notifier).loadMine(allPages: true),
);

class VideoUploadSheet extends ConsumerStatefulWidget {
  const VideoUploadSheet({
    super.key,
    this.sharedVideo,
    this.official = false,
  });

  final SharedVideo? sharedVideo;
  final bool official;

  @override
  ConsumerState<VideoUploadSheet> createState() => _VideoUploadSheetState();
}

class _VideoUploadSheetState extends ConsumerState<VideoUploadSheet> {
  final _caption = TextEditingController();
  SelectedVideo? _video;
  String? _productId;
  String? _businessId;
  String? _pickError;
  bool _picking = false;
  bool _submitted = false;
  bool _inspectedShared = false;

  StateNotifierProvider<VideoUploadController, VideoUploadState>
      get _uploadProvider =>
          widget.official ? officialVideoUploadProvider : videoUploadProvider;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source, VideoLimits limits) => _select(
    () => ref.read(videoUploaderProvider).pick(
      source,
      limit: limits.maxDuration,
      maxBytes: limits.maxBytes,
    ),
  );

  Future<void> _select(Future<SelectedVideo?> Function() select) async {
    setState(() {
      _picking = true;
      _pickError = null;
    });
    try {
      final selected = await select();
      if (mounted && selected != null) setState(() => _video = selected);
    } catch (error) {
      if (mounted) setState(() => _pickError = videoErrorMessage(error));
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final limitsState = widget.official
        ? const AsyncData<VideoLimits>(VideoLimits.official())
        : ref.watch(videoLimitsProvider);
    final limits = limitsState.value;
    final upload = ref.watch(_uploadProvider);
    final sharedVideo = widget.sharedVideo;
    if (sharedVideo != null) {
      if (limits != null && !_inspectedShared) {
        _inspectedShared = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(_select(
            () => ref.read(videoUploaderProvider).inspectSharedFile(
              sharedVideo.path,
              limits,
            ),
          ));
        });
      }
      ref.listen(_uploadProvider, (_, next) {
        if (_submitted && next.phase == VideoUploadPhase.processing) {
          unawaited(sharedVideo.deleteCopy());
        }
      });
    }
    final sending = _submitted && upload.phase == VideoUploadPhase.sending;
    final accepted =
        _submitted &&
        (upload.phase == VideoUploadPhase.processing ||
            upload.phase == VideoUploadPhase.finished);
    final locked = sending || accepted;
    final styles = Theme.of(context).textTheme;
    final canTag = limits?.canTag ?? false;
    final products = canTag ? ref.watch(myProductsProvider) : const [];
    final productLoad = canTag ? ref.watch(_loadProductsProvider) : null;
    final businesses = canTag ? ref.watch(businessesProvider) : null;
    final businessOptions = businesses?.value ?? [];
    final productId = products.any((product) => product.id == _productId)
        ? _productId
        : null;
    final businessId =
        businessOptions.any((business) => business.id == _businessId)
        ? _businessId
        : null;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.margin,
          AppSpacing.sm,
          AppSpacing.margin,
          AppSpacing.margin + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Subir video', style: styles.titleLarge)),
                IconButton(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (limits == null && !locked)
              limitsState.when(
                data: (_) => const SizedBox.shrink(),
                loading: () => const SkeletonPulse(
                  child: SkeletonBox(height: 48),
                ),
                error: (error, _) => ErrorState(
                  message: videoErrorMessage(error),
                  onRetry: () => ref.invalidate(videoLimitsProvider),
                ),
              )
            else if (!locked && limits != null) ...[
              Text(
                switch (_video) {
                  final video? =>
                    'Video listo · ${videoTimeLabel(video.duration.inMilliseconds)}',
                  null =>
                    'Elige un video de hasta ${videoDurationLabel(limits.maxDurationSec)}.',
                },
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      text: 'Galería',
                      icon: Icons.video_library_outlined,
                      onPressed: _picking
                          ? null
                          : () => _pick(ImageSource.gallery, limits),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: SecondaryButton(
                      text: 'Cámara',
                      icon: Icons.videocam_outlined,
                      onPressed: _picking
                          ? null
                          : () => _pick(ImageSource.camera, limits),
                    ),
                  ),
                ],
              ),
              if (!widget.official && canReceiveSharedVideos) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'También puedes compartir un video desde TikTok u otra app y elegir Jast.',
                  style: styles.bodySmall,
                ),
              ],
              if (_picking) ...[
                const SizedBox(height: AppSpacing.sm),
                const LinearProgressIndicator(
                  semanticsLabel: 'Revisando video',
                ),
              ],
              if (_pickError case final message?)
                Text(
                  message,
                  style: styles.bodySmall?.copyWith(color: AppColors.errorDark),
                ),
              const SizedBox(height: AppSpacing.lg),
              const Text('Texto (opcional)'),
              const SizedBox(height: AppSpacing.xs),
              TextField(controller: _caption, maxLength: 150, maxLines: 2),
              if (canTag) ...[
                const Text('Producto (opcional)'),
                const SizedBox(height: AppSpacing.xs),
                _referenceField(
                  value: productId,
                  noneLabel: 'Sin producto',
                  options: {
                    for (final product in products) product.id: product.title,
                  },
                  onChanged: (id) => setState(() => _productId = id),
                ),
                if (productLoad?.hasError == true)
                  TextButton(
                    onPressed: () => ref.invalidate(_loadProductsProvider),
                    child: const Text('Reintentar carga de productos'),
                  ),
                const SizedBox(height: AppSpacing.md),
                const Text('Negocio (opcional)'),
                const SizedBox(height: AppSpacing.xs),
                _referenceField(
                  value: businessId,
                  noneLabel: 'Sin negocio',
                  options: {
                    for (final business in businessOptions)
                      business.id: business.name,
                  },
                  onChanged: (id) => setState(() => _businessId = id),
                ),
                if (businesses?.hasError == true)
                  TextButton(
                    onPressed: () => ref.invalidate(businessesProvider),
                    child: const Text('Reintentar carga de negocios'),
                  ),
              ],
              if (limits.atLimit)
                const Text('Borra un video para subir otro.'),
              if (_submitted && upload.phase == VideoUploadPhase.error) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  upload.message ?? '',
                  style: styles.bodySmall?.copyWith(color: AppColors.errorDark),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                text: 'Subir video',
                onPressed:
                    limits.atLimit ||
                        _video == null ||
                        _picking ||
                        upload.phase == VideoUploadPhase.sending ||
                        upload.phase == VideoUploadPhase.processing
                    ? null
                    : () {
                        FocusScope.of(context).unfocus();
                        setState(() => _submitted = true);
                        final submission = ref
                            .read(_uploadProvider.notifier)
                            .upload(
                              _video!,
                              caption: _caption.text,
                              productId: productId,
                              businessId: businessId,
                            );
                        sharedVideo?.submission = submission;
                      },
              ),
            ] else ...[
              Text(
                sending
                    ? 'Subiendo video'
                    : upload.message ??
                          'Procesando video. Puedes cerrar esta hoja.',
                style: styles.bodyMedium,
              ),
              if (sending || upload.phase == VideoUploadPhase.processing) ...[
                const SizedBox(height: AppSpacing.sm),
                LinearProgressIndicator(
                  value: upload.progress,
                  semanticsLabel: sending
                      ? 'Subiendo video'
                      : 'Procesando video',
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],
          ],
        ),
      ),
    );
  }

  Widget _referenceField({
    required String? value,
    required String noneLabel,
    required Map<String, String> options,
    required ValueChanged<String?> onChanged,
  }) => DropdownButtonFormField<String>(
    isExpanded: true,
    initialValue: value ?? '',
    items: [
      DropdownMenuItem(value: '', child: Text(noneLabel)),
      for (final entry in options.entries)
        DropdownMenuItem(
          value: entry.key,
          child: Text(entry.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (id) => onChanged(id == '' ? null : id),
  );
}
