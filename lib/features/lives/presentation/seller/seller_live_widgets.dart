import 'package:flutter/material.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/v4/v4_widgets.dart' show storePausedSnackAction;

import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton.dart';

TextStyle? sellerLiveNumberStyle(
  BuildContext context, {
  bool emphasized = false,
  Color? color,
}) {
  final theme = Theme.of(context).textTheme;
  final base = emphasized ? theme.titleMedium : theme.bodySmall;
  return base?.copyWith(
    color: color,
    fontFamily: theme.displayLarge?.fontFamily,
    fontFamilyFallback: theme.displayLarge?.fontFamilyFallback,
    fontWeight: FontWeight.w600,
  );
}

void showSellerLiveError(BuildContext context, Object error) {
  final message = error is String
      ? error
      : error is AppException && error.statusCode == 429
      ? ErrorState.throttledMessage
      : apiErrorText(error);
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message),
    action: storePausedSnackAction(context, error),
  ));
}

String liveClock(Duration duration) {
  final seconds = duration.isNegative ? 0 : duration.inSeconds;
  return [
    seconds ~/ 3600,
    seconds ~/ 60 % 60,
    seconds % 60,
  ].map((part) => part.toString().padLeft(2, '0')).join(':');
}

class SellerLiveSkeleton extends StatelessWidget {
  const SellerLiveSkeleton({super.key});
  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
    padding: EdgeInsets.all(AppSpacing.sm),
    child: Column(
      children: [ListRowSkeleton(), ListRowSkeleton(), ListRowSkeleton()],
    ),
  );
}

Future<bool> confirmSellerLive(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

String? liveCatalogDiscount(String price, double current) {
  final value = price.trim();
  if (value.isEmpty || liveCatalogPriceError(value, current) != null) return null;
  final amount = double.parse(value.replaceAll(',', '.'));
  return '${((1 - amount / current) * 100).round()} % de descuento';
}

String? liveCatalogPriceError(String price, double current) {
  final value = price.trim();
  if (value.isEmpty) return null;
  final amount = double.tryParse(value.replaceAll(',', '.'));
  if (amount == null ||
      amount < .5 ||
      !RegExp(r'^\d+(?:[.,]\d{1,2})?$').hasMatch(value)) {
    return 'Ingresa desde Bs 0,50 y hasta dos decimales.';
  }
  if (amount > 30000) return 'El precio final en el live debe ser de hasta Bs 30.000.';
  if (amount >= current) {
    return 'El precio del live debe ser menor al precio actual.';
  }
  return null;
}
