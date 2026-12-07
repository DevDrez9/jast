import 'package:flutter/material.dart';

import '../../../../core/network/dto/dto.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'live_chat.dart';
import 'live_like_icon.dart';

String _rank(int index) => switch (index) {
  0 => '🥇',
  1 => '🥈',
  2 => '🥉',
  _ => '${index + 1}.',
};

class LiveTopLikersList extends StatelessWidget {
  const LiveTopLikersList(this.topLikers, {super.key});

  final List<TopLiker> topLikers;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, liker) in topLikers.take(5).indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              SizedBox(width: 26, child: Text(_rank(index))),
              LiveAvatar(name: liker.name, url: liker.avatarUrl, size: 28),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  liker.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text('${liker.count}'),
              const SizedBox(width: AppSpacing.xs),
              const LiveLikeIcon(size: 14),
            ],
          ),
        ),
    ],
  );
}

/// Ranking compacto para espectadores: solo texto, sin fondo ni conteos,
/// para no tapar el video.
class LiveTopLikersCompact extends StatelessWidget {
  const LiveTopLikersCompact(this.topLikers, {super.key});

  final List<TopLiker> topLikers;

  static const _shadows = [Shadow(blurRadius: 4, color: Color(0x99000000))];

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: AppColors.textInverse,
      fontWeight: FontWeight.w600,
      height: 1.25,
      shadows: _shadows,
    );
    return Semantics(
      label: 'Top corazones',
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, liker) in topLikers.take(5).indexed)
            Text(
              '${_rank(index)} ${liker.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
        ],
      ),
    );
  }
}
