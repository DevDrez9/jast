import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/models/zone_models.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/v4/qr_code_view.dart';

final _labelProvider = FutureProvider.autoDispose.family<PackageLabelDto, String>((ref, orderId) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).packageLabel(orderId);
});

/// Etiqueta del paquete (`GET /orders/:id/label`): QR cifrado + franjas con
/// el color y el código de la zona de entrega. La tienda la imprime y la
/// pega; el repartidor la escanea al recoger y el depósito al recibir.
/// Reimprimir (`?reprint=true`) invalida la etiqueta anterior.
class PackageLabelScreen extends ConsumerWidget {
  const PackageLabelScreen({super.key, required this.orderId});
  final String orderId;

  Future<void> _reprint(BuildContext context, WidgetRef ref) async {
    final ok = await v4Confirm(
      context,
      title: '¿Reimprimir la etiqueta?',
      message: 'La etiqueta anterior deja de valer: si ya la pegaste, reemplázala por la nueva.',
      confirm: 'Reimprimir',
    );
    if (!ok || !context.mounted) return;
    final error = await apiTry(() => ref.read(v4RepositoryProvider).packageLabel(orderId, reprint: true));
    ref.invalidate(_labelProvider(orderId));
    if (context.mounted) v4Snack(context, error, 'Nueva etiqueta generada');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = ref.watch(_labelProvider(orderId));
    return Scaffold(
      appBar: AppBar(title: const Text('Etiqueta del paquete')),
      body: V4Async<PackageLabelDto>(
        value: label,
        onRetry: () => ref.invalidate(_labelProvider(orderId)),
        builder: (l) => ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            Center(child: LabelPreview(label: l)),
            const SizedBox(height: AppSpacing.lg),
            const V4Notice(
              icon: Icons.tips_and_updates_outlined,
              text: 'Imprímela en blanco y negro o a color y pégala en un lado plano del paquete. '
                  'No la cubras con cinta brillante encima del QR.',
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(text: 'Imprimir o guardar PDF', icon: Icons.print_outlined, onPressed: () => printLabel(l)),
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: () => _reprint(context, ref),
              icon: const Icon(Icons.autorenew, size: 18),
              label: Text('Reimprimir (versión ${l.labelVersion + 1})'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vista de la etiqueta (300×440, como `labelSvg`).
class LabelPreview extends StatelessWidget {
  const LabelPreview({super.key, required this.label});
  final PackageLabelDto label;

  @override
  Widget build(BuildContext context) {
    final p = label.print;
    final zoneColor = Color(hexToArgb(p.zoneColor ?? label.zone?.color ?? '#263238'));
    final zoneText = Color(hexToArgb(label.zone?.textColor ?? '#FFFFFF', fallback: 0xFFFFFFFF));
    final priority = p.deliveryType == DeliveryType.priority;
    Widget stripe(String text) => Container(
          height: 44,
          color: zoneColor,
          alignment: Alignment.center,
          child: Text(text, style: TextStyle(color: zoneText, fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: 2)),
        );
    return Container(
      width: 300,
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black26), borderRadius: BorderRadius.circular(4)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          stripe('${p.zoneCode ?? '—'}  ·  ${(p.zoneName ?? '').toUpperCase()}'),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                if (priority)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    color: Colors.black,
                    child: const Text('PRIORITARIO', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                  ),
                QrCodeView(code: label.code, imageBase64: label.qrImageBase64, size: 180),
                const SizedBox(height: 8),
                Text('#${p.shortId}  ·  v${label.labelVersion}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Colors.black)),
                const SizedBox(height: 4),
                Text(p.route, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                const Divider(color: Colors.black26),
                Text(p.storeName, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black)),
                Text(
                  '${p.quantity} × ${p.product}${p.size == null ? '' : ' · Talla ${p.size}'}',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                ),
              ],
            ),
          ),
          stripe(p.zoneCode ?? '—'),
        ],
      ),
    );
  }
}

/// PDF de 75×110 mm con la etiqueta (QR vectorial).
Future<void> printLabel(PackageLabelDto l) async {
  final p = l.print;
  final zoneColor = PdfColor.fromInt(hexToArgb(p.zoneColor ?? l.zone?.color ?? '#263238'));
  final zoneText = PdfColor.fromInt(hexToArgb(l.zone?.textColor ?? '#FFFFFF', fallback: 0xFFFFFFFF));
  final doc = pw.Document(title: 'Etiqueta ${p.shortId}');
  pw.Widget stripe(String text) => pw.Container(
        height: 30,
        color: zoneColor,
        alignment: pw.Alignment.center,
        child: pw.Text(text, style: pw.TextStyle(color: zoneText, fontWeight: pw.FontWeight.bold, fontSize: 16)),
      );
  doc.addPage(
    pw.Page(
      pageFormat: const PdfPageFormat(75 * PdfPageFormat.mm, 110 * PdfPageFormat.mm, marginAll: 3 * PdfPageFormat.mm),
      build: (_) => pw.Column(
        children: [
          stripe('${p.zoneCode ?? '-'} · ${(p.zoneName ?? '').toUpperCase()}'),
          pw.SizedBox(height: 6),
          if (p.deliveryType == DeliveryType.priority)
            pw.Container(
              color: PdfColors.black,
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              child: pw.Text('PRIORITARIO', style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold)),
            ),
          pw.SizedBox(height: 4),
          pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: l.code, width: 130, height: 130),
          pw.SizedBox(height: 4),
          pw.Text('#${p.shortId} · v${l.labelVersion}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
          pw.Text(p.route, style: const pw.TextStyle(fontSize: 9), textAlign: pw.TextAlign.center),
          pw.Divider(),
          pw.Text(p.storeName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
          pw.Text('${p.quantity} x ${p.product}${p.size == null ? '' : ' · Talla ${p.size}'}', style: const pw.TextStyle(fontSize: 9), maxLines: 2),
          pw.Spacer(),
          stripe(p.zoneCode ?? '-'),
        ],
      ),
    ),
  );
  await Printing.layoutPdf(name: 'etiqueta-${p.shortId}.pdf', onLayout: (_) async => doc.save());
}
