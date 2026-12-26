import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/require_login.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/network/dto/live_programming.dart';
import '../../../core/router/video_links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/jota_pressable.dart';
import '../../../core/widgets/report_sheet.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/user_block_actions.dart';
import '../../lives/presentation/widgets/follow_button.dart';
import '../application/video_feedback.dart';
import '../application/videos_providers.dart';
import '../data/video_models.dart';

Future<String?> showVideoComments(BuildContext context, StoreVideo video) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      sheetAnimationStyle: AppMotion.reduced(context)
          ? AnimationStyle.noAnimation
          : AppMotion.sheetStyle,
      builder: (_) => _VideoCommentsSheet(video: video),
    );

enum _CommentAction { delete, report, block }

class _VideoCommentsSheet extends ConsumerStatefulWidget {
  const _VideoCommentsSheet({required this.video});

  final StoreVideo video;

  @override
  ConsumerState<_VideoCommentsSheet> createState() => _VideoCommentsSheetState();
}

class _VideoCommentsSheetState extends ConsumerState<_VideoCommentsSheet> {
  final _draft = TextEditingController();
  final _scroll = ScrollController();
  final _loaded = <String, VideoComment>{};
  final _posted = <VideoComment>[];
  final _deleted = <String>{};
  final _cursors = <String>{};
  String? _cursor;
  bool _hasMore = true;
  bool _loading = false;
  bool _sending = false;
  bool _deleting = false;
  int _generation = 0;
  Object? _loadError;
  String? _sendError;

  String get _id => widget.video.id;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_loadNearEnd);
    _loadNext();
  }

  @override
  void dispose() {
    _draft.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _loadNearEnd() {
    if (_scroll.position.extentAfter < AppSpacing.xl && _loadError == null) {
      _loadNext();
    }
  }

  void _reload() {
    _generation++;
    _loaded.clear();
    _posted.clear();
    _deleted.clear();
    _cursors.clear();
    _cursor = null;
    _hasMore = true;
    _loading = false;
    _loadNext();
  }

  Future<void> _loadNext() async {
    if (_loading || !_hasMore) return;
    final generation = _generation;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final page = await ref.read(publicVideosRepositoryProvider).comments(_id, cursor: _cursor);
      if (!mounted || generation != _generation) return;
      setState(() {
        for (final comment in page.items) {
          _loaded.putIfAbsent(comment.id, () => comment);
        }
        final next = page.nextCursor;
        _cursor = next;
        _hasMore = next != null && next.isNotEmpty && _cursors.add(next);
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _loadError = error;
      });
    }
  }

  Future<void> _send() async {
    final text = _draft.text.trim();
    if (_sending || text.isEmpty) return;
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      final signedIn = await requireLogin(context, ref, reason: 'Inicia sesión para comentar.');
      if (!mounted || !signedIn) return;
      final id = _id;
      final repository = ref.read(publicVideosRepositoryProvider);
      final counts = ref.read(videoCommentCountsProvider.notifier);
      final initial = widget.video.commentsCount;
      final comment = await repository.addComment(id, text);
      if (counts.mounted) {
        counts.state = {...counts.state, id: (counts.state[id] ?? initial) + 1};
      }
      if (!mounted || ref.read(publicVideosRepositoryProvider) != repository) return;
      _draft.clear();
      setState(() => _posted.insert(0, comment));
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } catch (error) {
      if (mounted) setState(() => _sendError = videoErrorMessage(error));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(VideoComment comment) async {
    if (_deleting) return;
    _deleting = true;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('¿Eliminar comentario?'),
          actions: [
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Eliminar'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final id = _id;
      final repository = ref.read(publicVideosRepositoryProvider);
      final counts = ref.read(videoCommentCountsProvider.notifier);
      final initial = widget.video.commentsCount;
      await repository.deleteComment(id, comment.id);
      if (counts.mounted) {
        final count = counts.state[id] ?? initial;
        counts.state = {...counts.state, id: count > 0 ? count - 1 : 0};
      }
      if (mounted) setState(() => _deleted.add(comment.id));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(videoErrorMessage(error))));
      }
    } finally {
      _deleting = false;
    }
  }

  Future<void> _moderate(VideoComment comment, _CommentAction action) async {
    switch (action) {
      case _CommentAction.delete:
        await _delete(comment);
      case _CommentAction.report:
        await showReportSheet(
          context,
          ref,
          entityType: SupportEntityType.video,
          relatedEntityId: _id,
          reference: 'Comentario del video: ${comment.id}',
        );
      case _CommentAction.block:
        if (await changeUserBlock(context, ref, userId: comment.author.userId!, block: true) && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Bloqueaste a ${comment.author.name}.')));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(publicVideosRepositoryProvider, (_, _) => _reload());
    final count = ref.watch(videoCommentCountsProvider.select((counts) => counts[_id])) ?? widget.video.commentsCount;
    final blocked = ref.watch(localUserBlocksProvider);
    final postedIds = _posted.map((comment) => comment.id).toSet();
    final comments = [
      for (final comment in [..._posted, ..._loaded.values.where((c) => !postedIds.contains(c.id))])
        if (!_deleted.contains(comment.id) && !blocked.contains(comment.author.userId)) comment,
    ];
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .7,
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
                child: Row(
                  children: [
                    Expanded(child: Text('Comentarios ($count)', style: text.titleLarge)),
                    IconButton(
                      tooltip: 'Cerrar comentarios',
                      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(child: _list(comments)),
              const Divider(height: 1),
              if (_sendError case final error?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.sm, AppSpacing.margin, 0),
                  child: Semantics(liveRegion: true, child: Text(error, style: text.bodySmall?.copyWith(color: AppColors.error))),
                ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _draft,
                        readOnly: _sending,
                        maxLength: 200,
                        maxLengthEnforcement: MaxLengthEnforcement.enforced,
                        minLines: 1,
                        maxLines: 3,
                        decoration: const InputDecoration(labelText: 'Escribe un comentario'),
                        onChanged: (_) => setState(() => _sendError = null),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Enviar comentario',
                      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed: _sending || _draft.text.trim().isEmpty ? null : _send,
                      icon: const Icon(Icons.send_rounded),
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

  Widget _list(List<VideoComment> comments) {
    final error = _loadError;
    if (comments.isEmpty && error != null) {
      return ErrorState.fromError(error, onRetry: _loadNext);
    }
    if (comments.isEmpty && !_loading && !_hasMore) {
      return const Center(child: EmptyState(
        icon: Icons.chat_bubble_outline,
        title: 'Aún no hay comentarios',
        message: '',
      ));
    }
    return ListView.builder(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      itemCount: comments.length + (_hasMore || _loading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < comments.length) {
          final comment = comments[index];
          return _CommentTile(key: ValueKey(comment.id), comment: comment, onAction: _moderate);
        }
        if (_loading) {
          return _CommentSkeleton(rows: comments.isEmpty ? 3 : 1);
        }
        return Center(
          child: TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: _loadNext,
            child: Text(error == null ? 'Ver más comentarios' : 'Reintentar'),
          ),
        );
      },
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({super.key, required this.comment, required this.onAction});

  final VideoComment comment;
  final void Function(VideoComment, _CommentAction) onAction;

  @override
  Widget build(BuildContext context) {
    final author = comment.author;
    final sellerId = comment.sellerId;
    final userId = author.userId;
    final location = sellerId != null
        ? '/store-profile/${Uri.encodeComponent(sellerId)}'
        : userId == null ? null : videoAuthorLocation(userId);
    final text = Theme.of(context).textTheme;
    final status = FollowStatusDto(author.isFollowing, null);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: AppSpacing.xs,
            children: [
              Expanded(
                child: JotaPressable(
                  onTap: location == null ? null : () => Navigator.pop(context, location),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      spacing: AppSpacing.sm,
                      children: [
                        ClipOval(child: AppNetworkImage(url: author.avatarUrl, width: 40, height: 40)),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(author.name, style: text.titleSmall),
                            Text([
                              if (comment.isCreator) 'Creador',
                              if (comment.createdAt case final date?) formatRelative(date),
                            ].join(' · '), style: text.labelSmall?.copyWith(color: AppColors.textTertiary)),
                          ],
                        )),
                      ],
                    ),
                  ),
                ),
              ),
              if (!comment.isMine)
                if (sellerId != null)
                  FollowButton(sellerId: sellerId, initialStatus: status, compact: true)
                else if (userId != null)
                  PersonFollowButton(userId: userId, initialStatus: status, compact: true),
              if (comment.canDelete || !comment.isMine)
                PopupMenuButton<_CommentAction>(
                  tooltip: 'Opciones del comentario de ${author.name}',
                  onSelected: (action) => onAction(comment, action),
                  itemBuilder: (_) => [
                    if (comment.canDelete)
                      const PopupMenuItem(value: _CommentAction.delete, child: Text('Eliminar')),
                    if (!comment.isMine) ...[
                      const PopupMenuItem(value: _CommentAction.report, child: Text('Reportar')),
                      if (userId != null)
                        const PopupMenuItem(value: _CommentAction.block, child: Text('Bloquear')),
                    ],
                  ],
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 48, bottom: AppSpacing.sm),
            child: Text(comment.text, style: text.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _CommentSkeleton extends StatelessWidget {
  const _CommentSkeleton({required this.rows});

  final int rows;

  @override
  Widget build(BuildContext context) => SkeletonPulse(
    child: Column(
      spacing: AppSpacing.md,
      children: List.filled(rows, const Row(
        spacing: AppSpacing.sm,
        children: [
          SkeletonBox(width: 40, height: 40, radius: AppRadius.full),
          Expanded(child: SkeletonBox(height: 24)),
        ],
      )),
    ),
  );
}
