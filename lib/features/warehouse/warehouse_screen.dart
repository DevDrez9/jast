import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_state.dart';
import '../../core/constants/app_enums.dart';
import '../../core/network/dto/dto.dart';
import '../../core/network/mappers/commerce_dto_mappers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/status_labels.dart';
import '../../core/v4/v4_providers.dart';
import '../../core/v4/v4_widgets.dart';
import '../../core/widgets/app_drawer.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/v4/zone_widgets.dart';
import '../logistics/presentation/screens/rider_runs_screen.dart' show RunCard;
import '../logistics/presentation/screens/scan_screen.dart';

/// Operador del depósito (`WAREHOUSE_OPERATOR`) o admin con un depósito
/// elegido: recepción por QR (estante por zona), inventario, faltantes,
/// despacho interciudad y rutas del día (`/warehouse/*`).
class WarehouseScreen extends ConsumerWidget {
  const WarehouseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wh = ref.watch(myWarehouseProvider);
    final auth = ref.watch(authProvider);
    final isAdmin = auth is AuthAuthenticated && auth.isAdmin;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        drawer: isAdmin ? null : const AppDrawer(),
        appBar: AppBar(
          title: Text(wh.value == null ? 'Depósito' : 'Depósito ${wh.value!.code}'),
          actions: [
            IconButton(
              tooltip: 'Recibir paquetes',
              icon: const Icon(Icons.qr_code_scanner),
              onPressed: () => _openScan(context, wh.value?.id),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [Tab(text: 'Inventario'), Tab(text: 'Faltantes'), Tab(text: 'Rutas'), Tab(text: 'Depósito')],
          ),
        ),
        body: const TabBarView(children: [_InventoryTab(), _DiscrepanciesTab(), _RunsTab(), _InfoTab()]),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'wh_scan',
          onPressed: () => _openScan(context, wh.value?.id),
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Recibir'),
        ),
      ),
    );
  }

  static void _openScan(BuildContext context, String? warehouseId) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ScanScreen(warehouseId: warehouseId, title: 'Recepción en depósito')),
    );
  }
}

// ── Inventario ────────────────────────────────────────────────────────

class _InventoryTab extends ConsumerWidget {
  const _InventoryTab();

  Future<void> _dispatch(BuildContext context, WidgetRef ref, InventoryEntryDto e) async {
    final carrier = TextEditingController();
    final guide = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Despachar a ${e.shipment.destCity}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: carrier, decoration: const InputDecoration(labelText: 'Transporte (encomienda)', hintText: 'Ej. Trans Copacabana')),
            TextField(controller: guide, decoration: const InputDecoration(labelText: 'Número de guía (opcional)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Despachar')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    if (carrier.text.trim().length < 2) return v4Snack(context, 'Escribe el nombre del transporte');
    final error = await runV4(ref, (r) => r.dispatchToCarrier(e.shipment.id, carrierName: carrier.text.trim(), trackingCode: guide.text.trim()));
    if (context.mounted) v4Snack(context, error, 'Despachado: el envío viaja a ${e.shipment.destCity}');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return V4Async<WarehouseInventoryDto>(
      value: ref.watch(inventoryProvider),
      builder: (inv) {
        final text = Theme.of(context).textTheme;
        return RefreshIndicator(
          onRefresh: () async => bumpV4(ref),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, 96),
            children: [
              Text('${inv.packages} paquetes · ${inv.shipments.length} envíos', style: text.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final z in inv.zones)
                    if (z.zone != null)
                      Badge(label: Text('${z.packages}'), child: ZoneChip(zone: z.zone!.toDomain()))
                    else
                      StatusBadge(text: 'Sin zona · ${z.packages}'),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (inv.shipments.isEmpty)
                const V4Notice(tone: V4Tone.neutral, text: 'El depósito está vacío. Los paquetes aparecen aquí al escanearlos en la recepción.'),
              for (final e in inv.shipments) ...[
                V4Card(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (e.shipment.dropoffZone != null) ZoneChip(zone: e.shipment.dropoffZone!.toDomain(), dense: true),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(child: Text(e.shelfCode ?? e.shipment.id, style: text.labelLarge?.copyWith(fontFamily: 'monospace'))),
                          StatusBadge(
                            text: e.nextStep.label,
                            type: e.nextStep == InventoryNextStep.waitingPackages ? BadgeType.warning : BadgeType.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        [
                          e.shipment.isIntercity ? 'Interciudad → ${e.shipment.destCity}' : e.shipment.destCity,
                          if (e.shipment.estimatedDispatchDate != null) 'sale ${formatDate(e.shipment.estimatedDispatchDate!.toLocal())}',
                          if (e.shipment.receptionFrom != null) 'recibe ${e.shipment.receptionFrom}–${e.shipment.receptionTo}',
                        ].join(' · '),
                        style: text.bodySmall,
                      ),
                      for (final p in e.packages)
                        Text(
                          '• ${p.quantity} × ${p.product.title}${p.size == null ? '' : ' (${p.size})'} · ${p.receivedAtWarehouseAt == null ? 'falta recibir' : 'recibido ${v4DayTime(p.receivedAtWarehouseAt)}'}',
                          style: text.bodySmall?.copyWith(color: p.receivedAtWarehouseAt == null ? AppColors.warningDark : AppColors.textSecondary),
                        ),
                      if (e.nextStep == InventoryNextStep.dispatchToCarrier) ...[
                        const SizedBox(height: AppSpacing.sm),
                        FilledButton.tonalIcon(
                          onPressed: () => _dispatch(context, ref, e),
                          icon: const Icon(Icons.local_shipping_outlined, size: 18),
                          label: const Text('Despachar al transporte'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ── Faltantes ─────────────────────────────────────────────────────────

class _DiscrepanciesTab extends ConsumerWidget {
  const _DiscrepanciesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return V4Async<WarehouseDiscrepanciesDto>(
      value: ref.watch(discrepanciesProvider),
      builder: (d) {
        final text = Theme.of(context).textTheme;
        return RefreshIndicator(
          onRefresh: () async => bumpV4(ref),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, 96),
            children: [
              Text('Recogidos y no recibidos', style: text.titleMedium),
              Text('El repartidor los escaneó en la tienda pero no llegaron a la recepción.', style: text.bodySmall),
              const SizedBox(height: AppSpacing.sm),
              if (d.notReceived.isEmpty) const V4Notice(tone: V4Tone.success, icon: Icons.check_circle_outline, text: 'Todo lo recogido llegó al depósito.'),
              for (final n in d.notReceived)
                Card(
                  child: ListTile(
                    title: Text(n.product.title),
                    subtitle: Text('${(n.product.seller['storeName'] as String?) ?? 'Tienda'} · recogido ${v4DayTime(n.pickedUpAt)} · ${formatOrderCode(n.id)}'),
                    trailing: TextButton(
                      onPressed: () async {
                        final ok = await v4Confirm(
                          context,
                          title: 'Recibir sin escanear',
                          message: 'Úsalo solo si la etiqueta está dañada. Queda registrado como recepción manual.',
                          confirm: 'Recibir',
                        );
                        if (!ok || !context.mounted) return;
                        WarehouseReceiveResponseDto? res;
                        final error = await runV4(ref, (r) async => res = await r.receivePackage(n.id, warehouseId: ref.read(selectedWarehouseIdProvider)));
                        if (context.mounted) v4Snack(context, error, res == null ? null : '${res!.message} · estante ${res!.shelfCode}');
                      },
                      child: const Text('Recibir'),
                    ),
                  ),
                ),
              const V4SectionTitle('Encomiendas atrasadas'),
              if (d.carrierLate.isEmpty) Text('Ninguna.', style: text.bodyMedium?.copyWith(color: AppColors.textTertiary)),
              for (final c in d.carrierLate)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.local_shipping_outlined, color: AppColors.warningDark),
                    title: Text('${c.carrierName ?? 'Transporte'}${c.carrierTrackingCode == null ? '' : ' · ${c.carrierTrackingCode}'}'),
                    subtitle: Text('Despachado ${v4DayTime(c.dispatchedAt)} · debía llegar en ${c.estimatedDays} días · ${c.id}'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ── Rutas ─────────────────────────────────────────────────────────────

class _RunsTab extends ConsumerWidget {
  const _RunsTab();

  Future<void> _generate(BuildContext context, WidgetRef ref) async {
    final choice = await showModalBottomSheet<(List<RunType>, bool)>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text('Generar rutas de hoy'),
              subtitle: Text('Normalmente se generan solas 15 min antes de cada turno. Las que generes aquí van a los repartidores del turno en curso.'),
            ),
            ListTile(leading: const Icon(Icons.storefront_outlined), title: const Text('Rutas de recojo'), onTap: () => Navigator.pop(ctx, (const [RunType.pickup], false))),
            ListTile(leading: const Icon(Icons.home_work_outlined), title: const Text('Rutas de entrega'), onTap: () => Navigator.pop(ctx, (const [RunType.delivery], false))),
            ListTile(
              leading: const Icon(Icons.warning_amber_rounded, color: AppColors.warningDark),
              title: const Text('Forzar ambas (fuera de horario)'),
              onTap: () => Navigator.pop(ctx, (const [RunType.pickup, RunType.delivery], true)),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    RunGenerationResultDto? res;
    final error = await runV4(
      ref,
      (r) async => res = await r.generateRuns(types: choice.$1, force: choice.$2, warehouseId: ref.read(selectedWarehouseIdProvider)),
    );
    if (!context.mounted) return;
    if (error != null || res == null) return v4Snack(context, error);
    final s = res!.skipped;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rutas generadas'),
        content: Text([
          res!.message,
          '${res!.pickupRuns} de recojo (${res!.pickupStops} paradas) · ${res!.deliveryRuns} de entrega (${res!.deliveryStops} paradas)',
          // 05-11-2026: se asignan al turno de ese tipo en curso; sin turno
          // quedan sin repartidor (el admin las asigna).
          if (res!.assigned != null)
            res!.assigned! > 0
                ? '${res!.assigned} asignada(s) a repartidores del turno en curso.'
                : 'Sin turno en curso: quedaron sin repartidor; el admin las asigna en «Rutas de reparto».',
          if (s.storesWithoutLocation.isNotEmpty) 'Tiendas sin ubicación: ${s.storesWithoutLocation.length}',
          if (s.shipmentsWithoutLocation.isNotEmpty) 'Envíos sin pin: ${s.shipmentsWithoutLocation.length}',
          if (s.outsideReceptionWindow.isNotEmpty) 'Fuera del horario de recepción: ${s.outsideReceptionWindow.length}',
        ].join('\n\n')),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Listo'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return V4Async<RunPageDto>(
      value: ref.watch(warehouseRunsProvider),
      builder: (page) => RefreshIndicator(
        onRefresh: () async => bumpV4(ref),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, 96),
          children: [
            OutlinedButton.icon(onPressed: () => _generate(context, ref), icon: const Icon(Icons.auto_awesome_motion_outlined), label: const Text('Generar rutas')),
            const SizedBox(height: AppSpacing.md),
            if (page.data.isEmpty) const V4Notice(tone: V4Tone.neutral, text: 'No hay rutas para hoy.'),
            for (final r in page.data) ...[
              RunCard(run: r, showRider: true, onTap: () => context.push('/admin/runs/${r.id}')),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Datos del depósito ────────────────────────────────────────────────

class _InfoTab extends ConsumerWidget {
  const _InfoTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const days = ['', 'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    return V4Async<WarehouseEntity>(
      value: ref.watch(myWarehouseProvider),
      builder: (w) => ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          V4Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(w.name, style: Theme.of(context).textTheme.headlineSmall),
                Text('${w.address} · ${w.city}', style: Theme.of(context).textTheme.bodyMedium),
                const Divider(height: AppSpacing.xl),
                V4Row('Código', w.code),
                V4Row('Área de reparto', w.zone),
                V4Row('Rutas de recojo desde', w.routeWindowStart),
                V4Row('Corte de recojo', w.routeCutoff),
                V4Row('Entregas', '${w.deliveryWindowStart}–${w.deliveryWindowEnd}'),
                V4Row('Días', [for (final d in w.workDays) if (d >= 1 && d <= 7) days[d]].join(', ')),
                V4Row('Máx. paradas por ruta', '${w.maxStopsPerRun}'),
                V4Row('Máx. paquetes por ruta', '${w.maxPackagesPerRun}'),
                if (w.phone != null) V4Row('Teléfono', w.phone!),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
