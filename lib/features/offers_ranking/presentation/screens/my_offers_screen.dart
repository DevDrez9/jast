import 'package:flutter/material.dart';
import '../../../../core/v4/v4_widgets.dart' show v4Snack;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/offers_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../domain/offer_model.dart';

/// Ofertas de la tienda. Crear o cancelar cambia el precio en el catálogo.
class MyOffersScreen extends ConsumerStatefulWidget {
  const MyOffersScreen({super.key});

  @override
  ConsumerState<MyOffersScreen> createState() => _MyOffersScreenState();
}

class _MyOffersScreenState extends ConsumerState<MyOffersScreen> {
  // `GET /offers/mine` se pedía solo al iniciar sesión: al entrar la primera
  // vez se veía «Sin ofertas» aunque hubiera ofertas (prueba 30-10).
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_reload);
  }

  Future<void> _reload() async {
    await Future.wait([
      ref.read(offersProvider.notifier).load(),
      // Nombre y precio de cada producto de la oferta.
      ref.read(productsProvider.notifier).loadMine().catchError((_) {}),
    ]);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final offers = ref.watch(myOffersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mis ofertas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/offers/create'),
        icon: const Icon(Icons.add),
        label: const Text('Nueva oferta'),
      ),
      body: offers.isEmpty && _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: offers.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 480,
                          child: EmptyState(
                            icon: Icons.local_offer_outlined,
                            title: 'Sin ofertas',
                            message: 'Pon un producto en oferta para destacarlo en el catálogo.',
                            actionText: 'Crear oferta',
                            onAction: () => context.push('/offers/create'),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, 120),
                      itemCount: offers.length,
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, i) => _OfferCard(offer: offers[i]),
                    ),
            ),
    );
  }
}

class _OfferCard extends ConsumerWidget {
  const _OfferCard({required this.offer});
  final Offer offer;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Cancelar la oferta?'),
        content: const Text('El producto vuelve a su precio normal de inmediato.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Mantener')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
            child: const Text('Cancelar oferta'),
          ),
        ],
      ),
    );
    if (ok == true) {
      HapticFeedback.mediumImpact();
      final error = await ref.read(offersProvider.notifier).cancel(offer.id);
      if (context.mounted) {
        v4Snack(context, error, 'Oferta cancelada');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = ref.watch(productByIdProvider(offer.productId));
    final textTheme = Theme.of(context).textTheme;
    final isActive = offer.status == OfferStatus.active;
    final (String label, BadgeType type) = switch (offer.status) {
      OfferStatus.active => ('Activa', BadgeType.success),
      OfferStatus.expired => ('Vencida', BadgeType.neutral),
      OfferStatus.soldOut => ('Agotada', BadgeType.warning),
      OfferStatus.cancelled => ('Cancelada', BadgeType.neutral),
    };
    final limit = offer.unitLimit;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Opacity(
                  opacity: isActive ? 1 : 0.5,
                  child: AppNetworkImage(url: product?.coverImage, width: 56, height: 56, iconSize: 20),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product?.title ?? 'Producto eliminado',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    // Terminada: precio normal y, aparte, el que tuvo la
                    // oferta (antes seguía el precio rebajado y el tachado).
                    if (product != null && !isActive)
                      Text(
                        '${formatBs(product.price)} · en oferta fue ${formatBs(offer.applyTo(product.price))}',
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                      ),
                    if (product != null && isActive)
                      Row(
                        children: [
                          Text(formatBs(offer.applyTo(product.price)), style: AppTypography.price.copyWith(fontSize: 14)),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            formatBs(product.price),
                            style: AppTypography.priceSm.copyWith(
                              decoration: TextDecoration.lineThrough,
                              decorationColor: AppColors.textDisabled,
                              color: AppColors.textDisabled,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              StatusBadge(text: label, type: type),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Text(offer.discountLabel, style: textTheme.labelMedium?.copyWith(color: AppColors.errorDark)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  // Cancelada: la fecha de fin es la prevista, no la de la
                  // cancelación (antes decía «Terminó el 5 nov» en el futuro).
                  isActive
                      ? 'Hasta el ${formatDate(offer.endDate)}'
                      : offer.status == OfferStatus.cancelled
                          ? 'Cancelada (iba hasta el ${formatDate(offer.endDate)})'
                          : offer.status == OfferStatus.soldOut
                              ? 'Agotada'
                              : 'Terminó el ${formatDate(offer.endDate)}',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
              ),
              Text(
                limit == null ? '${offer.soldUnits} vendidas' : '${offer.soldUnits} de $limit vendidas',
                style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
          if (limit != null) ...[
            const SizedBox(height: AppSpacing.sm),
            LinearProgressIndicator(
              value: limit == 0 ? 0 : (offer.soldUnits / limit).clamp(0.0, 1.0),
              minHeight: 4,
              color: isActive ? AppColors.primary : AppColors.textDisabled,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
          ],
          if (isActive)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _cancel(context, ref),
                style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
                child: const Text('Cancelar oferta'),
              ),
            ),
        ],
      ),
    );
  }
}
