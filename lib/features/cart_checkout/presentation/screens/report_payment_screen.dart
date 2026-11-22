import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/storage_repository.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/success_check.dart';

/// «Ya pagué»: el QR venció pero el comprador dice que pagó.
/// `GET /payment-intents/me/last-expired` → comprobante (`/storage/upload`,
/// context `documents`) → `POST /payment-intents/:id/report-payment`.
/// Solo el último QR vencido y hasta 7 días después.
class ReportPaymentScreen extends ConsumerStatefulWidget {
  const ReportPaymentScreen({super.key});

  @override
  ConsumerState<ReportPaymentScreen> createState() => _ReportPaymentScreenState();
}

class _ReportPaymentScreenState extends ConsumerState<ReportPaymentScreen> {
  final _reference = TextEditingController();
  final _note = TextEditingController();
  String? _receipt;
  bool _sending = false;
  bool _sent = false;

  @override
  void dispose() {
    _reference.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _attach() async {
    try {
      final file = await pickPhoto();
      if (file == null || !mounted) return;
      if (AppEnv.useApi) {
        // POST /storage/upload (context: documents) → URL del comprobante.
        final url = await ref.read(storageRepositoryProvider).upload(file, UploadContext.documents);
        if (!mounted) return;
        setState(() => _receipt = url);
        return;
      }
      setState(() => _receipt = file.name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppEnv.useApi ? apiErrorText(e) : 'No se pudo abrir la galería')));
    }
  }

  Future<void> _send(String intentId) async {
    if (_reference.text.trim().isEmpty && _receipt == null) {
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agrega el número de transacción o una foto del comprobante')),
      );
      return;
    }
    setState(() => _sending = true);
    if (AppEnv.useMock) await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    final error = await ref.read(ordersProvider.notifier).reportPayment(
          intentId,
          reference: _reference.text,
          receiptUrl: _receipt,
          note: _note.text,
        );
    if (!mounted) return;
    setState(() {
      _sending = false;
      _sent = error == null;
    });
    if (error != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final infoAsync = ref.watch(lastExpiredProvider);
    final info = infoAsync.value;
    final textTheme = Theme.of(context).textTheme;

    if (_sent) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reportar pago')),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: [
            const SizedBox(height: AppSpacing.xl),
            const Center(child: SuccessCheck()),
            const SizedBox(height: AppSpacing.xl),
            Text('Lo estamos verificando', style: textTheme.displayMedium, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Soporte comparará tu pago con la pasarela. Si está, recuperamos tu compra (si aún hay stock) o te devolvemos el dinero. '
              'Te avisaremos por notificación.',
              style: textTheme.bodyLarge?.copyWith(color: AppColors.textTertiary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xxl),
            PrimaryButton(text: 'Ver mis compras', onPressed: () => context.go('/purchases')),
          ],
        ),
      );
    }

    if (info == null && infoAsync.isLoading) {
      return Scaffold(appBar: AppBar(title: const Text('Reportar pago')), body: const Center(child: CircularProgressIndicator()));
    }
    if (info == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reportar pago')),
        body: const EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'No tienes QR vencidos',
          message: 'Si un QR vence después de que pagaste, aquí podrás reportarlo durante 7 días.',
        ),
      );
    }

    final intent = info.intent;
    return Scaffold(
      appBar: AppBar(title: const Text('Reportar pago')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  intent.purpose == PaymentPurpose.featured ? 'QR de destacado' : 'QR de tu compra',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(formatBs(intent.totalAmount, forceDecimals: true), style: AppTypography.price.copyWith(fontSize: 22)),
                const SizedBox(height: AppSpacing.xs),
                Text('Venció el ${formatDateTime(intent.qrExpiresAt)}', style: textTheme.bodySmall),
                Text('Código del QR: ${intent.id}', style: AppTypography.mono),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (!info.canReport)
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Text(info.reason ?? '', style: textTheme.bodyMedium?.copyWith(color: AppColors.warningDark)),
            )
          else ...[
            Text(
              'Si el dinero salió de tu cuenta, cuéntanos cómo pagaste. Un administrador lo verificará con la pasarela.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _reference,
              decoration: const InputDecoration(
                labelText: 'Número de transacción',
                hintText: 'Aparece en el comprobante de tu banco',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _attach,
              icon: Icon(_receipt == null ? Icons.add_photo_alternate_outlined : Icons.check_circle_outline),
              label: Text(_receipt == null ? 'Adjuntar foto del comprobante' : 'Comprobante adjunto'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _note,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nota (opcional)', hintText: 'Ej. pagué a las 15:02 desde BNB'),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      bottomNavigationBar: info.canReport
          ? SafeArea(
              minimum: const EdgeInsets.all(AppSpacing.margin),
              child: PrimaryButton(text: 'Enviar reporte', isLoading: _sending, onPressed: () => _send(intent.id)),
            )
          : null,
    );
  }
}
