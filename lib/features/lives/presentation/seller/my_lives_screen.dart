import '../../../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../application/lives_providers.dart';
import '../../application/live_programming.dart';
import '../../application/live_discovery.dart';
import 'live_schedule_screen.dart';
import 'seller_live_access.dart';
import 'seller_live_widgets.dart';

class MyLivesScreen extends ConsumerWidget {
  const MyLivesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lives = ref.watch(myLivesProvider);
    return DefaultTabController(
      length: 3,
      animationDuration: Duration.zero,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis lives'),
          actions: [
            IconButton(
              tooltip: 'Mis horarios',
              icon: const Icon(Icons.event_repeat_outlined),
              onPressed: () => context.push('/store/lives/schedules'),
            ),
            if (AppFeatures.liveGiftsEnabled)
            IconButton(
              tooltip: 'Ganancias de regalos',
              icon: const Icon(Icons.payments_outlined),
              onPressed: () => context.push('/store/lives/earnings'),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              const TabBar(
                tabs: [
                  Tab(text: 'En vivo'),
                  Tab(text: 'Próximos'),
                  Tab(text: 'Terminados'),
                ],
              ),
              Expanded(
                child: lives.when(
                  loading: () => const SellerLiveSkeleton(),
                  error: (error, _) => ErrorState.fromError(
                    error,
                    onRetry: () => ref.invalidate(myLivesProvider),
                  ),
                  data: (items) => TabBarView(
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _LiveList(
                        items.where((live) => live.status == 'LIVE').toList(),
                        'No tienes lives en vivo',
                      ),
                      _LiveList(
                        items.where((live) => live.status == 'SCHEDULED').toList(),
                        'No tienes lives programados',
                      ),
                      _LiveList(
                        items
                            .where(
                              (live) =>
                                  live.status == 'ENDED' ||
                                  live.status == 'CANCELLED',
                            )
                            .toList(),
                        'No tienes lives terminados',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveList extends ConsumerWidget {
  const _LiveList(this.items, this.empty);
  final List<LiveDto> items;
  final String empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return SellerLiveGate(child: EmptyState(
        icon: Icons.live_tv_outlined,
        title: empty,
        message: 'Cuando inicies un live, aparecerá aquí.',
        actionText: 'Iniciar live',
        onAction: () => context.push('/store/lives/new'),
      ));
    }
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(liveEarningsProvider);
        for (final live in items) {
          if (live.status != 'LIVE') {
            ref.invalidate(liveDetailProvider(live.id));
          }
        }
        ref.invalidate(myLivesProvider);
        await ref.read(myLivesProvider.future);
      },
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin,
          AppSpacing.sm,
          AppSpacing.margin,
          AppSpacing.margin,
        ),
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (_, i) => _LiveRow(items[i]),
      ),
    );
  }
}

class _ScheduledSellerRow extends ConsumerStatefulWidget {
  const _ScheduledSellerRow({super.key, required this.live});
  final LiveDto live;

  @override
  ConsumerState<_ScheduledSellerRow> createState() => _ScheduledSellerRowState();
}

class _ScheduledSellerRowState extends ConsumerState<_ScheduledSellerRow> {
  bool _busy = false;

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar este live'),
        content: Text(widget.live.title),
        actions: [
          TextButton(onPressed: () => context.pop(false), child: const Text('Volver')),
          FilledButton(onPressed: () => context.pop(true), child: const Text('Cancelar live')),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    setState(() => _busy = true);
    final live = widget.live;
    try {
      await ref.read(cancelScheduledLiveProvider)(live.id);
      if (!mounted) return;
      ref.invalidate(myLivesProvider);
      ref.invalidate(liveDetailProvider(live.id));
      ref.invalidate(storeUpcomingLivesProvider);
    } catch (error) {
      if (mounted) showSellerLiveError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = widget.live;
    final requirement = ref.watch(sellerLiveEligibilityProvider).asData?.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          title: Text(live.title),
          subtitle: live.scheduledAt == null ? null : Text('${formatDateTime(live.scheduledAt!.toUtc().subtract(const Duration(hours: 4)))} · Bolivia'),
        ),
        Wrap(
          children: [
            if (requirement != null && !requirement.blocked)
              TextButton(
                onPressed: _busy ? null : () => context.push('/store/lives/${live.id}/prepare'),
                child: const Text('Preparar live'),
              ),
            TextButton(onPressed: _busy ? null : _cancel, child: const Text('Cancelar este')),
          ],
        ),
      ],
    );
  }
}

class _LiveRow extends ConsumerWidget {
  const _LiveRow(this.live);
  final LiveDto live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (live.status == 'SCHEDULED') return _ScheduledSellerRow(key: ValueKey(live.id), live: live);
    final details = live is LiveDetailDto
        ? null
        : ref.watch(liveDetailProvider(live.id));
    final detail = live is LiveDetailDto
        ? live as LiveDetailDto
        : details?.value;
    final route = '/store/lives/${live.id}';
    final date = live.endedAt ?? live.startedAt;
    final status = switch (live.status) {
      'LIVE' => 'En vivo',
      'CANCELLED' => 'Cancelado',
      _ => 'Terminado',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: AppNetworkImage(
                  url: live.coverUrl,
                  width: 72,
                  height: 64,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      live.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      date == null
                          ? '$status · Sin fecha'
                          : '$status · ${formatDateTime(date.toLocal())}',
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (detail != null)
            Text(
              '${detail.peakViewers} pico · ${live.likesCount} me gusta'
              '${AppFeatures.liveGiftsEnabled ? ' · ${detail.giftsCoins ?? 0} monedas en regalos' : ''}',
            )
          else if (details?.isLoading == true)
            const SkeletonBox(width: 180, height: 12)
          else
            TextButton(
              onPressed: () => ref.invalidate(liveDetailProvider(live.id)),
              child: const Text('Reintentar métricas'),
            ),
          Wrap(
            spacing: AppSpacing.xs,
            children: switch (live.status) {
              'LIVE' => [
                FilledButton.tonal(
                  onPressed: () =>
                      context.push(sellerLiveResumePath(ref, live)),
                  child: const Text('Volver a la transmisión'),
                ),
              ],
              _ => [
                TextButton(
                  onPressed: () => context.push('$route/summary'),
                  child: const Text('Resumen'),
                ),
              ],
            },
          ),
        ],
      ),
    );
  }
}
