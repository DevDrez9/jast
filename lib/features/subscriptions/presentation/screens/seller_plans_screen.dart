import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../cart_checkout/presentation/screens/checkout_screen.dart' show PaymentArgs;

/// Comparador de planes v4 (`GET /plans` + `GET /stores/me/subscription`).
/// Cada plan trae sus opciones (solo comisión, mensual, anual) con precio
/// y comisión propios, y sus beneficios. Elegir una opción:
/// - paga → `POST /stores/me/subscription` devuelve un QR (`payment`) que se
///   paga en la misma pantalla de pago del checkout;
/// - solo comisión → cambio inmediato;
/// - bajar de plan → se programa para el fin del período.
class SellerPlansScreen extends ConsumerWidget {
  const SellerPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(plansProvider);
    final mine = ref.watch(mySubscriptionProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Planes para vendedores'),
        actions: [
          TextButton(onPressed: () => context.push('/subscriptions/mine'), child: const Text('Mi plan')),
        ],
      ),
      body: V4Async<List<PlanWithBenefitsDto>>(
        value: plans,
        builder: (list) {
          final sub = mine.value;
          final sorted = [...list]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          return RefreshIndicator(
            onRefresh: () async => bumpV4(ref),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.margin),
              children: [
                if (sub != null) _CurrentTerms(sub: sub),
                if (sub?.pending?.payment != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  V4Notice(
                    tone: V4Tone.warning,
                    icon: Icons.qr_code_2,
                    text: 'Tienes un QR pendiente para ${sub!.pending!.plan.name} (${formatBs(sub.pending!.payment!.amount)}). '
                        'El plan se activa cuando se confirme el pago.',
                    action: Wrap(spacing: AppSpacing.sm, children: [
                      TextButton(
                        onPressed: () => context.push('/checkout/payment', extra: PaymentArgs(intentId: sub.pending!.payment!.paymentIntentId)),
                        child: const Text('Pagar ahora'),
                      ),
                      TextButton(
                        onPressed: () async {
                          final error = await runV4(ref, (r) => r.cancelPendingSubscription());
                          if (context.mounted) v4Snack(context, error, 'Descartamos el QR pendiente');
                        },
                        child: const Text('Descartar'),
                      ),
                    ]),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                for (final p in sorted) ...[
                  _PlanCard(plan: p, sub: sub),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text(
                  'La comisión se descuenta de cada venta cuando se libera el pago. Los precios son en bolivianos. '
                  'Si bajas de plan, el cambio se aplica al terminar el período que ya pagaste.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textTertiary, height: 1.5),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Resumen de lo que rige hoy para la tienda (`terms`).
class _CurrentTerms extends StatelessWidget {
  const _CurrentTerms({required this.sub});
  final MySubscriptionDto sub;

  @override
  Widget build(BuildContext context) {
    final t = sub.terms;
    final text = Theme.of(context).textTheme;
    return V4Card(
      color: AppColors.primaryLight,
      borderColor: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium_outlined, color: AppColors.primaryDark),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text('Tu plan: ${t.planName}', style: text.titleMedium)),
              if (t.subscriptionStatus != null) StatusBadge(text: t.subscriptionStatus!.label, type: t.subscriptionStatus!.badge),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          V4Row('Comisión por venta', v4Percent(t.commissionPercentage), strong: true),
          V4Row('Ventas por período', t.salesLimitPerPeriod == null ? 'Ilimitadas' : '${t.salesLimitPerPeriod}'),
          V4Row('Productos activos', t.activeProductsLimit == null ? 'Ilimitados' : '${t.activeProductsLimit}'),
          V4Row('Cobro', t.billingPeriod.label),
          if (sub.current?.currentPeriodEnd != null) V4Row('Vence', v4Day(sub.current!.currentPeriodEnd)),
          if (sub.current?.scheduledPlanOption != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                'Cambio programado: ${sub.current!.scheduledPlanOption!.plan.name} (${sub.current!.scheduledPlanOption!.billingPeriod.label}) '
                'al terminar el período.',
                style: text.bodySmall?.copyWith(color: AppColors.primaryDark),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlanCard extends ConsumerStatefulWidget {
  const _PlanCard({required this.plan, required this.sub});
  final PlanWithBenefitsDto plan;
  final MySubscriptionDto? sub;

  @override
  ConsumerState<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends ConsumerState<_PlanCard> {
  String? _optionId;
  bool _busy = false;

  List<PlanOptionEntity> get _options {
    final list = widget.plan.options.where((o) => o.isActive).toList();
    list.sort((a, b) => a.billingPeriod.index.compareTo(b.billingPeriod.index));
    return list;
  }

  Future<void> _choose(PlanOptionEntity option) async {
    final plan = widget.plan;
    final price = option.billingPeriod == BillingPeriod.none ? 'sin costo fijo' : '${formatBs(option.price)}${option.billingPeriod.suffix}';
    final ok = await v4Confirm(
      context,
      title: 'Cambiar a ${plan.name}',
      message: '${option.billingPeriod.label}: $price, comisión ${v4Percent(option.commissionPercentage)} por venta.'
          '${option.billingPeriod == BillingPeriod.none ? '' : '\n\nTe mostramos un QR para pagar; el plan se activa cuando se confirme el pago.'}',
      confirm: option.billingPeriod == BillingPeriod.none ? 'Cambiar' : 'Ir a pagar',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    SubscribeResponseDto? result;
    final error = await runV4(ref, (r) async => result = await r.subscribe(option.id));
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) return v4Snack(context, error);
    final payment = result?.payment;
    if (payment != null) {
      context.push('/checkout/payment', extra: PaymentArgs(intentId: payment.paymentIntentId));
    } else {
      v4Snack(context, null, result?.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final terms = widget.sub?.terms;
    final isCurrent = terms?.planId == plan.id;
    final currentOptionId = widget.sub?.current?.planOptionId;
    final options = _options;
    final selected = options.where((o) => o.id == (_optionId ?? (isCurrent ? currentOptionId : null))).firstOrNull ??
        (options.isEmpty ? null : options.last);
    final text = Theme.of(context).textTheme;

    return V4Card(
      borderColor: isCurrent ? AppColors.primary : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(plan.name, style: text.headlineSmall)),
              if (isCurrent) const StatusBadge(text: 'Tu plan', type: BadgeType.info),
              if (!isCurrent && options.isNotEmpty && options.every((o) => o.billingPeriod == BillingPeriod.none)) const StatusBadge(text: 'Sin costo fijo'),
            ],
          ),
          if ((plan.description ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(plan.description!, style: text.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ],
          const SizedBox(height: AppSpacing.md),
          _Feature(Icons.sell_outlined, plan.salesLimitPerPeriod == null ? 'Ventas ilimitadas' : '${plan.salesLimitPerPeriod} ventas por período'),
          _Feature(Icons.inventory_2_outlined,
              plan.activeProductsLimit == null ? 'Productos activos ilimitados' : 'Hasta ${plan.activeProductsLimit} productos activos'),
          for (final b in plan.benefits) _Feature(_benefitIcon(b.code), b.label, soon: b.comingSoon),
          if (options.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final o in options)
                  ChoiceChip(
                    label: Text(o.billingPeriod.label),
                    selected: o.id == selected?.id,
                    onSelected: (_) => setState(() => _optionId = o.id),
                  ),
              ],
            ),
          ],
          if (selected != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  selected.billingPeriod == BillingPeriod.none ? 'Bs 0' : formatBs(selected.price),
                  style: AppTypography.price.copyWith(color: AppColors.textPrimary),
                ),
                Text(selected.billingPeriod.suffix, style: text.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                const Spacer(),
                Text('Comisión ${v4Percent(selected.commissionPercentage)}', style: text.labelLarge?.copyWith(color: AppColors.primaryDark)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              text: selected.id == currentOptionId || (isCurrent && selected.billingPeriod == BillingPeriod.none && currentOptionId == null)
                  ? 'Es tu opción actual'
                  : selected.billingPeriod == BillingPeriod.none
                      ? 'Cambiar a ${plan.name}'
                      : 'Elegir ${selected.billingPeriod.label.toLowerCase()}',
              isLoading: _busy,
              onPressed: selected.id == currentOptionId || (isCurrent && selected.billingPeriod == BillingPeriod.none && currentOptionId == null)
                  ? null
                  : () => _choose(selected),
            ),
          ],
        ],
      ),
    );
  }

  static IconData _benefitIcon(PlanBenefitCode code) => switch (code) {
        PlanBenefitCode.earningsReport => Icons.insights_outlined,
        PlanBenefitCode.featuredEverySales => Icons.local_fire_department_outlined,
        PlanBenefitCode.livesWithoutVerification => Icons.videocam_outlined,
      };
}

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.text, {this.soon = false});
  final IconData icon;
  final String text;
  final bool soon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Icon(icon, size: 18, color: soon ? AppColors.textTertiary : AppColors.successDark),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: soon ? AppColors.textTertiary : null)),
            ),
            if (soon) const StatusBadge(text: 'Pronto'),
          ],
        ),
      );
}
