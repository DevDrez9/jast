import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/live_room_event.dart';
import '../widgets/live_chat.dart';

class LiveHostChat extends StatefulWidget {
  const LiveHostChat({
    super.key,
    required this.comments,
    required this.pinned,
    required this.canComment,
    required this.send,
    required this.moderate,
    this.profile,
    this.pin,
    this.reply,
    this.cancelReply,
  });

  final List<LiveComment> comments;
  final LiveComment? pinned;
  final bool canComment;
  final Future<bool> Function(String) send;
  final ValueChanged<LiveComment> moderate;
  final ValueChanged<LiveComment>? profile, pin;
  final LiveComment? reply;
  final VoidCallback? cancelReply;

  @override
  State<LiveHostChat> createState() => _LiveHostChatState();
}

class _LiveHostChatState extends State<LiveHostChat> {
  final _scroll = ScrollController();
  final _input = TextEditingController();
  bool _sending = false;

  @override
  void didUpdateWidget(LiveHostChat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.comments.lastOrNull?.id == widget.comments.lastOrNull?.id ||
        !_scroll.hasClients ||
        _scroll.offset < AppSpacing.sm) {
      return;
    }
    final previousExtent = _scroll.position.maxScrollExtent;
    final previousOffset = _scroll.offset;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || _scroll.offset != previousOffset) {
        return;
      }
      final extent = _scroll.position.maxScrollExtent;
      if (extent > previousExtent) {
        _scroll.jumpTo(
          (previousOffset + extent - previousExtent).clamp(0.0, extent),
        );
      }
    });
  }

  Future<void> _send() async {
    final input = _input.text;
    if (_sending || input.trim().isEmpty) return;
    _sending = true;
    try {
      final sent = await widget.send(input.trim());
      if (mounted && sent && _input.text == input) _input.clear();
    } finally {
      _sending = false;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pinned = widget.pinned;
    final comments = widget.comments.reversed
        .where((item) => item.id != pinned?.id)
        .toList();
    final indices = {
      for (final (i, item) in comments.indexed) ValueKey(item.id): i,
    };
    return Column(
      children: [
        if (pinned != null)
          Flexible(
            // La cita y el teclado reducen el espacio del chat.
            child: SingleChildScrollView(child: _comment(pinned, pinned: true)),
          ),
        Expanded(
          child: comments.isEmpty && pinned == null
              ? const Center(child: Text('Todavía no hay comentarios'))
              : ListView.builder(
                  padding: EdgeInsets.zero,
                  reverse: true,
                  controller: _scroll,
                  itemCount: comments.length,
                  findChildIndexCallback: (key) => indices[key],
                  itemBuilder: (_, i) => _comment(comments[i]),
                ),
        ),
        const SizedBox(height: AppSpacing.xs),
        LiveChatInput(
          controller: _input,
          reply: widget.reply,
          cancelReply: widget.cancelReply,
          send: widget.canComment ? _send : null,
          hint: 'Comentar…',
        ),
      ],
    );
  }

  Widget _comment(LiveComment comment, {bool pinned = false}) => Material(
    key: ValueKey(comment.id),
    type: MaterialType.transparency,
    child: InkWell(
      onTap: widget.profile == null ? null : () => widget.profile!(comment),
      onLongPress: () => widget.moderate(comment),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              LiveAvatar(url: comment.avatarUrl, name: comment.name, size: 30),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: QuotedLiveText(
                  comment,
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${comment.name}  ',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textInverse,
                                shadows: liveCommentShadows,
                              ),
                        ),
                        TextSpan(text: comment.text),
                      ],
                    ),
                    // Texto claro y grande: la tienda lee el chat a distancia.
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textInverse,
                      shadows: liveCommentShadows,
                    ),
                  ),
                ),
              ),
              if (widget.pin != null)
                IconButton(
                  tooltip: pinned ? 'Desanclar' : 'Anclar',
                  onPressed: () => widget.pin!(comment),
                  icon: Icon(
                    pinned ? Icons.push_pin : Icons.push_pin_outlined,
                    shadows: liveCommentShadows,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
