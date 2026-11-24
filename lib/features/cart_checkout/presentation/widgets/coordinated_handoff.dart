import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/api/orders_api.dart';
import '../../../../core/network/dto/pending_handoff.dart';
import '../../../../core/providers/chat_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/providers/pending_handoff_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';

final handoffViewerRoleProvider = Provider.family<HandoffRole?, (HandoffRole?, String, String)>((
  ref,
  viewer,
) {
  final (role, buyerId, sellerId) = viewer;
  final auth = ref.watch(authProvider);
  if (auth is! AuthAuthenticated) return null;
  return switch (role) {
    HandoffRole.buyer when auth.isBuyer && buyerId == currentBuyerKey => HandoffRole.buyer,
    HandoffRole.seller
        when sellerId == CatalogMockData.currentSellerId &&
            (auth.isSeller || (auth.isStoreManager && auth.canPrepareOrders)) =>
      HandoffRole.seller,
    _ => null,
  };
});

class CoordinatedHandoff extends ConsumerStatefulWidget {
  const CoordinatedHandoff({super.key, required this.order, this.role, this.compact = false});

  final Order order;
  final HandoffRole? role;
  final bool compact;

  @override
  ConsumerState<CoordinatedHandoff> createState() => _CoordinatedHandoffState();
}

class _CoordinatedHandoffState extends ConsumerState<CoordinatedHandoff> {
  bool _working = false;

  Future<void> _apply(CoordinatedAction action, {String? reason}) async {
    if (_working) return;
    setState(() => _working = true);
    final id = widget.order.id;
    final notifier = ref.read(ordersProvider.notifier);
    final sessions = ref.read(chatSessionsProvider.notifier);
    try {
      if (AppEnv.useApi) {
        await ref.read(ordersApiProvider).updateHandoff(id, action, reason: reason);
        notifier.salesChanged();
        if (!mounted) {
          await notifier.loadOrder(id);
          return;
        }
        final loader = orderLoaderProvider(id);
        ref.invalidate(loader);
        await ref.read(loader.future);
      } else {
        notifier.applyMockHandoff(id, action);
      }
      if (!mounted) return;
      ref.invalidate(pendingHandoffProvider);
      await sessions.load();
    } catch (error) {
      if (!mounted) return;
      final details = error is AppException ? error.errorDetails : null;
      final rawDate = details is Map ? details['availableAt'] : null;
      final date = rawDate is String ? DateTime.tryParse(rawDate) : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            date == null
                ? error.toString()
                : 'Puedes pedir revisión desde el ${formatDateTime(date.toLocal())}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _reject() async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(duration: AppMotion.sheetIn, reverseDuration: AppMotion.sheetOut),
      builder: (_) => const _RejectReceiptSheet(),
    );
    if (mounted && reason != null) await _apply(CoordinatedAction.rejectReceipt, reason: reason);
  }

  Future<void> _confirmHandoff(CoordinatedAction action) async {
    final buyer = action == CoordinatedAction.confirmReceipt;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(buyer ? '¿Confirmar que recibiste el pedido?' : '¿Marcar como entregado?'),
        content: Text(
          buyer
              ? 'Al confirmar la recepción, autorizas que se libere el pago a la tienda. Esta acción no se puede deshacer.'
              : 'Confirma que entregaste el pedido al comprador.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Volver')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(buyer ? 'Confirmar recepción' : 'Confirmar entrega'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await _apply(action);
  }

  Future<void> _refund() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿No se hizo la entrega?'),
        content: const Text(
          'El comprador recibe el reembolso de los productos. La tarifa por uso de la app se mantiene.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Volver')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar devolución'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await _apply(CoordinatedAction.markNotDelivered);
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final role = ref.watch(handoffViewerRoleProvider((widget.role, order.buyerId, order.sellerId)));
    final seller = role == HandoffRole.seller;
    final buyer = role == HandoffRole.buyer;
    final active = order.paymentStatus == PaymentStatus.heldInEscrow;
    final canReview =
        order.canRequestReview ??
        (order.sellerDeliveredAt?.add(const Duration(days: 7)).isBefore(DateTime.now()) ?? false);
    final explanation = switch (order.paymentStatus) {
      PaymentStatus.refunded =>
        'Se devolvió el importe de los productos. La tarifa por uso de la app se mantiene.',
      PaymentStatus.disputed =>
        'Soporte revisará la entrega. El dinero sigue retenido mientras se resuelve el reclamo.',
      _ when order.reviewRequestedAt != null =>
        'La tienda pidió una revisión. El dinero sigue retenido hasta que se confirme la entrega o se resuelva el caso.',
      _ => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Entrega coordinada', style: Theme.of(context).textTheme.titleMedium),
        if (widget.compact)
          Text(
            order.paymentStatus == PaymentStatus.refunded
                ? 'Compra reembolsada'
                : order.paymentStatus == PaymentStatus.disputed
                ? 'Entrega en disputa'
                : order.buyerConfirmedAt != null && order.sellerDeliveredAt != null
                ? 'Entrega confirmada por ambas partes'
                : order.sellerDeliveredAt != null
                ? 'Entregado por el vendedor'
                : order.buyerConfirmedAt != null
                ? 'Recibido por el comprador'
                : order.wasPaid
                ? 'Pagado · entrega pendiente'
                : 'Pendiente de pago',
          )
        else
          for (final (label, complete) in [
            ('Pagado', order.wasPaid),
            ('Entregado por el vendedor', order.sellerDeliveredAt != null),
            ('Recibido por el comprador', order.buyerConfirmedAt != null),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Icon(
                    complete ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: complete ? AppColors.successDark : AppColors.textTertiary,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      label,
                      semanticsLabel: '$label, ${complete ? 'completado' : 'pendiente'}',
                    ),
                  ),
                ],
              ),
            ),
        if (explanation != null) Text(explanation),
        if (active)
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              if (buyer && order.buyerConfirmedAt == null) ...[
                FilledButton(
                  onPressed: _working ? null : () => _confirmHandoff(CoordinatedAction.confirmReceipt),
                  child: const Text('Confirmar que recibí'),
                ),
                TextButton(onPressed: _working ? null : _reject, child: const Text('No lo recibí')),
              ],
              if (seller && order.sellerDeliveredAt == null)
                FilledButton(
                  onPressed: _working ? null : () => _confirmHandoff(CoordinatedAction.markDelivered),
                  child: const Text('Marcar como entregado'),
                ),
              if (seller && order.buyerConfirmedAt == null)
                TextButton(
                  onPressed: _working ? null : _refund,
                  child: const Text('No se hizo la entrega'),
                ),
              if (seller &&
                  order.sellerDeliveredAt != null &&
                  order.buyerConfirmedAt == null &&
                  order.reviewRequestedAt == null &&
                  canReview)
                TextButton(
                  onPressed: _working ? null : () => _apply(CoordinatedAction.requestReview),
                  child: const Text('Pedir revisión'),
                ),
            ],
          ),
      ],
    );
  }
}

class _RejectReceiptSheet extends StatefulWidget {
  const _RejectReceiptSheet();

  @override
  State<_RejectReceiptSheet> createState() => _RejectReceiptSheetState();
}

class _RejectReceiptSheetState extends State<_RejectReceiptSheet> {
  String _reason = '';

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.margin,
        AppSpacing.lg,
        AppSpacing.margin,
        AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('No lo recibí', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Cuéntanos qué pasó',
              helperText: 'De 5 a 500 caracteres',
            ),
            minLines: 3,
            maxLines: 6,
            maxLength: 500,
            onChanged: (value) => setState(() => _reason = value.trim()),
          ),
          PrimaryButton(
            text: 'Enviar reclamo',
            onPressed: _reason.length < 5 || _reason.length > 500
                ? null
                : () => Navigator.pop(context, _reason),
          ),
        ],
      ),
    ),
  );
}
