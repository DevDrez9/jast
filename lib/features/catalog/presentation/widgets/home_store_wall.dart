import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/store_discovery_provider.dart';
import '../../../../core/theme/app_spacing.dart';
import 'store_discovery_card.dart';

class HomeStoreWall extends ConsumerWidget {
  const HomeStoreWall({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(homeStoreWallProvider);
    final stores = result.asData?.value;
    if (result.isLoading || stores == null || stores.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.md),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Tiendas para ti',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/stores'),
                  child: const Text('Ver todas'),
                ),
              ],
            ),
          ),
          SizedBox(
            height: storeDiscoveryCardHeight(context),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none, // no recorta la sombra
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.margin,
              ),
              itemCount: stores.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppSpacing.gutter),
              itemBuilder: (_, index) => SizedBox(
                width: 180,
                child: StoreDiscoveryCard(store: stores[index]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
