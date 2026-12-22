import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/providers/catalog_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../catalog/presentation/screens/businesses_screen.dart';
import '../application/shared_video_service.dart';
import '../application/video_feedback.dart';
import '../application/video_uploader.dart';
import '../application/videos_providers.dart';

final _loadProductsProvider = FutureProvider.autoDispose<void>(
  (ref) => ref.watch(productsProvider.notifier).loadMine(allPages: true),
);

class VideoUploadSheet extends ConsumerStatefulWidget {
  const VideoUploadSheet({super.key, this.sharedVideo});

  final SharedVideo? sharedVideo;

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

  @override
  void initState() {
    super.initState();
    final video = widget.sharedVideo;
    if (video != null) {
      unawaited(
        _select(
          () => ref.read(videoUploaderProvider).inspectSharedFile(video.path),
        ),
      );
    }
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) =>
      _select(() => ref.read(videoUploaderProvider).pick(source));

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
    final upload = ref.watch(videoUploadProvider);
    final sharedVideo = widget.sharedVideo;
    if (sharedVideo != null) {
      ref.listen(videoUploadProvider, (_, next) {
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
    final products = ref.watch(myProductsProvider);
    final productLoad = ref.watch(_loadProductsProvider);
    final businesses = ref.watch(businessesProvider);
    final businessOptions = businesses.value ?? [];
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
            if (!locked) ...[
              Text(
                switch (_video) {
                  final video? =>
                    'Video listo · ${(video.duration.inMilliseconds / 1000).round()} s',
                  null => 'Elige un video de hasta 30 segundos.',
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
                          : () => _pick(ImageSource.gallery),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: SecondaryButton(
                      text: 'Cámara',
                      icon: Icons.videocam_outlined,
                      onPressed: _picking
                          ? null
                          : () => _pick(ImageSource.camera),
                    ),
                  ),
                ],
              ),
              if (canReceiveSharedVideos) ...[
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
              if (productLoad.hasError)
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
              if (businesses.hasError)
                TextButton(
                  onPressed: () => ref.invalidate(businessesProvider),
                  child: const Text('Reintentar carga de negocios'),
                ),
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
                    _video == null ||
                        _picking ||
                        upload.phase == VideoUploadPhase.sending ||
                        upload.phase == VideoUploadPhase.processing
                    ? null
                    : () {
                        FocusScope.of(context).unfocus();
                        setState(() => _submitted = true);
                        final submission = ref
                            .read(videoUploadProvider.notifier)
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
