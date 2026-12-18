import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../domain/live_room_event.dart';
import 'live_glass.dart';

Color liveCommentNameColor(String userId) {
  final sum = userId.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
  return AppColors.liveCommentNames[sum % AppColors.liveCommentNames.length];
}

class LiveComments extends StatefulWidget {
  const LiveComments(
    this.comments, {
    super.key,
    this.pinned,
    this.onStoreTap,
    this.profile,
    this.menu,
  });

  final VoidCallback? onStoreTap;
  final ValueChanged<LiveComment>? profile, menu;

  final List<LiveComment> comments;
  final LiveComment? pinned;

  @override
  State<LiveComments> createState() => _LiveCommentsState();
}

class _LiveCommentsState extends State<LiveComments> {
  final _scroll = ScrollController();
  late List<LiveComment> _visible = widget.comments;
  int _unread = 0;

  @override
  void didUpdateWidget(LiveComments oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_scroll.hasClients || _scroll.offset <= 0) {
      _visible = widget.comments;
      _unread = 0;
      return;
    }

    if (identical(oldWidget.comments, widget.comments)) return;

    // Keep the same rows in place, even when the room drops old messages.
    final previousIds = oldWidget.comments.map((comment) => comment.id).toSet();
    if (widget.comments.length < oldWidget.comments.length) {
      final currentIds = widget.comments.map((comment) => comment.id).toSet();
      _visible = _visible
          .where(
            (comment) =>
                !previousIds.contains(comment.id) ||
                currentIds.contains(comment.id),
          )
          .toList();
    }
    _unread += widget.comments
        .where((comment) => !previousIds.contains(comment.id))
        .length;
  }

  void _showLatest() {
    if (_unread == 0) return;
    _scroll.jumpTo(0);
    setState(() {
      _visible = widget.comments;
      _unread = 0;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pinned = widget.pinned;
    final comments = _visible.reversed
        .where((comment) => comment.id != pinned?.id)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (pinned != null)
          Flexible(
            child: SingleChildScrollView(child: _comment(pinned, pinned: true)),
          ),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (comments.isNotEmpty)
                NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (_unread > 0 &&
                        notification is ScrollEndNotification &&
                        notification.metrics.pixels <= 0) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted &&
                            _scroll.hasClients &&
                            _scroll.offset <= 0) {
                          _showLatest();
                        }
                      });
                    }
                    return false;
                  },
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) => LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.textInverse.withValues(alpha: 0),
                        AppColors.textInverse,
                      ],
                      stops: [0, .12],
                    ).createShader(bounds),
                    child: ListView.builder(
                      controller: _scroll,
                      reverse: true,
                      padding: EdgeInsets.zero,
                      itemCount: comments.length,
                      itemBuilder: (_, index) => _comment(comments[index]),
                    ),
                  ),
                ),
              if (_unread > 0)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: LiveButton('↓ $_unread nuevos', _showLatest),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _comment(LiveComment comment, {bool pinned = false}) =>
      GestureDetector(
        onLongPress: widget.menu == null ? null : () => widget.menu!(comment),
        onTap: widget.profile != null
            ? () => widget.profile!(comment)
            : comment.isSeller
            ? widget.onStoreTap
            : null,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: LiveGlass(
              radius: AppRadius.lg,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (pinned)
                      const Icon(Icons.push_pin_outlined, size: 14)
                    else
                      LiveAvatar(
                        url: comment.avatarUrl,
                        name: comment.name,
                        size: 23,
                      ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: QuotedLiveText(
                        comment,
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${comment.name}  ',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: comment.isSeller
                                      ? null
                                      : liveCommentNameColor(comment.userId),
                                ),
                              ),
                              TextSpan(text: comment.text),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class QuotedLiveText extends StatelessWidget {
  const QuotedLiveText(this.comment, this.child, {super.key});
  final LiveComment comment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reply = comment.replyTo;
    if (reply == null) return child;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '↪ ${reply.name}: ${reply.text}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textInverseMuted,
          ),
        ),
        child,
      ],
    );
  }
}

class LiveAvatar extends StatelessWidget {
  const LiveAvatar({
    super.key,
    required this.name,
    required this.size,
    this.url,
    this.ring = false,
  });
  final String name;
  final String? url;
  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(ring ? 2 : 0),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: ring
          ? Border.all(color: AppColors.primaryOnDark, width: 2)
          : null,
    ),
    child: ClipOval(
      child: url?.isNotEmpty == true
          ? AppNetworkImage(
              url: url,
              width: size,
              height: size,
              cacheWidth: BuyerLiveStyle.of(context) == null
                  ? null
                  : (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
              iconSize: size / 2,
            )
          : CircleAvatar(
              radius: size / 2,
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textInverse,
              child: Text(
                name.isEmpty ? '?' : name.characters.first.toUpperCase(),
              ),
            ),
    ),
  );
}

class LiveChatInput extends StatelessWidget {
  const LiveChatInput({
    super.key,
    required this.controller,
    required this.send,
    required this.hint,
    this.reply,
    this.cancelReply,
  });
  final TextEditingController controller;
  final VoidCallback? send;
  final String hint;
  final LiveComment? reply;
  final VoidCallback? cancelReply;

  @override
  Widget build(BuildContext context) => LiveGlass(
    radius: reply == null ? AppRadius.full : AppRadius.lg,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (reply != null)
          Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Respondiendo a ${reply!.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textInverse,
                    fontSize: 12,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Cancelar respuesta',
                onPressed: cancelReply,
                icon: const Icon(
                  Icons.close,
                  size: 18,
                  color: AppColors.textInverse,
                ),
              ),
            ],
          ),
        TextField(
          controller: controller,
          enabled: send != null,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.textInverse),
          maxLength: 200,
          textInputAction: TextInputAction.send,
          onSubmitted: send == null ? null : (_) => send!(),
          decoration: InputDecoration(
            isDense: true,
            counterText: '',
            filled: false,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            hintText: hint,
            hintStyle: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            suffixIconConstraints: BoxConstraints(
              minWidth: send == null
                  ? 0
                  : math.min(48, MediaQuery.sizeOf(context).width),
              minHeight: 40,
            ),
            suffixIcon: send == null
                ? null
                : LiveIcon(
                    Icons.send_outlined,
                    'Enviar comentario',
                    send,
                    color: AppColors.primaryOnDark,
                  ),
          ),
        ),
      ],
    ),
  );
}
