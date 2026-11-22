import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/v4/zone_widgets.dart';

/// Tarjeta de un envío para el repartidor (mis envíos).
class RiderShipmentCard extends ConsumerWidget {
  const RiderShipmentCard({super.key, required this.shipment, this.onTap, this.action});

  final Shipment shipment;
  final VoidCallback? onTap;
  final Widget? action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final orders = ref.watch(ordersOfShipmentProvider(shipment.id)).where((o) => o.wasPaid).toList();
    final sellers = {for (final o in orders) o.sellerId};
    final pickups = [for (final id in sellers) ref.watch(storePickupProvider(id))].whereType<StorePickup>().toList();
    final finalLeg = shipment.status == DeliveryStatus.atDestCity ||
        (shipment.isIntercity && shipment.dropoffRiderId != null && shipment.status != DeliveryStatus.withCarrier);
    final units = orders.fold<int>(0, (s, o) => s + o.unitCount);

    return JotaPressable(
      onTap: onTap,
      semanticLabel: 'Envío ${formatShortId(shipment.id)}',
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
                Text('#${formatShortId(shipment.id)}', style: AppTypography.mono),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    formatRelative(shipment.createdAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                  ),
                ),
                StatusBadge.delivery(shipment.status),
              ],
            ),
            // Prioritario o estándar (`deliveryType`).
            if (shipment.isPriority) ...[
              const SizedBox(height: AppSpacing.xs),
              StatusBadge.priority(),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(shipment.isIntercity ? Icons.local_shipping_outlined : Icons.delivery_dining_outlined, size: 20, color: AppColors.primaryDark),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    finalLeg
                        ? 'Tramo final · ${shipment.destCity}'
                        : shipmentRouteLabel(isIntercity: shipment.isIntercity, originCity: shipment.originCity, destCity: shipment.destCity),
                    style: textTheme.labelLarge,
                  ),
                ),
                // `deliveryFee`: ya es la tarifa del tipo (normal o prioritaria).
                Text(formatBs(shipment.deliveryFee), style: AppTypography.priceSm.copyWith(color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            if (shipment.dropoffZone != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(children: [
                  Text('Entregar en ', style: textTheme.bodySmall),
                  ZoneChip(zone: shipment.dropoffZone!, dense: true),
                  if (shipment.reception != null) Text('  ·  ${shipment.reception!.label}', style: textTheme.bodySmall),
                ]),
              ),
            if (finalLeg)
              Text(
                'Recoge en ${shipment.carrierName ?? 'la encomienda'}${shipment.carrierTrackingCode == null ? '' : ' (${shipment.carrierTrackingCode})'} y entrega en ${shipment.destCity}.',
                style: textTheme.bodySmall,
              )
            else
              for (final p in pickups)
                Text('Recoger: ${p.oneLine}', style: textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              '${sellers.length == 1 ? '1 tienda' : '${sellers.length} tiendas'} · $units ${units == 1 ? 'unidad' : 'unidades'}',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
