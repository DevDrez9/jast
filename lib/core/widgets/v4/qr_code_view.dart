import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../theme/app_colors.dart';

/// QR de JOTA (etiqueta del paquete o QR de entrega). Usa el PNG que manda
/// el backend (`qrImageBase64`); si no llega o no se puede leer, lo dibuja
/// a partir de [code] (así funciona también en el modo demo).
class QrCodeView extends StatelessWidget {
  const QrCodeView({super.key, required this.code, this.imageBase64, this.size = 200});

  final String code;
  final String? imageBase64;
  final double size;

  @override
  Widget build(BuildContext context) {
    final drawn = QrImageView(
      data: code,
      size: size,
      padding: EdgeInsets.zero,
      backgroundColor: Colors.white,
      eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.secondary),
      dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.secondary),
    );
    final raw = imageBase64;
    if (raw == null || raw.isEmpty) return drawn;
    try {
      final b64 = raw.startsWith('data:') ? raw.split(',').last : raw;
      final bytes = base64Decode(b64);
      if (bytes.length < 64) return drawn; // placeholder del demo
      return Image.memory(bytes, width: size, height: size, fit: BoxFit.contain, gaplessPlayback: true, errorBuilder: (_, __, ___) => drawn);
    } catch (_) {
      return drawn;
    }
  }
}
