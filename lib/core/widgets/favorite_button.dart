import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import 'jota_pressable.dart';

/// Corazón de guardados. Activo = acento cian (el rojo es semántico de
/// error/agotado en JOTA). Área táctil de 48 aunque el visual sea chico.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.isFavorite,
    required this.onToggle,
    this.size = 18,
    this.withBackground = true,
  });

  final bool isFavorite;
  final VoidCallback onToggle;
  final double size;
  final bool withBackground;

  @override
  Widget build(BuildContext context) {
    final icon = AnimatedSwitcher(
      duration: AppMotion.fast,
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: Tween<double>(begin: 0.8, end: 1.0).animate(
          CurvedAnimation(parent: animation, curve: AppMotion.easeOut),
        ),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: Icon(
        isFavorite ? Icons.favorite : Icons.favorite_border,
        key: ValueKey<bool>(isFavorite),
        size: size,
        color: isFavorite ? AppColors.primary : AppColors.textSecondary,
      ),
    );

    return JotaPressable(
      semanticLabel: isFavorite ? 'Quitar de guardados' : 'Guardar',
      scale: 0.9,
      onTap: () {
        HapticFeedback.lightImpact();
        onToggle();
      },
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: withBackground
              ? Container(
                  width: size + 14,
                  height: size + 14,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.shadow.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: icon,
                )
              : icon,
        ),
      ),
    );
  }
}
