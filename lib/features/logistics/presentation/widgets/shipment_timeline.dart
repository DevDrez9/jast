import 'package:flutter/material.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/models/commerce_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';

/// Seguimiento del envío (`Shipment.status`). Local: tienda → repartidor →
/// tu puerta. Interciudad: además viaja por encomienda y lo toma un
/// repartidor de la ciudad de destino. El único movimiento es el color del
/// paso activo (pantalla de confianza). v4: el envío estándar pasa por el
/// depósito (`AT_WAREHOUSE`) antes de salir a reparto.
class ShipmentTimeline extends StatelessWidget {
  const ShipmentTimeline({super.key, required this.shipment, this.compact = false, this.neutral = false});

  final Shipment shipment;

  /// Solo el paso actual y el siguiente (listas).
  final bool compact;

  /// Textos para el repartidor o el admin («el pedido», «al comprador») y
  /// no para el comprador («tu pedido», «tu dirección»).
  final bool neutral;

  List<(DeliveryStatus, String, DateTime?)> get _steps {
    final s = shipment;
    return [
      (DeliveryStatus.awaitingStore, neutral ? 'La tienda prepara el pedido' : 'La tienda prepara tu pedido', null),
      (DeliveryStatus.readyForPickup, 'Listo para recoger', null),
      (DeliveryStatus.assigned, s.pickupRiderName == null ? 'Repartidor asignado' : '${s.pickupRiderName} lo va a recoger', s.assignedAt),
      (DeliveryStatus.pickedUp, 'Recogido en la tienda', s.pickedUpAt),
      // v4 estándar: todo pasa por el depósito de JOTA y sale en la ruta
      // de entregas de la tarde (14:00–19:00).
      if (s.viaWarehouse)
        (
          DeliveryStatus.atWarehouse,
          s.dispatchDayText == null
              ? 'En el depósito de Jast'
              : 'En el depósito · sale a reparto ${s.dispatchDayText}',
          null
        ),
      if (s.isIntercity) ...[
        (
          DeliveryStatus.withCarrier,
          s.carrierName == null ? 'Viaja por encomienda' : 'Viaja por ${s.carrierName}${s.carrierTrackingCode == null ? '' : ' · ${s.carrierTrackingCode}'}',
          s.dispatchedAt
        ),
        (DeliveryStatus.atDestCity, 'Llegó a ${s.destCity}', s.arrivedAt),
      ],
      (
        DeliveryStatus.inTransit,
        neutral
            ? (s.isIntercity && s.dropoffRiderName != null ? '${s.dropoffRiderName} lo lleva al comprador' : 'En camino al comprador')
            : (s.isIntercity && s.dropoffRiderName != null ? '${s.dropoffRiderName} va a tu dirección' : 'En camino a tu dirección'),
        null
      ),
      (DeliveryStatus.delivered, 'Entregado', s.deliveredAt),
    ];
  }

  int get _current {
    final status = switch (shipment.status) {
      DeliveryStatus.failedDelivery || DeliveryStatus.returnedToStore => DeliveryStatus.inTransit,
      final other => other,
    };
    final i = _steps.indexWhere((step) => step.$1 == status);
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final steps = _steps;
    final current = _current;
    final failed = shipment.status == DeliveryStatus.failedDelivery || shipment.status == DeliveryStatus.returnedToStore;
    final visible = compact
        ? [for (var i = current; i < steps.length && i <= current + 1; i++) i]
        : [for (var i = 0; i < steps.length; i++) i];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (failed)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.report_gmailerrorred, size: 20, color: AppColors.errorDark),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    shipment.status == DeliveryStatus.returnedToStore
                        ? 'El pedido volvió a la tienda. Soporte decidirá el reembolso.'
                        : 'No se pudo entregar: ${shipment.failedReason ?? 'sin detalle'}. Soporte revisará el caso.',
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.errorDark),
                  ),
                ),
              ],
            ),
          ),
        for (final i in visible)
          _Step(
            label: steps[i].$2,
            time: steps[i].$3,
            done: i < current || (i == current && shipment.status == DeliveryStatus.delivered),
            active: i == current && !failed && shipment.status != DeliveryStatus.delivered,
            isLast: i == visible.last,
          ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.done, required this.active, required this.isLast, this.time});
  final String label;
  final DateTime? time;
  final bool done;
  final bool active;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = done || active ? AppColors.primary : AppColors.border;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: AppMotion.base,
                  curve: AppMotion.easeOut,
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? AppColors.primary : AppColors.surface,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: done ? const Icon(Icons.check, size: 11, color: AppColors.textInverse) : null,
                ),
                if (!isLast) Expanded(child: Container(width: 2, color: done ? AppColors.primary : AppColors.border)),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: textTheme.bodyMedium?.copyWith(
                      color: done || active ? AppColors.textPrimary : AppColors.textTertiary,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  if (time != null)
                    Text(formatDateTime(time!.toLocal()), style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
