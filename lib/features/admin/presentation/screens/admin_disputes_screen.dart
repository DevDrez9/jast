import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/providers/support_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';

/// Disputas abiertas (pedidos con pago en disputa). Resolver cambia el pedido:
/// reembolso al comprador o liberación al vendedor.
class AdminDisputesScreen extends ConsumerWidget {
  const AdminDisputesScreen({super.key});

  Future<void> _resolve(BuildContext context, WidgetRef ref, Order order, bool favorBuyer) async {
    final shipment = ref.read(shipmentByIdProvider(order.shipmentId));
    final canRefundFee = favorBuyer &&
        shipment != null &&
        shipment.status != DeliveryStatus.delivered &&
        !shipment.deliveryFeeRefunded;
    var refundFee = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(favorBuyer ? '¿Reembolsar al comprador?' : '¿Pagar a la tienda?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                favorBuyer
                    ? 'Se devolverán ${formatBs(order.totalAmount + (refundFee ? shipment?.totalFee ?? 0 : 0))} a ${order.buyerName} contra su QR.'
                    : 'Se pagará ${formatBs(order.netForSeller)} a ${order.sellerName} (total menos comisión).',
              ),
              if (canRefundFee)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: refundFee,
                  onChanged: (v) => setLocal(() => refundFee = v ?? false),
                  title: Text('Devolver también el envío (${formatBs(shipment.totalFee)})'),
                  subtitle: const Text('Una vez por envío y solo si no se entregó'),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
            TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Confirmar')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    HapticFeedback.mediumImpact();
    // PATCH /admin/orders/:orderId/resolve-dispute { action, refundDeliveryFee }
    // (reembolso parcial: desde el ticket en Soporte).
    final error = await ref.read(supportTicketsProvider.notifier).resolveByOrder(
          order.id,
          favorBuyer ? ResolutionAction.refundBuyer : ResolutionAction.releaseToSeller,
          favorBuyer
              ? 'Revisamos tu caso y aprobamos el reembolso total${refundFee ? ' con el costo de envío' : ''}.'
              : 'Revisamos tu caso y el pago se liberó a la tienda.',
          refundDeliveryFee: refundFee,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Disputa ${formatOrderCode(order.id)} resuelta')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(disputesLoaderProvider); // API: tickets ORDER + detalle de admin
    final disputes = ref.watch(disputedOrdersProvider);
    final reasons = ref.watch(openOrderDisputeReasonsProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Disputas')),
      body: disputes.isEmpty
          ? const EmptyState(
              icon: Icons.gavel_outlined,
              title: 'Sin disputas abiertas',
              message: 'Cuando un comprador reporte un problema con su pedido aparecerá aquí.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.margin),
              itemCount: disputes.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, i) {
                final o = disputes[i];
                return Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(formatOrderCode(o.id), style: AppTypography.mono),
                          const Spacer(),
                          Text(formatBs(o.totalAmount), style: AppTypography.price.copyWith(fontSize: 15)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(o.title, style: textTheme.labelLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Comprador: ${o.buyerName}  ·  Tienda: ${o.sellerName}',
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.errorLight,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Text(
                          o.disputeReason ?? reasons[o.id] ?? 'Sin motivo detallado',
                          style: textTheme.bodyMedium?.copyWith(color: AppColors.errorDark),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _resolve(context, ref, o, false),
                              child: const Text('Pagar a la tienda'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _resolve(context, ref, o, true),
                              child: const Text('Reembolsar'),
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () => context.push('/orders/${o.id}?as=admin'),
                        child: const Text('Ver pedido'),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
