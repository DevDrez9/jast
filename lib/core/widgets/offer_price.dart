import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';

/// Borde rojo de las tarjetas en oferta.
const BorderSide offerBorder = BorderSide(color: AppColors.primary, width: 2);

/// Precio rebajado: número blanco sobre rojo, o al revés ([inverted]) si la
/// tarjeta ya es roja. Se achica si no entra.
class OfferPrice extends StatelessWidget {
  const OfferPrice(this.amount, {super.key, this.style, this.inverted = false});

  final double amount;
  final TextStyle? style;
  final bool inverted;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      decoration: BoxDecoration(
        color: inverted ? AppColors.surface : AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        formatBs(amount),
        style: (style ?? AppTypography.priceSm).copyWith(color: inverted ? AppColors.primary : AppColors.textInverse, fontWeight: FontWeight.w700),
      ),
    ),
  );
}
