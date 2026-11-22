import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/enum_codec.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../logistics/presentation/widgets/shipment_timeline.dart';

/// Backoffice de envíos (`/admin/delivery/shipments`): asignar repartidor
/// (recojo o tramo final), marcar llegada de la encomienda, fallar,
/// reintentar o devolver a la tienda.
class AdminShipmentsScreen extends ConsumerStatefulWidget {
  const AdminShipmentsScreen({super.key, this.status, this.deliveryType});

  /// 19-11: filtros de los links de los avisos (`?status=READY_FOR_PICKUP`,
  /// `?deliveryType=PRIORITY`), con los valores del back.
  final String? status;
  final String? deliveryType;

  @override
  ConsumerState<AdminShipmentsScreen> createState() => _AdminShipmentsScreenState();
}

class _AdminShipmentsScreenState extends ConsumerState<AdminShipmentsScreen> {
  DeliveryStatus? _filter;

  /// `?deliveryType=PRIORITY` (se combina con el estado).
  bool _onlyPriority = false;

  @override
  void initState() {
    super.initState();
    _filter = enumFromApiOrNull(DeliveryStatus.values, widget.status);
    _onlyPriority = widget.deliveryType == 'PRIORITY';
  }

  Future<void> _say(Future<String?> action, String ok) async {
    final error = await action;
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? ok)));
  }

  Future<void> _assign(Shipment s, ShipmentLeg leg) async {
    final zone = leg == ShipmentLeg.pickup ? s.originZone : s.destZone;
    // 05-11-2026: un prioritario solo lo llevan motos (riderType PRIORITY).
    final riders = ref.read(ridersProvider).where((r) => r.isActive && r.zone == zone && (!s.isPriority || !r.isStandard)).toList();
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.margin),
              child: Text('${s.isPriority ? 'Motos' : 'Repartidores'} de la zona $zone', style: Theme.of(ctx).textTheme.headlineSmall),
            ),
            if (riders.isEmpty) const Padding(padding: EdgeInsets.all(AppSpacing.margin), child: Text('No hay repartidores activos en esta zona.')),
            for (final r in riders)
              ListTile(
                leading: const Icon(Icons.two_wheeler_outlined),
                title: Text(r.name),
                subtitle: Text('${r.city} · ${formatBoPhone(r.phone)}'),
                onTap: () => Navigator.of(ctx).pop(r.id),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    _say(ref.read(ordersProvider.notifier).adminAssign(s.id, picked, leg), 'Repartidor asignado');
  }

  Future<void> _fail(Shipment s) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Marcar entrega fallida'),
        content: TextField(controller: reason, maxLines: 3, decoration: const InputDecoration(hintText: 'Motivo')),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Marcar')),
        ],
      ),
    );
    if (ok != true) return;
    _say(ref.read(ordersProvider.notifier).fail(s.id, reason: reason.text), 'Envío marcado como fallido; órdenes en disputa');
  }

  @override
  Widget build(BuildContext context) {
    // API: GET /admin/delivery/shipments?status=&deliveryType= (el filtro
    // elegido se pide al back; la lista local se filtra igual).
    final loading = ref.watch(adminShipmentsFilteredLoaderProvider((_filter, _onlyPriority))).isLoading;
    ref.watch(ridersLoadProvider); // API: repartidores para asignar
    final all = ref.watch(shipmentsProvider).where((s) => ref.watch(ordersOfShipmentProvider(s.id)).any((o) => o.wasPaid)).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final list = all
        .where((s) => (_filter == null || s.status == _filter) && (!_onlyPriority || s.isPriority))
        .toList();
    final notifier = ref.read(ordersProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    const filters = [
      DeliveryStatus.awaitingStore,
      DeliveryStatus.readyForPickup,
      DeliveryStatus.assigned,
      DeliveryStatus.withCarrier,
      DeliveryStatus.atDestCity,
      DeliveryStatus.inTransit,
      DeliveryStatus.failedDelivery,
      DeliveryStatus.delivered,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Envíos')),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin, vertical: AppSpacing.sm),
              children: [
                FilterChip(
                  avatar: const Icon(Icons.bolt_rounded, size: 16, color: AppColors.warningDark),
                  label: Text('Prioritarios (${all.where((s) => s.isPriority).length})'),
                  selected: _onlyPriority,
                  onSelected: (v) => setState(() => _onlyPriority = v),
                ),
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(label: Text('Todos (${all.length})'), selected: _filter == null, onSelected: (_) => setState(() => _filter = null)),
                for (final f in filters) ...[
                  const SizedBox(width: AppSpacing.sm),
                  ChoiceChip(
                    label: Text('${f.label} (${all.where((s) => s.status == f).length})'),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty && loading
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                ? const EmptyState(icon: Icons.local_shipping_outlined, title: 'Sin envíos', message: 'No hay envíos con este estado.')
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.margin),
                    itemCount: list.length + (notifier.adminShipmentsHasMore ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, i) {
                      if (i == list.length) {
                        // API: página siguiente de GET /admin/delivery/shipments.
                        return Center(
                          child: OutlinedButton(
                            onPressed: () async {
                              await notifier.loadAdminShipments(more: true);
                              if (mounted) setState(() {});
                            },
                            child: const Text('Cargar más envíos'),
                          ),
                        );
                      }
                      final s = list[i];
                      final orders = ref.watch(ordersOfShipmentProvider(s.id)).where((o) => o.wasPaid).toList();
                      return Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          border: Border.all(color: s.status == DeliveryStatus.failedDelivery ? AppColors.error : AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Código corto y etiquetas en otra línea: con el UUID
                            // entero la fila se desbordaba (RIGHT OVERFLOWED).
                            Row(
                              children: [
                                Text('#${formatShortId(s.id)}', style: AppTypography.mono),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    shipmentRouteLabel(isIntercity: s.isIntercity, originCity: s.originCity, destCity: s.destCity),
                                    style: textTheme.labelLarge,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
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
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${shipmentStoresLabel(orders)} → ${s.buyerName} · ${formatBs(s.totalFee)} de envío',
                              style: textTheme.bodySmall,
                            ),
                            if (s.currentRiderName != null)
                              Text('Repartidor: ${s.currentRiderName}', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                            if (s.codeAttempts > 0)
                              Text('Intentos de PIN: ${s.codeAttempts}/5', style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark)),
                            ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              title: Text('Seguimiento', style: textTheme.bodySmall),
                              children: [ShipmentTimeline(shipment: s, neutral: true)],
                            ),
                            Wrap(
                              spacing: AppSpacing.sm,
                              children: [
                                if (s.status == DeliveryStatus.readyForPickup || s.status == DeliveryStatus.assigned)
                                  OutlinedButton(onPressed: () => _assign(s, ShipmentLeg.pickup), child: const Text('Asignar recojo')),
                                if (s.isIntercity && (s.status == DeliveryStatus.atDestCity || s.status == DeliveryStatus.inTransit))
                                  OutlinedButton(onPressed: () => _assign(s, ShipmentLeg.dropoff), child: const Text('Asignar tramo final')),
                                if (s.status == DeliveryStatus.withCarrier)
                                  FilledButton(onPressed: () => _say(notifier.adminArrived(s.id), 'Llegada registrada'), child: Text('Llegó a ${s.destCity}')),
                                if (s.status.withRider)
                                  TextButton(onPressed: () => _fail(s), style: TextButton.styleFrom(foregroundColor: AppColors.errorDark), child: const Text('Fallida')),
                                if (s.status == DeliveryStatus.failedDelivery) ...[
                                  FilledButton(onPressed: () => _say(notifier.adminRetry(s.id), 'Reintento: vuelve a salir'), child: const Text('Reintentar')),
                                  OutlinedButton(onPressed: () => _say(notifier.adminReturn(s.id), 'Vuelve a la tienda'), child: const Text('Devolver a la tienda')),
                                ],
                                if (orders.isNotEmpty)
                                  TextButton(onPressed: () => context.push('/orders/${orders.first.id}?as=admin'), child: const Text('Ver pedido')),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Liquidación de repartidores (`GET /admin/delivery/report?from=&to=`):
/// se les paga fuera de la app.
class AdminDeliveryReportScreen extends ConsumerStatefulWidget {
  const AdminDeliveryReportScreen({super.key});

  @override
  ConsumerState<AdminDeliveryReportScreen> createState() => _AdminDeliveryReportScreenState();
}

class _AdminDeliveryReportScreenState extends ConsumerState<AdminDeliveryReportScreen> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final report = ref.watch(deliveryReportProvider(_days));
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Liquidación de repartidores')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final d in const [7, 15, 30])
                ChoiceChip(label: Text('Últimos $d días'), selected: _days == d, onSelected: (_) => setState(() => _days = d)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${report.totalShipments} envíos entregados',
                  style: textTheme.labelLarge,
                ),
              ),
              Text(formatBs(report.totalFees), style: AppTypography.price.copyWith(color: AppColors.textPrimary)),
            ],
          ),
          Text(
            'El costo de envío lo cobra la plataforma; a los repartidores se les paga fuera de la app. '
            'El total cuenta cada envío una vez.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: AppSpacing.md),
          // `byDeliveryType`: STANDARD / PRIORITY.
          Row(
            children: [
              for (final t in DeliveryType.values) ...[
                if (t != DeliveryType.values.first) const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: t.isPriority ? AppColors.warningLight : AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.label, style: textTheme.labelMedium?.copyWith(color: t.isPriority ? AppColors.warningDark : AppColors.textSecondary)),
                        const SizedBox(height: AppSpacing.xs),
                        Text(formatBs(report.of(t).fees), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
                        Text(
                          '${report.of(t).shipments} ${report.of(t).shipments == 1 ? 'envío' : 'envíos'}',
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (report.items.isEmpty)
            Text('Sin entregas en este periodo.', style: textTheme.bodyMedium)
          else
            for (final item in report.items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.two_wheeler_outlined),
                title: Text(item.rider.name),
                subtitle: Text(
                  '${item.deliveries} entregas · ${item.pickups} recojos'
                  '${item.dropoffs > 0 ? ' · ${item.dropoffs} tramos finales' : ''} · ${item.rider.zone}'
                  '${item.priorityDeliveries > 0 ? '\n${item.priorityDeliveries} prioritarios · ${formatBs(item.priorityFees)}' : ''}',
                ),
                trailing: Text(formatBs(item.collectedFees), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
              ),
        ],
      ),
    );
  }
}
