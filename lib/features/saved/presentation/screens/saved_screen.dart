import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/favorites_provider.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/product_card.dart';
import '../../../../core/widgets/app_drawer.dart';

/// Guardados del comprador (favoritesProvider).
class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(favoriteProductsProvider);

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Mis guardados')),
      body: products.isEmpty
          ? EmptyState(
              icon: Icons.favorite_border,
              title: 'Aún no guardaste nada',
              message: 'Toca el corazón de un producto para tenerlo a mano y enterarte si baja de precio.',
              actionText: 'Explorar productos',
              onAction: () => context.go('/home'),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                AppSpacing.margin,
                AppSpacing.margin,
                AppSpacing.bottomNavClearance,
              ),
              gridDelegate: productGridDelegate(context),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return ProductCard(
                  key: ValueKey(product.id),
                  product: product,
                  heroPrefix: 'saved',
                  onTap: () => context.push('/product/${product.id}', extra: 'saved'),
                );
              },
            ),
    );
  }
}
