import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/providers/support_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/status_badge.dart';

/// Pagos por verificar (`GET /support/tickets?entityType=PAYMENT`): el
/// comprador dice que pagó un QR vencido. El admin compara con la pasarela
/// (`GET /admin/payment-intents/:id`) y verifica o rechaza.
class AdminPaymentReportsScreen extends ConsumerWidget {
  const AdminPaymentReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(supportTicketsLoaderProvider); // API: GET /support/tickets
    final reports = ref.watch(paymentReportsProvider);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Pagos por verificar')),
      body: reports.isEmpty
          ? const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Sin reportes de pago',
              message: 'Cuando un comprador reporte que pagó un QR vencido, aparecerá aquí.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.margin),
              itemCount: reports.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, i) {
                final t = reports[i];
                final intent = ref.watch(intentByIdProvider(t.paymentIntentId!));
                return Card(
                  child: ListTile(
                    title: Text('${t.userName} · ${formatBs(t.amount ?? 0)}'),
                    subtitle: Text(
                      [
                        'QR ${t.paymentIntentId}',
                        if (t.paymentReference != null) 'Ref. ${t.paymentReference}',
                        if (t.receiptUrl != null) 'Con comprobante',
                        formatRelative(t.createdAt),
                      ].join(' · '),
                      style: textTheme.bodySmall,
                    ),
                    trailing: t.isOpen
                        ? const StatusBadge(text: 'Por verificar', type: BadgeType.warning)
                        : StatusBadge(text: intent?.status.label ?? 'Cerrado', type: intent?.status.badge ?? BadgeType.neutral),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => AdminPaymentIntentScreen(intentId: t.paymentIntentId!, ticketId: t.id)),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

/// `GET /admin/payment-intents/:id` + `verify` / `reject-report`.
class AdminPaymentIntentScreen extends ConsumerStatefulWidget {
  const AdminPaymentIntentScreen({super.key, required this.intentId, required this.ticketId});
  final String intentId;
  final String ticketId;

  @override
  ConsumerState<AdminPaymentIntentScreen> createState() => _AdminPaymentIntentScreenState();
}

class _AdminPaymentIntentScreenState extends ConsumerState<AdminPaymentIntentScreen> {
  final _reference = TextEditingController();
  final _amount = TextEditingController();
  bool _refundOnly = false;
  String? _message;

  @override
  void dispose() {
    _reference.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final amount = double.tryParse(_amount.text.replaceAll(',', '.'));
    if (_reference.text.trim().isEmpty || amount == null) {
      setState(() => _message = 'Escribe la referencia y el monto que ves en la pasarela');
      return;
    }
    final (result, error) = await ref.read(ordersProvider.notifier).verifyPayment(
          widget.intentId,
          reference: _reference.text.trim(),
          amount: amount,
          refundOnly: _refundOnly,
        );
    if (!mounted) return;
    ref.invalidate(supportTicketsLoaderProvider);
    HapticFeedback.mediumImpact();
    setState(() => _message = error ??
        switch (result!) {
          VerifyResult.recovered => 'RECOVERED: se recuperó la compra.',
          VerifyResult.confirmed => 'CONFIRMED: el QR seguía vigente y se confirmó el pago.',
          VerifyResult.refunded => 'REFUNDED: se devolvió el dinero al comprador.',
        });
  }

  Future<void> _reject() async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rechazar el reporte'),
        content: TextField(
          controller: reason,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Ej. no encontramos un pago con esa referencia'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Rechazar')),
        ],
      ),
    );
    if (ok != true || reason.text.trim().isEmpty) return;
    final error = await ref.read(ordersProvider.notifier).rejectPaymentReport(widget.intentId, reason.text.trim());
    if (!mounted) return;
    ref.invalidate(supportTicketsLoaderProvider);
    setState(() => _message = error ?? 'Reporte rechazado. Avisamos al comprador.');
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(adminIntentLoaderProvider(widget.intentId)).isLoading; // API: GET /admin/payment-intents/:id
    final intent = ref.watch(intentByIdProvider(widget.intentId));
    final ticket = ref.watch(ticketByIdProvider(widget.ticketId));
    final orders = ref.watch(ordersOfIntentProvider(widget.intentId));
    final textTheme = Theme.of(context).textTheme;
    if (intent == null && loading) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    if (intent == null) {
      return Scaffold(appBar: AppBar(), body: const EmptyState(icon: Icons.qr_code_2, title: 'QR no encontrado', message: ''));
    }
    final open = ticket?.isOpen ?? false;
    return Scaffold(
      appBar: AppBar(title: Text('QR ${intent.id}')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          Row(
            children: [
              Text(formatBs(intent.totalAmount, forceDecimals: true), style: AppTypography.price.copyWith(fontSize: 22)),
              const Spacer(),
              StatusBadge(text: intent.status.label, type: intent.status.badge),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${intent.purpose == PaymentPurpose.featured ? 'Destacado' : 'Compra'} · creado ${formatDateTime(intent.createdAt)} · venció ${formatDateTime(intent.qrExpiresAt)}',
            style: textTheme.bodySmall,
          ),
          for (final o in orders) Text('• ${o.unitCount} x ${o.title} (${o.sellerName})', style: textTheme.bodySmall),
          if (ticket != null) ...[
            const Divider(height: AppSpacing.xl),
            Text('Reporte del usuario', style: textTheme.headlineSmall),
            Text(ticket.description, style: textTheme.bodyMedium),
            if (ticket.paymentReference != null) Text('Referencia: ${ticket.paymentReference}', style: AppTypography.mono),
            if (ticket.receiptUrl != null) Text('Comprobante: ${ticket.receiptUrl}', style: textTheme.bodySmall),
            if (ticket.resolution != null)
              Text('Resultado: ${ticket.resolution}', style: textTheme.bodyMedium?.copyWith(color: AppColors.primaryDark)),
          ],
          if (open) ...[
            const Divider(height: AppSpacing.xl),
            Text('Comparar con la pasarela', style: textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            TextField(controller: _reference, decoration: const InputDecoration(labelText: 'Referencia en la pasarela')),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Monto pagado (Bs)', hintText: intent.totalAmount.toStringAsFixed(2)),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _refundOnly,
              onChanged: (v) => setState(() => _refundOnly = v ?? false),
              title: const Text('Solo reembolsar'),
              subtitle: const Text('Devuelve el dinero aunque el monto no coincida'),
            ),
            Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: _reject, child: const Text('No está en la pasarela'))),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: FilledButton(onPressed: _verify, child: const Text('Verificar pago'))),
              ],
            ),
          ],
          if (_message != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(_message!, style: textTheme.bodyMedium?.copyWith(color: AppColors.primaryDark)),
          ],
        ],
      ),
    );
  }
}
