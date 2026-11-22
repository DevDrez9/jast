import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/enum_codec.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/home_location_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/city_picker.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/v4/jota_map.dart';
import '../../../logistics/presentation/screens/rider_runs_screen.dart' show RunCard;
import '../../../../core/utils/formatters.dart';

// Pantallas de admin v4 para la logística: zonas de reparto, depósitos y
// su personal, rutas del día (reasignar/cancelar) y mapa en vivo.

// ══ Zonas ═════════════════════════════════════════════════════════════

const _palette = ['#E53935', '#D81B60', '#8E24AA', '#3949AB', '#1E88E5', '#00897B', '#43A047', '#F9A825', '#FB8C00', '#6D4C41', '#546E7A', '#212121'];

/// Zonas de reparto (`/admin/delivery-zones`): nombre, código de 2–4
/// letras y color únicos por ciudad. Desactivar una zona no borra las
/// direcciones: quedan para actualizar.
class AdminZonesScreen extends ConsumerWidget {
  const AdminZonesScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [AdminDeliveryZoneDto? zone]) async {
    final result = await showDialog<_ZoneForm>(context: context, builder: (_) => _ZoneDialog(zone: zone));
    if (result == null || !context.mounted) return;
    final error = await runV4(
      ref,
      (r) => zone == null
          ? r.adminCreateZone(CreateDeliveryZoneDto(department: result.department, city: result.city, name: result.name, code: result.code, color: result.color))
          : r.adminUpdateZone(zone.id, UpdateDeliveryZoneDto(department: result.department, city: result.city, name: result.name, code: result.code, color: result.color)),
    );
    if (context.mounted) v4Snack(context, error, zone == null ? 'Zona creada' : 'Zona actualizada');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zonas de reparto')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(context, ref), icon: const Icon(Icons.add), label: const Text('Nueva zona')),
      body: V4Async<List<AdminDeliveryZoneDto>>(
        value: ref.watch(adminZonesProvider),
        builder: (zones) {
          final byCity = <String, List<AdminDeliveryZoneDto>>{};
          for (final z in zones) {
            byCity.putIfAbsent(z.city, () => []).add(z);
          }
          final cities = byCity.keys.toList()..sort();
          return ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.sm, AppSpacing.margin, 96),
            children: [
              for (final city in cities) ...[
                V4SectionTitle('$city · ${byCity[city]!.length} zonas'),
                for (final z in byCity[city]!..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)))
                  Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(hexToArgb(z.color)),
                        child: Text(z.code, style: TextStyle(color: Color(hexToArgb(z.textColor, fallback: 0xFFFFFFFF)), fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                      title: Text(z.name, style: TextStyle(color: z.isActive ? null : AppColors.textTertiary)),
                      subtitle: Text([
                        z.area,
                        if (z.counts != null) '${z.counts!.addresses} direcciones · ${z.counts!.stores} tiendas',
                        if (!z.isActive) 'inactiva',
                      ].join(' · ')),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'edit') return _edit(context, ref, z);
                          if (v == 'on') {
                            final e = await runV4(ref, (r) => r.adminUpdateZone(z.id, const UpdateDeliveryZoneDto(isActive: true)));
                            if (context.mounted) v4Snack(context, e, 'Zona activada');
                            return;
                          }
                          final ok = await v4Confirm(
                            context,
                            title: 'Desactivar ${z.name}',
                            message: 'Las direcciones de esta zona quedarán «para actualizar» y no se podrá comprar con ellas.',
                            confirm: 'Desactivar',
                            destructive: true,
                          );
                          if (!ok || !context.mounted) return;
                          final e = await runV4(ref, (r) => r.adminDeactivateZone(z.id));
                          if (context.mounted) v4Snack(context, e, 'Zona desactivada');
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 'edit', child: Text('Editar')),
                          z.isActive ? const PopupMenuItem(value: 'off', child: Text('Desactivar')) : const PopupMenuItem(value: 'on', child: Text('Activar')),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ZoneForm {
  const _ZoneForm(this.department, this.city, this.name, this.code, this.color);
  final BolivianDepartment department;
  final String city;
  final String name;
  final String code;
  final String color;
}

class _ZoneDialog extends StatefulWidget {
  const _ZoneDialog({this.zone});
  final AdminDeliveryZoneDto? zone;

  @override
  State<_ZoneDialog> createState() => _ZoneDialogState();
}

class _ZoneDialogState extends State<_ZoneDialog> {
  late BolivianDepartment _department = widget.zone?.department ?? BolivianDepartment.laPaz;
  late String _city = widget.zone?.city ?? 'La Paz';
  late final _name = TextEditingController(text: widget.zone?.name ?? '');
  late final _code = TextEditingController(text: widget.zone?.code ?? '');
  late String _color = widget.zone?.color ?? _palette.first;

  @override
  Widget build(BuildContext context) {
    final valid = _name.text.trim().length >= 2 && RegExp(r'^[A-Z0-9]{2,4}$').hasMatch(_code.text.trim());
    return AlertDialog(
      title: Text(widget.zone == null ? 'Nueva zona' : 'Editar zona'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CityPicker(department: _department, city: _city, showZoneHint: false, onChanged: (d, c) => setState(() {
              _department = d;
              _city = c;
            })),
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nombre (Ej. Sopocachi)'), onChanged: (_) => setState(() {})),
            TextField(
              controller: _code,
              maxLength: 4,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')), TextInputFormatter.withFunction((o, n) => n.copyWith(text: n.text.toUpperCase()))],
              decoration: const InputDecoration(labelText: 'Código de etiqueta (2–4)'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text('Color (único en la ciudad)'),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in _palette)
                  GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: Color(hexToArgb(c)),
                      child: c == _color ? Icon(Icons.check, size: 18, color: Color(hexToArgb(readableTextColor(c)))) : null,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(
          onPressed: valid ? () => Navigator.pop(context, _ZoneForm(_department, _city, _name.text.trim(), _code.text.trim(), _color)) : null,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

// ══ Depósitos ═════════════════════════════════════════════════════════

/// Depósitos (`/admin/warehouses`): horarios de rutas, límites por ruta y
/// operadores. Abrir uno lleva a la operación del depósito.
class AdminWarehousesScreen extends ConsumerWidget {
  const AdminWarehousesScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final body = await showDialog<CreateWarehouseDto>(context: context, builder: (_) => const _WarehouseDialog());
    if (body == null || !context.mounted) return;
    final error = await runV4(ref, (r) => r.adminCreateWarehouse(body));
    if (context.mounted) v4Snack(context, error, 'Depósito creado');
  }

  Future<void> _addStaff(BuildContext context, WidgetRef ref, WarehouseWithStaffDto w) async {
    final email = TextEditingController();
    final phone = TextEditingController();
    final name = TextEditingController();
    final password = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Operador para ${w.code}'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Si el correo ya tiene cuenta, se le suma el rol. Si no, se crea con esta contraseña.'),
            TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Correo')),
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Nombre (cuenta nueva)')),
            TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Celular (cuenta nueva)')),
            TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña (cuenta nueva)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Agregar')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final error = await runV4(
      ref,
      (r) => r.adminAddWarehouseStaff(w.id, AddWarehouseStaffDto(email: opt(email), phone: opt(phone), displayName: opt(name), password: opt(password))),
    );
    if (context.mounted) v4Snack(context, error, 'Operador agregado');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Depósitos')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _create(context, ref), icon: const Icon(Icons.add), label: const Text('Nuevo depósito')),
      body: V4Async<List<WarehouseWithStaffDto>>(
        value: ref.watch(adminWarehousesProvider),
        builder: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, 96),
          children: [
            for (final w in list) ...[
              V4Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.warehouse_outlined, color: AppColors.primaryDark),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: Text('${w.code} · ${w.name}', style: Theme.of(context).textTheme.titleMedium)),
                      StatusBadge(text: w.isActive ? 'Activo' : 'Inactivo', type: w.isActive ? BadgeType.success : BadgeType.neutral),
                    ]),
                    Text('${w.address} · ${w.city} · área ${w.zone}', style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Recojo desde ${w.routeWindowStart} (corte ${w.routeCutoff}) · entregas ${w.deliveryWindowStart}–${w.deliveryWindowEnd} · '
                      'máx. ${w.maxStopsPerRun} paradas / ${w.maxPackagesPerRun} paquetes',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                    ),
                    const Divider(),
                    Text('Operadores', style: Theme.of(context).textTheme.labelLarge),
                    if (w.staff.isEmpty) const Text('Sin operadores'),
                    for (final s in w.staff)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.badge_outlined),
                        title: Text(s.user.displayName ?? s.user.email),
                        subtitle: Text([s.user.email, if (s.user.phone != null) s.user.phone!].join(' · ')),
                        trailing: IconButton(
                          tooltip: 'Quitar',
                          icon: const Icon(Icons.person_remove_outlined, color: AppColors.errorDark),
                          onPressed: () async {
                            final e = await runV4(ref, (r) => r.adminRemoveWarehouseStaff(w.id, s.id));
                            if (context.mounted) v4Snack(context, e, 'Operador quitado');
                          },
                        ),
                      ),
                    Wrap(spacing: AppSpacing.sm, children: [
                      TextButton.icon(onPressed: () => _addStaff(context, ref, w), icon: const Icon(Icons.person_add_alt), label: const Text('Operador')),
                      TextButton.icon(
                        onPressed: () {
                          ref.read(selectedWarehouseIdProvider.notifier).state = w.id;
                          context.push('/warehouse');
                        },
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Operar'),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final e = await runV4(ref, (r) => r.adminUpdateWarehouse(w.id, UpdateWarehouseDto(isActive: !w.isActive)));
                          if (context.mounted) v4Snack(context, e, w.isActive ? 'Depósito desactivado' : 'Depósito activado');
                        },
                        icon: Icon(w.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline),
                        label: Text(w.isActive ? 'Desactivar' : 'Activar'),
                      ),
                    ]),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        ),
      ),
    );
  }
}

class _WarehouseDialog extends StatefulWidget {
  const _WarehouseDialog();

  @override
  State<_WarehouseDialog> createState() => _WarehouseDialogState();
}

class _WarehouseDialogState extends State<_WarehouseDialog> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  BolivianDepartment _department = BolivianDepartment.laPaz;
  String _city = 'La Paz';
  GeoPoint? _pin;

  @override
  Widget build(BuildContext context) {
    final valid = RegExp(r'^[A-Z0-9]{2,6}$').hasMatch(_code.text.trim()) && _name.text.trim().length >= 3 && _address.text.trim().length >= 5 && _pin != null;
    return AlertDialog(
      title: const Text('Nuevo depósito'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _code, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Código (Ej. LPZ)'), onChanged: (_) => setState(() {})),
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nombre'), onChanged: (_) => setState(() {})),
              CityPicker(department: _department, city: _city, showZoneHint: false, onChanged: (d, c) => setState(() {
                _department = d;
                _city = c;
              })),
              TextField(controller: _address, decoration: const InputDecoration(labelText: 'Dirección'), onChanged: (_) => setState(() {})),
              TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Teléfono (opcional)')),
              const SizedBox(height: AppSpacing.md),
              MapPinField(value: _pin, fallbackCenter: CityCenters.of(_city), label: 'Ubicación', onChanged: (p) => setState(() => _pin = p)),
              const SizedBox(height: AppSpacing.sm),
              const Text('Horarios por defecto: recojo desde 08:00, corte 13:00, entregas 14:00–19:00, lunes a sábado.'),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(
          onPressed: !valid
              ? null
              : () => Navigator.pop(
                    context,
                    CreateWarehouseDto(
                      code: _code.text.trim().toUpperCase(),
                      name: _name.text.trim(),
                      department: _department,
                      city: _city,
                      address: _address.text.trim(),
                      lat: _pin!.lat,
                      lng: _pin!.lng,
                      phone: _phone.text.trim().isEmpty ? null : normalizeBoPhone(_phone.text),
                    ),
                  ),
          child: const Text('Crear'),
        ),
      ],
    );
  }
}

// ══ Rutas ═════════════════════════════════════════════════════════════

final _adminRunStatusProvider = StateProvider.autoDispose<RunStatus?>((ref) => null);

/// Rutas de todos los depósitos (`/admin/delivery/runs`).
class AdminRunsScreen extends ConsumerStatefulWidget {
  const AdminRunsScreen({super.key, this.initialStatus});

  /// 19-11: `?status=CANCELLED` de los avisos «Rutas vencidas…».
  final String? initialStatus;

  @override
  ConsumerState<AdminRunsScreen> createState() => _AdminRunsScreenState();
}

class _AdminRunsScreenState extends ConsumerState<AdminRunsScreen> {
  @override
  void initState() {
    super.initState();
    final initial = enumFromApiOrNull(RunStatus.values, widget.initialStatus);
    if (initial != null) {
      Future.microtask(() {
        if (mounted) ref.read(_adminRunStatusProvider.notifier).state = initial;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(_adminRunStatusProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rutas'),
        actions: [IconButton(tooltip: 'Mapa en vivo', icon: const Icon(Icons.map_outlined), onPressed: () => context.push('/admin/live-map'))],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.sm, AppSpacing.margin, 0),
            child: Row(children: [
              ChoiceChip(label: const Text('Todas'), selected: status == null, onSelected: (_) => ref.read(_adminRunStatusProvider.notifier).state = null),
              for (final s in RunStatus.values) ...[
                const SizedBox(width: AppSpacing.xs),
                ChoiceChip(label: Text(s.label), selected: status == s, onSelected: (_) => ref.read(_adminRunStatusProvider.notifier).state = s),
              ],
            ]),
          ),
          Expanded(
            child: V4Async<RunPageDto>(
              value: ref.watch(adminRunsProvider((warehouseId: null, status: status))),
              builder: (page) => page.data.isEmpty
                  ? const Center(child: Text('No hay rutas con ese filtro'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.margin),
                      itemCount: page.data.length,
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (_, i) => RunCard(run: page.data[i], showRider: true, onTap: () => context.push('/admin/runs/${page.data[i].id}')),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

final _adminRunProvider = FutureProvider.autoDispose.family<DeliveryRunDto, String>((ref, id) {
  ref.watch(v4RefreshProvider);
  return ref.read(v4RepositoryProvider).adminRun(id);
});

/// Detalle de una ruta para el admin: paradas, reasignar o cancelar.
class AdminRunDetailScreen extends ConsumerWidget {
  const AdminRunDetailScreen({super.key, required this.runId});
  final String runId;

  Future<void> _reassign(BuildContext context, WidgetRef ref, DeliveryRunDto run) async {
    final riders = ref.read(ridersProvider).where((r) => r.isActive && r.riderType == (run.type == RunType.priority ? RiderType.priority : RiderType.standard)).toList();
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const ListTile(title: Text('Reasignar a…')),
          ListTile(leading: const Icon(Icons.person_off_outlined), title: const Text('Nadie (queda sin repartidor)'), onTap: () => Navigator.pop(ctx, '')),
          for (final r in riders)
            ListTile(
              leading: const Icon(Icons.two_wheeler),
              title: Text(r.name),
              subtitle: Text('${r.city} · ${r.vehicleType ?? ''}'),
              selected: r.id == run.riderId,
              onTap: () => Navigator.pop(ctx, r.id),
            ),
        ]),
      ),
    );
    if (chosen == null || !context.mounted) return;
    final error = await runV4(ref, (r) => r.adminReassignRun(run.id, chosen.isEmpty ? null : chosen));
    if (context.mounted) v4Snack(context, error, 'Ruta reasignada');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(ridersLoadProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Ruta')),
      body: V4Async<DeliveryRunDto>(
        value: ref.watch(_adminRunProvider(runId)),
        builder: (run) {
          final stops = [...run.stops]..sort((a, b) => a.sequence.compareTo(b.sequence));
          final line = geometryPoints(run.geometry);
          final pts = [for (final s in stops) GeoPoint(s.lat, s.lng)];
          return ListView(
            children: [
              SizedBox(
                height: 260,
                child: JotaMap(
                  center: pts.isEmpty ? CityCenters.of('La Paz') : pts.first,
                  fitToMarks: pts.length >= 2,
                  lines: [if (line.length >= 2) MapLine(line)],
                  marks: [
                    for (final s in stops)
                      MapMark(
                        GeoPoint(s.lat, s.lng),
                        label: '${s.sequence}',
                        size: 28,
                        icon: s.type == StopType.storePickup ? Icons.storefront : (s.type == StopType.warehouse ? Icons.warehouse : Icons.home_rounded),
                        color: s.status == StopStatus.done ? AppColors.successDark : (s.zone == null ? AppColors.primaryDark : Color(hexToArgb(s.zone!.color))),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.margin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RunCard(run: run, showRider: true),
                    const SizedBox(height: AppSpacing.sm),
                    if (run.status.isOpen)
                      Wrap(spacing: AppSpacing.sm, children: [
                        FilledButton.tonalIcon(onPressed: () => _reassign(context, ref, run), icon: const Icon(Icons.swap_horiz), label: const Text('Reasignar')),
                        TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
                          onPressed: () async {
                            final ok = await v4Confirm(
                              context,
                              title: 'Cancelar ruta',
                              message: 'Los envíos pendientes vuelven a la cola y entran en la próxima ruta.',
                              confirm: 'Cancelar ruta',
                              destructive: true,
                            );
                            if (!ok || !context.mounted) return;
                            final e = await runV4(ref, (r) => r.adminCancelRun(run.id));
                            if (context.mounted) v4Snack(context, e, 'Ruta cancelada');
                          },
                          icon: const Icon(Icons.cancel_outlined),
                          label: const Text('Cancelar'),
                        ),
                      ]),
                    const V4SectionTitle('Paradas'),
                    for (final s in stops)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(radius: 14, child: Text('${s.sequence}', style: const TextStyle(fontSize: 12))),
                        title: Text(s.seller?.storeName ?? s.shipment?.buyerName ?? s.type.label),
                        subtitle: Text([
                          s.type.label,
                          if (s.etaAt != null) 'ETA ${v4Time(s.etaAt)}',
                          if (s.failReason != null) s.failReason!,
                        ].join(' · ')),
                        trailing: StatusBadge(text: s.status.label, type: s.status.badge),
                        onTap: s.shipmentId == null ? null : () => context.push('/tracking/${s.shipmentId}'),
                      ),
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

// ══ Mapa en vivo ══════════════════════════════════════════════════════

/// Mapa en vivo (`GET /admin/delivery/map`, cada 10 s): depósitos,
/// repartidores con su última posición y paradas de las rutas abiertas.
class AdminLiveMapScreen extends ConsumerStatefulWidget {
  const AdminLiveMapScreen({super.key});

  @override
  ConsumerState<AdminLiveMapScreen> createState() => _AdminLiveMapScreenState();
}

class _AdminLiveMapScreenState extends ConsumerState<AdminLiveMapScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Refresca cada 10 s solo si el pedido anterior terminó: antes, si
    // `GET /admin/delivery/map` tardaba más de 10 s (túnel), se cortaba y
    // volvía a empezar, y la pantalla quedaba cargando para siempre.
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || ref.read(adminMapProvider(null)).isLoading) return;
      ref.invalidate(adminMapProvider(null));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final map = ref.watch(adminMapProvider(null));
    return Scaffold(
      appBar: AppBar(title: const Text('Mapa en vivo')),
      body: V4Async<AdminDeliveryMapDto>(
        value: map,
        builder: (m) {
          // Centro: un repartidor activo o, si no hay, el depósito de la
          // ciudad elegida en el inicio (antes, el primer depósito de la
          // lista: Cochabamba, con todo pasando en La Paz).
          final home = ref.watch(homeLocationProvider);
          final cityWh = m.warehouses.where((w) => w.city.toLowerCase() == home.city.toLowerCase());
          final center = m.riders.isNotEmpty
              ? GeoPoint(m.riders.first.lat, m.riders.first.lng)
              : cityWh.isNotEmpty
                  ? GeoPoint(cityWh.first.lat, cityWh.first.lng)
                  : CityCenters.of(home.national ? 'La Paz' : home.city);
          return Column(
            children: [
              Expanded(
                child: JotaMap(
                  center: center,
                  zoom: 12,
                  marks: [
                    for (final w in m.warehouses) MapMark(GeoPoint(w.lat, w.lng), icon: Icons.warehouse, color: AppColors.secondary, label: w.code),
                    for (final run in m.runs)
                      for (final s in run.stops)
                        if (s.status == StopStatus.pending || s.status == StopStatus.arrived)
                          MapMark(GeoPoint(s.lat, s.lng), icon: s.type == StopType.storePickup ? Icons.storefront : Icons.home_rounded, size: 22, color: AppColors.textSecondary),
                    for (final r in m.riders) MapMark(GeoPoint(r.lat, r.lng), icon: Icons.two_wheeler, color: AppColors.primaryDark, label: r.displayName ?? 'Repartidor'),
                  ],
                ),
              ),
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(children: [
                  Expanded(child: Text('${m.riders.length} ${m.riders.length == 1 ? 'repartidor' : 'repartidores'} con ubicación · ${m.runs.length} rutas abiertas')),
                  TextButton(onPressed: () => context.push('/admin/runs'), child: const Text('Ver rutas')),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
}
