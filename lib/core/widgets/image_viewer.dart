import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'app_network_image.dart';

class ZoomImage extends StatelessWidget {
  const ZoomImage({super.key, required this.urls, required this.child, this.index = 0});
  final List<String> urls;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty || urls[index].trim().isEmpty) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => ImageViewer(urls: urls, index: index),
      )),
      child: child,
    );
  }
}

class ImageViewer extends StatefulWidget {
  const ImageViewer({super.key, required this.urls, this.index = 0});
  final List<String> urls;
  final int index;

  @override
  State<ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<ImageViewer> {
  late int _current = widget.index;
  late final _pages = PageController(initialPage: _current);
  final _zoom = TransformationController();
  bool _zoomed = false;
  Offset? _start;

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.liveBackdrop,
    appBar: AppBar(
      backgroundColor: AppColors.liveBackdrop,
      foregroundColor: AppColors.textInverse,
      shape: const Border(),
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: const CloseButton(color: Colors.white),
      title: Text('${_current + 1} / ${widget.urls.length}',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.textInverse)),
      centerTitle: true,
    ),
    body: Listener(
      onPointerDown: (event) => _start = _zoomed || _start != null ? null : event.position,
      onPointerCancel: (_) => _start = null,
      onPointerUp: (event) {
        final start = _start;
        _start = null;
        if (start == null || _zoomed) return;
        final delta = event.position - start;
        if (delta.dy > 100 && delta.dy > delta.dx.abs() * 2) Navigator.pop(context);
      },
      child: PageView.builder(
        controller: _pages,
        physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
        itemCount: widget.urls.length,
        onPageChanged: (i) => setState(() => _current = i),
        itemBuilder: (_, i) => InteractiveViewer(
          transformationController: i == _current ? _zoom : null,
          maxScale: 5,
          panEnabled: _zoomed,
          onInteractionEnd: (_) {
            final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.001;
            if (_zoomed != zoomed) setState(() => _zoomed = zoomed);
          },
          child: AppNetworkImage(url: widget.urls[i], fit: BoxFit.contain),
        ),
      ),
    ),
  );
}
