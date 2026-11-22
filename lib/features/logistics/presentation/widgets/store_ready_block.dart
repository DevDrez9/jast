import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/admin_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/primary_button.dart';

/// Bloque de la tienda (dueño o encargado con permiso). La tienda ya no
/// mueve el envío: solo prepara el paquete y lo marca como listo
/// (`PATCH /orders/:id/ready`, una vez por tienda). Un repartidor de JOTA lo
/// recoge y lo entrega con el PIN o el QR del comprador. v4: la tienda
/// imprime la etiqueta (QR + color de zona) y la pega en el paquete.
class StoreReadyBlock extends ConsumerWidget {
  const StoreReadyBlock({super.key, required this.order});
  final Order order;

  Future<void> _markReady(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿El pedido está listo?'),
        content: const Text('Confírmalo solo si ya está empacado. Un repartidor de Jast vendrá a tu dirección de recojo.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Todavía no')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Sí, está listo')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final auth = ref.read(authProvider);
    final (:error, :message) = await ref.read(ordersProvider.notifier).markReady(order.id, by: auth is AuthAuthenticated ? auth.name : 'Tienda');
    if (!context.mounted) return;
    HapticFeedback.mediumImpact();
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ref.invalidate(orderLoaderProvider(order.id));
    // v4: el backend pide pegar la etiqueta → se abre la impresión.
    final print = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Listo para recoger'),
        // 05-11-2026: el back dice cuándo pasan (turno de recojo o moto asignada).
        content: Text([
          if (message != null) message,
          'Imprime la etiqueta y pégala en el paquete: el repartidor la escanea al recogerlo.',
        ].join('\n\n')),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Después')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Imprimir etiqueta')),
        ],
      ),
    );
    if (print == true && context.mounted) context.push('/orders/${order.id}/label');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final shipment = ref.watch(shipmentByIdProvider(order.shipmentId));
    final siblings = ref.watch(ordersOfShipmentProvider(order.shipmentId));
    final auth = ref.watch(authProvider);
    final canPrepare = (auth is AuthAuthenticated && auth.canPrepare) || ref.watch(testToolsEnabledProvider);
    final otherStores = {
      for (final o in siblings)
        if (o.sellerId != order.sellerId && o.paymentStatus == PaymentStatus.heldInEscrow && o.readyAt == null) o.sellerName,
    };

    var text = '';
    Widget? action;
    switch (order.paymentStatus) {
      case PaymentStatus.awaitingQr:
        text = 'El comprador todavía no pagó. No prepares nada hasta que figure como pagado.';
      case PaymentStatus.processingPayout:
        text = 'Pedido completado. Te estamos transfiriendo ${formatBs(order.netForSeller)} (total menos ${order.commissionPercentage.toStringAsFixed(0)} % de comisión).';
      case PaymentStatus.releasedToSeller:
        text = 'Cobrado: ${formatBs(order.netForSeller)} ya está en tu cuenta.';
      case PaymentStatus.disputed:
        text = 'El pedido está en disputa: los fondos quedan congelados hasta que soporte resuelva.';
      case PaymentStatus.refunded:
        text = order.wasPaid ? 'Se reembolsó al comprador.' : 'Compra cancelada: no se cobró.';
      case PaymentStatus.heldInEscrow:
        if (shipment == null) {
          text = 'Pagado. Prepara el pedido.';
        } else {
          switch (shipment.status) {
            case DeliveryStatus.awaitingStore:
              if (order.readyAt == null) {
                text = 'Pagado. Empaca el pedido y márcalo como listo: un repartidor de Jast lo recogerá en tu dirección de recojo.';
                action = PrimaryButton(
                  text: 'Marcar como listo para recoger',
                  icon: Icons.inventory_2_outlined,
                  onPressed: canPrepare ? () => _markReady(context, ref) : null,
                );
              } else {
                text = otherStores.isEmpty
                    ? 'Marcado como listo.'
                    : 'Marcado como listo. El envío sale cuando también estén listas: ${otherStores.join(', ')}.';
              }
            case DeliveryStatus.readyForPickup:
              text = shipment.viaWarehouse
                  ? 'Listo. Se recogerá en el próximo turno de recojo de tu zona. '
                      'Pega la etiqueta en el paquete: el repartidor la escanea al recogerlo.'
                  // 05-11-2026: el prioritario va solo a la moto libre más cercana en turno.
                  : 'Listo. Se asigna a la primera moto libre en turno y te avisamos cuando vaya en camino. Pega la etiqueta en el paquete.';
            case DeliveryStatus.assigned:
              text = order.pickedUpAt == null
                  ? '${shipment.pickupRiderName ?? 'Un repartidor'} viene a recogerlo. Ten el paquete a mano.'
                  : 'Recogido por ${shipment.pickupRiderName ?? 'el repartidor'}.';
            case DeliveryStatus.atWarehouse:
              text = 'Recogido y recibido en el depósito de Jast. Sale a reparto en el próximo turno de entrega de la zona del comprador.';
            case DeliveryStatus.delivered:
              text = 'Entregado. El comprador tiene 24 h para reclamar; después te pagamos ${formatBs(order.netForSeller)}.';
            default:
              text = 'Recogido por ${shipment.pickupRiderName ?? 'el repartidor'}. Jast se encarga de la entrega.';
          }
        }
    }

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
          Text(
            order.paymentStatus == PaymentStatus.heldInEscrow && order.readyAt != null && order.pickedUpAt == null
                ? 'Listo para recoger'
                : order.paymentStatus.storeLabelText,
            style: textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(text, style: textTheme.bodyMedium),
          if (order.readyAt != null && order.readyBy != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Listo desde ${formatDateTime(order.readyAt!)} · ${order.readyBy}',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
          ],
          if (order.paymentStatus == PaymentStatus.heldInEscrow &&
              shipment != null &&
              (shipment.status == DeliveryStatus.awaitingStore ||
                  shipment.status == DeliveryStatus.readyForPickup ||
                  shipment.status == DeliveryStatus.assigned) &&
              order.readyAt != null &&
              order.pickedUpAt == null) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () => context.push('/orders/${order.id}/label'),
              icon: const Icon(Icons.print_outlined),
              label: Text(order.labelVersion > 0 ? 'Ver o reimprimir etiqueta' : 'Imprimir etiqueta del paquete'),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action,
            if (!canPrepare)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  'Tu usuario de encargado no tiene permiso para preparar pedidos.',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

extension on PaymentStatus {
  String get storeLabelText => switch (this) {
        PaymentStatus.awaitingQr => 'Esperando pago',
        PaymentStatus.heldInEscrow => 'Pagado: prepara el pedido',
        PaymentStatus.processingPayout => 'Transfiriendo a tu cuenta',
        PaymentStatus.releasedToSeller => 'Cobrado',
        PaymentStatus.refunded => 'Cancelado',
        PaymentStatus.disputed => 'En disputa',
      };
}
