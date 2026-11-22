import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_motion.dart';

/// Entrada única (fade + 8px hacia arriba) con retraso opcional para stagger.
/// Solo en la primera carga visible; nunca en ítems que aparecen por scroll.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offsetY = 8,
    this.enabled = true,
  });

  final Widget child;
  final Duration delay;
  final double offsetY;
  final bool enabled;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppMotion.base);
  late final Animation<double> _curve =
      CurvedAnimation(parent: _controller, curve: AppMotion.easeOut);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) {
      _controller.value = 1;
      return;
    }
    _timer = Timer(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduced(context);
    return FadeTransition(
      opacity: _curve,
      child: reduce
          ? widget.child
          : AnimatedBuilder(
              animation: _curve,
              child: widget.child,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, (1 - _curve.value) * widget.offsetY),
                child: child,
              ),
            ),
    );
  }
}
