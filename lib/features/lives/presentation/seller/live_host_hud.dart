import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../application/live_publisher_controller.dart';
import '../widgets/live_camera_filter_selector.dart';
import '../widgets/live_chat.dart';
import '../widgets/live_glass.dart';
import '../widgets/live_like_icon.dart';
import '../widgets/live_room_header.dart' show liveCount;
import 'seller_live_widgets.dart';

class LiveHostFilterControl extends StatelessWidget {
  const LiveHostFilterControl(this.publisher, {super.key});

  final LivePublisherController publisher;

  @override
  Widget build(BuildContext context) => LiveHostControl(
    Icons.filter_alt_outlined,
    'Filtros',
    () => showModalBottomSheet<void>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: LiveCameraFilterSelector(publisher: publisher),
        ),
      ),
    ),
  );
}

class LiveHostPill extends StatelessWidget {
  const LiveHostPill({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => LiveGlass(
    blur: false,
    radius: AppRadius.full,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: child,
    ),
  );
}

class LiveHostLikes extends StatelessWidget {
  const LiveHostLikes({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => LiveHostPill(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const LiveLikeFlower(size: 18),
        const SizedBox(width: AppSpacing.xs),
        Text(liveCount(count), semanticsLabel: '$count me gusta'),
      ],
    ),
  );
}

class LiveHostOnAir extends StatelessWidget {
  const LiveHostOnAir({super.key});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.primary,
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.full)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Text(
        '● EN VIVO',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.textInverse,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}

class LiveHostTimer extends StatefulWidget {
  const LiveHostTimer({super.key, this.startedAt});
  final DateTime? startedAt;
  @override
  State<LiveHostTimer> createState() => LiveHostTimerState();
}

class LiveHostTimerState extends State<LiveHostTimer> {
  late final Timer _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    liveClock(
      widget.startedAt == null
          ? Duration.zero
          : DateTime.now().difference(widget.startedAt!),
    ),
    style: sellerLiveNumberStyle(context, color: AppColors.textInverse),
  );
}

class LiveHostStore extends StatelessWidget {
  const LiveHostStore(this.live, {super.key});
  final LiveDetailDto live;

  @override
  Widget build(BuildContext context) => LiveGlass(
    blur: false,
    radius: AppRadius.lg,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          LiveAvatar(
            url: live.store.logoUrl,
            name: live.store.storeName,
            size: 32,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  live.store.storeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.textInverse,
                  ),
                ),
                if (live.category case final category?)
                  Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class LiveHostControl extends StatelessWidget {
  const LiveHostControl(
    this.icon,
    this.text,
    this.activate, {super.key, 
    this.selected = false,
  });
  final IconData icon;
  final String text;
  final VoidCallback? activate;
  final bool selected;

  @override
  Widget build(BuildContext context) => Flexible(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LiveGlass(
            blur: false,
            radius: AppRadius.full,
            selected: selected,
            child: LiveIcon(
              icon,
              text,
              activate,
              color: selected
                  ? AppColors.primaryOnDark
                  : AppColors.textInverse,
            ),
          ),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: AppColors.textInverse),
          ),
        ],
      ),
    ),
  );
}
