import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/primary_button.dart';

class StoreBannerCropScreen extends StatefulWidget {
  const StoreBannerCropScreen({
    super.key,
    required this.bytes,
    required this.imageRatio,
  });

  final Uint8List bytes;
  final double imageRatio;

  @override
  State<StoreBannerCropScreen> createState() => _StoreBannerCropScreenState();
}

class _StoreBannerCropScreenState extends State<StoreBannerCropScreen> {
  final _crop = GlobalKey();
  final _transform = TransformationController();
  double? _viewportWidth;
  bool _capturing = false;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    setState(() => _capturing = true);
    try {
      final boundary = _crop.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: boundary.size.width <= 500 ? 3 : 1);
      try {
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        if (mounted) Navigator.of(context).pop(png?.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _capturing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo recortar la portada. Int?ntalo de nuevo.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Recortar portada')),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.margin),
        child: Column(
          children: [
            const Text('Mueve o ampl?a la foto para ajustar el recorte.'),
            Expanded(
              child: Center(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final height = math.min(constraints.maxWidth / 3, constraints.maxHeight).floorToDouble();
                    final width = height * 3;
                    final ratio = widget.imageRatio;
                    final imageWidth = ratio > 3 ? height * ratio : width;
                    final imageHeight = ratio > 3 ? height : width / ratio;
                    if (_viewportWidth != width) {
                      _viewportWidth = width;
                      _transform.value = Matrix4.translationValues(
                        (width - imageWidth) / 2, (height - imageHeight) / 2, 0,
                      );
                    }
                    return SizedBox(
                      width: width,
                      height: height,
                      child: RepaintBoundary(
                        key: _crop,
                        child: InteractiveViewer(
                          constrained: false,
                          transformationController: _transform,
                          minScale: 1,
                          maxScale: 4,
                          child: Image.memory(
                            widget.bytes,
                            width: imageWidth,
                            height: imageHeight,
                            fit: BoxFit.fill,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            PrimaryButton(
              text: 'Usar portada',
              isLoading: _capturing,
              onPressed: _capturing ? null : _capture,
            ),
          ],
        ),
      ),
    ),
  );
}
