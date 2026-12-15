import 'package:flutter/material.dart';

import '../../core/constants/app_enums.dart';
import '../../core/network/dto/payment_qr.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_network_image.dart';

class StorePaymentActions extends StatelessWidget {
  const StorePaymentActions({
    super.key,
    required this.asStore,
    required this.stage,
    required this.busy,
    required this.onSendQr,
    this.onSendProof,
    required this.onMarkPaid,
  });

  final bool asStore;
  final ChatStage? stage;
  final bool busy;
  final VoidCallback onSendQr;
  final VoidCallback? onSendProof;
  final VoidCallback onMarkPaid;

  @override
  Widget build(BuildContext context) {
    if ((!asStore && onSendProof == null) ||
        stage == null ||
        stage == ChatStage.ventaConcluida ||
        stage == ChatStage.cerradoDisputa) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        if (busy) const LinearProgressIndicator(),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            if (!asStore)
              TextButton.icon(
                onPressed: busy ? null : onSendProof,
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Enviar comprobante'),
              )
            else ...[
              TextButton.icon(
                onPressed: busy ? null : onSendQr,
                icon: const Icon(Icons.qr_code_outlined),
                label: const Text('Enviar QR'),
              ),
              TextButton.icon(
                onPressed: busy ? null : onMarkPaid,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Marcar como pagado'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class PaymentQrMessage extends StatelessWidget {
  const PaymentQrMessage({
    super.key,
    required this.qr,
    required this.foreground,
  });

  final PaymentQrDto qr;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final url = qr.imageUrl;
    final expiry = qr.formattedExpiry;
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (url != null && url.isNotEmpty) PaymentQrImage(url: url),
        Text(
          expiry == null ? 'QR de pago' : 'QR de pago · vence el $expiry',
          style: theme.bodyMedium?.copyWith(color: foreground),
        ),
        if (qr.isExpiredAt(DateTime.now()))
          Text(
            'QR vencido',
            style: theme.labelLarge?.copyWith(color: foreground),
          ),
      ],
    );
  }
}

class PaymentProofMessage extends StatelessWidget {
  const PaymentProofMessage({super.key, required this.imageUrl, required this.foreground});

  final String? imageUrl;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    const title = 'Comprobante de pago';
    final url = imageUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (url != null && url.isNotEmpty) PaymentQrImage(url: url, title: title),
        Text(title, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: foreground)),
      ],
    );
  }
}

class PaymentQrImage extends StatelessWidget {
  const PaymentQrImage({super.key, required this.url, this.title = 'QR de pago'});

  final String url;
  final String title;

  Widget _image({double? size}) {
    if (url.startsWith('data:image/')) {
      final bytes = Uri.tryParse(url)?.data?.contentAsBytes();
      if (bytes != null) {
        return Image.memory(bytes, width: size, height: size, fit: BoxFit.contain);
      }
    }
    return AppNetworkImage(url: url, width: size, height: size, fit: BoxFit.contain);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Ampliar $title',
    button: true,
    child: InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            appBar: AppBar(title: Text(title)),
            body: SafeArea(
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(child: _image()),
              ),
            ),
          ),
        ),
      ),
      child: _image(size: 200),
    ),
  );
}
