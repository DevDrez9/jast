import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../application/live_publisher_controller.dart';
import '../../domain/live_viewers.dart';
import '../widgets/live_camera_filter_selector.dart';
import '../widgets/live_chat.dart';
import '../widgets/live_glass.dart';
import '../widgets/live_like_icon.dart';
import '../widgets/live_room_header.dart' show LiveViewerCount, liveCount;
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
  const LiveHostOnAir({
    super.key,
    required this.isLive,
    required this.viewerCount,
    required this.loadViewers,
    required this.likesCount,
  });

  final bool isLive;
  final int viewerCount, likesCount;
  final Future<LiveViewerList> Function() loadViewers;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (isLive)
        _badge(context)
      else
        const LiveHostPill(child: Text('Transmisión')),
      const SizedBox(width: AppSpacing.xs),
      Semantics(
        button: true,
        label: 'Ver espectadores',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            useSafeArea: true,
            builder: (_) => _ViewersSheet(loadViewers, viewerCount),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: LiveHostPill(child: LiveViewerCount(viewerCount)),
            ),
          ),
        ),
      ),
      const SizedBox(width: AppSpacing.xs),
      LiveHostLikes(count: likesCount),
    ],
  );

  Widget _badge(BuildContext context) => DecoratedBox(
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
    this.activate, {
    super.key,
    this.selected = false,
  });
  final IconData icon;
  final String text;
  final VoidCallback? activate;
  final bool selected;

  @override
  Widget build(BuildContext context) => LiveGlass(
    blur: false,
    radius: AppRadius.full,
    selected: selected,
    child: SizedBox.square(
      dimension: 48,
      child: LiveIcon(
        icon,
        text,
        activate,
        color: selected ? AppColors.primaryOnDark : AppColors.textInverse,
      ),
    ),
  );
}

class _ViewersSheet extends StatefulWidget {
  const _ViewersSheet(this.load, this.initialCount);

  final Future<LiveViewerList> Function() load;
  final int initialCount;

  @override
  State<_ViewersSheet> createState() => _ViewersSheetState();
}

class _ViewersSheetState extends State<_ViewersSheet> {
  late final Timer _timer;
  LiveViewerList? _data;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
    _timer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => unawaited(_refresh()),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_loading) return;
    _loading = true;
    try {
      final result = await widget.load();
      if (mounted)
        setState(() {
          _data = result;
          _failed = false;
        });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _loading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final styles = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: .65,
        child: Column(
          children: [
            Text(
              'Espectadores · ${data?.total ?? widget.initialCount}',
              style: styles.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            if (_failed)
              TextButton(
                onPressed: _refresh,
                child: const Text('No se pudo actualizar. Reintentar'),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (data == null && !_failed)
                      const Padding(
                        padding: EdgeInsets.all(AppSpacing.xl),
                        child: Center(
                          child: CircularProgressIndicator.adaptive(),
                        ),
                      ),
                    if (data != null) ...[
                      if (data.viewers.isEmpty)
                        const ListTile(
                          title: Text('Aún no hay espectadores con cuenta'),
                        ),
                      for (final viewer in data.viewers) _viewerRow(viewer),
                      if (data.guests > 0)
                        ListTile(
                          title: Text(
                            '+ ${data.guests} invitados',
                            style: styles.labelLarge,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _viewerRow(LiveViewer viewer) {
    final name = viewer.name.isEmpty ? 'Espectador' : viewer.name;
    final minutes = DateTime.now().difference(viewer.joinedAt).inMinutes;
    return ListTile(
      key: ValueKey(viewer.userId),
      leading: CircleAvatar(
        backgroundColor: AppColors.primaryLight,
        foregroundColor: AppColors.primaryDark,
        child: viewer.avatarUrl?.trim().isNotEmpty == true
            ? ClipOval(
                child: AppNetworkImage(
                  url: viewer.avatarUrl,
                  width: 40,
                  height: 40,
                  iconSize: 20,
                ),
              )
            : Text(String.fromCharCode(name.runes.first).toUpperCase()),
      ),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('hace ${minutes < 0 ? 0 : minutes} min'),
    );
  }
}
