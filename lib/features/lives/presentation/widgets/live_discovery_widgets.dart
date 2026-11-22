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
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../application/live_discovery.dart';

const liveRowsSkeleton = SkeletonPulse(child: SkeletonBox(width: 216, height: 112));
const liveWeekdays = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

class LiveDiscoveryScreen extends StatelessWidget {
  const LiveDiscoveryScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    animationDuration: Duration.zero,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Lives'),
        bottom: const TabBar(tabs: [Tab(text: 'Todos'), Tab(text: 'Seguidos')]),
      ),
      body: const TabBarView(
        physics: NeverScrollableScrollPhysics(),
        children: [_LiveSectionsView(), _LiveSectionsView(following: true)],
      ),
    ),
  );
}

class _LiveSectionsView extends ConsumerStatefulWidget {
  const _LiveSectionsView({this.following = false});
  final bool following;

  @override
  ConsumerState<_LiveSectionsView> createState() => _LiveSectionsViewState();
}

class _LiveSectionsViewState extends ConsumerState<_LiveSectionsView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final provider = liveSectionsProvider((following: widget.following, storeId: null));
    final sections = ref.watch(provider);
    return RefreshIndicator(
      onRefresh: () {
        if (!widget.following) ref.invalidate(recommendedLiveCardsProvider(''));
        return ref.refresh(provider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (!widget.following) const RecommendedLiveCarousel(title: 'Para ti', showStatus: true),
          if (widget.following) ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: const Text('Tiendas que sigo'),
            onTap: () => context.push('/account/following'),
          ),
          sections.when(
            loading: () => const Center(child: liveRowsSkeleton),
            error: (error, _) => ErrorState.fromError(error, onRetry: () => ref.invalidate(provider)),
            data: (data) => data.now.isEmpty && data.upcoming.isEmpty
              ? EmptyState(
                  title: widget.following
                      ? 'Sigue tiendas para ver sus lives aquí'
                      : 'Aún no hay lives',
                  message: widget.following ? 'Encuentra tiendas en el catálogo de Jast.'
                      : 'Vuelve más tarde para ver nuevas transmisiones.',
                  actionText: widget.following ? 'Explorar tiendas' : null,
                  onAction: widget.following ? () => context.go('/home') : null,
                )
              : Column(children: [
                  LiveRows(title: 'En vivo ahora', lives: data.now),
                  LiveRows(title: 'Próximos', lives: data.upcoming),
                ]),
          ),
        ],
      ),
    );
  }
}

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
  const RecommendedLiveCarousel({super.key, required this.title, this.term = '', this.showStatus = false});
  final bool showStatus;
  final String title;
  final String term;

  @override
  ConsumerState<RecommendedLiveCarousel> createState() => _RecommendedLiveCarouselState();
}

class _RecommendedLiveCarouselState extends ConsumerState<RecommendedLiveCarousel> {
  final _sent = <(String, String)>{};

  void _record(LiveDto live, String kind) {
    if (AppEnv.useMock || live.reason == null || !_sent.add((live.id, kind))) return;
    unawaited(ref.read(liveProgrammingApiProvider).recommendationEvent(live, kind)
      .catchError((Object _) {}));
  }

  @override
  Widget build(BuildContext context) {
    final provider = recommendedLiveCardsProvider(widget.term);
    final recommendations = ref.watch(provider);
    if (widget.showStatus) {
      if (recommendations.isLoading) return const Center(child: liveRowsSkeleton);
      if (recommendations.hasError) {
        return ErrorState.fromError(recommendations.error!, onRetry: () => ref.invalidate(provider));
      }
    }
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
          height: 192.0 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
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
                impression: () => _record(live, 'impression'),
                open: () {
                  _record(live, 'click');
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
                  if (widget.live.reason case final reason?)
                    Chip(label: Text(reason, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class StoreLiveSections extends ConsumerWidget {
  const StoreLiveSections({super.key, required this.sellerId});
  final String sellerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lives = liveSectionsProvider((following: false, storeId: sellerId));
    final schedules = storeLiveSchedulesProvider(sellerId);
    return Column(
      children: [
        ref.watch(lives).when(
          loading: () => liveRowsSkeleton,
          error: (error, _) => ErrorState.fromError(error, onRetry: () => ref.invalidate(lives)),
          data: (data) => Column(children: [
            LiveRows(title: 'En vivo ahora', lives: data.now),
            LiveRows(title: 'Próximos lives', lives: data.upcoming),
          ]),
        ),
        ref.watch(schedules).when(
          loading: () => liveRowsSkeleton,
          error: (error, _) => ErrorState.fromError(error, onRetry: () => ref.invalidate(schedules)),
          data: (items) => items.isEmpty ? const SizedBox.shrink() : Column(
            children: [
              ListTile(title: Text('Horarios', style: Theme.of(context).textTheme.titleMedium)),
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
              subtitle: Text('${store.followersCount} seguidores'),
              onTap: () => context.push('/store-profile/${store.id}'),
            ),
          ]),
    ),
  );
}
