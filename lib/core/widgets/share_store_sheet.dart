import 'dart:math' show min;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/share_provider.dart';
import 'app_network_image.dart';

Future<void> showShareStoreSheet(
  BuildContext context,
  WidgetRef ref, {
  required String sellerId,
  required String storeName,
  String? logoUrl,
}) async {
  final link = ref.read(shareLinkProvider((productId: null, sellerId: sellerId)));
  if (link == null) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => SizedBox(
      // Alto suficiente para QR, enlace y las tres acciones sin recortar;
      // en pantallas bajas se limita y el contenido se desplaza.
      height: min(640, MediaQuery.sizeOf(sheetContext).height * 0.9),
      child: ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: _ShareStoreSheet(storeName: storeName, logoUrl: logoUrl, link: link),
        ),
      ),
    ),
  );
}

class _ShareStoreSheet extends StatefulWidget {
  const _ShareStoreSheet({
    required this.storeName,
    required this.logoUrl,
    required this.link,
  });

  final String storeName;
  final String? logoUrl;
  final String link;

  @override
  State<_ShareStoreSheet> createState() => _ShareStoreSheetState();
}

class _ShareStoreSheetState extends State<_ShareStoreSheet> {
  final _qrKey = GlobalKey();
  bool _saving = false;

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _share(BuildContext buttonContext) async {
    try {
      final box = buttonContext.findRenderObject()! as RenderBox;
      await SharePlus.instance.share(ShareParams(
        text: 'Mira la tienda ${widget.storeName} en Jast: ${widget.link}',
        sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
      ));
    } catch (_) {
      _notice('No se pudo abrir la hoja para compartir.');
    }
  }

  Future<void> _saveQr() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final boundary =
          _qrKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final ByteData? png;
      try {
        png = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (png == null) throw StateError('No se pudo generar el PNG');
      if (!mounted) return;
      if (!await Gal.hasAccess() && !await Gal.requestAccess()) {
        _notice('Permite el acceso a fotos para guardar el QR.');
        return;
      }
      if (!mounted) return;
      await Gal.putImageBytes(
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        name: 'Jast-tienda-${DateTime.now().millisecondsSinceEpoch}',
      );
      _notice('QR guardado en la galería.');
    } catch (_) {
      _notice('No se pudo guardar el QR en la galería.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipOval(
              child: AppNetworkImage(
                url: widget.logoUrl,
                width: 52,
                height: 52,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.storeName,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            RepaintBoundary(
              key: _qrKey,
              child: QrImageView(
                data: widget.link,
                size: 244,
                padding: const EdgeInsets.all(20),
                backgroundColor: Colors.white,
                errorCorrectionLevel: QrErrorCorrectLevel.H,
                embeddedImage: const AssetImage('assets/branding/app_icon.png'),
                embeddedImageStyle: QrEmbeddedImageStyle(
                  size: Size.square(34),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SelectableText(widget.link, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await copyShareLink(context, widget.link, what: 'la tienda');
                    } catch (_) {
                      _notice('No se pudo copiar el enlace.');
                    }
                  },
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Copiar enlace'),
                ),
                Builder(
                  builder: (buttonContext) => FilledButton.icon(
                    onPressed: () => _share(buttonContext),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Compartir'),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _saveQr,
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('Guardar QR'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
