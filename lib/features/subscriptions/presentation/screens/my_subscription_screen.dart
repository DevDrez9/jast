import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/mock/v4/mock_v4.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/providers/admin_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../cart_checkout/presentation/screens/checkout_screen.dart' show PaymentArgs;
import 'choose_subscription_option.dart';

/// Mi plan (`GET /stores/me/subscription`): lo que rige hoy, la suscripción
/// vigente, el pago pendiente y el cambio programado.
/// - Renovar → `POST /stores/me/subscription/renew` (QR).
/// - Renovación automática / cancelar al fin del período →
///   `PATCH /stores/me/subscription`.
/// - Descartar el QR pendiente → `DELETE /stores/me/subscription/pending`.
class MySubscriptionScreen extends ConsumerWidget {
  const MySubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(mySubscriptionProvider);
    final testTools = AppEnv.useMock && ref.watch(testToolsEnabledProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mi plan')),
      body: V4Async<MySubscriptionDto>(
        value: mine,
        builder: (sub) => RefreshIndicator(
          onRefresh: () async => bumpV4(ref),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.margin),
            children: [
              if (sub.terms.canSell)
                _Terms(sub: sub)
              else ...[
                const _PausedStore(),
                if (sub.pending == null) const _MonthlyOffer(),
              ],
              if (sub.pending != null) ...[
                const SizedBox(height: AppSpacing.md),
                _Pending(pending: sub.pending!),
              ],
              if (sub.current != null) ...[
                const V4SectionTitle('Suscripción'),
                _Current(current: sub.current!),
              ],
              const V4SectionTitle('Beneficios'),
              V4Card(
                child: sub.benefits.isEmpty
                    ? Text('Tu plan no incluye beneficios extra.', style: Theme.of(context).textTheme.bodyMedium)
                    : Column(
                        children: [
                          for (final b in sub.benefits)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              leading: Icon(b.comingSoon ? Icons.schedule : Icons.check_circle_outline,
                                  color: b.comingSoon ? AppColors.textTertiary : AppColors.successDark),
                              title: Text(b.label),
                              trailing: b.comingSoon
                                  ? const StatusBadge(text: 'Pronto')
                                  : switch (b.code) {
                                      PlanBenefitCode.earningsReport => TextButton(onPressed: () => context.push('/store/earnings'), child: const Text('Ver')),
                                      PlanBenefitCode.featuredEverySales =>
                                        TextButton(onPressed: () => context.push('/store/featured-credits'), child: const Text('Ver')),
                                      _ => null,
                                    },
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SecondaryButton(text: 'Comparar planes', icon: Icons.compare_arrows, onPressed: () => context.push('/subscriptions/plans')),
              if (testTools) ...[
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.sm,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.science_outlined, size: 18),
                      label: const Text('Simular vencimiento'),
                      onPressed: () {
                        final msg = ref.read(mockV4Provider).simulateSubscriptionExpiry();
                        bumpV4(ref);
                        v4Snack(context, null, msg);
                      },
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.notifications_active_outlined, size: 18),
                      label: const Text('Simular aviso de renovación'),
                      onPressed: () {
                        ref.read(mockV4Provider).simulateRenewalNotice();
                        bumpV4(ref);
                        v4Snack(context, null, 'Enviamos el aviso de renovación');
                      },
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _PausedStore extends StatelessWidget {
  const _PausedStore();

  @override
  Widget build(BuildContext context) => V4Card(
        color: AppColors.warningLight,
        borderColor: AppColors.warning,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tu tienda está pausada', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Sin un plan activo tus productos no se pueden comprar y no puedes hacer lives. '
              'Activa tu plan para volver a vender.',
            ),
          ],
        ),
      );
}

class _MonthlyOffer extends ConsumerStatefulWidget {
  const _MonthlyOffer();

  @override
  ConsumerState<_MonthlyOffer> createState() => _MonthlyOfferState();
}

class _MonthlyOfferState extends ConsumerState<_MonthlyOffer> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final plans = ref.watch(plansProvider);
    if (plans.hasError) return const SizedBox.shrink();
    final list = plans.value;
    if (list == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    ({PlanWithBenefitsDto plan, PlanOptionEntity option})? cheapest;
    for (final plan in list.where((plan) => plan.isActive && plan.isPublic)) {
      for (final option in plan.options.where(
        (option) => option.isActive && option.billingPeriod == BillingPeriod.monthly && option.price > 0,
      )) {
        if (cheapest == null || option.price < cheapest.option.price) {
          cheapest = (plan: plan, option: option);
        }
      }
    }
    if (cheapest == null) return const SizedBox.shrink();

    final (:plan, :option) = cheapest;
    final amount = '${formatBs(option.price).replaceFirst('Bs ', '')} Bs';
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: V4Card(
        color: AppColors.primaryLight,
        borderColor: AppColors.primary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(plan.name, style: text.titleMedium),
            Text('$amount${option.billingPeriod.suffix}', style: text.headlineSmall),
            Text(
              option.commissionPercentage == 0
                  ? 'Sin comisión por venta'
                  : 'Comisión por venta: ${v4Percent(option.commissionPercentage)}',
            ),
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              text: 'Pagar $amount con QR',
              icon: Icons.qr_code_2,
              isLoading: _busy,
              onPressed: () => chooseSubscriptionOption(
                context,
                ref,
                planName: plan.name,
                option: option,
                onBusyChanged: (busy) => setState(() => _busy = busy),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Terms extends StatelessWidget {
  const _Terms({required this.sub});
  final MySubscriptionDto sub;

  @override
  Widget build(BuildContext context) {
    final t = sub.terms;
    return V4Card(
      color: AppColors.primaryLight,
      borderColor: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(t.planName, style: Theme.of(context).textTheme.headlineSmall)),
              if (t.subscriptionStatus != null) StatusBadge(text: t.subscriptionStatus!.label, type: t.subscriptionStatus!.badge),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          V4Row('Comisión por venta', v4Percent(t.commissionPercentage), strong: true),
          V4Row('Ventas por período', t.salesLimitPerPeriod == null ? 'Ilimitadas' : '${t.salesLimitPerPeriod}'),
          V4Row('Productos activos', t.activeProductsLimit == null ? 'Ilimitados' : '${t.activeProductsLimit}'),
          V4Row('Cobro', t.billingPeriod.label),
        ],
      ),
    );
  }
}

class _Pending extends ConsumerWidget {
  const _Pending({required this.pending});
  final PendingSubscriptionDto pending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payment = pending.payment;
    return V4Notice(
      tone: V4Tone.warning,
      icon: Icons.qr_code_2,
      text: payment == null
          ? 'Tu cambio a ${pending.plan.name} espera el pago.'
          : 'Falta pagar ${formatBs(payment.amount)} para activar ${pending.plan.name} (${pending.billingPeriod.label}).',
      action: Wrap(
        spacing: AppSpacing.sm,
        children: [
          if (payment != null)
            TextButton(
              onPressed: () => context.push('/checkout/payment', extra: PaymentArgs(intentId: payment.paymentIntentId)),
              child: const Text('Pagar ahora'),
            ),
          TextButton(
            onPressed: () async {
              final error = await runV4(ref, (r) => r.cancelPendingSubscription());
              if (context.mounted) v4Snack(context, error, 'Descartamos el QR pendiente');
            },
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
  }
}

class _Current extends ConsumerStatefulWidget {
  const _Current({required this.current});
  final CurrentSubscriptionDto current;

  @override
  ConsumerState<_Current> createState() => _CurrentState();
}

class _CurrentState extends ConsumerState<_Current> {
  bool _busy = false;

  Future<void> _patch({bool? autoRenew, bool? cancelAtPeriodEnd}) async {
    setState(() => _busy = true);
    final error = await runV4(ref, (r) => r.updateMySubscription(autoRenew: autoRenew, cancelAtPeriodEnd: cancelAtPeriodEnd));
    if (!mounted) return;
    setState(() => _busy = false);
    v4Snack(context, error);
  }

  Future<void> _renew() async {
    setState(() => _busy = true);
    RenewSubscriptionResponseDto? result;
    final error = await runV4(ref, (r) async => result = await r.renewSubscription());
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null || result == null) return v4Snack(context, error);
    context.push('/checkout/payment', extra: PaymentArgs(intentId: result!.payment.paymentIntentId));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.current;
    final paid = c.billingPeriod != BillingPeriod.none;
    final renewal = c.renewalPayment;
    final text = Theme.of(context).textTheme;
    return V4Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('${c.plan.name} · ${c.billingPeriod.label}', style: text.titleMedium)),
              StatusBadge(text: c.status.label, type: c.status.badge),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (paid) V4Row('Precio', '${formatBs(c.priceSnapshot)}${c.billingPeriod.suffix}'),
          V4Row('Comisión', v4Percent(c.commissionSnapshot)),
          if (c.currentPeriodStart != null) V4Row('Desde', v4Day(c.currentPeriodStart)),
          if (c.currentPeriodEnd != null) V4Row('Hasta', v4Day(c.currentPeriodEnd), strong: true),
          if (c.graceEndsAt != null) V4Row('Gracia hasta', v4Day(c.graceEndsAt)),
          if (c.note != null && c.note!.isNotEmpty) V4Row('Nota', c.note!),
          if (c.status == SellerSubscriptionStatus.grace) ...[
            const SizedBox(height: AppSpacing.sm),
            const V4Notice(
              tone: V4Tone.warning,
              icon: Icons.hourglass_bottom,
              text: 'Tu período terminó. Renueva antes de que termine la gracia para no bajar al plan de respaldo.',
            ),
          ],
          if (c.scheduledPlanOption != null) ...[
            const SizedBox(height: AppSpacing.sm),
            V4Notice(
              icon: Icons.event_repeat,
              text: 'Al terminar el período pasarás a ${c.scheduledPlanOption!.plan.name} (${c.scheduledPlanOption!.billingPeriod.label}, '
                  'comisión ${v4Percent(c.scheduledPlanOption!.commissionPercentage)}).',
            ),
          ],
          if (paid) ...[
            const Divider(height: AppSpacing.xl),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Renovación automática'),
              subtitle: const Text('Te avisamos 7 días y 1 día antes con el QR de renovación.'),
              value: c.autoRenew,
              onChanged: _busy ? null : (v) => _patch(autoRenew: v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Cancelar al terminar el período'),
              subtitle: const Text('Sigues con tu plan hasta la fecha de fin y luego pasas al plan de respaldo.'),
              value: c.cancelAtPeriodEnd,
              onChanged: _busy ? null : (v) => _patch(cancelAtPeriodEnd: v),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (renewal != null)
              PrimaryButton(
                text: 'Pagar renovación (${formatBs(renewal.amount)})',
                icon: Icons.qr_code_2,
                onPressed: () => context.push('/checkout/payment', extra: PaymentArgs(intentId: renewal.paymentIntentId)),
              )
            else
              PrimaryButton(text: 'Renovar ahora', icon: Icons.autorenew, isLoading: _busy, onPressed: _renew),
          ],
        ],
      ),
    );
  }
}
