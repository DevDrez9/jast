import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/store_discovery_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../widgets/store_discovery_card.dart';

class StoreWallScreen extends ConsumerStatefulWidget {
  const StoreWallScreen({super.key, this.filter});

  final StoreWallFilter? filter;

  @override
  ConsumerState<StoreWallScreen> createState() => _StoreWallScreenState();
}

class _StoreWallScreenState extends ConsumerState<StoreWallScreen> {
  final _scroll = ScrollController();

  void _loadNearEnd() {
    if (mounted && _scroll.hasClients && _scroll.position.extentAfter < 320) {
      unawaited(ref.read(storeWallProvider(widget.filter).notifier).loadMore());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = storeWallProvider(widget.filter);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    ref.listen(provider, (_, next) {
      if (!next.loading && next.error == null && next.nextCursor != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _loadNearEnd());
      }
    });
    final error = state.error;
    final grid = SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      crossAxisSpacing: AppSpacing.gutter,
      mainAxisSpacing: AppSpacing.gutter,
      mainAxisExtent: storeDiscoveryCardHeight(context),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tiendas'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/stores/map'),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Ver mapa'),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: controller.refresh,
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (notification) {
              if (notification.depth == 0 &&
                  notification.metrics.extentAfter < 320) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _loadNearEnd(),
                );
              }
              return false;
            },
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (widget.filter case final filter?)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.margin,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: InputChip(
                          label: Text(filter.city),
                          deleteButtonTooltipMessage: 'Quitar filtro de ciudad',
                          onDeleted: () => context.replace('/stores'),
                        ),
                      ),
                    ),
                  ),
                if (state.items.isEmpty)
                  if (state.loading)
                    SliverToBoxAdapter(
                      child: SkeletonPulse(
                        child: GridView.builder(
                          padding: const EdgeInsets.all(AppSpacing.margin),
                          physics: const NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          gridDelegate: grid,
                          itemCount: 6,
                          itemBuilder: (_, _) =>
                              const StoreDiscoveryCardSkeleton(),
                        ),
                      ),
                    )
                  else
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: error != null
                          ? ErrorState.fromError(
                              error,
                              onRetry: controller.refresh,
                            )
                          : EmptyState(
                              title: 'Sin tiendas',
                              message: widget.filter == null
                                  ? 'Todavía no hay tiendas para mostrar.'
                                  : 'No encontramos tiendas en esta ciudad.',
                              icon: Icons.storefront_outlined,
                              actionText: widget.filter == null
                                  ? 'Actualizar'
                                  : 'Ver todas las tiendas',
                              onAction: widget.filter == null
                                  ? controller.refresh
                                  : () => context.replace('/stores'),
                            ),
                    )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.all(AppSpacing.margin),
                    sliver: SliverGrid.builder(
                      gridDelegate: grid,
                      itemCount: state.items.length,
                      itemBuilder: (_, index) => StoreDiscoveryCard(
                        key: ValueKey(state.items[index].id),
                        store: state.items[index],
                      ),
                    ),
                  ),
                  if (error != null)
                    SliverToBoxAdapter(
                      child: ErrorState.fromError(
                        error,
                        onRetry: () => controller.loadMore(retry: true),
                      ),
                    )
                  else if (state.loading)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.margin),
                        child: SkeletonPulse(
                          child: SkeletonBox(height: AppSpacing.md),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
