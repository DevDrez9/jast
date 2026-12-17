import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

// InheritedTheme also follows the buyer into modal sheets.
class BuyerLiveStyle extends InheritedTheme {
  const BuyerLiveStyle({super.key, required this.lowRam, required super.child});
  final bool lowRam;

  static BuyerLiveStyle? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BuyerLiveStyle>();

  @override
  Widget wrap(BuildContext context, Widget child) =>
      BuyerLiveStyle(lowRam: lowRam, child: child);

  @override
  bool updateShouldNotify(BuyerLiveStyle oldWidget) =>
      lowRam != oldWidget.lowRam;
}

class LiveGlass extends StatelessWidget {
  const LiveGlass({
    super.key,
    required this.child,
    this.radius = AppRadius.xl,
    this.selected = false,
    this.blur = true,
  });

  final Widget child;
  final double radius;
  final bool selected, blur;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius);
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.liveGlass,
        borderRadius: corners,
        border: Border.all(
          color: selected
              ? AppColors.primaryOnDark
              : AppColors.textInverse.withValues(alpha: .18),
        ),
      ),
      child: child,
    );
    return ClipRRect(
      borderRadius: corners,
      child: blur && BuyerLiveStyle.of(context) == null
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: surface,
            )
          : surface,
    );
  }
}

class LiveButton extends StatelessWidget {
  const LiveButton(
    this.label,
    this.onPressed, {
    super.key,
    this.icon,
    this.outlined = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final content = icon == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16),
              const SizedBox(width: AppSpacing.xs),
              Text(label),
            ],
          );
    const padding = EdgeInsets.symmetric(horizontal: AppSpacing.md);
    const minimumSize = Size(0, 40);
    return outlined
        ? OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              padding: padding,
              minimumSize: minimumSize,
              foregroundColor: AppColors.textInverse,
              side: const BorderSide(color: AppColors.textInverseMuted),
            ),
            child: content,
          )
        : FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              padding: padding,
              minimumSize: minimumSize,
              foregroundColor: AppColors.textInverse,
              backgroundColor: AppColors.primary,
              disabledBackgroundColor: AppColors.liveGlass,
              disabledForegroundColor: AppColors.textInverseMuted,
            ),
            child: content,
          );
  }
}

class LiveIcon extends StatelessWidget {
  const LiveIcon(
    this.icon,
    this.label,
    this.action, {
    super.key,
    this.count,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback? action;
  final String? count;
  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: action,
    color: color ?? AppColors.textInverse,
    // Deshabilitado sigue visible sobre el vidrio oscuro (p. ej. «−» en 1).
    disabledColor: AppColors.textInverse.withValues(alpha: .35),
    icon: Badge(
      isLabelVisible: count != null,
      backgroundColor: AppColors.primary,
      label: count == null ? null : Text(count!),
      child: Icon(icon, size: 20),
    ),
  );
}

class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key, this.label = 'En vivo'});

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.primary,
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.full)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.textInverse,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}
