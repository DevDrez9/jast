import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../cart_checkout/presentation/screens/checkout_screen.dart' show PaymentArgs;

Future<void> chooseSubscriptionOption(
  BuildContext context,
  WidgetRef ref, {
  required String planName,
  required PlanOptionEntity option,
  required ValueChanged<bool> onBusyChanged,
}) async {
  final price = option.billingPeriod == BillingPeriod.none ? 'sin costo fijo' : '${formatBs(option.price)}${option.billingPeriod.suffix}';
  final ok = await v4Confirm(
    context,
    title: 'Cambiar a $planName',
    message: '${option.billingPeriod.label}: $price, comisión ${v4Percent(option.commissionPercentage)} por venta.'
        '${option.billingPeriod == BillingPeriod.none ? '' : '\n\nTe mostramos un QR para pagar; el plan se activa cuando se confirme el pago.'}',
    confirm: option.billingPeriod == BillingPeriod.none ? 'Cambiar' : 'Ir a pagar',
  );
  if (!ok || !context.mounted) return;
  onBusyChanged(true);
  SubscribeResponseDto? result;
  final error = await runV4(ref, (r) async => result = await r.subscribe(option.id));
  if (!context.mounted) return;
  onBusyChanged(false);
  if (error != null) return v4Snack(context, error);
  final payment = result?.payment;
  if (payment != null) {
    context.push('/checkout/payment', extra: PaymentArgs(intentId: payment.paymentIntentId));
  } else {
    v4Snack(context, null, result?.message);
  }
}
