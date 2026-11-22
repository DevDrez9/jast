import 'package:flutter/material.dart';
import '../constants/app_enums.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/status_labels.dart';

enum BadgeType { success, warning, error, info, neutral }

/// Badge de estado. Colores semánticos solo con significado real
/// (skill jota-design-taste §2.1). Texto en sentence case, no MAYÚSCULAS.
class StatusBadge extends StatelessWidget {
  final String text;
  final BadgeType type;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.text,
    this.type = BadgeType.neutral,
    this.icon,
  });

  factory StatusBadge.product(ProductStatus status) =>
      StatusBadge(text: status.label, type: status.badge);

  factory StatusBadge.kyc(KycStatus status) =>
      StatusBadge(text: status.label, type: status.badge);

  factory StatusBadge.delivery(DeliveryStatus status) =>
      StatusBadge(text: status.label, type: status.badge);

  factory StatusBadge.payment(PaymentStatus status) =>
      StatusBadge(text: status.label, type: status.badge);

  /// Envío con delivery prioritario (`deliveryType == PRIORITY`). No promete
  /// plazos: solo indica que se prepara y reparte primero.
  factory StatusBadge.priority({String text = 'Prioritario'}) =>
      StatusBadge(text: text, type: BadgeType.warning, icon: Icons.bolt_rounded);

  (Color, Color) get _colors => switch (type) {
        BadgeType.success => (AppColors.successLight, AppColors.successDark),
        BadgeType.warning => (AppColors.warningLight, AppColors.warningDark),
        BadgeType.error => (AppColors.errorLight, AppColors.errorDark),
        BadgeType.info => (AppColors.primaryLight, AppColors.primaryDark),
        BadgeType.neutral => (AppColors.surfaceContainerLow, AppColors.textSecondary),
      };

  @override
  Widget build(BuildContext context) {
    final (bgColor, textColor) = _colors;
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(text, style: style),
        ],
      ),
    );
  }
}
