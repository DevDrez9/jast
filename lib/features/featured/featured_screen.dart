import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_enums.dart';
import '../../core/providers/catalog_provider.dart';
import '../../core/providers/featured_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/status_labels.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_badge.dart';
import '../cart_checkout/presentation/screens/checkout_screen.dart';
import '../catalog/presentation/models/catalog_mock_data.dart';
import '../../core/config/app_env.dart';
import '../../core/v4/store_paused_widgets.dart' show StorePausedBanner;
import '../../core/v4/v4_providers.dart' show storePausedProvider;
import '../../core/v4/v4_widgets.dart' show storePausedSnackAction, v4Snack;

/// Destacados pagados de la tienda: `GET /featured/rates`,
/// `GET /featured/availability`, `POST /featured/placements` (QR directo a
/// la plataforma) y `GET /featured/placements/mine`.
class FeaturedScreen extends ConsumerWidget {
  const FeaturedScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final intentId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: AppMotion.sheetStyle,
      builder: (_) => const _NewPlacementSheet(),
    );
    if (intentId != null && context.mounted) {
      await context.push('/checkout/payment', extra: PaymentArgs(intentId: intentId));
      // Al volver del pago (pagado, cancelado o vencido) se trae el estado real.
      if (context.mounted) await ref.read(featuredPlacementsProvider.notifier).load();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(featuredPlacementsLoaderProvider); // API: GET /featured/placements/mine
    final mine = ref.watch(myPlacementsProvider);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Destacados')),
      body: mine.isEmpty
          ? EmptyState(
              icon: Icons.campaign_outlined,
              title: 'Aparece primero en la portada',
              message: 'Destaca un producto o tu tienda por días. Los destacados se muestran antes que los más vistos.',
              actionText: 'Destacar ahora',
              onAction: () => _create(context, ref),
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.margin),
              children: [
                for (final p in mine) ...[
                  Container(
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
                          children: [
                            Icon(p.target == FeaturedTarget.product ? Icons.inventory_2_outlined : Icons.storefront_outlined, size: 20),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                p.target == FeaturedTarget.product
                                    ? (ref.watch(productByIdProvider(p.productId ?? ''))?.title ?? 'Producto')
                                    : 'Mi tienda',
                                style: textTheme.labelLarge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            StatusBadge(text: p.effectiveStatus.label, type: p.effectiveStatus.badge),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${p.days} días · del ${formatDate(p.startsAt)} al ${formatDate(p.endsAt)} · ${formatBs(p.amount)}',
                          style: textTheme.bodySmall,
                        ),
                        if (p.endingSoon)
                          Text('Termina en menos de 24 h', style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark)),
                        if (p.refundedAmount > 0)
                          Text('Reembolsado: ${formatBs(p.refundedAmount)}', style: textTheme.bodySmall?.copyWith(color: AppColors.primaryDark)),
                        if (p.status == PlacementStatus.awaitingPayment)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: () async {
                                await context.push('/checkout/payment', extra: PaymentArgs(intentId: p.paymentIntentId));
                                await ref.read(featuredPlacementsProvider.notifier).load();
                              },
                              child: const Text('Pagar QR'),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
      bottomNavigationBar: mine.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(AppSpacing.margin),
              child: PrimaryButton(text: 'Destacar', icon: Icons.campaign_outlined, onPressed: () => _create(context, ref)),
            ),
    );
  }
}

class _NewPlacementSheet extends ConsumerStatefulWidget {
  const _NewPlacementSheet();

  @override
  ConsumerState<_NewPlacementSheet> createState() => _NewPlacementSheetState();
}

class _NewPlacementSheetState extends ConsumerState<_NewPlacementSheet> {
  FeaturedTarget _target = FeaturedTarget.product;
  String? _productId;
  int _days = 7;
  int _startOffset = 0;
  String? _error;

  @override
  Widget build(BuildContext context) {
    if (ref.watch(storePausedProvider)) {
      return const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.margin),
          child: StorePausedBanner(),
        ),
      );
    }
    final textTheme = Theme.of(context).textTheme;
    final notifier = ref.read(featuredPlacementsProvider.notifier);
    ref.watch(featuredRatesProvider);
    ref.watch(featuredPlacementsProvider);
    // API: GET /featured/availability (precio, días y cupos reales).
    final today = DateTime.now();
    // Solo la fecha: la clave del provider tiene que ser estable.
    final start = _startOffset == 0 ? null : DateTime(today.year, today.month, today.day + _startOffset);
    final availability = AppEnv.useApi
        ? (ref.watch(featuredAvailabilityProvider((target: _target, days: _days, from: start))).value ??
            const FeaturedAvailability(rate: null, used: 0, total: null))
        : notifier.availability(_target);
    final rate = availability.rate;
    final products = ref.watch(myProductsProvider).where((p) => p.status == ProductStatus.active).toList();
    _productId ??= products.isEmpty ? null : products.first.id;
    final days = rate == null ? _days : _days.clamp(rate.minDays, rate.maxDays);
    final total = (rate?.pricePerDay ?? 0) * days;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Nuevo destacado', style: textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.lg),
              SegmentedButton<FeaturedTarget>(
                segments: const [
                  ButtonSegment(value: FeaturedTarget.product, label: Text('Un producto'), icon: Icon(Icons.inventory_2_outlined)),
                  ButtonSegment(value: FeaturedTarget.store, label: Text('Mi tienda'), icon: Icon(Icons.storefront_outlined)),
                ],
                selected: {_target},
                onSelectionChanged: (s) => setState(() => _target = s.first),
              ),
              const SizedBox(height: AppSpacing.md),
              if (_target == FeaturedTarget.product)
                DropdownButtonFormField<String>(
                  initialValue: _productId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Producto'),
                  items: [
                    for (final p in products) DropdownMenuItem(value: p.id, child: Text(p.title, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setState(() => _productId = v),
                ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Text('Días', style: textTheme.labelLarge),
                  const Spacer(),
                  IconButton(
                    onPressed: rate != null && days > rate.minDays ? () => setState(() => _days = days - 1) : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$days', style: AppTypography.price),
                  IconButton(
                    onPressed: rate != null && days < rate.maxDays ? () => setState(() => _days = days + 1) : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final (offset, label) in [(0, 'Empieza hoy'), (1, 'Mañana'), (7, 'En una semana')])
                    ChoiceChip(label: Text(label), selected: _startOffset == offset, onSelected: (_) => setState(() => _startOffset = offset)),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                rate == null
                    ? 'No hay tarifa de destacados para tu departamento.'
                    : '${formatBs(rate.pricePerDay)} por día · ${availability.label}',
                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Text('Total', style: textTheme.labelLarge),
                  const Spacer(),
                  Text(formatBs(total), style: AppTypography.price.copyWith(fontSize: 20)),
                ],
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(_error!, style: textTheme.bodySmall?.copyWith(color: AppColors.errorDark)),
                ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                text: 'Generar QR de pago',
                icon: Icons.qr_code_2,
                onPressed: rate == null
                    ? null
                    : () async {
                        final start = DateTime.now().add(Duration(days: _startOffset));
                        final (intent, error) = await notifier.create(
                          target: _target,
                          productId: _target == FeaturedTarget.product ? _productId : null,
                          days: days,
                          startsAt: _startOffset == 0 ? null : DateTime(start.year, start.month, start.day),
                        );
                        if (!mounted) return;
                        if (intent == null) {
                          HapticFeedback.mediumImpact();
                          if (storePausedSnackAction(context, error) != null) {
                            v4Snack(context, error);
                          } else {
                            setState(() => _error = error);
                          }
                          return;
                        }
                        Navigator.of(context).pop(intent.id);
                      },
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Tienda: ${CatalogMockData.sellerOf(CatalogMockData.currentSellerId)?.storeName ?? ''}. El pago va directo a Jast (sin custodia).',
                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
