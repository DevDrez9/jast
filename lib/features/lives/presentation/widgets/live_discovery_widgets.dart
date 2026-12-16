import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/network/api/live_programming_api.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../application/live_discovery.dart';
import 'live_glass.dart';
import 'live_like_icon.dart';
import 'live_room_header.dart';

const liveRowsSkeleton = SkeletonPulse(child: SkeletonBox(width: 216, height: 112));
const liveWeekdays = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

class LiveRows extends StatelessWidget {
  const LiveRows({super.key, required this.title, required this.lives});
  final String title;
  final List<LiveDto> lives;

  @override
  Widget build(BuildContext context) {
    if (lives.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        for (final live in lives) LiveListingTile(key: ValueKey(live.id), live: live),
      ],
    );
  }
}

class LiveListingTile extends StatelessWidget {
  const LiveListingTile({super.key, required this.live, this.open = true});
  final LiveDto live;
  final bool open;

  @override
  Widget build(BuildContext context) => ListTile(
    isThreeLine: live.scheduledAt != null,
    leading: AppNetworkImage(url: live.coverUrl ?? live.store.bannerUrl ?? live.store.logoUrl,
      width: 56, height: 48),
    title: Text(live.title),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(live.store.storeName),
        if (live.status == 'LIVE') _LiveAudience(live),
        if (live.scheduledAt case final date?) ...[
          Text('${formatDateTime(date.toUtc().subtract(const Duration(hours: 4)))} · Bolivia'),
          if (live.status == 'SCHEDULED') _LiveCountdown(date: date),
        ],
        if (live.status == 'CANCELLED') const Text('Cancelado'),
      ],
    ),
    trailing: live.status == 'SCHEDULED' ? _ReminderButton(live: live) : null,
    onTap: open ? () => context.push('/lives/${live.id}') : null,
  );
}

class _LiveAudience extends StatelessWidget {
  const _LiveAudience(this.live);

  final LiveDto live;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.xs,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text('${liveCount(live.viewerCount)} espectadores'),
      const LiveLikeIcon(size: 14),
      Text(
        liveCount(live.likesCount),
        semanticsLabel: '${live.likesCount} corazones',
      ),
    ],
  );
}

class _LiveCountdown extends StatefulWidget {
  const _LiveCountdown({required this.date});
  final DateTime date;

  @override
  State<_LiveCountdown> createState() => _LiveCountdownState();
}

class _LiveCountdownState extends State<_LiveCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.date.difference(DateTime.now());
    return Text(left <= Duration.zero ? 'A la espera del inicio' :
      'Empieza en ${left.inDays > 0 ? '${left.inDays} d' : left.inHours > 0 ? '${left.inHours} h ${left.inMinutes % 60} min' : '${left.inMinutes + 1} min'}');
  }
}

class _ReminderButton extends ConsumerWidget {
  const _ReminderButton({required this.live});
  final LiveDto live;

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool previous) async {
    if (ref.read(authProvider) is! AuthAuthenticated) {
      context.push('/auth/login?from=${Uri.encodeComponent(GoRouterState.of(context).uri.toString())}');
      return;
    }
    final id = live.id;
    final updates = ref.read(liveReminderUpdatesProvider.notifier);
    if (updates.state[id]?.pending == true) return;
    updates.state = {...updates.state, id: (value: !previous, pending: true)};
    try {
      final result = AppEnv.useMock
          ? !previous
          : await ref.read(liveProgrammingApiProvider).remind(id, !previous);
      if (updates.mounted) {
        updates.state = {...updates.state, id: (value: result, pending: false)};
      }
    } catch (error) {
      if (updates.mounted) {
        updates.state = {...updates.state, id: (value: previous, pending: false)};
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorText(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(liveReminderUpdatesProvider)[live.id];
    final value = update?.value ?? live.isReminded;
    return OutlinedButton(
      onPressed: update?.pending == true ? null : () => _toggle(context, ref, value),
      child: Text(value ? 'Te avisaremos' : 'Recordarme'),
    );
  }
}

class RecommendedLiveCarousel extends ConsumerStatefulWidget {
  const RecommendedLiveCarousel({super.key, required this.title, this.term = ''});
  final String title;
  final String term;

  @override
  ConsumerState<RecommendedLiveCarousel> createState() => _RecommendedLiveCarouselState();
}

class LiveRecommendationEvents {
  final _sent = <(String, String)>{};

  void record(WidgetRef ref, LiveDto live, String kind, {String? fallbackReason}) {
    final reason = live.reason ?? fallbackReason;
    if (AppEnv.useMock || reason == null || !_sent.add((live.id, kind))) return;
    unawaited(ref.read(liveProgrammingApiProvider)
        .recommendationEvent(live, kind, reason: reason)
        .catchError((Object _) {}));
  }
}

class _RecommendedLiveCarouselState extends ConsumerState<RecommendedLiveCarousel> {
  final _events = LiveRecommendationEvents();

  @override
  Widget build(BuildContext context) {
    final recommendations = ref.watch(recommendedLiveCardsProvider(widget.term));
    final items = recommendations.asData?.value;
    if (items == null || items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
        ),
        SizedBox(
          height: 220.0 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            cacheExtent: 0,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final live = items[index];
              return _RecommendationCard(
                key: ValueKey(live.id),
                live: live,
                impression: () => _events.record(ref, live, 'impression'),
                open: () {
                  _events.record(ref, live, 'click');
                  context.push('/lives/${live.id}');
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RecommendationCard extends StatefulWidget {
  const _RecommendationCard({super.key, required this.live, required this.impression, required this.open});
  final LiveDto live;
  final VoidCallback impression;
  final VoidCallback open;

  @override
  State<_RecommendationCard> createState() => _RecommendationCardState();
}

class _RecommendationCardState extends State<_RecommendationCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.isCurrentOf(context) != false) widget.impression();
    });
  }

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: widget.open,
      child: SizedBox(
        width: 204,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppNetworkImage(url: widget.live.coverUrl ?? widget.live.store.bannerUrl,
              width: 204, height: 80),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.live.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(widget.live.store.storeName, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (widget.live.status == 'LIVE') _LiveAudience(widget.live),
                  if (widget.live.reason case final reason?)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                      label: Text(reason, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class StoreLiveAvatar extends StatelessWidget {
  const StoreLiveAvatar({super.key, required this.url, required this.live});

  final String? url;
  final LiveDto? live;

  @override
  Widget build(BuildContext context) {
    final image = ClipOval(
      child: AppNetworkImage(url: url, width: 64, height: 64, iconSize: 24),
    );
    final active = live;
    if (active == null) return image;
    return JotaPressable(
      semanticLabel: 'Entrar al live de ${active.store.storeName}',
      onTap: () => context.push('/lives/${active.id}'),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const _LiveAvatarRing(),
          image,
          const Positioned(bottom: 0, child: LiveBadge(label: 'EN VIVO')),
        ],
      ),
    );
  }
}

class _LiveAvatarRing extends StatefulWidget {
  const _LiveAvatarRing();

  @override
  State<_LiveAvatarRing> createState() => _LiveAvatarRingState();
}

class _LiveAvatarRingState extends State<_LiveAvatarRing>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: AppMotion.base * 5,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _pulse.stop();
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: FadeTransition(
      opacity: Tween<double>(begin: .55, end: 1).animate(_pulse),
      child: SizedBox.square(
        dimension: 64 + 2 * AppSpacing.xs,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primaryOnDark, width: 2),
          ),
        ),
      ),
    ),
  );
}

class StoreLiveSections extends ConsumerStatefulWidget {
  const StoreLiveSections({super.key, required this.sellerId});
  final String sellerId;

  @override
  ConsumerState<StoreLiveSections> createState() => _StoreLiveSectionsState();
}

class _StoreLiveSectionsState extends ConsumerState<StoreLiveSections> {
  final _upcomingKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final lives = storeLiveNowProvider(widget.sellerId);
    final upcoming = storeUpcomingLivesProvider(widget.sellerId);
    final schedules = storeLiveSchedulesProvider(widget.sellerId);
    final upcomingState = ref.watch(upcoming);
    final theme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final next = upcomingState.value
        ?.where((live) => live.scheduledAt?.isAfter(now) == true).firstOrNull
        ?.scheduledAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ref.watch(lives).when(
          loading: () => const Center(child: liveRowsSkeleton),
          error: (error, _) => ErrorState.fromError(error, onRetry: () => ref.invalidate(lives)),
          data: (items) {
            final active = items.firstOrNull;
            if (active == null) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.margin, AppSpacing.md, AppSpacing.margin, 0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No está en vivo ahora',
                      style: theme.bodySmall?.copyWith(color: AppColors.textTertiary),
                    ),
                    if (next != null)
                      TextButton(
                        onPressed: () {
                          final target = _upcomingKey.currentContext;
                          if (target != null) {
                            unawaited(Scrollable.ensureVisible(
                              target,
                              duration: AppMotion.of(context, AppMotion.base),
                              curve: AppMotion.easeOut,
                            ));
                          }
                        },
                        child: Text('Próximo live: ${formatDateTime(next.toUtc().subtract(const Duration(hours: 4)))}'),
                      ),
                  ],
                ),
              );
            }
            return Card(
              color: AppColors.primaryLight,
              margin: const EdgeInsets.all(AppSpacing.margin),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.margin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('En vivo ahora', style: theme.labelLarge?.copyWith(color: AppColors.primaryDark)),
                    const SizedBox(height: AppSpacing.xs),
                    Text(active.title, style: theme.titleMedium),
                    _LiveAudience(active),
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton(
                      onPressed: () => context.push('/lives/${active.id}'),
                      child: const Text('Entrar al live'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        upcomingState.when(
          loading: () => const Center(child: liveRowsSkeleton),
          error: (error, _) => ErrorState.fromError(error, onRetry: () => ref.invalidate(upcoming)),
          data: (items) => LiveRows(key: _upcomingKey, title: 'Próximos lives', lives: items),
        ),
        ref.watch(schedules).when(
          loading: () => const Center(child: liveRowsSkeleton),
          error: (error, _) => ErrorState.fromError(error, onRetry: () => ref.invalidate(schedules)),
          data: (items) => items.isEmpty ? const SizedBox.shrink() : Column(
            children: [
              ListTile(title: Text('Horarios', style: theme.titleMedium)),
              for (final item in items) ListTile(
                leading: const Icon(Icons.schedule_outlined),
                title: Text('${formatLiveWeekdays(item.weekdays)} · ${item.startTime}'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
String formatLiveWeekdays(List<int> days) {
  final names = [for (final day in days) if (day >= 1 && day <= 7) liveWeekdays[day - 1]];
  if (names.length <= 1) return names.join();
  return '${names.take(names.length - 1).join(', ')} y ${names.last}';
}

class FollowingStoresScreen extends ConsumerWidget {
  const FollowingStoresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Tiendas que sigo')),
    body: ref.watch(followingStoresProvider).when(
      loading: () => const Center(child: liveRowsSkeleton),
      error: (error, _) => ErrorState.fromError(error, onRetry: () => ref.invalidate(followingStoresProvider)),
      data: (items) => items.isEmpty
        ? EmptyState(title: 'Aún no sigues tiendas', message: 'Sigue tus tiendas favoritas para ver sus lives.',
            actionText: 'Explorar tiendas', onAction: () => context.go('/home'))
        : ListView(children: [
            for (final store in items) ListTile(
              leading: AppNetworkImage(url: store.bannerUrl ?? store.logoUrl, width: 56, height: 48),
              title: Text(store.storeName),
              subtitle: switch (ref.watch(followUpdatesProvider)[store.id]?.status.followersCount ?? store.followersCount) {
                null => null,
                final count => Text(followerLabel(count)),
              },
              onTap: () => context.push('/store-profile/${store.id}'),
            ),
          ]),
    ),
  );
}
