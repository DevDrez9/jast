import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_enums.dart';
import '../../core/network/dto/dto.dart';
import '../../core/providers/catalog_provider.dart';
import '../../core/providers/featured_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/status_labels.dart';
import '../../core/v4/v4_providers.dart';
import '../../core/v4/v4_widgets.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_badge.dart';

/// Premios de destacado (`GET /featured/credits`): «1 destacado gratis
/// cada N ventas» según el plan. Canjear → `POST /featured/credits/:id/redeem`.
class FeaturedCreditsScreen extends ConsumerWidget {
  const FeaturedCreditsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final credits = ref.watch(featuredCreditsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Destacados de premio')),
      body: V4Async<FeaturedCreditsMineDto>(
        value: credits,
        builder: (data) {
          final text = Theme.of(context).textTheme;
          if (!data.benefitActive && data.credits.isEmpty) {
            // Una tienda que ya es PRO u OFICIAL no debe ver «cámbiate de
            // plan» (prueba 30-10 con plan Tienda oficial).
            final terms = ref.watch(mySubscriptionProvider).value?.terms;
            final code = (terms?.planCode ?? '').toUpperCase();
            if (code == 'PRO' || code == 'OFICIAL' || code == 'OFFICIAL') {
              return EmptyState(
                icon: Icons.local_fire_department_outlined,
                title: 'Premio todavía no activo',
                message: 'Tu plan ${terms!.planName} incluye destacados gratis por ventas, pero aún no está activo en tu cuenta. '
                    'Si crees que es un error, escríbenos desde «Ayuda y reclamos».',
                actionText: 'Ayuda y reclamos',
                onAction: () => context.push('/support'),
              );
            }
            return EmptyState(
              icon: Icons.local_fire_department_outlined,
              title: 'Gana destacados gratis',
              message: 'Con los planes PRO y OFICIAL ganas un destacado gratis cada cierto número de ventas.',
              actionText: 'Ver planes',
              onAction: () => context.push('/subscriptions/plans'),
            );
          }
          final progress = data.progress;
          return RefreshIndicator(
            onRefresh: () async => bumpV4(ref),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.margin),
              children: [
                if (progress != null)
                  V4Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Próximo premio', style: text.titleMedium),
                        const SizedBox(height: AppSpacing.sm),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          child: LinearProgressIndicator(
                            minHeight: 10,
                            value: progress.salesTarget == 0 ? 0 : progress.salesCounted / progress.salesTarget,
                            backgroundColor: AppColors.surfaceContainerLow,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          '${progress.salesCounted} de ${progress.salesTarget} ventas concretadas. '
                          'Te faltan ${progress.remaining} para ganar ${progress.rewardDays} días de destacado gratis.',
                          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  )
                else
                  V4Notice(
                    tone: V4Tone.neutral,
                    text: 'Tu plan actual no suma ventas para premios. Los premios que ya ganaste se pueden usar igual.',
                    action: TextButton(onPressed: () => context.push('/subscriptions/plans'), child: const Text('Ver planes')),
                  ),
                V4SectionTitle('Mis premios', trailing: data.available > 0 ? StatusBadge(text: '${data.available} disponibles', type: BadgeType.success) : null),
                if (data.credits.isEmpty)
                  Text('Todavía no ganaste premios.', style: text.bodyMedium?.copyWith(color: AppColors.textTertiary))
                else
                  for (final c in data.credits) ...[
                    _CreditTile(credit: c),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CreditTile extends ConsumerWidget {
  const _CreditTile({required this.credit});
  final MyFeaturedCreditDto credit;

  Future<void> _redeem(BuildContext context, WidgetRef ref) async {
    final productId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RedeemSheet(days: credit.days),
    );
    if (productId == null || !context.mounted) return;
    String? message;
    final error = await runV4(ref, (r) async => message = (await r.redeemCredit(credit.id, productId: productId)).message);
    ref.invalidate(featuredPlacementsLoaderProvider);
    if (context.mounted) v4Snack(context, error, message);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final placement = credit.placement;
    return V4Card(
      child: Row(
        children: [
          const Icon(Icons.local_fire_department, color: AppColors.warningDark),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${credit.days} días de destacado', style: text.labelLarge),
                Text(credit.reason, style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
                if (placement != null)
                  Text(
                    '${placement.product['title'] ?? 'Producto'} · ${v4Day(placement.startsAt)} → ${v4Day(placement.endsAt)}',
                    style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
                  )
                else
                  Text('Ganado el ${v4Day(credit.createdAt)}', style: text.bodySmall?.copyWith(color: AppColors.textTertiary)),
              ],
            ),
          ),
          if (credit.status == FeaturedCreditStatus.available)
            FilledButton(onPressed: () => _redeem(context, ref), child: const Text('Usar'))
          else
            StatusBadge(text: credit.status.label, type: credit.status.badge),
        ],
      ),
    );
  }
}

class _RedeemSheet extends ConsumerStatefulWidget {
  const _RedeemSheet({required this.days});
  final int days;

  @override
  ConsumerState<_RedeemSheet> createState() => _RedeemSheetState();
}

class _RedeemSheetState extends ConsumerState<_RedeemSheet> {
  String? _productId;

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(myProductsProvider).where((p) => p.status == ProductStatus.active).toList();
    _productId ??= products.isEmpty ? null : products.first.id;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.lg, AppSpacing.margin, AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Destacar gratis ${widget.days} días', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Text('Elige el producto. Empieza hoy si hay cupo en tu departamento.', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.lg),
            if (products.isEmpty)
              const V4Notice(tone: V4Tone.warning, text: 'Necesitas al menos un producto activo para usar el premio.')
            else
              DropdownButtonFormField<String>(
                initialValue: _productId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Producto'),
                items: [for (final p in products) DropdownMenuItem(value: p.id, child: Text(p.title, overflow: TextOverflow.ellipsis))],
                onChanged: (v) => setState(() => _productId = v),
              ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              text: 'Destacar gratis',
              icon: Icons.local_fire_department_outlined,
              onPressed: _productId == null ? null : () => Navigator.of(context).pop(_productId),
            ),
          ],
        ),
      ),
    );
  }
}
