import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../seller/live_host_hud.dart' show LiveHostTimer;
import 'follow_button.dart';
import 'live_top_likers.dart';
import 'live_chat.dart';
import 'live_glass.dart';
import 'live_like_icon.dart';

String liveCount(int count) => count < 10000
    ? NumberFormat('#,##0', 'es_BO').format(count)
    : '${NumberFormat('0.#', 'es_BO').format(count / 1000)} mil';

class LiveViewerCount extends StatelessWidget {
  const LiveViewerCount(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.visibility_outlined, size: 16),
      const SizedBox(width: AppSpacing.xs),
      Text(liveCount(count), semanticsLabel: '$count espectadores'),
    ],
  );
}

class LiveRoomHeader extends StatelessWidget {
  const LiveRoomHeader({
    super.key,
    required this.views,
    required this.likesCount,
    required this.live,
    required this.exit,
    required this.report,
    required this.reportLive,
    this.onStoreTap,
    this.topLikers = const [],
  });
  final List<TopLiker> topLikers;
  final int views, likesCount;
  final LiveDto live;
  final VoidCallback? onStoreTap;
  final VoidCallback exit, report, reportLive;
  static const tabsHeight = kMinInteractiveDimension;

  @override
  Widget build(BuildContext context) => LiveGlass(
    child: DefaultTextStyle.merge(
      style: const TextStyle(color: AppColors.textInverse, fontSize: 12),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 10,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onStoreTap,
                        child: LiveRoomStoreCard(live: live),
                      ),
                    ),
                    const _Divider(),
                    Expanded(
                      flex: 6,
                      child: LiveGlass(
                        blur: false,
                        radius: AppRadius.full,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xs),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.circle,
                                      size: 8,
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(width: AppSpacing.xs),
                                    Text(
                                      'EN VIVO',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                LiveHostTimer(startedAt: live.startedAt),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const _Divider(),
                    Expanded(
                      flex: 4,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LiveViewerCount(
                              views,
                              key: const ValueKey('live-view-count'),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const LiveLikeFlower(size: 16),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  liveCount(likesCount),
                                  semanticsLabel: '$likesCount me gusta',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      flex: 6,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: FollowButton(
                          sellerId: live.store.id,
                          followersCount: live.store.followersCount,
                          onDark: true,
                          compact: true,
                        ),
                      ),
                    ),
                  ],
                ),
                if (topLikers.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: LiveTopLikersCompact(topLikers),
                  ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LiveIcon(Icons.close, 'Cerrar live', exit),
              PopupMenuButton<String>(
                tooltip: 'Más opciones',
                iconColor: AppColors.textInverse,
                onSelected: (action) =>
                    action == 'report' ? report() : reportLive(),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'report',
                    child: Text('Reportar comentario'),
                  ),
                  PopupMenuItem(
                    value: 'report-live',
                    child: Text('Reportar live'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) => Container(
    height: 32,
    width: 1,
    margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
    color: AppColors.textInverse.withValues(alpha: .28),
  );
}

class LiveRoomStoreCard extends StatelessWidget {
  const LiveRoomStoreCard({super.key, required this.live});
  final LiveDto live;

  @override
  Widget build(BuildContext context) {
    final store = live.store;
    final city = store.city?.trim() ?? '';
    return Row(
      children: [
        LiveAvatar(
          name: store.storeName,
          url: store.logoUrl,
          size: 48,
          ring: true,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                store.storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textInverse,
                ),
              ),
              if (city.isNotEmpty)
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 12,
                      color: AppColors.textInverseMuted,
                    ),
                    Expanded(
                      child: Text(
                        city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textInverseMuted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
