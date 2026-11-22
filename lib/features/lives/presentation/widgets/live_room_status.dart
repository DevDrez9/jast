import 'package:flutter/material.dart';

import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/live_room_state.dart';
import 'live_glass.dart';
import 'live_room_header.dart';

class LiveRoomStatus extends StatelessWidget {
  const LiveRoomStatus({
    super.key,
    required this.room,
    required this.live,
    required this.exit,
    this.next,
    this.replay,
  });
  final LiveRoomState room;
  final LiveDto live;
  final VoidCallback exit;
  final VoidCallback? next, replay;

  @override
  Widget build(BuildContext context) {
    final detail = room.detail;
    final scheduled = live.status == 'SCHEDULED';
    final time = live.scheduledAt?.toLocal();
    String plural(int n, String one, String many) =>
        '${liveCount(n)} ${n == 1 ? one : many}';
    final stats = [
      if ((detail?.totalViewers ?? 0) > 0)
        plural(detail!.totalViewers, 'espectador', 'espectadores')
      else if (room.viewerCount > 0)
        plural(room.viewerCount, 'espectador', 'espectadores'),
      if (room.likesCount > 0) '${liveCount(room.likesCount)} me gusta',
      if ((detail?.commentsCount ?? 0) > 0)
        plural(detail!.commentsCount, 'comentario', 'comentarios'),
    ];
    return ColoredBox(
      color: AppColors.scrim,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: LiveGlass(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    scheduled ? 'Próximo live' : 'El live terminó',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.textInverse,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(live.title, textAlign: TextAlign.center),
                  if (room.kicked)
                    const Text('Ya no tienes acceso a esta sala.'),
                  if (scheduled && time != null) Text(formatDateTime(time)),
                  if (!scheduled && stats.isNotEmpty)
                    Text(stats.join(' · '), textAlign: TextAlign.center),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpacing.sm,
                    children: [
                      if (replay != null)
                        LiveButton(
                          'Ver repetición',
                          replay,
                          icon: Icons.play_arrow,
                        ),
                      if (next != null)
                        LiveButton(
                          'Ver otro live',
                          next,
                          outlined: replay != null,
                        ),
                      LiveButton('Salir', exit, outlined: true),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
