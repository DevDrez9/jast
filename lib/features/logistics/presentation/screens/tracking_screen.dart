import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/realtime/realtime_events.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/v4/jota_map.dart';
import '../widgets/custody_timeline.dart';

/// Seguimiento de un envío (`GET /shipments/:id/tracking` + socket
/// `trackShipment`): el repartidor en el mapa cuando tu entrega es la
/// siguiente parada, «faltan N paradas», hora estimada y los traspasos del
/// paquete. Lo usan el comprador, la tienda y el admin.
class TrackingScreen extends ConsumerStatefulWidget {
  const TrackingScreen({super.key, required this.shipmentId});
  final String shipmentId;

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen> {
  late final VoidCallback _stop;
  GeoPoint? _live;
  int? _etaSeconds;
  int? _stopsAway;
  DateTime? _etaAt;
  String? _banner;

  @override
  void initState() {
    super.initState();
    _stop = trackShipmentLive(ref, widget.shipmentId);
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _onEvent(RealtimeEvent e, ShipmentTrackingDto? t) {
    switch (e) {
      case RiderLocationUpdatedEvent():
        final mine = e.shipmentId == widget.shipmentId || (t?.run != null && e.runId == t!.run!.id && !e.isPickup);
        if (!mine) return;
        setState(() {
          _live = GeoPoint(e.lat, e.lng);
          _etaSeconds = e.etaSeconds;
        });
      case DeliveryProgressEvent():
        if (e.shipmentId != widget.shipmentId) return;
        setState(() {
          _stopsAway = e.stopsAway;
          _etaAt = e.etaAt;
        });
      case RiderNearEvent():
        if (e.shipmentId != widget.shipmentId) return;
        HapticFeedback.mediumImpact();
        setState(() => _banner = e.arrived ? 'El repartidor llegó. Ten a mano tu PIN o tu QR de entrega.' : 'El repartidor está cerca (≈ ${((e.etaSeconds ?? 300) / 60).ceil()} min).');
      case ShipmentUpdatedEvent():
        if (e.shipmentId == widget.shipmentId) bumpV4(ref);
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tracking = ref.watch(trackingProvider(widget.shipmentId));
    final shipment = ref.watch(shipmentByIdProvider(widget.shipmentId));
    final auth = ref.watch(authProvider);
    final buyerView = auth is! AuthAuthenticated || auth.activeRole == AppRole.buyer;
    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (_, next) {
      final e = next.value;
      if (e != null) _onEvent(e, tracking.value);
    });
    return Scaffold(
      appBar: AppBar(title: const Text('Seguimiento')),
      body: V4Async<ShipmentTrackingDto>(
        value: tracking,
        builder: (t) {
          final text = Theme.of(context).textTheme;
          final live = _live ?? (t.live == null ? null : GeoPoint(t.live!.lat, t.live!.lng));
          final dropoff = shipment?.dropoffPin;
          final route = geometryPoints(t.run?.geometry);
          final center = live ?? dropoff ?? (route.isNotEmpty ? route.first : (shipment == null ? CityCenters.of('La Paz') : CityCenters.of(shipment.destCity)));
          final stopsAway = _stopsAway ?? t.run?.stopsAway;
          final etaAt = _etaAt ?? t.run?.etaAt;
          final marks = [
            if (dropoff != null) MapMark(dropoff, color: AppColors.errorDark, icon: Icons.home_rounded, label: 'Entrega'),
            if (live != null) MapMark(live, color: AppColors.primaryDark, icon: Icons.two_wheeler, label: t.rider?.displayName ?? 'Repartidor', size: 32),
          ];
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              SizedBox(
                height: 300,
                child: JotaMap(
                  key: ValueKey('${route.length}-${dropoff?.label}'),
                  center: center,
                  zoom: 14,
                  fitToMarks: marks.length + route.length >= 2,
                  marks: marks,
                  lines: [
                    if (route.length >= 2) MapLine(route, color: AppColors.primary.withValues(alpha: 0.6), dashed: true),
                    if (live != null && dropoff != null) MapLine([live, dropoff], color: AppColors.primaryDark),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.margin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_banner != null) ...[
                      V4Notice(text: _banner!, tone: V4Tone.success, icon: Icons.near_me_outlined),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    V4Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(t.status.label, style: text.headlineSmall)),
                              if (t.deliveryType.isPriority) StatusBadge.priority(),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          if (t.status == DeliveryStatus.delivered && t.deliveredAt != null)
                            Text('Entregado el ${formatDateTime(t.deliveredAt!.toLocal())}', style: text.bodyMedium)
                          else ...[
                            if (stopsAway != null)
                              Text(
                                // El admin y la tienda ven el mismo rastreo: sin «tu».
                                buyerView
                                    ? (stopsAway == 0 ? 'Tu entrega es la siguiente parada' : 'Faltan $stopsAway ${stopsAway == 1 ? 'parada' : 'paradas'} antes de la tuya')
                                    : (stopsAway == 0 ? 'Esta entrega es la siguiente parada' : 'Faltan $stopsAway ${stopsAway == 1 ? 'parada' : 'paradas'} antes de esta'),
                                style: text.bodyLarge,
                              ),
                            if (_etaSeconds != null)
                              Text('Llega en ≈ ${(_etaSeconds! / 60).ceil()} min', style: text.labelLarge?.copyWith(color: AppColors.primaryDark))
                            else if (etaAt != null)
                              Text(
                                // Una hora que ya pasó se marca como retrasada.
                                'Hora estimada: ${v4Time(etaAt)}${etaAt.isBefore(DateTime.now()) ? ' (con retraso)' : ''}',
                                style: text.labelLarge?.copyWith(color: etaAt.isBefore(DateTime.now()) ? AppColors.warningDark : AppColors.primaryDark),
                              ),
                            if (t.estimatedDispatchDate != null && t.status != DeliveryStatus.inTransit)
                              Text(
                                'Sale a reparto ${(t.estimatedDispatchLabel?.trim().isNotEmpty ?? false) ? t.estimatedDispatchLabel!.trim() : 'el ${formatDate(t.estimatedDispatchDate!)}'} '
                                '(turno de entrega de tu zona${t.receptionFrom != null && t.receptionTo != null ? ' · recibes de ${t.receptionFrom}–${t.receptionTo}' : ''})',
                                style: text.bodyMedium,
                              ),
                            if (t.carrier != null)
                              Text('Transporte: ${t.carrier!.name}${t.carrier!.trackingCode == null ? '' : ' · guía ${t.carrier!.trackingCode}'}', style: text.bodyMedium),
                            if (live == null && t.status == DeliveryStatus.inTransit)
                              Text(
                                buyerView
                                    ? 'Verás al repartidor en el mapa cuando tu entrega sea la siguiente parada.'
                                    : 'El repartidor aparece en el mapa cuando esta entrega es la siguiente parada.',
                                style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
                              ),
                          ],
                        ],
                      ),
                    ),
                    if (t.rider != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      V4Card(
                        child: Row(
                          children: [
                            const CircleAvatar(backgroundColor: AppColors.primaryLight, child: Icon(Icons.two_wheeler, color: AppColors.primaryDark)),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t.rider!.displayName ?? 'Repartidor de Jast', style: text.labelLarge),
                                  Text(
                                    [t.rider!.vehicleType, if (t.rider!.licensePlate != null) t.rider!.licensePlate!, t.rider!.phone].join(' · '),
                                    style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Copiar celular',
                              icon: const Icon(Icons.copy_rounded, size: 20),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: t.rider!.phone));
                                v4Snack(context, null, 'Celular copiado');
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                    const V4SectionTitle('Traspasos del paquete'),
                    V4Card(child: CustodyTimeline(events: t.timeline, showOrder: true)),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
