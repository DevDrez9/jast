import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../data/sales_repository.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/providers/store_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/status_badge.dart';

/// Cobros del vendedor: cuánto está en custodia, cuánto se liberó y a qué
/// cuenta, descontando la comisión del plan.
class MyPaymentsScreen extends ConsumerWidget {
  const MyPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // API: ventas (GET /orders/my-sales) y pagos recibidos (GET /payments/my-payouts).
    if (AppEnv.useApi) ref.watch(mySalesPagesProvider((deliveryType: null, pages: 5)));
    final payouts = ref.watch(myPayoutsProvider).value;
    final sales = ref
        .watch(mySalesProvider)
        .where((o) =>
            o.paymentStatus == PaymentStatus.heldInEscrow ||
            o.paymentStatus == PaymentStatus.disputed ||
            o.paymentStatus == PaymentStatus.processingPayout ||
            o.paymentStatus == PaymentStatus.releasedToSeller)
        .toList();
    // v4: comisión vigente del plan (cada orden congela la suya al comprar).
    final plan = ref.watch(storePlanProvider);
    final accounts = ref.watch(bankDetailsProvider);
    final textTheme = Theme.of(context).textTheme;

    // Lo que recibe la tienda: total − comisión congelada en la orden.
    double net(Order o) => o.netForSeller;
    final summary = ref.watch(mySalesSummaryProvider).value;
    final released = summary?.released ?? (payouts != null
        ? releasedFromPayouts(payouts)
        : sales.where((o) => o.paymentStatus == PaymentStatus.releasedToSeller).fold<double>(0, (s, o) => s + net(o)));
    final pending = summary?.held ?? sales
        .where((o) => o.paymentStatus != PaymentStatus.releasedToSeller)
        .fold<double>(0, (s, o) => s + net(o));

    return Scaffold(
      appBar: AppBar(title: const Text('Mis cobros')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Liberado a tu cuenta', style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted)),
                Text(formatBs(released), style: AppTypography.priceHero.copyWith(color: AppColors.textInverse)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'En custodia: ${formatBs(pending)}',
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.textInverseMuted),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Te pagamos 24 h después de la entrega (o antes si el comprador confirma).',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted),
                ),
                Text(
                  'Comisión plan ${plan.name}: ${plan.commission.toStringAsFixed(1).replaceAll('.', ',')}%',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.account_balance_outlined),
            title: Text(
              accounts.isEmpty ? 'Sin cuenta para recibir pagos' : accounts.first.bankName,
              style: textTheme.labelLarge,
            ),
            subtitle: Text(
              accounts.isEmpty ? 'Agrega una para poder cobrar' : accounts.first.maskedAccountNumber,
              style: AppTypography.mono,
            ),
            trailing: TextButton(
              onPressed: () => context.push('/store/bank-details'),
              child: Text(accounts.isEmpty ? 'Agregar' : 'Cambiar'),
            ),
          ),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          if (sales.isEmpty)
            const EmptyState(
              icon: Icons.payments_outlined,
              title: 'Todavía no hay cobros',
              message: 'Cuando vendas, verás aquí el dinero en custodia y el liberado.',
            )
          else
            for (final o in sales)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(formatOrderCode(o.id), style: AppTypography.mono),
                          Text(o.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.bodyMedium),
                          const SizedBox(height: 2),
                          StatusBadge(
                            text: o.paymentStatus == PaymentStatus.heldInEscrow && o.deliveryStatus == DeliveryStatus.delivered
                                ? 'Entregado: se libera en 24 h'
                                : o.paymentStatus == PaymentStatus.heldInEscrow && o.readyAt != null && o.pickedUpAt == null
                                    ? 'Listo: espera al repartidor'
                                    : o.paymentStatus == PaymentStatus.heldInEscrow && o.pickedUpAt != null
                                        ? 'En camino al comprador'
                                        : o.paymentStatus.storeLabel,
                            type: o.paymentStatus.badge,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(formatBs(net(o)), style: AppTypography.price.copyWith(fontSize: 14)),
                        Text('de ${formatBs(o.totalAmount)}', style: AppTypography.priceSm),
                      ],
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
