import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

/// Imagen de red con placeholder y error consistentes. Nunca lanza con
/// URL vacía y hace fade-in suave al cargar.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.iconSize = 32,
    this.cacheWidth,
    this.fallback,
  });

  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final double iconSize;
  final int? cacheWidth;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final placeholder = fallback ?? Container(
      width: width,
      height: height,
      color: AppColors.surfaceContainerLow,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined, size: iconSize, color: AppColors.textDisabled),
    );

    final src = url;
    if (src == null || src.isEmpty) return placeholder;

    return Image.network(
      src,
      cacheWidth: cacheWidth,
      fit: fit,
      width: width,
      height: height,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: AppMotion.base,
          curve: AppMotion.easeOut,
          child: child,
        );
      },
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : Stack(fit: StackFit.passthrough, children: [placeholder, child]),
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}
