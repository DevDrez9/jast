import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/models/zone_models.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/network/mappers/commerce_dto_mappers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/launchers.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/v4/jota_map.dart';
import '../../../../core/widgets/v4/zone_widgets.dart';
import '../widgets/rider_shift_card.dart';

String _km(int? m) => m == null ? '' : m < 1000 ? '$m m' : '${(m / 1000).toStringAsFixed(1)} km';

/// Rutas del repartidor estándar (`GET /delivery/runs`). 05-11-2026: ya no
/// hay «Rutas disponibles» ni «Aceptar»: el back arma las rutas 15 min antes
/// de cada turno y se las asigna (notificación «Ruta asignada»). Puede tener
/// varias asignadas de distintos turnos: se hacen de a una, en orden.
class RiderRunsScreen extends ConsumerWidget {
  const RiderRunsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        drawer: const AppDrawer(),
        appBar: AppBar(
          title: const Text('Mis rutas'),
          actions: [IconButton(tooltip: 'Escanear', icon: const Icon(Icons.qr_code_scanner), onPressed: () => context.push('/scan'))],
          bottom: const TabBar(tabs: [Tab(text: 'Asignadas'), Tab(text: 'Historial')]),
        ),
        body: PeriodicRefresh(
          every: const Duration(seconds: 60),
          onTick: () {
            if (AppEnv.useApi) ref.invalidate(myRunsProvider(false));
          },
          child: const TabBarView(children: [_MyRuns(all: false), _MyRuns(all: true)]),
        ),
      ),
    );
  }
}

/// Ruta asignada sin paradas ni paquetes (por ejemplo, las de un día viejo
/// cuyos paquetes ya se movieron). No hay nada que hacer en ella: no entra en
/// la cola ni bloquea las demás.
bool isEmptyRun(DeliveryRunDto r) => r.status == RunStatus.assigned && r.stopsCount == 0 && r.packages == 0;

/// Orden de trabajo: la ruta en curso primero; después las asignadas por
/// hora de salida, y al final las vacías.
List<DeliveryRunDto> orderedOpenRuns(List<DeliveryRunDto> runs) {
  int rank(DeliveryRunDto r) => switch (r.status) {
        RunStatus.inProgress => 0,
        RunStatus.assigned => isEmptyRun(r) ? 2 : 1,
        _ => 3,
      };
  final open = runs.where((r) => r.status.isOpen).toList()
    ..sort((a, b) {
      final c = rank(a).compareTo(rank(b));
      if (c != 0) return c;
      // 19-11: orden de la cola que manda el back (1 = la siguiente).
      final qa = a.queuePosition, qb = b.queuePosition;
      if (qa != null && qb != null && qa != qb) return qa.compareTo(qb);
      final ta = a.plannedStartAt ?? a.assignedAt ?? a.createdAt;
      final tb = b.plannedStartAt ?? b.assignedAt ?? b.createdAt;
      return ta.compareTo(tb);
    });
  return open;
}

class _MyRuns extends ConsumerWidget {
  const _MyRuns({required this.all});
  final bool all;

  Future<void> _start(BuildContext context, WidgetRef ref, DeliveryRunDto run) async {
    final error = await runV4(ref, (r) => r.startRun(run.id));
    if (!context.mounted) return;
    if (error == null) HapticFeedback.mediumImpact();
    v4Snack(context, error, 'Ruta iniciada. El cliente ve tu ubicación cuando eres su siguiente parada.');
    if (error == null) context.push('/rider/runs/${run.id}');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return V4Async<List<DeliveryRunDto>>(
      value: ref.watch(myRunsProvider(all)),
      builder: (runs) {
        final list = all ? runs.where((r) => !r.status.isOpen).toList() : orderedOpenRuns(runs);
        final inProgress = list.any((r) => r.status == RunStatus.inProgress);
        // La siguiente de la cola: `queuePosition` 1 del back o, si no viene,
        // la primera asignada. Las demás se pueden iniciar antes si el back
        // dice `canStart` (19-11); sin ese dato, solo la siguiente.
        final nextToStart = inProgress ? null : list.where((r) => r.status == RunStatus.assigned && !isEmptyRun(r)).firstOrNull;
        bool canStart(DeliveryRunDto r) => r.canStart ?? (r.id == nextToStart?.id);
        return RefreshIndicator(
          onRefresh: () async {
            bumpV4(ref);
            if (!all) ref.invalidate(myShiftsProvider);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, AppSpacing.bottomNavClearance),
            children: [
              if (!all) ...[const RiderShiftCard(), const SizedBox(height: AppSpacing.md)],
              if (list.isEmpty)
                EmptyState(
                  icon: all ? Icons.history : Icons.route_outlined,
                  title: all ? 'Sin rutas terminadas' : 'No tienes rutas asignadas',
                  message: all
                      ? 'Aquí verás las rutas que completaste.'
                      : 'Las rutas de tu turno se arman 15 min antes de que empiece y se te asignan solas. Te llega un aviso.',
                )
              else
                for (final (i, r) in list.indexed) ...[
                  RunCard(
                    run: r,
                    onTap: () => context.push('/rider/runs/${r.id}'),
                    action: all || r.status != RunStatus.assigned
                        ? null
                        : isEmptyRun(r)
                            ? Text(
                                'Ruta vacía: no tiene paquetes, no hace falta iniciarla.',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                              )
                        : r.id == nextToStart?.id && canStart(r)
                            ? FilledButton.icon(
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('Iniciar ruta'),
                                onPressed: () => _start(context, ref, r),
                              )
                            : canStart(r)
                                ? OutlinedButton.icon(
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: Text(r.queuePosition == null ? 'Iniciar antes que la anterior' : 'Iniciar antes (n.º ${r.queuePosition} en la cola)'),
                                    onPressed: () => _start(context, ref, r),
                                  )
                            : Text(
                                inProgress ? 'Termina tu ruta en curso antes de iniciar esta.' : 'En cola: inicia primero la anterior.',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                              ),
                  ),
                  if (i < list.length - 1) const SizedBox(height: AppSpacing.md),
                ],
            ],
          ),
        );
      },
    );
  }
}

/// Tarjeta de una ruta (tipo, estado, paradas, paquetes, tiempo).
class RunCard extends StatelessWidget {
  const RunCard({super.key, required this.run, this.onTap, this.action, this.showRider = false});
  final DeliveryRunDto run;
  final VoidCallback? onTap;
  final Widget? action;
  final bool showRider;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final icon = switch (run.type) {
      RunType.pickup => Icons.storefront_outlined,
      RunType.delivery => Icons.home_work_outlined,
      RunType.priority => Icons.bolt_rounded,
    };
    return V4Card(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primaryDark),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(run.type.title, style: text.titleMedium)),
              // 05-11 noche: `statusLabel` del back («Yendo a la tienda», «En camino
              // al comprador»…); si no viene, la del estado.
              StatusBadge(text: (run.statusLabel?.trim().isNotEmpty ?? false) ? run.statusLabel!.trim() : run.status.label, type: run.status.badge),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (run.zone != null) ZoneChip(zone: run.zone!.toDomain(), dense: true),
              Text(
                [
                  '${run.stopsCount} ${run.stopsCount == 1 ? 'parada' : 'paradas'}',
                  '${run.packages} ${run.packages == 1 ? 'paquete' : 'paquetes'}',
                  if (run.estimatedMinutes != null) '~${run.estimatedMinutes} min',
                  if (run.distanceM != null) _km(run.distanceM),
                ].join(' · '),
                style: text.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [
              if (run.warehouse != null) 'Depósito ${run.warehouse!.code}',
              // `serviceDate` llega como `2026-10-15`.
              DateTime.tryParse(run.serviceDate) == null ? run.serviceDate : formatDate(DateTime.parse(run.serviceDate)),
              if (run.plannedStartAt != null) 'sale ${v4Time(run.plannedStartAt)}',
              if (showRider) run.rider?.displayName ?? 'Sin repartidor',
            ].join(' · '),
            style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
          ),
          if (action != null) ...[const SizedBox(height: AppSpacing.md), SizedBox(width: double.infinity, child: action!)],
        ],
      ),
    );
  }
}

/// Detalle de una ruta: mapa con la línea y las paradas en orden, y las
/// acciones del repartidor (iniciar, «llegué», escanear, no se pudo).
/// Con la ruta en curso comparte el GPS (`riderLocation`, cada 5 s).
class RunDetailScreen extends ConsumerStatefulWidget {
  const RunDetailScreen({super.key, required this.runId});
  final String runId;

  @override
  ConsumerState<RunDetailScreen> createState() => _RunDetailScreenState();
}

class _RunDetailScreenState extends ConsumerState<RunDetailScreen> {
  StreamSubscription<LocationFix>? _gps;
  GeoPoint? _me;

  @override
  void dispose() {
    _gps?.cancel();
    super.dispose();
  }

  /// Con el servidor muestra «tú» en el mapa (el envío de la ubicación lo
  /// hace `LiveServices` para toda la app). En demo el mock mueve al
  /// repartidor solo.
  void _syncGps(DeliveryRunDto run) {
    final show = AppEnv.useApi && run.status == RunStatus.inProgress;
    if (show && _gps == null) {
      _gps = LocationService.watch().listen((fix) {
        if (mounted) setState(() => _me = fix.point);
      });
    } else if (!show && _gps != null) {
      _gps?.cancel();
      _gps = null;
    }
  }

  Future<void> _act(Future<void> Function(V4Repository r) action, String ok) async {
    final error = await runV4(ref, action);
    if (!mounted) return;
    if (error == null) HapticFeedback.mediumImpact();
    v4Snack(context, error, ok);
  }

  Future<void> _fail(RunStopDto stop) async {
    final reason = await v4AskText(context, title: 'No se pudo completar la parada', hint: 'Ej. no había nadie, dirección cerrada…');
    if (reason == null) return;
    await _act((r) => r.failStop(widget.runId, stop.id, reason), 'Parada marcada como fallida');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(runProvider(widget.runId));
    // Otra ruta mía en curso (se hacen de a una).
    final myOpen = orderedOpenRuns(ref.watch(myRunsProvider(false)).value ?? const <DeliveryRunDto>[]);
    final otherInProgress = myOpen.where((r) => r.status == RunStatus.inProgress && r.id != widget.runId).firstOrNull;
    // Igual que «Mis rutas»: solo se inicia la primera asignada; las demás
    // esperan en cola (antes el detalle ofrecía «Iniciar» en cualquiera).
    final firstAssigned = myOpen.where((r) => r.status == RunStatus.assigned && !isEmptyRun(r)).firstOrNull;
    // 19-11: si el back dice `canStart` para esta ruta, se puede iniciar
    // aunque no sea la primera de la cola.
    final mine = myOpen.where((r) => r.id == widget.runId).firstOrNull;
    final backAllows = otherInProgress == null && mine?.canStart == true;
    final queuedBehind = otherInProgress == null && firstAssigned != null && firstAssigned.id != widget.runId ? firstAssigned : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Ruta')),
      body: V4Async<DeliveryRunDto>(
        value: async,
        builder: (run) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _syncGps(run);
          });
          final text = Theme.of(context).textTheme;
          final stops = [...run.stops]..sort((a, b) => a.sequence.compareTo(b.sequence));
          final line = geometryPoints(run.geometry);
          final nextStop = stops.where((s) => s.status == StopStatus.pending || s.status == StopStatus.arrived).firstOrNull;
          final points = [for (final s in stops) GeoPoint(s.lat, s.lng)];
          final center = _me ?? (points.isEmpty ? (run.warehouse == null ? CityCenters.of('La Paz') : GeoPoint(run.warehouse!.lat, run.warehouse!.lng)) : points.first);
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              SizedBox(
                height: 280,
                child: JotaMap(
                  key: ValueKey('${run.id}-${stops.length}'),
                  center: center,
                  fitToMarks: points.length >= 2,
                  lines: [if (line.length >= 2) MapLine(line, color: AppColors.primary)],
                  marks: [
                    if (run.warehouse != null)
                      MapMark(GeoPoint(run.warehouse!.lat, run.warehouse!.lng), icon: Icons.warehouse, color: AppColors.secondary, label: run.warehouse!.code),
                    for (final s in stops)
                      MapMark(
                        GeoPoint(s.lat, s.lng),
                        icon: s.type == StopType.storePickup ? Icons.storefront : (s.type == StopType.warehouse ? Icons.warehouse : Icons.home_rounded),
                        color: s.status == StopStatus.done
                            ? AppColors.successDark
                            : s.status == StopStatus.failed
                                ? AppColors.errorDark
                                : (s.zone == null ? AppColors.primaryDark : Color(hexToArgb(s.zone!.color))),
                        label: '${s.sequence}',
                        size: 30,
                      ),
                    if (_me != null) MapMark(_me!, icon: Icons.navigation_rounded, color: AppColors.primaryDark, size: 28),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.margin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RunCard(run: run),
                    const SizedBox(height: AppSpacing.md),
                    if (run.status == RunStatus.assigned && otherInProgress != null) ...[
                      // 05-11-2026: las rutas se hacen de a una.
                      V4Notice(
                        tone: V4Tone.warning,
                        icon: Icons.route_outlined,
                        text: 'Termina tu ruta en curso antes de iniciar esta.',
                        action: TextButton(
                          onPressed: () => context.pushReplacement('/rider/runs/${otherInProgress.id}'),
                          child: const Text('Ir a la ruta en curso'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (isEmptyRun(run)) ...[
                      const V4Notice(
                        tone: V4Tone.neutral,
                        icon: Icons.inventory_2_outlined,
                        text: 'Ruta vacía: no tiene paradas ni paquetes. No hace falta iniciarla.',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ] else if (run.status == RunStatus.assigned && queuedBehind != null) ...[
                      V4Notice(
                        tone: V4Tone.neutral,
                        icon: Icons.hourglass_empty,
                        text: backAllows
                            ? 'Orden sugerido: hay otra ruta antes${mine?.queuePosition == null ? '' : ' (esta es la n.º ${mine!.queuePosition})'}. Puedes iniciar esta igual.'
                            : 'En cola: inicia primero la ruta anterior.',
                        action: TextButton(
                          onPressed: () => context.pushReplacement('/rider/runs/${queuedBehind.id}'),
                          child: const Text('Ir a la siguiente ruta'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (run.status == RunStatus.assigned && !isEmptyRun(run))
                      PrimaryButton(
                        text: 'Iniciar ruta',
                        icon: Icons.play_arrow_rounded,
                        onPressed: otherInProgress != null || (queuedBehind != null && !backAllows)
                            ? null
                            : () => _act((r) => r.startRun(run.id), 'Ruta iniciada. El cliente ve tu ubicación cuando eres su siguiente parada.'),
                      ),
                    if (run.status == RunStatus.inProgress) ...[
                      V4Notice(
                        icon: Icons.share_location,
                        text: AppEnv.useApi
                            ? 'Compartiendo tu ubicación mientras la ruta está en curso.'
                            : 'Demo: el repartidor se mueve solo por el mapa del cliente.',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/scan'),
                        icon: const Icon(Icons.qr_code_scanner),
                        label: Text(switch (nextStop?.type) {
                          StopType.storePickup => 'Escanear etiquetas de la tienda',
                          StopType.warehouse => run.type == RunType.delivery ? 'Escanear paquetes al cargar' : 'Entregar en el depósito',
                          StopType.buyerDropoff => 'Escanear QR del comprador',
                          null => 'Escanear',
                        }),
                      ),
                    ],
                    const V4SectionTitle('Paradas'),
                    for (final s in stops) ...[
                      _StopTile(
                        stop: s,
                        isNext: s.id == nextStop?.id && run.status == RunStatus.inProgress,
                        onArrived: () => _act((r) => r.markStopArrived(run.id, s.id), 'Llegada registrada'),
                        onFail: () => _fail(s),
                        onScan: () => context.push('/scan'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (stops.isEmpty) Text('La ruta no tiene paradas.', style: text.bodyMedium),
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

class _StopTile extends StatelessWidget {
  const _StopTile({required this.stop, required this.isNext, required this.onArrived, required this.onFail, required this.onScan});
  final RunStopDto stop;
  final bool isNext;
  final VoidCallback onArrived;
  final VoidCallback onFail;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = stop;
    final title = switch (s.type) {
      StopType.storePickup => s.seller?.storeName ?? 'Tienda',
      StopType.warehouse => 'Depósito',
      StopType.buyerDropoff => s.shipment?.buyerName ?? 'Comprador',
    };
    final details = <String>[
      if (s.seller?.pickupReference != null) 'Ref: ${s.seller!.pickupReference}',
      if (s.seller?.pickupPhone != null) formatBoPhone(s.seller!.pickupPhone),
      if (s.shipment?.dropoffReference != null) 'Ref: ${s.shipment!.dropoffReference}',
      if (s.shipment?.dropoffPhone != null) formatBoPhone(s.shipment!.dropoffPhone),
      if (s.shipment?.receptionFrom != null) 'Recibe ${s.shipment!.receptionFrom}–${s.shipment!.receptionTo}',
      if (s.etaAt != null && s.status == StopStatus.pending) 'Llegada ~${v4Time(s.etaAt)}',
      if (s.legDistanceM != null) _km(s.legDistanceM),
      if (s.failReason != null) 'Falló: ${s.failReason}',
    ];
    final packages = s.orders.isNotEmpty ? s.orders.length : (s.shipment?.orders.length ?? 0);
    return V4Card(
      borderColor: isNext ? AppColors.primary : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: s.zone == null ? AppColors.primaryLight : Color(hexToArgb(s.zone!.color)),
                child: Text(
                  '${s.sequence}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: s.zone == null ? AppColors.primaryDark : Color(hexToArgb(s.zone!.textColor))),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.labelLarge),
                    Text('${s.type.label}${packages > 0 ? ' · $packages ${packages == 1 ? 'paquete' : 'paquetes'}' : ''}', style: text.bodySmall?.copyWith(color: AppColors.textTertiary)),
                  ],
                ),
              ),
              StatusBadge(text: s.status.label, type: s.status.badge),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(details.join(' · '), style: text.bodySmall),
          ],
          if (s.orders.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            for (final o in s.orders)
              Text('• ${o.quantity} × ${o.product.title}${o.size == null ? '' : ' (${o.size})'}', style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ],
          if (isNext) ...[
            ContactActions(lat: s.lat, lng: s.lng, phone: s.shipment?.dropoffPhone ?? s.seller?.pickupPhone),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                if (s.status == StopStatus.pending) FilledButton.tonal(onPressed: onArrived, child: const Text('Llegué')),
                FilledButton.tonalIcon(onPressed: onScan, icon: const Icon(Icons.qr_code_scanner, size: 18), label: const Text('Escanear')),
                TextButton(onPressed: onFail, style: TextButton.styleFrom(foregroundColor: AppColors.errorDark), child: const Text('No se pudo')),
              ],
            ),
          ],
          if (s.completedAt != null)
            Text('Hecha ${formatDateTime(s.completedAt!.toLocal())}', style: text.bodySmall?.copyWith(color: AppColors.successDark)),
        ],
      ),
    );
  }
}
