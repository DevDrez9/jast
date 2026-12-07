import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'follow_button.dart';
import 'live_chat.dart';
import 'live_glass.dart';
import 'live_like_icon.dart';

String liveCount(int count) => count < 10000
    ? NumberFormat('#,##0', 'en').format(count)
    : '${NumberFormat('0.#', 'es_BO').format(count / 1000)} mil';

class LiveRoomHeader extends StatelessWidget {
  const LiveRoomHeader({
    super.key,
    required this.views,
    required this.share,
    required this.exit,
    required this.report,
    required this.reportLive,
    required this.openCatalog,
    required this.catalogLabel,
    this.tabs,
    this.likes,
  });

  final int views;
  final int? likes;
  final Widget? tabs;
  final VoidCallback share, exit, report, reportLive, openCatalog;
  final String catalogLabel;

  static const height = 48.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, constraints) {
        const actionsWidth = 3 * height;
        final compact = constraints.maxWidth < 420;
        final leftWidth = compact ? constraints.maxWidth * .26 : actionsWidth;

        return Row(
          children: [
            SizedBox(
              width: leftWidth,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const LiveBadge(),
                    const SizedBox(width: AppSpacing.xs),
                    LiveGlass(
                      key: const ValueKey('live-view-count'),
                      radius: AppRadius.full,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        child: Row(
                          children: [
                            if (!compact) ...[
                              const Icon(Icons.visibility_outlined, size: 15),
                              const SizedBox(width: AppSpacing.xs),
                            ],
                            Text(
                              liveCount(views),
                              semanticsLabel: '$views vistas',
                            ),
                            if (likes case final count?) ...[
                              const SizedBox(width: AppSpacing.xs),
                              const LiveLikeFlower(size: 18),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                liveCount(count),
                                semanticsLabel: '$count corazones',
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 208),
                  child: tabs,
                ),
              ),
            ),
            SizedBox(
              width: actionsWidth,
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: height,
                    child: LiveIcon(
                      Icons.grid_view_outlined,
                      catalogLabel,
                      openCatalog,
                    ),
                  ),
                  SizedBox.square(
                    dimension: height,
                    child: LiveIcon(
                      Icons.share_outlined,
                      'Compartir live',
                      share,
                    ),
                  ),
                  SizedBox.square(
                    dimension: height,
                    child: PopupMenuButton<String>(
                      tooltip: 'Más opciones',
                      iconColor: AppColors.textInverse,
                      onSelected: (action) {
                        switch (action) {
                          case 'report':
                            report();
                          case 'report-live':
                            reportLive();
                          case 'exit':
                            exit();
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'report',
                          child: Text('Reportar comentario'),
                        ),
                        PopupMenuItem(value: 'report-live', child: Text('Reportar live')),
                        PopupMenuItem(value: 'exit', child: Text('Cerrar live')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class LiveRoomStoreCard extends StatelessWidget {
  const LiveRoomStoreCard({super.key, required this.live});

  final LiveDto live;

  String get _subtitle {
    final category = live.category?.name.trim();
    if (category != null && category.isNotEmpty) {
      return '${category[0].toUpperCase()}${category.substring(1)}';
    }
    // Sin categoría: la ciudad (el nombre ya va en la línea de arriba).
    return live.store.city ?? '';
  }

  @override
  Widget build(BuildContext context) => LiveGlass(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LiveAvatar(
            name: live.store.storeName,
            url: live.store.bannerUrl ?? live.store.logoUrl,
            size: 32,
            ring: true,
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        live.store.storeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(
                      Icons.verified,
                      color: AppColors.primaryOnDark,
                      size: 15,
                    ),
                  ],
                ),
                Text(
                  _subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textInverseMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          FollowButton(
            sellerId: live.store.id,
            followersCount: live.store.followersCount,
            onDark: true,
          ),
        ],
      ),
    ),
  );
}
