import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../theme/app_motion.dart';

/// Feedback al presionar (escala 0.97 en 120ms) para tarjetas, filas y chips.
/// Usa Listener para que la escala aparezca al instante al tocar y se suelte
/// si el dedo empieza a hacer scroll (skill jota-motion §7).
class JotaPressable extends StatefulWidget {
  const JotaPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.97,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final String? semanticLabel;

  @override
  State<JotaPressable> createState() => _JotaPressableState();
}

class _JotaPressableState extends State<JotaPressable> {
  bool _pressed = false;
  Offset? _downPosition;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  void _setPressed(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduced(context);

    return Semantics(
      button: _enabled,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: Listener(
        onPointerDown: _enabled
            ? (event) {
                _downPosition = event.position;
                _setPressed(true);
              }
            : null,
        onPointerMove: _enabled
            ? (event) {
                final start = _downPosition;
                if (start != null &&
                    (event.position - start).distance > kTouchSlop) {
                  _setPressed(false);
                }
              }
            : null,
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          child: AnimatedScale(
            scale: _pressed && !reduce ? widget.scale : 1.0,
            duration: AppMotion.press,
            curve: AppMotion.easeOut,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
