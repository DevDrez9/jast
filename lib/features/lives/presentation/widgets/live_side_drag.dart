import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import 'live_glass.dart';

/// Ocupa el espacio bajo la cabecera. Solo compite por el eje horizontal.
class LiveSideDrag extends StatefulWidget {
  const LiveSideDrag({
    super.key,
    required this.commentsOpen,
    required this.panelOpen,
    required this.onComments,
    required this.onPanel,
    required this.chatWidth,
    required this.body,
    required this.panel,
    this.panelWidth,
    this.padding = 0,
    this.bottom = 0,
  });

  final bool commentsOpen, panelOpen;
  final ValueChanged<bool> onComments, onPanel;
  final double? panelWidth;
  final double chatWidth, padding, bottom;
  final Widget Function(Widget Function(Widget) chat, bool showActions) body;
  final WidgetBuilder panel;

  @override
  State<LiveSideDrag> createState() => _LiveSideDragState();
}

class _LiveSideDragState extends State<LiveSideDrag>
    with TickerProviderStateMixin {
  late final _comments = AnimationController(
    vsync: this,
    value: widget.commentsOpen ? 1 : 0,
  );
  late bool _panelVisible = widget.panelOpen;
  late final _panel = AnimationController(
    vsync: this,
    value: widget.panelOpen ? 1 : 0,
  )..addListener(_updateVisibility);

  // Solo reconstruimos las acciones al entrar o salir del área visible.
  void _updateVisibility() {
    final visible = _panel.value > 0;
    if (visible != _panelVisible) {
      setState(() => _panelVisible = visible);
    }
  }

  @override
  void dispose() {
    _comments.dispose();
    _panel.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(LiveSideDrag oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.commentsOpen != oldWidget.commentsOpen) {
      _animate(_comments, widget.commentsOpen);
    }
    if (widget.panelOpen != oldWidget.panelOpen) {
      _animate(_panel, widget.panelOpen);
    }
  }

  void _animate(AnimationController controller, bool open) {
    controller.animateTo(
      open ? 1 : 0,
      duration: AppMotion.of(
        context,
        open ? AppMotion.base : AppMotion.sheetOut,
      ),
      curve: AppMotion.sheet,
    );
  }

  Widget _drag(bool left, double width, Widget child, {bool edge = false}) {
    final controller = left ? _comments : _panel;
    final open = left ? widget.commentsOpen : widget.panelOpen;
    final direction = left ? 1 : -1;
    return GestureDetector(
      behavior: edge ? HitTestBehavior.translucent : HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: (_) => controller.stop(),
      onHorizontalDragUpdate: (event) {
        controller.value += event.delta.dx * direction / width;
      },
      onHorizontalDragCancel: () {
        if (!controller.isAnimating && controller.value != (open ? 1 : 0)) {
          _animate(controller, open);
        }
      },
      onHorizontalDragEnd: (event) {
        final speed = (event.primaryVelocity ?? 0) * direction;
        final target = speed.abs() >= 700
            ? speed > 0
            : open
            ? controller.value >= 2 / 3
            : controller.value > 1 / 3;
        if (target == open) {
          _animate(controller, open);
        } else {
          (left ? widget.onComments : widget.onPanel)(target);
        }
      },
      child: child,
    );
  }

  Widget _edge(bool left, double width) {
    final insets = MediaQuery.systemGestureInsetsOf(context);
    // Android reserva ambos bordes para Atrás. Cupertino usa 20 dp a la
    // izquierda aunque iOS reporte cero. Descontamos el padding ya aplicado.
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final inset = left ? math.max(insets.left, ios ? 20.0 : 0.0) : insets.right;
    final offset = math.max(0.0, inset - widget.padding);
    return Positioned(
      key: ValueKey(left ? 'live-reopen-comments' : 'live-reopen-panel'),
      left: left ? offset : null,
      right: left ? null : offset,
      top: 0,
      bottom: widget.bottom,
      width: 32,
      child: _drag(
        left,
        width,
        left
            ? Center(
                child: GestureDetector(
                  onTap: () => widget.onComments(true),
                  child: const LiveGlass(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Icon(
                        Icons.chevron_right,
                        semanticLabel: 'Mostrar chat',
                      ),
                    ),
                  ),
                ),
              )
            : const SizedBox.expand(),
        edge: true,
      ),
    );
  }

  Widget _slide(bool left, double width, Widget child) {
    final controller = left ? _comments : _panel;
    return AnimatedBuilder(
      animation: controller,
      child: _drag(left, width, child),
      builder: (_, child) => Offstage(
        offstage:
            controller.value == 0 &&
            !(left ? widget.commentsOpen : widget.panelOpen),
        child: Transform.translate(
          offset: Offset((left ? -1 : 1) * width * (1 - controller.value), 0),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = widget.panelWidth ?? box.maxWidth * .8;
      final visible = _panelVisible || widget.panelOpen;
      final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
      return Stack(
        fit: StackFit.expand,
        children: [
          widget.body(
            (child) => _slide(true, widget.chatWidth, child),
            !visible,
          ),
          if (!widget.commentsOpen) _edge(true, widget.chatWidth),
          if (visible && !typing)
            Positioned(
              key: const ValueKey('live-side-panel'),
              right: 0,
              top: 0,
              bottom: widget.bottom,
              width: width,
              child: _slide(false, width, widget.panel(context)),
            ),
          if (!widget.panelOpen && !typing) _edge(false, width),
        ],
      );
    },
  );
}
