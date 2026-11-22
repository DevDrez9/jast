import 'package:flutter/material.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/primary_button.dart';

/// Bloque del comprador (reglas del backend):
/// - Disputar: mientras el pago esté HELD_IN_ESCROW.
/// - Confirmar recepción: solo con DELIVERED (+ HELD_IN_ESCROW). Adelanta el
///   pago a la tienda (PROCESSING_PAYOUT); si no confirma ni disputa en
///   24 h, se paga solo.
class BuyerReceptionBlock extends StatefulWidget {
  final DeliveryStatus deliveryStatus;
  final PaymentStatus paymentStatus;
  final DateTime? confirmationDeadline;
  final bool hadDispute;
  final VoidCallback onConfirmReception;
  final ValueChanged<String> onDispute;

  /// Si se indica, «Tengo un problema» abre el formulario completo
  /// (motivo + fotos de evidencia) en lugar del texto corto.
  final VoidCallback? onReportProblem;

  const BuyerReceptionBlock({
    super.key,
    required this.deliveryStatus,
    required this.paymentStatus,
    this.confirmationDeadline,
    this.hadDispute = false,
    required this.onConfirmReception,
    required this.onDispute,
    this.onReportProblem,
  });

  @override
  State<BuyerReceptionBlock> createState() => _BuyerReceptionBlockState();
}

class _BuyerReceptionBlockState extends State<BuyerReceptionBlock> {
  final _disputeReasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isDisputing = false;

  @override
  void dispose() {
    _disputeReasonController.dispose();
    super.dispose();
  }

  bool get _canDispute => widget.paymentStatus == PaymentStatus.heldInEscrow;

  bool get _canConfirm => _canDispute && widget.deliveryStatus == DeliveryStatus.delivered;

  Future<void> _confirm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Recibiste tu pedido?'),
        content: const Text(
          'Al confirmar, iniciamos la transferencia del pago al vendedor. Hazlo solo si el producto llegó y está en buen estado.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Todavía no')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Sí, lo recibí')),
        ],
      ),
    );
    if (ok == true) widget.onConfirmReception();
  }

  String _fmt(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)} a las ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (widget.paymentStatus == PaymentStatus.awaitingQr) return const SizedBox.shrink();
    if (widget.paymentStatus == PaymentStatus.disputed) {
      return _InfoBanner(
        icon: Icons.gavel_outlined,
        color: AppColors.errorDark,
        background: AppColors.errorLight,
        text: 'Pedido en disputa: los fondos quedan congelados. Soporte de Jast revisará el caso y te escribirá.',
      );
    }
    if (widget.paymentStatus == PaymentStatus.refunded) {
      return _InfoBanner(
        icon: Icons.undo_rounded,
        color: AppColors.primaryDark,
        background: AppColors.primaryLight,
        text: widget.hadDispute
            ? 'La disputa se resolvió a tu favor. El reembolso llega a tu cuenta en 24 a 72 horas hábiles.'
            : 'Compra cancelada o QR vencido. No se te cobró nada.',
      );
    }
    if (widget.paymentStatus == PaymentStatus.processingPayout) {
      return _InfoBanner(
        icon: Icons.sync_rounded,
        color: AppColors.primaryDark,
        background: AppColors.primaryLight,
        text: 'Pedido completado. Estamos pagando a la tienda; cuando termine podrás dejar tu reseña.',
      );
    }
    if (widget.paymentStatus == PaymentStatus.releasedToSeller) {
      return _InfoBanner(
        icon: Icons.verified_outlined,
        color: AppColors.successDark,
        background: AppColors.successLight,
        text: 'Pedido completado. El pago ya se liberó al vendedor.',
      );
    }
    if (!_canDispute) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: AnimatedSize(
        duration: AppMotion.base,
        curve: AppMotion.easeOut,
        alignment: Alignment.topCenter,
        child: _isDisputing
            ? Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('¿Qué pasó con tu pedido?', style: textTheme.headlineSmall),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _disputeReasonController,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Ej. llegó con la pantalla rota',
                      ),
                      validator: (v) => (v == null || v.trim().length < 10)
                          ? 'Cuéntanos un poco más (mínimo 10 caracteres)'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => setState(() => _isDisputing = false),
                          style: TextButton.styleFrom(foregroundColor: AppColors.textTertiary),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        ElevatedButton(
                          onPressed: () {
                            if (!(_formKey.currentState?.validate() ?? false)) return;
                            widget.onDispute(_disputeReasonController.text.trim());
                            setState(() => _isDisputing = false);
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                          child: const Text('Enviar disputa'),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _canConfirm ? '¿Ya tienes tu pedido?' : 'Tu pago está protegido',
                    style: textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _canConfirm
                        ? (widget.confirmationDeadline == null
                            ? 'Confirma que lo recibiste para liberar el pago al vendedor.'
                            : 'Confirma que lo recibiste o reporta un problema antes del ${_fmt(widget.confirmationDeadline!)}. Si no haces nada, le pagamos a la tienda.')
                        : 'Podrás confirmar la recepción cuando el repartidor te lo entregue con tu PIN. Si algo sale mal, puedes abrir una disputa.',
                    style: textTheme.bodyMedium,
                  ),
                  if (_canConfirm) ...[
                    const SizedBox(height: AppSpacing.lg),
                    PrimaryButton(text: 'Confirmar recepción', onPressed: _confirm),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: widget.onReportProblem ?? () => setState(() => _isDisputing = true),
                    style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
                    child: const Text('Tengo un problema con el pedido'),
                  ),
                ],
              ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.icon,
    required this.color,
    required this.background,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
