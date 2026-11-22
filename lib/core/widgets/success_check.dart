import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

/// Check de éxito (pago QR aprobado, KYC aprobado). Nivel "raro" de
/// frecuencia: resorte con rebote leve + haptic en el mismo frame.
class SuccessCheck extends StatefulWidget {
  const SuccessCheck({super.key, this.size = 88});
  final double size;

  @override
  State<SuccessCheck> createState() => _SuccessCheckState();
}

class _SuccessCheckState extends State<SuccessCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController.unbounded(vsync: this);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (AppMotion.reduced(context)) {
        _controller.value = 1;
        return;
      }
      HapticFeedback.mediumImpact();
      _controller.animateWith(
        SpringSimulation(
          SpringDescription.withDampingRatio(mass: 1, stiffness: 260, ratio: 0.6),
          0,
          1,
          0,
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final v = _controller.value;
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          // Nunca desde escala 0: empieza en 0.8.
          child: Transform.scale(scale: 0.8 + 0.2 * v, child: child),
        );
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: const BoxDecoration(
          color: AppColors.successLight,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.check_rounded,
          color: AppColors.successDark,
          size: widget.size * 0.5,
        ),
      ),
    );
  }
}
