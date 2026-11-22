import 'follow_button.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'live_chat.dart';
import 'live_glass.dart';

String liveCount(int count) => count < 10000
    ? NumberFormat('#,##0', 'en').format(count)
    : '${NumberFormat('0.#', 'es_BO').format(count / 1000)} mil';

class LiveRoomHeader extends StatelessWidget {
  const LiveRoomHeader({
    super.key,
    required this.live,
    required this.views,
    required this.share,
    required this.exit,
    required this.report,
    required this.togglePanel,
    required this.panelOpen,
  });

  final LiveDto live;
  final int views;
  final bool panelOpen;
  final VoidCallback share, exit, report, togglePanel;

  String get _subtitle {
    final category = live.category?.name.trim();
    if (category != null && category.isNotEmpty) {
      return '${category[0].toUpperCase()}${category.substring(1)}';
    }
    // Sin categoría: la ciudad (el nombre ya va en la línea de arriba).
    return live.store.city ?? '';
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const LiveBadge(),
          const SizedBox(width: AppSpacing.xs),
          LiveGlass(
            radius: AppRadius.full,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.visibility_outlined, size: 15),
                  const SizedBox(width: AppSpacing.xs),
                  Text(liveCount(views)),
                ],
              ),
            ),
          ),
          const Spacer(),
          if (!panelOpen)
            LiveIcon(
              Icons.grid_view_outlined,
              'Abrir regalos y catálogo',
              togglePanel,
            ),
          LiveIcon(Icons.share_outlined, 'Compartir live', share),
          PopupMenuButton<String>(
            tooltip: 'Más opciones',
            iconColor: AppColors.textInverse,
            onSelected: (action) => action == 'report' ? report() : exit(),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'report',
                child: Text('Reportar comentario'),
              ),
              PopupMenuItem(value: 'exit', child: Text('Cerrar live')),
            ],
          ),
        ],
      ),
      LiveGlass(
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
              FollowButton(sellerId: live.store.id,
                followersCount: live.store.followersCount, onDark: true),
            ],
          ),
        ),
      ),
    ],
  );
}
