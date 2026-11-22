import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/providers/reviews_provider.dart';
import '../../../../core/providers/support_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_badge.dart';
import 'admin_tickets_screen.dart';
import '../../../admin/presentation/screens/admin_payment_reports_screen.dart';

extension on ResolutionAction {
  String get label => switch (this) {
        ResolutionAction.refundBuyer => 'Reembolso total al comprador',
        ResolutionAction.partialRefund => 'Reembolso parcial (el resto al vendedor)',
        ResolutionAction.releaseToSeller => 'Liberar el pago al vendedor',
        ResolutionAction.removeReview => 'Ocultar la reseña',
        ResolutionAction.dismiss => 'Desestimar (solo cerrar)',
      };

  String message(double? amount) => switch (this) {
        ResolutionAction.refundBuyer => 'Revisamos tu caso y aprobamos el reembolso total. Lo verás en tu cuenta en 24 a 72 horas hábiles.',
        ResolutionAction.partialRefund =>
          'Revisamos tu caso y aprobamos un reembolso parcial de ${formatBs(amount ?? 0)}. El resto se liberó al vendedor.',
        ResolutionAction.releaseToSeller => 'Revisamos tu caso y el pedido se considera entregado conforme. El pago se liberó al vendedor.',
        ResolutionAction.removeReview => 'Revisamos la reseña reportada y la ocultamos.',
        ResolutionAction.dismiss => 'Revisamos tu reporte y no se requiere ninguna acción adicional. Gracias por avisarnos.',
      };
}

/// Detalle y resolución de un ticket (`PATCH /support/ticket/:id/resolve`).
/// Tickets de orden: reembolso total/parcial, liberar o desestimar.
/// Reportes de reseña: ocultar o desestimar.
class AdminTicketDetailScreen extends ConsumerStatefulWidget {
  const AdminTicketDetailScreen({super.key, required this.ticketId});

  final String ticketId;

  @override
  ConsumerState<AdminTicketDetailScreen> createState() => _AdminTicketDetailScreenState();
}

class _AdminTicketDetailScreenState extends ConsumerState<AdminTicketDetailScreen> {
  ResolutionAction? _resolution;
  final _amountController = TextEditingController();

  /// GENERAL: la respuesta que ve el usuario (obligatoria).
  final _noteController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// «Otro problema» (GENERAL): se cierra con una nota, sin acciones de
  /// dinero (`DISMISS` + `resolutionNote`).
  Future<void> _answerGeneral(SupportTicket t) async {
    final note = _noteController.text.trim();
    if (note.isEmpty) return;
    setState(() => _sending = true);
    final error = await ref.read(supportTicketsProvider.notifier).resolve(t.id, ResolutionAction.dismiss, note);
    if (!mounted) return;
    setState(() => _sending = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    HapticFeedback.mediumImpact();
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    messenger.showSnackBar(const SnackBar(content: Text('Respuesta enviada. El usuario la ve en Mis reclamos.')));
  }

  List<ResolutionAction> _actionsFor(SupportTicket t) => t.isReviewReport
      ? const [ResolutionAction.removeReview, ResolutionAction.dismiss]
      : t.orderId != null
          ? const [
              ResolutionAction.refundBuyer,
              ResolutionAction.partialRefund,
              ResolutionAction.releaseToSeller,
              ResolutionAction.dismiss,
            ]
          : const [ResolutionAction.dismiss];

  Future<void> _resolve(SupportTicket t) async {
    final r = _resolution;
    if (r == null) return;
    final amount = double.tryParse(_amountController.text.replaceAll(',', '.'));
    final error = await ref.read(supportTicketsProvider.notifier).resolve(
          t.id,
          r,
          r.message(amount),
          amountToRefund: r == ResolutionAction.partialRefund ? amount : null,
        );
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    HapticFeedback.mediumImpact();
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    messenger.showSnackBar(SnackBar(content: Text('Ticket #${formatShortId(t.id)} resuelto')));
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(ticketByIdProvider(widget.ticketId));
    final textTheme = Theme.of(context).textTheme;

    if (t == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ticket')),
        body: const EmptyState(icon: Icons.inbox_outlined, title: 'Ticket no encontrado', message: 'Puede que ya se haya cerrado.'),
      );
    }

    if (t.orderId != null) ref.watch(orderLoaderProvider(t.orderId!)); // API: GET /orders/:id
    final order = t.orderId == null ? null : ref.watch(orderByIdProvider(t.orderId!));
    final resolved = t.status == SupportTicketStatus.resolved || t.status == SupportTicketStatus.closed;

    Widget card({required Widget child}) => Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: child,
        );

    return Scaffold(
      appBar: AppBar(title: Text('Ticket #${formatShortId(t.id)}')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusBadge(text: t.status.label, type: ticketStatusBadge(t.status)),
                    const SizedBox(width: AppSpacing.sm),
                    StatusBadge(text: 'Prioridad ${t.priority.toLowerCase()}', type: priorityBadge(t.priority)),
                    const Spacer(),
                    Text(formatRelative(t.createdAt), style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(shortenUuids(t.title), style: textTheme.headlineMedium),
                // `reason` y `description` suelen venir iguales («Otro»,
                // auto-disputas): no repetir el mismo texto.
                if (t.reason.trim().isNotEmpty && t.reason.trim() != t.description.trim()) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(t.reason, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(shortenUuids(t.description), style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
                if (t.imageUrls.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('Evidencia', style: textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final url in t.imageUrls)
                        GestureDetector(
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (ctx) => Dialog(
                              child: InteractiveViewer(child: AppNetworkImage(url: url, width: 360, height: 480, fit: BoxFit.contain)),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            child: AppNetworkImage(url: url, width: 88, height: 88, iconSize: 20),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text('Reportado por ${t.userName}', style: textTheme.labelMedium),
                if (t.isGeneral && (t.userContact ?? '').isNotEmpty)
                  Text(formatPhonesIn(t.userContact!), style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                if (t.isGeneral && t.shopName != null)
                  Text('Tienda: ${t.shopName}', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                if (t.reviewId != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('Reseña reportada', style: textTheme.labelLarge),
                  Text(
                    [
                      for (final r in ref.watch(reviewsProvider))
                        if (r.id == t.reviewId) '${r.authorName} (${r.rating}★): "${r.comment}"',
                    ].firstOrNull ?? 'La reseña ya no está visible.',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ],
            ),
          ),
          if (t.isPaymentReport) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => AdminPaymentIntentScreen(intentId: t.paymentIntentId!, ticketId: t.id)),
              ),
              icon: const Icon(Icons.receipt_long_outlined),
              label: Text('Verificar pago del QR ${t.paymentIntentId}'),
            ),
          ],
          if (t.orderId != null) ...[
            const SizedBox(height: AppSpacing.md),
            card(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(formatOrderCode(t.orderId!), style: AppTypography.mono),
                        if (t.shopName != null) Text(t.shopName!, style: textTheme.bodyMedium),
                        if (order != null) StatusBadge.payment(order.paymentStatus),
                      ],
                    ),
                  ),
                  if (t.amount != null) Text(formatBs(t.amount!), style: AppTypography.price),
                  if (order != null)
                    IconButton(
                      tooltip: 'Ver pedido',
                      onPressed: () => context.push('/orders/${order.id}?as=admin'),
                      icon: const Icon(Icons.chevron_right),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (resolved)
            card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Resolución', style: textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.sm),
                  Text(t.resolution ?? 'Cerrado', style: textTheme.bodyMedium),
                  if (t.refundedAmount != null || t.resolvedAt != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      [
                        if (t.refundedAmount != null) 'Reembolsado: ${formatBs(t.refundedAmount!)}',
                        if (t.resolvedAt != null) 'Resuelto el ${formatDateTime(t.resolvedAt!)}',
                      ].join(' · '),
                      style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                    ),
                  ],
                ],
              ),
            )
          else if (t.isGeneral)
            card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Responder', style: textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'El usuario ve esta respuesta en «Mis reclamos» y le llega en la notificación. Al enviarla se cierra la consulta.',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _noteController,
                    maxLines: 4,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(hintText: 'Escribe la respuesta para el usuario'),
                  ),
                ],
              ),
            )
          else
            card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Resolver', style: textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.sm),
                  for (final r in _actionsFor(t))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        _resolution == r ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: _resolution == r ? AppColors.primary : AppColors.textDisabled,
                      ),
                      title: Text(r.label, style: textTheme.labelLarge),
                      onTap: () => setState(() => _resolution = r),
                    ),
                  if (_resolution == ResolutionAction.partialRefund)
                    TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Monto a reembolsar (Bs)',
                        helperText: t.amount == null ? null : 'Menor a ${formatBs(t.amount!)}',
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: resolved
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.md, AppSpacing.margin, AppSpacing.md),
              child: SafeArea(
                top: false,
                child: t.isGeneral
                    ? PrimaryButton(
                        text: 'Responder y cerrar',
                        isLoading: _sending,
                        onPressed: _sending || _noteController.text.trim().isEmpty ? null : () => _answerGeneral(t),
                      )
                    : PrimaryButton(
                        text: 'Resolver ticket',
                        onPressed: _resolution == null ? null : () => _resolve(t),
                      ),
              ),
            ),
    );
  }
}
