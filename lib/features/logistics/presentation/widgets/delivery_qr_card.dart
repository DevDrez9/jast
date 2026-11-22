import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/widgets/v4/qr_code_view.dart';

/// QR de entrega del comprador (`GET /orders/:id/delivery-qr`): de un solo
/// uso y vence a los 10 min. Se muestra cuando el envío ya está en camino;
/// el repartidor lo escanea en vez de pedir el PIN.
class DeliveryQrCard extends ConsumerStatefulWidget {
  const DeliveryQrCard({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<DeliveryQrCard> createState() => _DeliveryQrCardState();
}

class _DeliveryQrCardState extends ConsumerState<DeliveryQrCard> {
  DeliveryQrDto? _qr;
  String? _error;
  bool _loading = false;
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    DeliveryQrDto? qr;
    final error = await apiTry(() async => qr = await ref.read(v4RepositoryProvider).deliveryQr(widget.orderId));
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
      _qr = qr;
    });
    _ticker?.cancel();
    if (qr != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final qr = _qr;
    final remaining = qr == null ? 0 : qr.expiresAt.difference(DateTime.now()).inSeconds;
    final expired = qr != null && remaining <= 0;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.qr_code_2, color: AppColors.primaryDark),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text('Recibir con QR', style: text.headlineSmall)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Muéstrale este QR al repartidor cuando llegue. Es de un solo uso y vence en 10 minutos; también puedes darle tu PIN.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          if (qr != null && !expired) ...[
            Center(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                color: Colors.white,
                child: QrCodeView(code: qr.code, imageBase64: qr.qrImageBase64, size: 200),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: Text(
                'Vence en ${formatCountdown(remaining)}',
                style: text.labelLarge?.copyWith(color: remaining < 60 ? AppColors.warningDark : AppColors.textSecondary),
              ),
            ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(_error!, style: text.bodySmall?.copyWith(color: AppColors.errorDark)),
            ),
          OutlinedButton.icon(
            onPressed: _loading ? null : _load,
            icon: _loading
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(qr == null ? Icons.qr_code : Icons.refresh),
            label: Text(qr == null ? 'Mostrar QR de entrega' : (expired ? 'El QR venció: generar otro' : 'Generar otro QR')),
          ),
        ],
      ),
    );
  }
}
