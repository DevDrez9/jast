import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';

/// CTA principal de JOTA: uno por pantalla (skill jota-design-taste §3).
/// Mientras carga conserva el color primario y no cambia de tamaño.
class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool showChevron;

  const PrimaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.showChevron = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return SizedBox(
      height: 52,
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textInverse,
          disabledBackgroundColor:
              isLoading ? AppColors.primary : AppColors.border,
          disabledForegroundColor:
              isLoading ? AppColors.textInverse : AppColors.textDisabled,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          elevation: 0,
        ),
        onPressed: isLoading || !enabled ? null : onPressed,
        child: AnimatedSwitcher(
          duration: AppMotion.fast,
          switchInCurve: AppMotion.easeOut,
          switchOutCurve: AppMotion.easeOut,
          child: isLoading
              ? const SizedBox.square(
                  key: ValueKey('loading'),
                  dimension: 22,
                  child: CircularProgressIndicator(
                    color: AppColors.textInverse,
                    strokeWidth: 2.5,
                  ),
                )
              : Row(
                  key: const ValueKey('label'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    // Achica el texto antes de cortarlo: en botones de media
                    // pantalla se leía «Comprar a…» (prueba 29-10).
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          text,
                          maxLines: 1,
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: enabled
                                    ? AppColors.textInverse
                                    : AppColors.textDisabled,
                              ),
                        ),
                      ),
                    ),
                    if (showChevron) ...[
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(Icons.chevron_right, size: 20),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
