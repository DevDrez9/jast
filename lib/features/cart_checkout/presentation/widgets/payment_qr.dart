import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class PaymentQrView extends StatelessWidget {
  const PaymentQrView({super.key, this.data});

  final String? data;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 220,
      height: 220,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.secondary, width: 2),
      ),
      child: _PaymentQrImage(data: data),
    ),
  );
}

/// Guarda el QR en la galería (paquete `gal`) para abrirlo desde la app del
/// banco: casi siempre se compra y se paga en el mismo teléfono.
class PaymentQrSaveButton extends StatefulWidget {
  const PaymentQrSaveButton({
    super.key,
    required this.data,
    required this.name,
  });
  final String data;
  final String name;

  @override
  State<PaymentQrSaveButton> createState() => _PaymentQrSaveButtonState();
}

class _PaymentQrSaveButtonState extends State<PaymentQrSaveButton> {
  bool _saving = false;

  Future<Uint8List> _bytes() async {
    final raw = widget.data;
    if (raw.startsWith('http')) {
      final data = await NetworkAssetBundle(Uri.parse(raw)).load(raw);
      return data.buffer.asUint8List();
    }
    return base64Decode(raw.startsWith('data:') ? raw.split(',').last : raw);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (!await Gal.hasAccess(toAlbum: true)) {
        await Gal.requestAccess(toAlbum: true);
      }
      await Gal.putImageBytes(await _bytes(), name: widget.name, album: 'Jast');
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'QR guardado en la galería (álbum Jast). Ábrelo desde la app de tu banco.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo guardar el QR. Revisa el permiso de fotos.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: _saving ? null : _save,
    icon: _saving
        ? const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.download_outlined, size: 18),
    label: const Text('Guardar QR en la galería'),
  );
}

/// QR del backend: `qrImageBase64` (con o sin prefijo `data:`) o una URL.
class _PaymentQrImage extends StatelessWidget {
  const _PaymentQrImage({this.data});
  final String? data;

  @override
  Widget build(BuildContext context) {
    final raw = data;
    const placeholder = FittedBox(
      child: Icon(Icons.qr_code_2, color: AppColors.secondary),
    );
    if (raw == null || raw.isEmpty) return placeholder;
    if (raw.startsWith('http')) {
      return Image.network(
        raw,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }
    try {
      final b64 = raw.startsWith('data:') ? raw.split(',').last : raw;
      return Image.memory(
        base64Decode(b64),
        fit: BoxFit.contain,
        gaplessPlayback: true,
      );
    } catch (_) {
      return placeholder;
    }
  }
}
