import '../../../../core/config/app_features.dart';
import 'checkout_screen.dart' show coordinatedDeliveryNotice;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/cart_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/animated_value_text.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';

/// Carrito agrupado por tienda. El checkout (`POST /cart/checkout
/// { addressId }`) crea una orden por producto y **un solo QR** por todo
/// (productos + envío).
class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  void _remove(BuildContext context, WidgetRef ref, CartItem item) {
    final notifier = ref.read(cartProvider.notifier);
    final index = ref.read(cartProvider).indexOf(item);
    HapticFeedback.mediumImpact();
    notifier.removeItem(item);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Producto quitado del carrito'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () => notifier.restoreItem(item, index),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartItems = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);
    final count = ref.watch(cartCountProvider);
    final textTheme = Theme.of(context).textTheme;

    final grouped = <String, List<CartItem>>{};
    for (final item in cartItems) {
      grouped.putIfAbsent(item.product.sellerId, () => []).add(item);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mi carrito')),
      body: cartItems.isEmpty
          ? EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Tu carrito está vacío',
              message: 'Agrega productos desde el catálogo y aparecerán aquí.',
              actionText: 'Explorar productos',
              onAction: () => context.go('/home'),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                AppSpacing.margin,
                AppSpacing.margin,
                AppSpacing.xl,
              ),
              children: [
                for (final entry in grouped.entries) ...[
                  _StoreGroup(
                    sellerId: entry.key,
                    items: entry.value,
                    onRemove: (item) => _remove(context, ref, item),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.shield_outlined, size: 16, color: AppColors.primaryDark),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        ref.watch(AppFeatures.deliveryEnabled) ? 'Pago protegido: un solo QR por todo y tu dinero queda en custodia hasta que el repartidor de Jast te entregue con tu PIN. El envío se calcula en el siguiente paso.' : coordinatedDeliveryNotice,
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
      bottomNavigationBar: cartItems.isEmpty
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.md, AppSpacing.margin, AppSpacing.md),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Productos ($count)',
                          style: textTheme.bodyLarge?.copyWith(color: AppColors.textTertiary),
                        ),
                        const Spacer(),
                        AnimatedValueText(
                          formatBs(total),
                          alignment: Alignment.centerRight,
                          style: AppTypography.price.copyWith(fontSize: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PrimaryButton(
                      text: 'Continuar compra',
                      showChevron: true,
                      onPressed: () => context.push('/checkout'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _StoreGroup extends ConsumerWidget {
  const _StoreGroup({required this.sellerId, required this.items, required this.onRemove});

  final String sellerId;
  final List<CartItem> items;
  final ValueChanged<CartItem> onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seller = CatalogMockData.sellerOf(sellerId);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JotaPressable(
            onTap: () => context.push('/store-profile/$sellerId'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
              child: Row(
                children: [
                  const Icon(Icons.storefront_outlined, size: 18, color: AppColors.textTertiary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(seller?.storeName ?? 'Tienda', style: textTheme.labelLarge)),
                  const Icon(Icons.chevron_right, size: 18, color: AppColors.textTertiary),
                ],
              ),
            ),
          ),
          const Divider(),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(indent: AppSpacing.lg, endIndent: AppSpacing.lg),
            Dismissible(
              key: ValueKey('cart-${items[i].key}'),
              direction: DismissDirection.endToStart,
              dismissThresholds: const {DismissDirection.endToStart: 0.35},
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: AppSpacing.xl),
                color: AppColors.errorLight,
                child: const Icon(Icons.delete_outline, color: AppColors.error),
              ),
              onDismissed: (_) => onRemove(items[i]),
              child: _CartRow(item: items[i], onRemove: () => onRemove(items[i])),
            ),
          ],
        ],
      ),
    );
  }
}

class _CartRow extends ConsumerWidget {
  const _CartRow({required this.item, required this.onRemove});
  final CartItem item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = item.product;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JotaPressable(
            onTap: () => context.push('/product/${p.id}', extra: 'cart'),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: AppNetworkImage(url: p.coverImage, width: 72, height: 72, iconSize: 24),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.labelLarge),
                if (item.size != null) ...[
                  const SizedBox(height: 2),
                  Text('Talla ${item.size}', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: AnimatedValueText(
                        formatBs(item.totalPrice),
                        style: AppTypography.price,
                      ),
                    ),
                    QuantityStepper(
                      value: item.quantity,
                      // Stock único por producto: las otras tallas del carrito también cuentan.
                      max: cartMaxFor(ref.watch(cartProvider), item),
                      onChanged: (q) => ref.read(cartProvider.notifier).updateQuantity(item, q),
                    ),
                  ],
                ),
                if (item.quantity > 1)
                  Text(
                    '${formatBs(item.unitPrice)} c/u',
                    style: AppTypography.priceSm,
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Quitar del carrito',
            onPressed: onRemove,
            icon: const Icon(Icons.close, size: 18, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}
