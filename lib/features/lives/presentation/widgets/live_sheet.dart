import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';

Future<void> showLiveSheet(
  BuildContext context,
  ScrollableWidgetBuilder builder,
) async {
  FocusScope.of(context).unfocus();
  await showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: AppColors.liveBackdrop.withValues(alpha: .96),
    sheetAnimationStyle: AppMotion.reduced(context)
        ? AnimationStyle.noAnimation
        : AppMotion.sheetStyle,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .7,
      minChildSize: .4,
      maxChildSize: .92,
      builder: (context, scroll) => SafeArea(
        top: false,
        child: DefaultTextStyle.merge(
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textInverse),
          child: IconTheme.merge(
            data: const IconThemeData(color: AppColors.textInverse),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: builder(context, scroll),
            ),
          ),
        ),
      ),
    ),
  );
}
