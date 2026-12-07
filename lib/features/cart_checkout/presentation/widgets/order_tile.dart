import 'package:flutter/material.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/status_badge.dart';

/// Fila de pedido para "Mis compras" y "Mis ventas".
class OrderTile extends StatelessWidget {
  const OrderTile({
    super.key,
    required this.order,
    required this.onTap,
    this.asSeller = false,
    this.trailingAction,
    this.showProfit = false,
    this.showDelivery = true,
  });

  final Order order;
  final VoidCallback onTap;
  final bool asSeller;
  final bool showDelivery;
  final Widget? trailingAction;

  /// Ganancia real de la venta (`profit`): solo el dueño, y solo si la
  /// respuesta la trajo (`'profit' in venta`).
  final bool showProfit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final counterpart = asSeller
        ? (order.buyerName.isEmpty ? 'Comprador' : order.buyerName)
        : order.sellerName;

    return JotaPressable(
      onTap: onTap,
      semanticLabel: '${order.title}, ${formatBs(order.totalAmount)}',
      child: Container(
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
                Text(formatOrderCode(order.id), style: AppTypography.mono),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    formatRelative(order.createdAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (showDelivery && order.isPriority) StatusBadge.priority(),
                if (showDelivery && order.wasPaid)
                  StatusBadge.delivery(order.deliveryStatus)
                else if (!order.wasPaid)
                  StatusBadge.payment(order.paymentStatus),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: AppNetworkImage(url: order.coverImage, width: 56, height: 56, iconSize: 20),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.labelLarge),
                      const SizedBox(height: 2),
                      Text(
                        [
                          asSeller ? 'Comprador: $counterpart' : counterpart,
                          if (order.size != null) 'Talla ${order.size}',
                          if (order.unitCount > 1) '${order.unitCount} u.',
                        ].join(' · '),
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                        overflow: TextOverflow.ellipsis,
                      ),
                      // v3: `readyBy` (quién la marcó lista: dueño o encargado).
                      if (showDelivery && asSeller && order.readyBy != null)
                        Text(
                          'Lista por ${order.readyBy}',
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatBs(order.totalAmount), style: AppTypography.price.copyWith(fontSize: 15)),
                    // `netAmount`: total menos la comisión congelada al comprar.
                    if (asSeller && order.wasPaid)
                      Text(
                        'Recibes ${formatBs(order.netForSeller)}',
                        textAlign: TextAlign.end,
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                      ),
                    // `profit` = netAmount − costAmount (`unitCost` congelado al vender).
                    if (AppFeatures.paymentsEnabled && asSeller && showProfit && order.wasPaid)
                      if (order.profit case final profit?)
                        Text(
                          'Ganas ${formatBs(profit)}',
                          style: textTheme.bodySmall?.copyWith(
                            color: profit < 0 ? AppColors.errorDark : AppColors.successDark,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      else
                        Text(
                          // Sin `costPrice` no hay ganancia que mostrar.
                          'Sin costo cargado',
                          textAlign: TextAlign.end,
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textDisabled),
                        ),
                  ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: !AppFeatures.paymentsEnabled
                        ? Text(
                            'Consulta el estado del pedido por chat.',
                            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                          )
                        : order.wasPaid
                        ? StatusBadge(
                            text: asSeller
                                ? order.storeStatusLabel(showDelivery: showDelivery)
                                : order.paymentStatus.label,
                            type: order.paymentStatus.badge,
                          )
                        : Text(
                            order.isAwaitingPayment ? 'Paga el QR para confirmar' : 'No se cobró nada',
                            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                          ),
                  ),
                ),
                if (trailingAction != null) trailingAction!,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Pedido en curso: sin pagar todavía, o pagado y sin cerrar (en camino,
/// dentro de las 24 h para reclamar o en disputa).
bool orderIsActive(Order o) =>
    o.isAwaitingPayment ||
    o.paymentStatus == PaymentStatus.heldInEscrow ||
    o.paymentStatus == PaymentStatus.disputed;
