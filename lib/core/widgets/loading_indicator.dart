import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Spinner para acciones puntuales (botón, pull-to-refresh).
/// Para cargar listas usar los skeletons de `skeleton.dart`.
class LoadingIndicator extends StatelessWidget {
  final double size;

  const LoadingIndicator({super.key, this.size = 28.0});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: const CircularProgressIndicator(
          color: AppColors.primary,
          strokeWidth: 2.5,
        ),
      ),
    );
  }
}
