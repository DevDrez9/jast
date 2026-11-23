import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';
import 'product_card.dart' show productGridDelegate;

/// Pulso único que envuelve un bloque de skeletons (no uno por ítem).
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({super.key, required this.child});
  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  // Se crea en initState (no `late` perezoso): con movimiento reducido el
  // build nunca lo usa y crearlo recién en dispose() falla porque el widget ya
  // está desactivado.
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.55, end: 1.0)
        .animate(CurvedAnimation(parent: _controller, curve: AppMotion.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = ExcludeSemantics(child: widget.child);
    if (AppMotion.reduced(context)) {
      return Opacity(opacity: 0.7, child: child);
    }
    return RepaintBoundary(
      child: FadeTransition(opacity: _opacity, child: child),
    );
  }
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.radius = AppRadius.normal,
  });

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}

/// Misma forma que ProductCard.
class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: SkeletonBox(radius: AppRadius.lg),
            ),
            Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 12),
                  SizedBox(height: AppSpacing.xs),
                  SkeletonBox(width: 90, height: 12),
                  SizedBox(height: AppSpacing.md),
                  SkeletonBox(width: 72, height: 16),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Grid de skeletons para el catálogo (2 columnas).
class ProductGridSkeleton extends StatelessWidget {
  const ProductGridSkeleton({super.key, this.itemCount = 6});
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
        gridDelegate: productGridDelegate(context),
        itemCount: itemCount,
        itemBuilder: (_, __) => const ProductCardSkeleton(),
      ),
    );
  }
}

/// Fila genérica (pedidos, chats, notificaciones).
class ListRowSkeleton extends StatelessWidget {
  const ListRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.margin,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            SkeletonBox(width: 56, height: 56, radius: AppRadius.md),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 12),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(width: 120, height: 12),
                ],
              ),
            ),
          ],
        ),
      );
}
