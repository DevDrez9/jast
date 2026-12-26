import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../videos/application/video_feedback.dart';
import '../../../videos/application/videos_providers.dart';
import '../../../videos/data/video_models.dart';
import '../../../videos/presentation/video_upload_sheet.dart';

class AdminVideosScreen extends StatelessWidget {
  const AdminVideosScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    animationDuration: Duration.zero,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Videos'),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Jast oficial', height: 48),
            Tab(text: 'Todos', height: 48),
          ],
        ),
      ),
      body: const TabBarView(
        physics: NeverScrollableScrollPhysics(),
        children: [
          _AdminVideoList(author: VideoAuthorType.admin),
          _AdminVideoList(),
        ],
      ),
    ),
  );
}

class _AdminVideoList extends ConsumerStatefulWidget {
  const _AdminVideoList({this.author});

  final VideoAuthorType? author;

  @override
  ConsumerState<_AdminVideoList> createState() => _AdminVideoListState();
}

class _AdminVideoListState extends ConsumerState<_AdminVideoList> {
  final _cursors = <String?>[null];
  final _deleting = <String>{};

  bool get _official => widget.author == VideoAuthorType.admin;

  void _upload() => showVideoUploadSheet(context, official: true);

  Future<void> _delete(PrivateVideo video) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('¿Borrar video?'),
        content: const Text('Se quitará de Jast.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || !_deleting.add(video.id)) return;
    setState(() {});
    try {
      await ref.read(videosRepositoryProvider).adminDelete(video.id);
      if (!mounted) return;
      setState(() => _cursors.removeRange(1, _cursors.length));
      ref.invalidate(adminVideoPageProvider);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(videoErrorMessage(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting.remove(video.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = adminVideoPageProvider((
      author: widget.author,
      cursor: _cursors.last,
    ));
    final result = ref.watch(page);
    final upload = _official ? ref.watch(officialVideoUploadProvider) : null;
    final busy = upload?.phase == VideoUploadPhase.sending ||
        upload?.phase == VideoUploadPhase.processing;
    final items = result.value?.items;
    final next = result.value?.nextCursor;

    return SafeArea(
      top: false,
      child: Column(
        children: [
          if (_official && (items?.isNotEmpty == true || busy))
            Padding(
              padding: const EdgeInsets.all(AppSpacing.margin),
              child: PrimaryButton(
                text: 'Subir video',
                icon: Icons.video_call_outlined,
                onPressed: busy ? null : _upload,
              ),
            ),
          if (upload != null && (busy || upload.message != null))
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    upload.message ??
                        (upload.phase == VideoUploadPhase.sending
                            ? 'Subiendo video'
                            : 'Procesando video'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (busy) LinearProgressIndicator(value: upload.progress),
                ],
              ),
            ),
          Expanded(
            child: result.when(
              loading: () => SkeletonPulse(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.margin),
                  children: [
                    for (var index = 0; index < 5; index++)
                      const Padding(
                        padding: EdgeInsets.only(bottom: AppSpacing.sm),
                        child: SkeletonBox(height: 56, radius: AppRadius.md),
                      ),
                  ],
                ),
              ),
              error: (error, _) => ErrorState(
                message: videoErrorMessage(error),
                onRetry: () => ref.invalidate(page),
              ),
              data: (data) => data.items.isEmpty
                  ? EmptyState(
                      icon: Icons.video_library_outlined,
                      title: _official
                          ? 'Aún no hay videos oficiales'
                          : 'Aún no hay videos',
                      message: _official
                          ? 'Publica un video desde la cuenta oficial de Jast.'
                          : 'Aquí aparecerán los videos publicados en Jast.',
                      actionText: _official ? 'Subir video' : 'Actualizar',
                      onAction: _official
                          ? (busy ? null : _upload)
                          : () => ref.invalidate(page),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.margin,
                      ),
                      itemCount: data.items.length,
                      itemBuilder: (context, index) {
                        final video = data.items[index];
                        final status = switch (video.status) {
                          VideoStatus.ready => 'Publicado',
                          VideoStatus.uploading || VideoStatus.processing =>
                            'Procesando',
                          VideoStatus.failed => video.failReason?.label ?? 'Falló',
                        };
                        final author = video.authorType == VideoAuthorType.admin
                            ? 'Jast oficial'
                            : video.author.name;
                        return ListTile(
                          key: ValueKey(video.id),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            child: AppNetworkImage(
                              url: video.posterUrl,
                              width: 48,
                              height: 48,
                            ),
                          ),
                          title: Text(video.caption?.isNotEmpty == true
                              ? video.caption!
                              : author),
                          subtitle: Text('$author · $status'),
                          onTap: video.status == VideoStatus.ready
                              ? () => context.push('/videos/${video.id}')
                              : null,
                          trailing: IconButton(
                            tooltip: 'Borrar video',
                            color: AppColors.errorDark,
                            style: IconButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: _deleting.contains(video.id)
                                ? null
                                : () => _delete(video),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        );
                      },
                    ),
            ),
          ),
          if (_cursors.length > 1 || (next != null && next.isNotEmpty))
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _cursors.length > 1
                        ? () => setState(_cursors.removeLast)
                        : null,
                    child: const Text('Anterior'),
                  ),
                  TextButton(
                    onPressed: next == null || next.isEmpty || _cursors.contains(next)
                        ? null
                        : () => setState(() => _cursors.add(next)),
                    child: const Text('Siguiente'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
