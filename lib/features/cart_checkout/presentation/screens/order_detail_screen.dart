import '../../../../core/network/dto/pending_handoff.dart';
import '../widgets/coordinated_handoff.dart';
import '../../../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/admin_provider.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/providers/support_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../chat/open_chat.dart';
import '../../../../core/providers/admin_orders_provider.dart';
import '../../../logistics/presentation/widgets/buyer_reception_block.dart';
import '../../../logistics/presentation/widgets/delivery_pin_card.dart';
import '../../../logistics/presentation/widgets/delivery_qr_card.dart';
import '../../../../core/widgets/v4/zone_widgets.dart';
import '../../../logistics/presentation/widgets/shipment_timeline.dart';
import '../../../logistics/presentation/widgets/store_ready_block.dart';
import 'checkout_screen.dart';

/// Quién mira el pedido.
enum OrderViewer { buyer, store, rider, admin }

/// Detalle de pedido (pantalla de confianza: diales 2/2/5).
/// - Comprador: pago pendiente, seguimiento, PIN y recepción (24 h).
/// - Tienda (dueño o encargado): marcar listo y estado del cobro.
/// - Repartidor / admin: solo lectura.
class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.orderId, this.viewer = OrderViewer.buyer});

  final String orderId;
  final OrderViewer viewer;

  bool get _isBuyer => viewer == OrderViewer.buyer;

  Future<void> _cancel(BuildContext context, WidgetRef ref, Order order, int count) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Cancelar la compra?'),
        content: Text(count > 1
            ? 'Este pedido se pagó con un QR junto a otros ${count - 1}. Se cancela toda la compra y los productos vuelven a estar disponibles.'
            : 'Todavía no pagaste. Se anula el QR y el producto vuelve a estar disponible.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('No')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = await ref.read(ordersProvider.notifier).cancelCheckout(order.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Compra cancelada')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // API: GET /orders/:id al abrir (la lista no trae todo el detalle). El
    // admin usa GET /admin/orders/:id, que además trae las disputas.
    final adminDetail = viewer == OrderViewer.admin ? ref.watch(adminOrderDetailProvider(orderId)) : null;
    final loading = adminDetail?.isLoading ?? ref.watch(orderLoaderProvider(orderId)).isLoading;
    final order = ref.watch(orderByIdProvider(orderId));
    final textTheme = Theme.of(context).textTheme;

    if (order == null && loading) {
      return Scaffold(appBar: AppBar(title: const Text('Pedido')), body: const Center(child: CircularProgressIndicator()));
    }
    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pedido')),
        body: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'No encontramos este pedido',
          message: 'Puede que el enlace sea antiguo.',
          actionText: _isBuyer ? 'Ver mis compras' : 'Volver',
          onAction: () {
            if (_isBuyer) {
              context.go('/purchases');
            } else {
              context.pop();
            }
          },
        ),
      );
    }

    final notifier = ref.read(ordersProvider.notifier);
    final intent = ref.watch(intentByIdProvider(order.paymentIntentId));
    final deliveryEnabled = !order.isCoordinated && ref.watch(AppFeatures.deliveryEnabled);
    final shipment = deliveryEnabled
        ? ref.watch(shipmentByIdProvider(order.shipmentId))
        : null;
    final siblings = ref.watch(ordersOfIntentProvider(order.paymentIntentId));
    final sharedPayment = siblings.length > 1 ||
        (intent != null && intent.itemsAmount - order.totalAmount > 0.005);
    final shippingAmount = intent != null && intent.deliveryAmount > 0
        ? intent.deliveryAmount
        : (sharedPayment ? null : shipment?.totalFee);
    final serviceFee = !sharedPayment && order.serviceFeeAmount > 0
        ? order.serviceFeeAmount
        : intent?.serviceFeeAmount;
    final purchaseTotal = intent?.checkoutTotalAmount ??
        (AppEnv.useMock ? intent?.totalAmount : null);
    final testTools = AppFeatures.paymentsEnabled && ref.watch(testToolsEnabledProvider) && AppEnv.useMock;
    final awaitingPayment = AppFeatures.paymentsEnabled && order.isAwaitingPayment && intent != null && intent.isAwaiting;
    final showTracking = order.wasPaid && shipment != null;
    final lastExpired = AppFeatures.paymentsEnabled && _isBuyer ? ref.watch(lastExpiredProvider).value : null;
    final canReportThis = _isBuyer && lastExpired != null && lastExpired.intent.id == order.paymentIntentId && lastExpired.canReport;

    return Scaffold(
      appBar: AppBar(title: Text('Pedido ${formatOrderCode(order.id)}')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          // Pago a la tienda fallido: la tienda ve qué hacer y el admin lo reintenta.
          if (AppFeatures.paymentsEnabled && order.payoutFailed && order.paymentStatus == PaymentStatus.heldInEscrow && !_isBuyer) ...[
            _PayoutFailedBanner(order: order, admin: viewer == OrderViewer.admin),
            const SizedBox(height: AppSpacing.md),
          ],
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDateTime(order.createdAt),
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (deliveryEnabled && (shipment?.isPriority ?? order.isPriority)) StatusBadge.priority(),
                    if (AppFeatures.paymentsEnabled) StatusBadge(
                      text: viewer == OrderViewer.store
                          ? order.storeStatusLabel(showDelivery: deliveryEnabled)
                          : order.paymentStatus.label,
                      type: order.paymentStatus.badge,
                    ),
                    if (_isBuyer && deliveryEnabled && !showTracking)
                      StatusBadge(text: order.deliveryStatus.label, type: order.deliveryStatus.badge),
                  ],
                ),
                if (showTracking) ...[
                  const SizedBox(height: AppSpacing.lg),
                  ShipmentTimeline(shipment: shipment, neutral: !_isBuyer),
                  if (deliveryEnabled && (shipment.status.isActive || shipment.status == DeliveryStatus.delivered)) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => context.push('/tracking/${shipment.id}'),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: Text(shipment.status == DeliveryStatus.inTransit ? 'Ver al repartidor en el mapa' : 'Seguimiento y traspasos'),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_isBuyer && intent != null && awaitingPayment)
            _Card(
              title: 'Pendiente de pago',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    siblings.length > 1
                        ? 'Este pedido se paga con un solo QR junto a otros ${siblings.length - 1} (${formatBs(intent.totalAmount)}${order.isCoordinated ? '' : ' con envío'}).'
                        : 'Paga el QR (${formatBs(intent.totalAmount)}${order.isCoordinated ? '' : ' con envío'}) antes de que venza.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PrimaryButton(
                    text: 'Pagar con QR',
                    icon: Icons.qr_code_2,
                    onPressed: () => context.push('/checkout/payment', extra: PaymentArgs(intentId: intent.id)),
                  ),
                  TextButton(
                    onPressed: () => _cancel(context, ref, order, siblings.length),
                    style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
                    child: const Text('Cancelar compra'),
                  ),
                ],
              ),
            )
          else if (AppFeatures.paymentsEnabled && _isBuyer && !order.wasPaid && order.paymentStatus == PaymentStatus.refunded)
            _Card(
              title: intent?.status == IntentStatus.expired ? 'QR vencido' : 'Compra cancelada',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    switch (intent?.status) {
                      IntentStatus.expired => 'El QR venció sin que nos llegara el pago y los productos se liberaron.',
                      IntentStatus.refunded => 'Tu pago llegó tarde y te lo devolvimos (${formatBs(intent?.refundedAmount ?? 0)}).',
                      _ => 'Cancelaste esta compra. No se cobró nada.',
                    },
                    style: textTheme.bodyMedium,
                  ),
                  if (canReportThis) ...[
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/payments/report'),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('¿Ya pagaste? Repórtalo'),
                    ),
                  ],
                ],
              ),
            )
          else if (AppFeatures.paymentsEnabled && order.isCoordinated)
            _Card(child: CoordinatedHandoff(order: order, role: _isBuyer ? HandoffRole.buyer : viewer == OrderViewer.store ? HandoffRole.seller : null))
          else if (_isBuyer && deliveryEnabled) ...[
            if (shipment != null && order.paymentStatus == PaymentStatus.heldInEscrow && shipment.status.isActive) ...[
              DeliveryPinCard(orderId: order.id, shipment: shipment),
              const SizedBox(height: AppSpacing.md),
            ],
            if (shipment != null && order.paymentStatus == PaymentStatus.heldInEscrow && shipment.status == DeliveryStatus.inTransit) ...[
              DeliveryQrCard(orderId: order.id),
              const SizedBox(height: AppSpacing.md),
            ],
            BuyerReceptionBlock(
              deliveryStatus: order.deliveryStatus,
              paymentStatus: order.paymentStatus,
              confirmationDeadline: order.confirmationDeadline,
              hadDispute: order.disputeReason != null,
              onConfirmReception: () async {
                final error = await notifier.confirmReceipt(order.id);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error ?? 'Recepción confirmada. Le pagamos a la tienda.')),
                );
              },
              onDispute: (reason) async {
                final auth = ref.read(authProvider);
                final error = await ref.read(supportTicketsProvider.notifier).openOrderDispute(
                      orderId: order.id,
                      reason: reason,
                      userName: auth is AuthAuthenticated ? auth.name : 'Comprador',
                    );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error ?? 'Disputa enviada. Los fondos quedan congelados hasta que soporte resuelva.')),
                );
              },
              // Formulario completo: motivo, descripción y fotos de evidencia.
              onReportProblem: () => context.push('/support/report', extra: order.id),
            ),
          ] else if (deliveryEnabled && viewer == OrderViewer.store)
            StoreReadyBlock(order: order),
          if (testTools && shipment != null && order.paymentStatus == PaymentStatus.heldInEscrow && shipment.status == DeliveryStatus.awaitingStore) ...[
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: TextButton.icon(
                onPressed: () => notifier.simulateStoresReady(shipment.id),
                icon: const Icon(Icons.science_outlined, size: 18),
                label: const Text('Simular: las tiendas lo marcan listo (pruebas)'),
              ),
            ),
          ],
          if (testTools &&
              (order.paymentStatus == PaymentStatus.processingPayout ||
                  (order.paymentStatus == PaymentStatus.heldInEscrow && order.deliveryStatus == DeliveryStatus.delivered))) ...[
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: TextButton.icon(
                onPressed: () => order.paymentStatus == PaymentStatus.processingPayout
                    ? notifier.simulatePayout(order.id)
                    : notifier.simulateEscrowRelease(order.id),
                icon: const Icon(Icons.science_outlined, size: 18),
                label: Text(order.paymentStatus == PaymentStatus.processingPayout
                    ? 'Simular pago a la tienda (pruebas)'
                    : 'Simular fin de las 24 h (pruebas)'),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          _Card(
            title: _isBuyer ? order.sellerName : 'Comprador: ${order.buyerName}',
            // La tienda (dueño o encargado) le escribe al comprador cuando la
            // orden ya está pagada: `POST /chat/sessions { orderId }`.
            trailing: viewer == OrderViewer.buyer ||
                    (viewer == OrderViewer.store && order.paymentStatus != PaymentStatus.awaitingQr)
                ? IconButton(
                    tooltip: _isBuyer ? 'Chatear con la tienda' : 'Escribir al comprador',
                    icon: const Icon(Icons.chat_bubble_outline, color: AppColors.primary),
                    onPressed: () => openChat(
                      context,
                      ref,
                      counterpartId: _isBuyer ? order.sellerId : order.buyerId,
                      counterpartName: _isBuyer ? order.sellerName : order.buyerName,
                      productId: order.items.isEmpty ? null : order.items.first.product.id,
                      productTitle: order.title,
                      orderId: !_isBuyer || order.isCoordinated ? order.id : null,
                      asSeller: viewer == OrderViewer.store,
                    ),
                  )
                : null,
            child: Column(
              children: [
                for (final item in order.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: AppNetworkImage(url: item.product.coverImage, width: 56, height: 56, iconSize: 20),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.product.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.labelLarge),
                              Text(
                                ['${item.quantity} x ${formatBs(item.priceAtPurchase)}', if (item.size != null) 'Talla ${item.size}'].join('  ·  '),
                                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                              ),
                            ],
                          ),
                        ),
                        Text(formatBs(item.subtotal), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                const Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.sm), child: Divider()),
                if (viewer == OrderViewer.store) ...[
                  if (!order.isCoordinated) _AmountRow(label: 'Comisión del plan (${order.commissionPercentage.toStringAsFixed(0)} %)', value: '−${formatBs(order.commission)}'),
                  _AmountRow(label: 'Recibes', value: formatBs(order.netForSeller), strong: true),
                ] else if (_isBuyer) ...[
                  _AmountRow(label: 'Producto', value: formatBs(order.totalAmount), strong: true),
                  if (sharedPayment && intent != null) ...[
                    const Divider(),
                    const Align(alignment: Alignment.centerLeft, child: Text('Pago compartido con otros pedidos')),
                    if (intent.itemsAmount > 0)
                      _AmountRow(label: 'Productos', value: formatBs(intent.itemsAmount)),
                  ],
                  if (shippingAmount != null && shippingAmount > 0)
                    _AmountRow(label: 'Envío', value: formatBs(shippingAmount)),
                  if (serviceFee != null && serviceFee > 0)
                    _AmountRow(label: 'Tarifa por uso de la app', value: formatBs(serviceFee)),
                  if (purchaseTotal != null)
                    _AmountRow(label: order.wasPaid ? 'Total pagado' : 'Total', value: formatBs(purchaseTotal), strong: true),
                ] else ...[
                  _AmountRow(label: 'Producto', value: formatBs(order.totalAmount), strong: true),
                  if (order.isCoordinated && order.serviceFeeAmount > 0)
                    _AmountRow(label: 'Tarifa por uso de la app', value: formatBs(order.serviceFeeAmount)),
                ],
              ],
            ),
          ),
          if (_isBuyer && deliveryEnabled && shipment == null) ...[
            const SizedBox(height: AppSpacing.md),
            const _Card(title: 'Entrega', child: Text('Envío con Jast')),
          ],
          if (shipment != null) ...[
            const SizedBox(height: AppSpacing.md),
            _Card(
              title: 'Envío',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InfoRow(
                    icon: shipment.isIntercity ? Icons.local_shipping_outlined : Icons.delivery_dining_outlined,
                    text: shipmentRouteLabel(isIntercity: shipment.isIntercity, originCity: shipment.originCity, destCity: shipment.destCity),
                    detail: shipment.isIntercity && shipment.estimatedDays != null
                        ? 'Llega en ~${shipment.estimatedDays} ${shipment.estimatedDays == 1 ? 'día' : 'días'} hábiles'
                        : null,
                  ),
                  // Sin plazos garantizados: solo se prepara y reparte primero.
                  if (shipment.isPriority)
                    _InfoRow(
                      icon: Icons.bolt_rounded,
                      text: 'Delivery prioritario',
                      detail: viewer == OrderViewer.store
                          ? 'El comprador pagó prioritario: prepáralo cuanto antes.'
                          : 'Se prepara y se reparte antes que los envíos normales.',
                    ),
                  if (!shipment.isPriority && shipment.estimatedDispatchDate != null && shipment.status != DeliveryStatus.delivered)
                    _InfoRow(
                      icon: Icons.event_outlined,
                      text: 'Sale a reparto ${shipment.dispatchDayText}',
                      detail: 'Entregas estándar de ${kDeliveryWindow.label}${shipment.reception == null ? '' : ' · recibes de ${shipment.reception!.label}'}',
                    ),
                  if (viewer != OrderViewer.store) ...[
                    if (shipment.dropoffZone != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 32, bottom: AppSpacing.xs),
                        child: ZoneChip(zone: shipment.dropoffZone!),
                      ),
                    if (shipment.dropoffLabel.trim().isNotEmpty)
                      _InfoRow(
                        icon: Icons.place_outlined,
                        text: shipment.dropoffLabel,
                        detail: [
                          if (shipment.dropoffPhone.isNotEmpty) shipment.dropoffPhone,
                          if (shipment.reception != null) 'Recibe de ${shipment.reception!.label}',
                        ].join('\n'),
                      ),
                    if (_isBuyer && (shipment.carrierTrackingCode?.trim().isNotEmpty ?? false))
                      _InfoRow(
                        icon: Icons.local_shipping_outlined,
                        text: 'Número de seguimiento',
                        detail: shipment.carrierTrackingCode,
                      ),
                  ]
                  else
                    _InfoRow(
                      icon: Icons.storefront_outlined,
                      text: 'Lo recoge un repartidor de Jast en tu dirección de recojo',
                      detail: ref.watch(storePickupProvider(order.sellerId))?.oneLine,
                    ),
                  // v3: `shipment.pickupRider` / `dropoffRider` =
                  // { id, displayName, phone, vehicleType, licensePlate }.
                  for (final (label, contact, riderId) in [
                    (shipment.isIntercity ? 'Recoge' : 'Repartidor', shipment.pickupRider, shipment.pickupRiderId),
                    ('Entrega en ${shipment.destCity}', shipment.dropoffRider, shipment.dropoffRiderId),
                  ])
                    if (contact ?? (riderId == null ? null : ref.watch(riderByIdProvider(riderId))?.contact) case final rider?)
                      _InfoRow(
                        icon: Icons.two_wheeler_outlined,
                        text: '$label: ${rider.displayName}',
                        detail: [rider.vehicle, rider.phone].where((s) => s.isNotEmpty).join('\n'),
                      ),
                  if (viewer == OrderViewer.admin && order.shelfCode != null)
                    _InfoRow(
                      icon: Icons.warehouse_outlined,
                      text: 'Depósito · estante ${order.shelfCode}',
                      detail: order.receivedAtWarehouseAt == null ? null : 'Recibido ${formatDateTime(order.receivedAtWarehouseAt!)}',
                    ),
                  if (siblings.where((o) => o.shipmentId == shipment.id).length > 1)
                    _InfoRow(
                      icon: Icons.inventory_2_outlined,
                      text: 'Viaja junto con: ${shipmentStoresLabel(siblings.where((o) => o.shipmentId == shipment.id && o.id != order.id).toList())}',
                    ),
                  if (_isBuyer || viewer == OrderViewer.admin) ...[
                    const Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.sm), child: Divider()),
                    if (!_isBuyer)
                      _AmountRow(label: shipment.isPriority ? 'Envío prioritario' : 'Costo de envío', value: formatBs(shipment.totalFee)),
                    if (shipment.deliveryFeeRefunded) const _AmountRow(label: 'Envío reembolsado', value: 'Sí'),
                  ],
                ],
              ),
            ),
          ],
          if (viewer == OrderViewer.admin) ...[
            const SizedBox(height: AppSpacing.md),
            _AdminTickets(tickets: adminDetail?.value ?? const []),
          ],
          const SizedBox(height: AppSpacing.md),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

/// Pago a la tienda fallido (`payoutFailedAt` / `payoutFailureCode`).
class _PayoutFailedBanner extends ConsumerStatefulWidget {
  const _PayoutFailedBanner({required this.order, required this.admin});
  final Order order;
  final bool admin;

  @override
  ConsumerState<_PayoutFailedBanner> createState() => _PayoutFailedBannerState();
}

class _PayoutFailedBannerState extends ConsumerState<_PayoutFailedBanner> {
  bool _busy = false;

  Future<void> _retry() async {
    if (widget.order.payoutFailureCode == PayoutFailureCode.gatewayError) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('¿Reintentar el pago?'),
          content: const Text('Fue un error técnico de la pasarela. Antes de reintentar, revisa en la pasarela que el pago no haya salido.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reintentar')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _busy = true);
    final error = await ref.read(ordersProvider.notifier).retryPayout(widget.order.id);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Pago a la tienda reenviado')));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final o = widget.order;
    final (title, body) = switch (o.payoutFailureCode) {
      PayoutFailureCode.noBankAccount => (
          'Falta tu cuenta bancaria',
          widget.admin
              ? 'La tienda no tiene cuenta bancaria: el pago se envía solo cuando la cargue.'
              : 'No pudimos pagarte esta venta porque no tienes una cuenta bancaria. Cárgala y te la enviamos.',
        ),
      PayoutFailureCode.rejected => (
          'El banco rechazó el pago',
          widget.admin
              ? 'Reintentarlo genera un intento nuevo. Conviene que la tienda revise su cuenta primero.'
              : 'Revisa los datos de tu cuenta bancaria. Soporte lo reintentará cuando estén correctos.',
        ),
      PayoutFailureCode.gatewayError => (
          'Error técnico al pagar a la tienda',
          widget.admin ? 'Revisa en la pasarela si el pago salió antes de reintentar.' : 'Soporte lo revisará y lo reintentará.',
        ),
      null => ('El pago a la tienda falló', widget.admin ? 'Puedes reintentarlo.' : 'Soporte lo revisará.'),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_outlined, color: AppColors.warningDark),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(title, style: textTheme.labelLarge?.copyWith(color: AppColors.warningDark))),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(body, style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark)),
          if ((o.payoutFailureReason ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text('Motivo: ${o.payoutFailureReason}', style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ],
          if (o.payoutFailedAt != null)
            Text('Falló el ${formatDateTime(o.payoutFailedAt!)}', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
          const SizedBox(height: AppSpacing.sm),
          if (widget.admin)
            Align(
              alignment: Alignment.centerRight,
              child: _busy
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : FilledButton.icon(
                      onPressed: o.payoutFailureCode == PayoutFailureCode.noBankAccount ? null : _retry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar pago a la tienda'),
                    ),
            )
          else if (o.payoutFailureCode != PayoutFailureCode.gatewayError)
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => context.push('/store/bank-details'),
                icon: const Icon(Icons.account_balance),
                label: Text(o.payoutFailureCode == PayoutFailureCode.noBankAccount ? 'Cargar cuenta bancaria' : 'Revisar mi cuenta bancaria'),
              ),
            ),
        ],
      ),
    );
  }
}

/// Admin: disputas de la orden (`tickets` de `GET /admin/orders/:id`, la
/// más reciente primero).
class _AdminTickets extends StatelessWidget {
  const _AdminTickets({required this.tickets});
  final List<SupportTicket> tickets;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _Card(
      title: 'Disputas de la orden',
      child: tickets.isEmpty
          ? Text('Sin disputas.', style: textTheme.bodyMedium?.copyWith(color: AppColors.textTertiary))
          : Column(
              children: [
                for (final t in tickets)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(t.isOpen ? Icons.gavel : Icons.check_circle_outline, color: t.isOpen ? AppColors.warningDark : AppColors.successDark),
                    title: Text('#${formatShortId(t.id)} · ${t.status.label}', style: textTheme.labelLarge),
                    subtitle: Text(t.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.bodySmall),
                    trailing: const Icon(Icons.chevron_right, color: AppColors.textDisabled),
                    onTap: () => context.push('/support/admin/ticket-detail/${t.id}'),
                  ),
              ],
            ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.title, this.trailing});
  final Widget child;
  final String? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(child: Text(title!, style: Theme.of(context).textTheme.headlineSmall)),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.detail});
  final IconData icon;
  final String text;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.textTertiary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: textTheme.bodyMedium),
                if (detail != null && detail!.isNotEmpty)
                  Text(detail!, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.label, required this.value, this.strong = false});
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: strong ? textTheme.labelLarge : textTheme.bodyMedium)),
          Text(value, style: (strong ? AppTypography.price : AppTypography.priceSm).copyWith(color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}
