import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// PIN de entrega (`GET /orders/:id/delivery-code`): 6 dígitos que solo ve
/// el comprador y dicta al repartidor al recibir. 5 intentos.
class DeliveryPinCard extends ConsumerStatefulWidget {
  const DeliveryPinCard({super.key, required this.orderId, required this.shipment});
  final String orderId;
  final Shipment shipment;

  @override
  ConsumerState<DeliveryPinCard> createState() => _DeliveryPinCardState();
}

class _DeliveryPinCardState extends ConsumerState<DeliveryPinCard> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    ref.watch(shipmentByIdProvider(widget.shipment.id));
    final (String?, String?) pin;
    if (AppEnv.useApi) {
      // GET /orders/:id/delivery-code (solo el comprador).
      final codeAsync = ref.watch(deliveryCodeProvider(widget.orderId));
      pin = codeAsync.when(
        data: (c) => (c, null),
        loading: () => (null, 'Cargando tu PIN…'),
        error: (e, _) => (null, apiErrorText(e)),
      );
    } else {
      pin = ref.read(ordersProvider.notifier).deliveryCode(widget.orderId);
    }
    final (code, error) = pin;
    final textTheme = Theme.of(context).textTheme;
    final attemptsLeft = Shipment.maxCodeAttempts - widget.shipment.codeAttempts;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.pin_outlined, color: AppColors.textInverse, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text('PIN de entrega', style: textTheme.headlineSmall?.copyWith(color: AppColors.textInverse)),
              ),
              if (code != null)
                TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _visible = !_visible);
                  },
                  style: TextButton.styleFrom(foregroundColor: AppColors.primaryContainer),
                  child: Text(_visible ? 'Ocultar' : 'Mostrar'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (code == null)
            Text(error ?? '', style: textTheme.bodyMedium?.copyWith(color: AppColors.textInverseMuted))
          else ...[
            Text(
              _visible ? code.split('').join(' ') : '• • • • • •',
              style: AppTypography.priceHero.copyWith(color: AppColors.textInverse, letterSpacing: 4),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Díctalo solo al repartidor cuando tengas el paquete en la mano. Nadie de Jast te lo pedirá por chat o llamada.'
              '${widget.shipment.codeAttempts > 0 ? ' Quedan $attemptsLeft intentos.' : ''}',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted, height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}
