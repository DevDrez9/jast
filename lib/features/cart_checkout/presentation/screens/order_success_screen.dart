import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../core/widgets/success_check.dart';

/// Pago aprobado. Momento "raro": aquí sí vive el delight (check con resorte
/// + haptic), nunca antes de que el pago se complete.
class OrderSuccessScreen extends ConsumerWidget {
  const OrderSuccessScreen({super.key, required this.intentId, this.returnToLive = false});

  /// QR pagado (un checkout).
  final String intentId;
  final bool returnToLive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersOfIntentProvider(intentId));
    final shipments = ref.watch(shipmentsOfIntentProvider(intentId));
    final intent = ref.watch(intentByIdProvider(intentId));
    final total = intent?.totalAmount ?? orders.fold<double>(0, (sum, o) => sum + o.totalAmount);
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: returnToLive && context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/home');
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              const SizedBox(height: AppSpacing.xxl),
              const Center(child: SuccessCheck()),
              const SizedBox(height: AppSpacing.xl),
              FadeSlideIn(
                delay: const Duration(milliseconds: 120),
                child: Column(
                  children: [
                    Text('¡Pago recibido!', style: textTheme.displayMedium, textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Tu dinero queda protegido hasta que el repartidor te entregue el pedido con tu PIN.',
                      style: textTheme.bodyLarge?.copyWith(color: AppColors.textTertiary),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FadeSlideIn(
                delay: const Duration(milliseconds: 200),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      for (final o in orders) ...[
                        Row(
                          children: [
                            Text(formatOrderCode(o.id), style: AppTypography.mono),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                o.sellerName,
                                style: textTheme.bodyMedium,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(formatBs(o.totalAmount), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      for (final s in shipments) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${shipmentRouteLabel(isIntercity: s.isIntercity, originCity: s.originCity, destCity: s.destCity)}${s.isPriority ? ' · prioritario' : ''}',
                                style: textTheme.bodyMedium,
                              ),
                            ),
                            Text(formatBs(s.totalFee), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      // El total incluye la tarifa de servicio: antes no se
                      // listaba y la suma no cuadraba (Bs 250 + 25 ≠ 276).
                      if ((intent?.serviceFeeAmount ?? 0) > 0) ...[
                        Row(
                          children: [
                            Expanded(child: Text('Tarifa de servicio', style: textTheme.bodyMedium)),
                            Text(formatBs(intent!.serviceFeeAmount), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      const Divider(),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Text('Total pagado', style: textTheme.labelLarge),
                          const Spacer(),
                          Text(formatBs(total), style: AppTypography.price),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (orders.length > 1) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  shipments.length == 1
                      ? 'Cada tienda prepara su parte y un repartidor de Jast recoge todo en un solo envío.'
                      : 'Tu compra viaja en ${shipments.length} envíos, uno por zona de origen.',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              PrimaryButton(
                text: 'Ver mis compras',
                onPressed: () => context.go('/purchases'),
              ),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                text: 'Seguir comprando',
                onPressed: () => returnToLive && context.canPop() ? context.pop() : context.go('/home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
