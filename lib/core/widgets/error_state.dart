import 'package:flutter/material.dart';
import '../error/app_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'secondary_button.dart';

/// Estado de error con reintento. El 429 tiene su propio mensaje
/// (skill jota-design-taste §4).
class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final bool isThrottled;

  const ErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    this.isThrottled = false,
  });

  /// Construye el estado a partir de cualquier error (AppException o no).
  factory ErrorState.fromError(Object error, {required VoidCallback onRetry}) {
    final throttled = error is AppException && error.statusCode == 429;
    return ErrorState(
      message: throttled
          ? throttledMessage
          : error is AppException
              ? error.message
              : 'No pudimos cargar la información. Revisa tu conexión.',
      onRetry: onRetry,
      isThrottled: throttled,
    );
  }

  static const String throttledMessage =
      'Demasiados intentos. Espera un minuto e inténtalo de nuevo.';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: isThrottled ? AppColors.warningLight : AppColors.errorLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isThrottled ? Icons.hourglass_top_rounded : Icons.wifi_off_rounded,
                size: 40,
                color: isThrottled ? AppColors.warningDark : AppColors.error,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              isThrottled ? 'Espera un momento' : 'Algo salió mal',
              style: textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                message,
                style: textTheme.bodyLarge?.copyWith(color: AppColors.textTertiary),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: SecondaryButton(
                text: 'Reintentar',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
