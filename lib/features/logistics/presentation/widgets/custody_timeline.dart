import 'package:flutter/material.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';

/// Traspasos del paquete (`GET /shipments/:id/custody` o `timeline` del
/// seguimiento): quién lo tuvo, cuándo y cómo se confirmó (QR, PIN…).
class CustodyTimeline extends StatelessWidget {
  const CustodyTimeline({super.key, required this.events, this.showOrder = false});

  final List<CustodyEventDto> events;

  /// Muestra a qué orden pertenece cada traspaso (admin, envíos de varias tiendas).
  final bool showOrder;

  static IconData _icon(CustodyEventType t) => switch (t) {
        CustodyEventType.storePickup => Icons.storefront_outlined,
        CustodyEventType.warehouseReceived || CustodyEventType.destWarehouseReceived => Icons.warehouse_outlined,
        CustodyEventType.loadedForDelivery => Icons.two_wheeler_outlined,
        CustodyEventType.dispatchedToCarrier => Icons.local_shipping_outlined,
        CustodyEventType.delivered => Icons.check_circle_outline,
        CustodyEventType.deliveryFailed => Icons.report_gmailerrorred,
        CustodyEventType.returnedToWarehouse => Icons.undo_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (events.isEmpty) {
      return Text('Todavía no hay traspasos: el paquete sigue en la tienda.', style: text.bodyMedium?.copyWith(color: AppColors.textTertiary));
    }
    final sorted = [...events]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return Column(
      children: [
        for (var i = 0; i < sorted.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      Icon(
                        _icon(sorted[i].type),
                        size: 22,
                        color: sorted[i].type == CustodyEventType.deliveryFailed ? AppColors.errorDark : AppColors.primaryDark,
                      ),
                      if (i < sorted.length - 1) Expanded(child: Container(width: 2, color: AppColors.border)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: i < sorted.length - 1 ? AppSpacing.md : 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(sorted[i].type.label, style: text.labelLarge),
                        Text(
                          [
                            formatDateTime(sorted[i].createdAt.toLocal()),
                            'con ${sorted[i].method.label}',
                            if (sorted[i].warehouse != null) sorted[i].warehouse!.name,
                            if (showOrder && sorted[i].orderId != null) formatOrderCode(sorted[i].orderId!),
                          ].join(' · '),
                          style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
