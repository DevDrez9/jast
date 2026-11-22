import 'package:flutter/material.dart';
import '../theme/app_motion.dart';

/// "Bump" de escala 1 → 1.15 → 1 cuando [value] sube (algo se agregó).
/// Nunca en loop (skill jota-motion, mapa de oportunidades).
class BumpOnIncrease extends StatefulWidget {
  const BumpOnIncrease({super.key, required this.value, required this.child});
  final num value;
  final Widget child;

  @override
  State<BumpOnIncrease> createState() => _BumpOnIncreaseState();
}

class _BumpOnIncreaseState extends State<BumpOnIncrease>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppMotion.fast);

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 1.15).chain(CurveTween(curve: AppMotion.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.15, end: 1.0).chain(CurveTween(curve: AppMotion.easeInOut)),
      weight: 60,
    ),
  ]).animate(_controller);

  @override
  void didUpdateWidget(BumpOnIncrease oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value > oldWidget.value && !AppMotion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}
