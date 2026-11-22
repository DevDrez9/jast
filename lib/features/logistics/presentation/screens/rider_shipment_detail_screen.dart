import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;
import '../../../../core/utils/launchers.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/storage_repository.dart';
import '../../../../core/providers/admin_provider.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/v4/jota_map.dart';
import '../../../../core/widgets/v4/zone_widgets.dart';
import '../widgets/shipment_timeline.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/network/api_call.dart';

/// Detalle del envío para el repartidor: recojo en cada tienda (una vez por
/// tienda), salida (local) o despacho por encomienda (interciudad) y entrega
/// con el PIN que dicta el comprador.
class RiderShipmentDetailScreen extends ConsumerWidget {
  const RiderShipmentDetailScreen({super.key, required this.shipmentId});
  final String shipmentId;

  Future<void> _say(BuildContext context, Future<String?> action, String ok) async {
    final error = await action;
    if (!context.mounted) return;
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? ok)));
  }

  Future<void> _dispatch(BuildContext context, WidgetRef ref, Shipment s, String riderId) async {
    final carrier = TextEditingController();
    final code = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Despachar por encomienda'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Envío a ${s.destCity}. Anota la empresa y el código de la guía.'),
            const SizedBox(height: AppSpacing.md),
            TextField(controller: carrier, decoration: const InputDecoration(labelText: 'Empresa', hintText: 'Ej. Trans Copacabana')),
            const SizedBox(height: AppSpacing.sm),
            TextField(controller: code, decoration: const InputDecoration(labelText: 'Código de guía (opcional)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Despachar')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = ref.read(ordersProvider.notifier).dispatch(s.id, riderId, carrierName: carrier.text, trackingCode: code.text);
    await _say(context, error, 'Despachado. El admin marcará la llegada a ${s.destCity}.');
  }

  Future<void> _fail(BuildContext context, WidgetRef ref, Shipment s, String riderId) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('No se pudo entregar'),
        content: TextField(
          controller: reason,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Ej. nadie atendió, la dirección no existe'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Volver')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
            child: const Text('Reportar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = ref.read(ordersProvider.notifier).fail(s.id, reason: reason.text, riderId: riderId);
    await _say(context, error, 'Entrega fallida reportada. Soporte decide si se reintenta o vuelve a la tienda.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // API: GET /delivery/shipments/:id (paradas, comprador y estado al día).
    final loading = ref.watch(riderShipmentLoaderProvider(shipmentId)).isLoading;
    final s = ref.watch(shipmentByIdProvider(shipmentId));
    final rider = ref.watch(currentRiderProvider);
    final textTheme = Theme.of(context).textTheme;
    if (s == null && loading) {
      return Scaffold(appBar: AppBar(title: const Text('Envío')), body: const Center(child: CircularProgressIndicator()));
    }
    if (s == null || rider == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Envío')),
        body: const EmptyState(icon: Icons.local_shipping_outlined, title: 'Envío no encontrado', message: 'Puede que ya no esté disponible.'),
      );
    }
    final orders = ref.watch(ordersOfShipmentProvider(s.id)).where((o) => o.wasPaid).toList();
    final bySeller = <String, List<Order>>{};
    for (final o in orders) {
      bySeller.putIfAbsent(o.sellerId, () => []).add(o);
    }
    final notifier = ref.read(ordersProvider.notifier);
    final mine = s.pickupRiderId == rider.id || s.dropoffRiderId == rider.id;
    final isPickupRider = s.pickupRiderId == rider.id;
    final finalLeg = s.isIntercity && (s.status == DeliveryStatus.atDestCity || s.dropoffRiderId == rider.id);
    final canDeliver = s.status == DeliveryStatus.inTransit && s.currentRiderId == rider.id;

    return Scaffold(
      appBar: AppBar(title: Text('Envío #${formatShortId(s.id)}')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Título a todo el ancho y las etiquetas debajo: en la misma
                // fila el título quedaba partido palabra por palabra.
                Text(
                  shipmentRouteLabel(isIntercity: s.isIntercity, originCity: s.originCity, destCity: s.destCity),
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (s.isPriority) StatusBadge.priority(),
                    StatusBadge.delivery(s.status),
                  ],
                ),
                if (s.isPriority) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Delivery prioritario (${formatBs(s.deliveryFee)}): recógelo y entrégalo antes que los normales.',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                ShipmentTimeline(shipment: s, neutral: true),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (!finalLeg)
            for (final entry in bySeller.entries) ...[
              _StoreStop(
                sellerId: entry.key,
                orders: entry.value,
                canPickUp: isPickupRider && s.status == DeliveryStatus.assigned && entry.value.any((o) => o.pickedUpAt == null),
                // Todos los pedidos de esa tienda que faltan (antes solo el
                // primero: con 2 pedidos el envío quedaba en ASSIGNED).
                onPickUp: () async {
                  // `pickupStore` ya vuelve a pedir la lista y el detalle. No se
                  // invalida el loader: al volver a crearse durante el build
                  // daba «setState() called during build» y la pantalla se
                  // quedaba con el estado anterior (prueba 05-11).
                  await _say(context, notifier.pickupStore(entry.value, rider.id), 'Recojo registrado');
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ]
          else
            _Card(
              title: 'Recoger en la encomienda',
              child: Text(
                '${s.carrierName ?? 'Encomienda'}${s.carrierTrackingCode == null ? '' : ' · guía ${s.carrierTrackingCode}'}\n'
                'Llegó a ${s.destCity}${s.arrivedAt == null ? '' : ' el ${formatDateTime(s.arrivedAt!)}'}.',
                style: textTheme.bodyMedium,
              ),
            ),
          if (finalLeg) const SizedBox(height: AppSpacing.md),
          _Card(
            title: 'Entregar a',
            child: mine
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (s.isIntercity && isPickupRider && s.dropoffRiderId != rider.id)
                        Text(
                          'Tú llevas el paquete a la encomienda. Lo entrega un repartidor de ${s.destCity}.',
                          style: textTheme.bodyMedium,
                        )
                      else ...[
                        Text(s.buyerName, style: textTheme.labelLarge),
                        const SizedBox(height: AppSpacing.xs),
                        if (s.dropoffZone != null) ZoneChip(zone: s.dropoffZone!),
                        const SizedBox(height: AppSpacing.xs),
                        Text(s.dropoffLabel, style: textTheme.bodyMedium),
                        if (s.reception != null)
                          Text('Recibe solo de ${s.reception!.label}', style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark)),
                        if (s.dropoffPin != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            child: SizedBox(
                              height: 160,
                              child: JotaMap(
                                center: s.dropoffPin!,
                                zoom: 16,
                                marks: [MapMark(s.dropoffPin!, color: AppColors.errorDark, label: s.buyerName)],
                              ),
                            ),
                          ),
                        ],
                        if (s.dropoffReference != null) Text('Ref: ${s.dropoffReference}', style: textTheme.bodySmall),
                        Text('${s.destCity} · ${formatBoPhone(s.dropoffPhone)}', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                        ContactActions(lat: s.dropoffPin?.lat, lng: s.dropoffPin?.lng, phone: s.dropoffPhone),
                      ],
                    ],
                  )
                : Text('Destino: ${s.destCity}.', style: textTheme.bodyMedium),
          ),
          const SizedBox(height: AppSpacing.xl),
          // 05-11-2026: ya no hay «Tomar envío»: el prioritario llega asignado
          // a la moto libre más cercana; el resto, el admin.
          if (isPickupRider && s.status == DeliveryStatus.pickedUp && !s.isIntercity)
            PrimaryButton(
              text: 'Salir a entregar',
              icon: Icons.two_wheeler_outlined,
              onPressed: () async {
                await _say(context, notifier.start(s.id, rider.id), 'En camino. Pide el PIN al entregar.');
              },
            ),
          if (isPickupRider && s.status == DeliveryStatus.pickedUp && s.isIntercity)
            PrimaryButton(
              text: 'Despachar por encomienda',
              icon: Icons.local_shipping_outlined,
              onPressed: () => _dispatch(context, ref, s, rider.id),
            ),
          if (canDeliver || (isPickupRider && s.status == DeliveryStatus.assigned)) ...[
            OutlinedButton.icon(
              onPressed: () => context.push('/scan'),
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(canDeliver ? 'Escanear el QR del comprador' : 'Escanear la etiqueta del paquete'),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (canDeliver) ...[
            _DeliverForm(shipment: s, riderId: rider.id),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (s.currentRiderId == rider.id && (s.status == DeliveryStatus.inTransit || s.status == DeliveryStatus.assigned || s.status == DeliveryStatus.pickedUp))
            Center(
              child: TextButton.icon(
                onPressed: () => _fail(context, ref, s, rider.id),
                style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
                icon: const Icon(Icons.report_gmailerrorred, size: 18),
                label: const Text('No se pudo entregar'),
              ),
            ),
          if (s.status == DeliveryStatus.delivered && mine)
            Center(
              child: Text(
                'Entregado${s.deliveredAt == null ? '' : ' el ${formatDateTime(s.deliveredAt!)}'}. ¡Gracias!',
                style: textTheme.labelLarge?.copyWith(color: AppColors.successDark),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          TextButton(onPressed: () => context.pop(), child: const Text('Volver')),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.title});
  final Widget child;
  final String? title;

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
            Text(title!, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
          ],
          child,
        ],
      ),
    );
  }
}

/// Parada en una tienda: dirección de recojo y productos.
class _StoreStop extends ConsumerWidget {
  const _StoreStop({required this.sellerId, required this.orders, required this.canPickUp, required this.onPickUp});
  final String sellerId;
  final List<Order> orders;
  final bool canPickUp;
  final VoidCallback onPickUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final pickup = ref.watch(storePickupProvider(sellerId));
    final picked = orders.every((o) => o.pickedUpAt != null);
    final ready = orders.every((o) => o.readyAt != null);
    return _Card(
      title: orders.first.sellerName,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pickup != null) ...[
            Text(pickup.oneLine, style: textTheme.bodyMedium),
            if (pickup.phone != null || pickup.hours != null)
              Text(
                [if (pickup.phone != null) formatBoPhone(pickup.phone), if (pickup.hours != null) pickup.hours!].join(' · '),
                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
              ),
            if (!picked) ContactActions(lat: pickup.lat, lng: pickup.lng, phone: pickup.phone),
          ],
          const SizedBox(height: AppSpacing.sm),
          for (final o in orders)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    o.pickedUpAt != null ? Icons.check_circle : Icons.radio_button_unchecked,
                    size: 16,
                    color: o.pickedUpAt != null ? AppColors.successDark : AppColors.textTertiary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      '${o.unitCount} x ${o.title}${o.items.first.size == null ? '' : ' (${o.items.first.size})'}',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          if (orders.length > 1 && !picked && orders.any((o) => o.pickedUpAt != null))
            Text(
              '${orders.where((o) => o.pickedUpAt != null).length} de ${orders.length} pedidos recogidos',
              style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark),
            ),
          const SizedBox(height: AppSpacing.sm),
          if (picked)
            Text('Recogido ${formatDateTime(orders.first.pickedUpAt!)}', style: textTheme.labelLarge?.copyWith(color: AppColors.successDark))
          else if (canPickUp)
            OutlinedButton.icon(onPressed: onPickUp, icon: const Icon(Icons.inventory_2_outlined), label: const Text('Ya lo recogí aquí'))
          else
            Text(ready ? 'La tienda lo tiene listo' : 'La tienda aún lo prepara', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
        ],
      ),
    );
  }
}

/// Entrega con el PIN de 6 dígitos (5 intentos) y foto opcional.
class _DeliverForm extends ConsumerStatefulWidget {
  const _DeliverForm({required this.shipment, required this.riderId});
  final Shipment shipment;
  final String riderId;

  @override
  ConsumerState<_DeliverForm> createState() => _DeliverFormState();
}

class _DeliverFormState extends ConsumerState<_DeliverForm> {
  final _code = TextEditingController();
  String? _photo;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _attach() async {
    try {
      final file = await pickPhoto(source: ImageSource.camera);
      if (file == null || !mounted) return;
      if (AppEnv.useApi) {
        // Foto de prueba de entrega: POST /storage/upload (context: documents).
        final url = await ref.read(storageRepositoryProvider).upload(file, UploadContext.documents);
        if (mounted) setState(() => _photo = url);
        return;
      }
      setState(() => _photo = file.name);
    } catch (e) {
      if (mounted && AppEnv.useApi) setState(() => _error = apiErrorText(e));
    }
  }

  Future<void> _deliver() async {
    final error = await ref.read(ordersProvider.notifier).deliver(
          widget.shipment.id,
          widget.riderId,
          code: _code.text,
          proofPhotoUrl: _photo,
        );
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() => _error = error);
    if (error == null) {
      // v3: `deliver` devuelve `{ message, shipment, confirmationDeadline }`.
      final deadline = ref
          .read(ordersOfShipmentProvider(widget.shipment.id))
          .map((o) => o.confirmationDeadline)
          .whereType<DateTime>()
          .firstOrNull;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(deadline == null
            ? '¡Entregado!'
            : '¡Entregado! El comprador puede reclamar hasta el ${formatDateTime(deadline)}.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final locked = widget.shipment.codeLocked;
    return _Card(
      title: 'Entregar',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Pide al comprador el PIN de 6 dígitos que ve en su app.', style: textTheme.bodyMedium),
          if (ref.watch(testToolsEnabledProvider) && widget.shipment.deliveryCode != null)
            Text('Pruebas: el PIN es ${widget.shipment.deliveryCode}', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _code,
            enabled: !locked,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: AppTypography.price.copyWith(fontSize: 28, letterSpacing: 8),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(hintText: '000000', counterText: ''),
          ),
          AnimatedSize(
            duration: AppMotion.base,
            curve: AppMotion.easeOut,
            child: _error == null && !locked
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      locked ? 'Se superó el límite de intentos. Contacta a soporte.' : _error!,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.errorDark),
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: locked ? null : _attach,
            icon: Icon(_photo == null ? Icons.photo_camera_outlined : Icons.check_circle_outline),
            label: Text(_photo == null ? 'Foto de la entrega (opcional)' : 'Foto adjunta'),
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(text: 'Confirmar entrega', icon: Icons.check, onPressed: locked ? null : _deliver),
        ],
      ),
    );
  }
}
