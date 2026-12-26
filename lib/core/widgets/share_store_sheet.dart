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
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_network_image.dart';

Future<void> showShareStoreSheet(
  BuildContext context,
  WidgetRef ref, {
  required String sellerId,
  required String storeName,
  String? logoUrl,
}) async {
  final link = ref.read(
    shareLinkProvider((productId: null, sellerId: sellerId, userId: null)),
  );
  if (link == null) return;

  await _showShareSheet(
    context,
    name: storeName,
    avatarUrl: logoUrl,
    link: link,
    shareText: 'Mira la tienda $storeName en Jast: $link',
    copyWhat: 'la tienda',
    qrFilePrefix: 'Jast-tienda',
  );
}

Future<void> showShareProfileSheet(
  BuildContext context,
  WidgetRef ref, {
  required String userId,
  required String name,
  String? avatarUrl,
}) async {
  final link = ref.read(
    shareLinkProvider((productId: null, sellerId: null, userId: userId)),
  );
  if (link == null) return;

  await _showShareSheet(
    context,
    name: name,
    avatarUrl: avatarUrl,
    link: link,
    shareText: 'Mira los videos de $name en Jast: $link',
    copyWhat: 'el perfil',
    qrFilePrefix: 'Jast-perfil',
  );
}

Future<void> _showShareSheet(
  BuildContext context, {
  required String name,
  required String? avatarUrl,
  required String link,
  required String shareText,
  required String copyWhat,
  required String qrFilePrefix,
}) async {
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
          backgroundColor: AppColors.surface.withAlpha(0),
          body: _ShareSheet(
            name: name,
            avatarUrl: avatarUrl,
            link: link,
            shareText: shareText,
            copyWhat: copyWhat,
            qrFilePrefix: qrFilePrefix,
          ),
        ),
      ),
    ),
  );
}

class _ShareSheet extends StatefulWidget {
  const _ShareSheet({
    required this.name,
    required this.avatarUrl,
    required this.link,
    required this.shareText,
    required this.copyWhat,
    required this.qrFilePrefix,
  });

  final String name;
  final String? avatarUrl;
  final String link;
  final String shareText;
  final String copyWhat;
  final String qrFilePrefix;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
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
        text: widget.shareText,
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
        name: '${widget.qrFilePrefix}-${DateTime.now().millisecondsSinceEpoch}',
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
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipOval(
              child: AppNetworkImage(
                url: widget.avatarUrl,
                width: 52,
                height: 52,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              widget.name,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            RepaintBoundary(
              key: _qrKey,
              child: QrImageView(
                data: widget.link,
                size: 244,
                padding: const EdgeInsets.all(AppSpacing.lg + AppSpacing.xs),
                backgroundColor: AppColors.surface,
                errorCorrectionLevel: QrErrorCorrectLevel.H,
                embeddedImage: const AssetImage('assets/branding/app_icon.png'),
                embeddedImageStyle: QrEmbeddedImageStyle(
                  size: Size.square(34),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SelectableText(widget.link, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await copyShareLink(context, widget.link, what: widget.copyWhat);
                    } catch (_) {
                      _notice('No se pudo copiar el enlace.');
                    }
                  },
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Copiar enlace'),
                ),
                Builder(
                  builder: (buttonContext) => FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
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
