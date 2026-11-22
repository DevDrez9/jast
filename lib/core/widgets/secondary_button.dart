import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Acción secundaria. Variante clara (borde), oscura (navy) o tonal
/// (fondo primaryLight + texto cian, ej. "Agregar al carrito").
class SecondaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isDark;
  final bool isTonal;
  final IconData? icon;

  const SecondaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isDark = false,
    this.isTonal = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final Color background = isDark
        ? AppColors.secondary
        : isTonal
            ? AppColors.primaryLight
            : AppColors.surface;
    final Color foreground = isDark
        ? AppColors.textInverse
        : isTonal
            ? AppColors.primaryDark
            : AppColors.textPrimary;
    final Color borderColor = isDark
        ? AppColors.secondary
        : isTonal
            ? AppColors.primaryLight
            : AppColors.border;

    return SizedBox(
      height: 52,
      width: double.infinity,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          elevation: 0,
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: AppSpacing.sm),
            ],
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: foreground,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
