import 'dart:math' as math;

import 'package:flutter/gestures.dart';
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
  const LiveComments(this.comments, {super.key, this.pinned, this.onStoreTap});

  final VoidCallback? onStoreTap;

  final List<LiveComment> comments;
  final LiveComment? pinned;

  @override
  State<LiveComments> createState() => _LiveCommentsState();
}

class _LiveCommentsState extends State<LiveComments> {
  final _storeTap = TapGestureRecognizer();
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
    _storeTap.dispose();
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
        if (pinned != null) _comment(pinned, pinned: true),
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

  Widget _comment(LiveComment comment, {bool pinned = false}) => Align(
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
                GestureDetector(
                  onTap: comment.isSeller ? widget.onStoreTap : null,
                  child: LiveAvatar(
                    url: comment.avatarUrl,
                    name: comment.name,
                    size: 23,
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${comment.name}  ',
                        recognizer:
                            comment.isSeller && widget.onStoreTap != null
                            ? (_storeTap..onTap = widget.onStoreTap)
                            : null,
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
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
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
  });
  final TextEditingController controller;
  final VoidCallback? send;
  final String hint;

  @override
  Widget build(BuildContext context) => LiveGlass(
    radius: AppRadius.full,
    child: TextField(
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
  );
}
