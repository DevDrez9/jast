import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/delivery_zones.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/city_picker.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../logistics/presentation/widgets/rider_shift_card.dart';

// Admin › Turnos (back 05-11-2026): el admin arma el horario por ciudad y
// zona (recojo, entrega y motos prioritarias) y pone a los repartidores en
// cada turno. El back genera las rutas 15 min antes del turno y las asigna;
// cada prioritario va solo a la moto libre más cercana en turno.

const _dayLetters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
const _dayNames = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

bool _sameArea(String a, String b) => DeliveryZones.zoneOf(a) == DeliveryZones.zoneOf(b);

/// Nombre corto del área de reparto: «La Paz» (La Paz y El Alto cuentan como una).
String _areaLabel(String city) => DeliveryZones.metropolitan[DeliveryZones.zoneOf(city)]?.first ?? city;

/// Abre el formulario de turno (nuevo o editar). Devuelve el turno guardado.
Future<DeliveryShiftDto?> showShiftForm(BuildContext context, {DeliveryShiftDto? shift}) => showModalBottomSheet<DeliveryShiftDto>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: AppMotion.sheetStyle,
      builder: (_) => _ShiftForm(shift: shift),
    );

// ══ Horario ═══════════════════════════════════════════════════════════

/// Horario de turnos: filtro por ciudad y zona, en lista o en vista
/// semanal (columnas lunes–domingo con el color de la zona).
class AdminShiftsScreen extends ConsumerStatefulWidget {
  const AdminShiftsScreen({super.key});

  @override
  ConsumerState<AdminShiftsScreen> createState() => _AdminShiftsScreenState();
}

// La vista y los filtros se recuerdan mientras la app está abierta (antes
// volvían a «semana» y «Todas las ciudades» al entrar de nuevo).
String? _lastCity;
String? _lastZoneId;
bool _lastWeek = true;

class _AdminShiftsScreenState extends ConsumerState<AdminShiftsScreen> {
  String? _city = _lastCity;
  String? _zoneId = _lastZoneId;
  bool _week = _lastWeek;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _lastCity = _city;
    _lastZoneId = _zoneId;
    _lastWeek = _week;
  }

  Future<void> _create() async {
    final saved = await showShiftForm(context);
    if (saved != null && mounted) context.push('/admin/shifts/${saved.id}');
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(ridersLoadProvider); // para el formulario (GET /admin/delivery/riders)
    final zones = ref.watch(adminZonesProvider).value ?? const <AdminDeliveryZoneDto>[];
    final async = ref.watch(adminShiftsProvider((type: null, city: _city, zoneId: _zoneId, riderId: null)));
    final all = ref.watch(adminShiftsProvider((type: null, city: null, zoneId: null, riderId: null))).value ?? const <DeliveryShiftDto>[];
    // Ciudades con turnos o con zonas (La Paz y El Alto cuentan como una).
    final cities = <String, String>{
      for (final z in zones.where((z) => z.isActive)) DeliveryZones.zoneOf(z.city): z.city,
      for (final s in all) DeliveryZones.zoneOf(s.city): s.city,
    };
    final cityZones = _city == null ? const <AdminDeliveryZoneDto>[] : zones.where((z) => z.isActive && _sameArea(z.city, _city!)).toList();
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Turnos de reparto'),
        actions: [
          IconButton(
            tooltip: _week ? 'Ver en lista' : 'Ver semana',
            icon: Icon(_week ? Icons.view_list_outlined : Icons.calendar_view_week_outlined),
            onPressed: () => setState(() => _week = !_week),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _create, icon: const Icon(Icons.add), label: const Text('Nuevo turno')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.sm, AppSpacing.margin, 0),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Todas las ciudades'),
                  selected: _city == null,
                  onSelected: (_) => setState(() {
                    _city = null;
                    _zoneId = null;
                  }),
                ),
                for (final c in cities.values) ...[
                  const SizedBox(width: AppSpacing.xs),
                  ChoiceChip(
                    label: Text(_areaLabel(c)),
                    selected: _city != null && _sameArea(_city!, c),
                    onSelected: (_) => setState(() {
                      _city = c;
                      _zoneId = null;
                    }),
                  ),
                ],
              ],
            ),
          ),
          if (cityZones.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.xs, AppSpacing.margin, 0),
              child: Row(
                children: [
                  ChoiceChip(label: const Text('Todas las zonas'), selected: _zoneId == null, onSelected: (_) => setState(() => _zoneId = null)),
                  for (final z in cityZones) ...[
                    const SizedBox(width: AppSpacing.xs),
                    ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: Color(hexToArgb(z.color)), radius: 6),
                      label: Text(z.name),
                      selected: _zoneId == z.id,
                      onSelected: (_) => setState(() => _zoneId = z.id),
                    ),
                  ],
                ],
              ),
            ),
          Expanded(
            child: V4Async<List<DeliveryShiftDto>>(
              value: async,
              builder: (shifts) {
                if (shifts.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.margin),
                    children: [
                      V4Notice(
                        tone: V4Tone.neutral,
                        icon: Icons.calendar_today_outlined,
                        text: _zoneId != null
                            ? 'No hay turnos solo de esta zona. Los turnos «Toda la ciudad» también la cubren.'
                            : 'No hay turnos. Crea uno de recojo, de entrega o de motos prioritarias y pon a sus repartidores.',
                      ),
                    ],
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => bumpV4(ref),
                  child: _week ? _WeekView(shifts: shifts) : _ListView(shifts: shifts),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, 0, AppSpacing.margin, AppSpacing.xs),
            child: Text('Horas de Bolivia · un turno sin zona cubre toda la ciudad', style: text.bodySmall?.copyWith(color: AppColors.textTertiary)),
          ),
        ],
      ),
    );
  }
}

/// Cuántos repartidores del turno reciben trabajo.
int _availableRiders(DeliveryShiftDto s) => s.riders.where((r) => r.available).length;

class _ListView extends StatelessWidget {
  const _ListView({required this.shifts});
  final List<DeliveryShiftDto> shifts;

  @override
  Widget build(BuildContext context) {
    final byCity = <String, List<DeliveryShiftDto>>{};
    for (final s in shifts) {
      byCity.putIfAbsent(DeliveryZones.zoneOf(s.city), () => []).add(s);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.margin, 0, AppSpacing.margin, 96),
      children: [
        for (final e in byCity.entries) ...[
          V4SectionTitle(_areaLabel(e.value.first.city)),
          for (final type in ShiftType.values)
            for (final s in e.value.where((s) => s.type == type).toList()..sort((a, b) => a.startTime.compareTo(b.startTime)))
              Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShiftLine(
                        shift: s,
                        onTap: () => context.push('/admin/shifts/${s.id}'),
                        trailing: _RidersBadge(shift: s),
                      ),
                      // El aviso va debajo: a la derecha le quitaba el ancho
                      // al nombre del turno («Recojo Sopoc / achi»).
                      if (s.generationToday == ShiftGeneration.missed)
                        const Padding(
                          padding: EdgeInsets.only(left: 56, bottom: AppSpacing.sm),
                          child: StatusBadge(text: 'Rutas de hoy sin generar', type: BadgeType.warning),
                        ),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

class _RidersBadge extends StatelessWidget {
  const _RidersBadge({required this.shift});
  final DeliveryShiftDto shift;

  @override
  Widget build(BuildContext context) {
    final n = _availableRiders(shift);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (shift.onNow) const StatusBadge(text: 'En curso', type: BadgeType.success),
        const SizedBox(height: 2),
        StatusBadge(
          text: n == 0 ? 'Sin repartidores' : (n == 1 ? '1 repartidor' : '$n repartidores'),
          type: n == 0 && shift.isActive ? BadgeType.warning : BadgeType.neutral,
        ),
      ],
    );
  }
}

/// Vista semanal: una columna por día con los bloques de cada turno. Abre
/// mostrando el día de hoy (antes empezaba en lunes y hoy quedaba fuera).
class _WeekView extends StatefulWidget {
  const _WeekView({required this.shifts});
  final List<DeliveryShiftDto> shifts;

  @override
  State<_WeekView> createState() => _WeekViewState();
}

class _WeekViewState extends State<_WeekView> {
  static const _columnWidth = 150.0 + AppSpacing.sm;
  late final _scroll = ScrollController(initialScrollOffset: (DateTime.now().weekday - 1) * _columnWidth);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shifts = widget.shifts;
    final text = Theme.of(context).textTheme;
    final today = DateTime.now().weekday;
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, AppSpacing.sm, 0, 96),
      children: [
        SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var d = 1; d <= 7; d++)
                Container(
                  width: 150,
                  margin: const EdgeInsets.only(right: AppSpacing.sm),
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: d == today ? AppColors.primaryLight : AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        child: Text(_dayNames[d - 1], style: text.labelLarge?.copyWith(color: d == today ? AppColors.primaryDark : null)),
                      ),
                      for (final s in shifts.where((s) => s.weekdays.contains(d)).toList()..sort((a, b) => a.startTime.compareTo(b.startTime)))
                        _WeekBlock(shift: s, live: s.onNow && d == today),
                      if (!shifts.any((s) => s.weekdays.contains(d)))
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.xs),
                          child: Text('Sin turnos', style: text.bodySmall?.copyWith(color: AppColors.textTertiary)),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.md, AppSpacing.margin, 0),
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              for (final t in ShiftType.values)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(shiftTypeIcon(t), size: 16, color: Color(hexToArgb(shiftTypeColorHex(t)))),
                  const SizedBox(width: 4),
                  Text('${t.label} (toda la ciudad)', style: text.bodySmall),
                ]),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeekBlock extends StatelessWidget {
  const _WeekBlock({required this.shift, required this.live});
  final DeliveryShiftDto shift;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final s = shift;
    final bg = shiftColor(s);
    final fg = shiftOnColor(s);
    final text = Theme.of(context).textTheme;
    final n = _availableRiders(s);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Material(
        color: s.isActive ? bg : bg.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppRadius.normal),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.normal),
          onTap: () => context.push('/admin/shifts/${s.id}'),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: live ? BoxDecoration(border: Border.all(color: AppColors.successDark, width: 2), borderRadius: BorderRadius.circular(AppRadius.normal)) : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(shiftTypeIcon(s.type), size: 14, color: fg),
                  const SizedBox(width: 4),
                  Expanded(child: Text(s.hours, style: text.labelMedium?.copyWith(color: fg, fontWeight: FontWeight.w700))),
                ]),
                Text(s.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodySmall?.copyWith(color: fg)),
                Text(
                  [s.zone?.name ?? 'Toda la ciudad', n == 0 ? '⚠ sin repartidores' : '$n rep.'].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelSmall?.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ══ Detalle ═══════════════════════════════════════════════════════════

/// Detalle de un turno: días, horas, zona, sus repartidores («Personal» /
/// «Asociado», tachados si no reciben trabajo), «Generar ahora» (recojo y
/// entrega) y activar / eliminar.
class AdminShiftDetailScreen extends ConsumerWidget {
  const AdminShiftDetailScreen({super.key, required this.shiftId});
  final String shiftId;

  Future<void> _edit(BuildContext context, DeliveryShiftDto s) async {
    final saved = await showShiftForm(context, shift: s);
    if (saved != null && context.mounted) v4Snack(context, null, 'Turno actualizado');
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, DeliveryShiftDto s) async {
    if (s.isActive) {
      final ok = await v4Confirm(
        context,
        title: 'Desactivar turno',
        message: 'Sus repartidores dejan de recibir trabajo en este horario.${s.type == ShiftType.priority ? ' Si no queda otro turno de motos, el prioritario no se ofrecerá en esta zona.' : ''}',
        confirm: 'Desactivar',
        destructive: true,
      );
      if (!ok || !context.mounted) return;
    }
    final error = await runV4(ref, (r) => r.adminUpdateShift(s.id, UpdateShiftDto(isActive: !s.isActive)));
    if (context.mounted) v4Snack(context, error, s.isActive ? 'Turno desactivado' : 'Turno activado');
  }

  Future<void> _generate(BuildContext context, WidgetRef ref, DeliveryShiftDto s) async {
    ShiftGenerateResultDto? res;
    final error = await runV4(ref, (r) async => res = await r.adminGenerateShift(s.id));
    if (!context.mounted) return;
    if (error != null || res == null) return v4Snack(context, error);
    final result = res!;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rutas generadas'),
        content: Text([
          result.message,
          if (result.runs > 0) '${result.assigned} de ${result.runs} asignadas a repartidores del turno.',
          if (result.runs > result.assigned) 'Las que quedaron sin repartidor se asignan a mano en «Rutas de reparto».',
        ].join('\n\n')),
        actions: [
          if (result.runs > 0)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.push('/admin/runs');
              },
              child: const Text('Ver rutas'),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Listo')),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, DeliveryShiftDto s) async {
    final ok = await v4Confirm(
      context,
      title: 'Eliminar «${s.title}»',
      message: 'Las rutas que ya generó siguen igual. Sus repartidores dejan de tener este horario.',
      confirm: 'Eliminar',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final error = await runV4(ref, (r) => r.adminDeleteShift(s.id));
    if (!context.mounted) return;
    v4Snack(context, error, 'Turno eliminado');
    if (error == null) context.pop();
  }

  Future<void> _riders(BuildContext context, WidgetRef ref, DeliveryShiftDto s) async {
    final ids = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: AppMotion.sheetStyle,
      builder: (_) => _RidersPicker(shift: s),
    );
    if (ids == null || !context.mounted) return;
    final error = await runV4(ref, (r) => r.adminSetShiftRiders(s.id, ids));
    if (context.mounted) v4Snack(context, error, 'Repartidores del turno actualizados');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(ridersLoadProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Turno')),
      body: V4Async<DeliveryShiftDto>(
        value: ref.watch(adminShiftProvider(shiftId)),
        builder: (s) {
          final text = Theme.of(context).textTheme;
          final available = _availableRiders(s);
          return RefreshIndicator(
            onRefresh: () async => bumpV4(ref),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, AppSpacing.xxl),
              children: [
                V4Card(
                  borderColor: s.onNow ? AppColors.successDark : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: shiftColor(s),
                            child: Icon(shiftTypeIcon(s.type), color: shiftOnColor(s)),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.title, style: text.titleMedium),
                                Text(s.type.label, style: text.bodySmall?.copyWith(color: AppColors.textTertiary)),
                              ],
                            ),
                          ),
                          if (s.onNow) const StatusBadge(text: 'En curso', type: BadgeType.success),
                          if (!s.isActive) const StatusBadge(text: 'Desactivado', type: BadgeType.neutral),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      V4Row('Ciudad', s.city),
                      V4Row('Zona', s.zone?.name ?? 'Toda la ciudad'),
                      V4Row('Días', shiftDaysText(s.weekdays)),
                      V4Row('Horario', '${s.hours} (hora de Bolivia)'),
                      // 05-11 noche: el back dice cómo quedaron las rutas de hoy.
                      if (s.type.generatesRuns) V4Row('Rutas de hoy', _generationText(s)),
                      if (s.type.generatesRuns && s.lastGeneratedOn != null) V4Row('Última generación', s.lastGeneratedOn!),
                      if (s.next.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text('Próximos', style: text.labelMedium?.copyWith(color: AppColors.textTertiary)),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [for (final o in s.next.take(5)) Chip(label: Text(shiftWhen(o.startAt)), visualDensity: VisualDensity.compact)],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (s.isActive && available == 0)
                  V4Notice(
                    tone: V4Tone.warning,
                    icon: Icons.person_off_outlined,
                    text: s.type == ShiftType.priority
                        ? 'Sin motos disponibles: mientras dure el turno no se ofrecerá el prioritario en esta zona (salvo que otro turno la cubra).'
                        : 'Sin repartidores disponibles: las rutas de este turno quedarán sin asignar y te llegará el aviso «Turno sin repartidores».',
                  ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    OutlinedButton.icon(onPressed: () => _edit(context, s), icon: const Icon(Icons.edit_outlined), label: const Text('Editar')),
                    if (s.type.generatesRuns)
                      FilledButton.tonalIcon(
                        onPressed: s.isActive ? () => _generate(context, ref, s) : null,
                        icon: const Icon(Icons.auto_awesome_motion_outlined),
                        label: const Text('Generar ahora'),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => _toggle(context, ref, s),
                      icon: Icon(s.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline),
                      label: Text(s.isActive ? 'Desactivar' : 'Activar'),
                    ),
                    TextButton.icon(
                      onPressed: () => _delete(context, ref, s),
                      style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Eliminar'),
                    ),
                  ],
                ),
                if (s.type.generatesRuns)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      'Las rutas se generan solas 15 min antes del inicio, una vez por día. «Generar ahora» arma las de pedidos que quedaron listos tarde.',
                      style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
                    ),
                  ),
                V4SectionTitle(
                  'Repartidores (${s.riders.length})',
                  trailing: TextButton.icon(onPressed: () => _riders(context, ref, s), icon: const Icon(Icons.group_add_outlined, size: 18), label: const Text('Cambiar')),
                ),
                if (s.riders.isEmpty)
                  Text(
                    s.type == ShiftType.priority ? 'Agrega motos (repartidores prioritarios) de ${s.city}.' : 'Agrega repartidores estándar de ${s.city}.',
                    style: text.bodyMedium,
                  ),
                for (final r in s.riders)
                  Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: ListTile(
                      leading: Icon(r.riderType == RiderType.priority ? Icons.two_wheeler : Icons.route_outlined,
                          color: r.available ? AppColors.primaryDark : AppColors.textTertiary),
                      title: Text(
                        r.displayName,
                        style: TextStyle(decoration: r.available ? null : TextDecoration.lineThrough, color: r.available ? null : AppColors.textTertiary),
                      ),
                      subtitle: Text([
                        if (r.phone != null) formatBoPhone(r.phone),
                        if (r.vehicleType != null) r.vehicleType!,
                        if (r.licensePlate != null) r.licensePlate!,
                        if (!r.available) 'Inactivo o sin verificar: no recibe trabajo',
                      ].join(' · ')),
                      trailing: StatusBadge(
                        text: r.employmentType.label,
                        type: r.employmentType == EmploymentType.staff ? BadgeType.info : BadgeType.neutral,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ══ Repartidores del turno ════════════════════════════════════════════

/// Elegir los repartidores del turno: de la misma ciudad y del tipo que
/// corresponde (motos para PRIORITY, estándar para recojo/entrega).
class _RidersPicker extends ConsumerStatefulWidget {
  const _RidersPicker({required this.shift});
  final DeliveryShiftDto shift;

  @override
  ConsumerState<_RidersPicker> createState() => _RidersPickerState();
}

class _RidersPickerState extends ConsumerState<_RidersPicker> {
  late final Set<String> _selected = {for (final r in widget.shift.riders) r.id};

  @override
  Widget build(BuildContext context) {
    final s = widget.shift;
    final text = Theme.of(context).textTheme;
    final candidates = ref.watch(ridersProvider).where((r) => r.riderType == s.type.riderType && _sameArea(r.city, s.city)).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, AppSpacing.xs),
              child: Text('Repartidores del turno', style: text.headlineSmall),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
              child: Text(
                '${s.type == ShiftType.priority ? 'Motos (prioritarios)' : 'Repartidores estándar'} de ${s.city}.',
                style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
              ),
            ),
            Flexible(
              child: candidates.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(AppSpacing.margin),
                      child: V4Notice(tone: V4Tone.neutral, text: 'No hay repartidores de este tipo en la ciudad. Créalos en «Repartidores».'),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        for (final r in candidates)
                          CheckboxListTile(
                            value: _selected.contains(r.id),
                            onChanged: (v) => setState(() => v == true ? _selected.add(r.id) : _selected.remove(r.id)),
                            title: Text(r.name),
                            subtitle: Text([
                              r.employmentType.label,
                              r.city,
                              if (!r.isActive || !r.isVerified) 'inactivo o sin verificar',
                            ].join(' · ')),
                          ),
                      ],
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.margin),
              child: PrimaryButton(text: 'Guardar (${_selected.length})', onPressed: () => Navigator.pop(context, _selected.toList())),
            ),
          ],
        ),
      ),
    );
  }
}

// ══ Formulario ════════════════════════════════════════════════════════

class _ShiftForm extends ConsumerStatefulWidget {
  const _ShiftForm({this.shift});
  final DeliveryShiftDto? shift;

  @override
  ConsumerState<_ShiftForm> createState() => _ShiftFormState();
}

class _ShiftFormState extends ConsumerState<_ShiftForm> {
  late ShiftType _type = widget.shift?.type ?? ShiftType.pickup;
  late BolivianDepartment _department = widget.shift?.department ?? BolivianDepartment.laPaz;
  late String _city = widget.shift?.city ?? 'La Paz';
  late String? _zoneId = widget.shift?.zoneId;
  late final _name = TextEditingController(text: widget.shift?.name ?? '');
  late final Set<int> _days = {...?widget.shift?.weekdays};
  late String _start = widget.shift?.startTime ?? '09:00';
  late String _end = widget.shift?.endTime ?? '11:00';
  final Set<String> _riders = {};
  bool _saving = false;
  String? _error;

  bool get _editing => widget.shift != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  static int _minutes(String hhmm) {
    final p = hhmm.split(':');
    return (int.tryParse(p.first) ?? 0) * 60 + (p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
  }

  static String _hhmm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickTime(bool start) async {
    final m = _minutes(start ? _start : _end);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
      helpText: start ? 'Hora de inicio' : 'Hora de fin',
      builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (picked == null) return;
    setState(() => start ? _start = _hhmm(picked) : _end = _hhmm(picked));
  }

  /// Mismas reglas que el back, para avisar antes de enviar.
  String? _validate() {
    if (_city.trim().isEmpty) return 'Elige la ciudad del turno';
    if (_days.isEmpty) return 'Elige al menos un día de la semana';
    final a = _minutes(_start), b = _minutes(_end);
    if (b <= a) return 'La hora de fin debe ser posterior a la de inicio (los turnos no cruzan la medianoche)';
    if (b - a < 30) return 'Un turno dura al menos 30 minutos';
    return null;
  }

  Future<void> _save() async {
    final invalid = _validate();
    if (invalid != null) return setState(() => _error = invalid);
    setState(() {
      _saving = true;
      _error = null;
    });
    final days = _days.toList()..sort();
    DeliveryShiftDto? saved;
    final current = widget.shift;
    final error = await runV4(ref, (r) async {
      if (current == null) {
        saved = await r.adminCreateShift(CreateShiftDto(
          type: _type,
          department: _department,
          city: DeliveryZones.normalizeCity(_city),
          zoneId: _zoneId,
          name: _name.text.trim().isEmpty ? null : _name.text.trim(),
          weekdays: days,
          startTime: _start,
          endTime: _end,
          riderIds: _riders.isEmpty ? null : _riders.toList(),
        ));
      } else {
        saved = await r.adminUpdateShift(
          current.id,
          UpdateShiftDto(
            zoneId: _zoneId,
            clearZone: _zoneId == null && current.zoneId != null,
            name: _name.text.trim(),
            weekdays: days,
            startTime: _start,
            endTime: _end,
          ),
        );
      }
    });
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final zones = (ref.watch(adminZonesProvider).value ?? const <AdminDeliveryZoneDto>[])
        .where((z) => z.isActive && _sameArea(z.city, _city))
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final candidates = ref.watch(ridersProvider).where((r) => r.riderType == _type.riderType && _sameArea(r.city, _city)).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_editing ? 'Editar turno' : 'Nuevo turno', style: text.headlineSmall),
              const SizedBox(height: AppSpacing.lg),
              if (!_editing) ...[
                SegmentedButton<ShiftType>(
                  showSelectedIcon: false,
                  segments: [
                    for (final t in ShiftType.values)
                      ButtonSegment(value: t, icon: Icon(shiftTypeIcon(t), size: 18), label: Text(t == ShiftType.priority ? 'Motos' : t.label)),
                  ],
                  selected: {_type},
                  onSelectionChanged: (s) => setState(() {
                    _type = s.first;
                    _riders.clear();
                  }),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  switch (_type) {
                    ShiftType.pickup => 'Recojo: tiendas → depósito. Las rutas se arman 15 min antes y se asignan a sus repartidores estándar.',
                    ShiftType.delivery => 'Entrega: depósito → compradores (respetando su horario de recepción).',
                    ShiftType.priority => 'Motos en espera: cada prioritario va solo a la moto libre más cercana. Sin motos en turno, el prioritario no se ofrece.',
                  },
                  style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
                const SizedBox(height: AppSpacing.md),
                CityPicker(
                  department: _department,
                  city: _city,
                  showZoneHint: false,
                  onChanged: (d, c) => setState(() {
                    _department = d;
                    _city = c;
                    _zoneId = null;
                    _riders.clear();
                  }),
                ),
              ] else
                Text('${widget.shift!.type.label} · ${widget.shift!.city}', style: text.bodyMedium),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String?>(
                initialValue: zones.any((z) => z.id == _zoneId) ? _zoneId : null,
                decoration: const InputDecoration(labelText: 'Zona'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Toda la ciudad')),
                  for (final z in zones)
                    DropdownMenuItem<String?>(
                      value: z.id,
                      child: Row(children: [
                        CircleAvatar(radius: 6, backgroundColor: Color(hexToArgb(z.color))),
                        const SizedBox(width: AppSpacing.sm),
                        Text(z.name),
                      ]),
                    ),
                ],
                onChanged: (v) => setState(() => _zoneId = v),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nombre (opcional)', hintText: 'Ej. Recojo mañana Sopocachi')),
              const SizedBox(height: AppSpacing.md),
              Text('Días', style: text.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  for (var d = 1; d <= 7; d++)
                    FilterChip(
                      label: Text(_dayLetters[d - 1]),
                      tooltip: _dayNames[d - 1],
                      showCheckmark: false,
                      selected: _days.contains(d),
                      onSelected: (v) => setState(() {
                        v ? _days.add(d) : _days.remove(d);
                        _error = null;
                      }),
                    ),
                ],
              ),
              Text(
                'Para horarios distintos según el día (lun–vie 9–11, sábado 9–10) o varias franjas en un día, crea un turno por cada uno.',
                style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(onPressed: () => _pickTime(true), icon: const Icon(Icons.schedule), label: Text('Inicio $_start')),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(onPressed: () => _pickTime(false), icon: const Icon(Icons.schedule), label: Text('Fin $_end')),
                  ),
                ],
              ),
              if (!_editing) ...[
                const SizedBox(height: AppSpacing.md),
                Text(_type == ShiftType.priority ? 'Motos del turno' : 'Repartidores del turno', style: text.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                if (candidates.isEmpty)
                  Text(
                    'No hay ${_type == ShiftType.priority ? 'motos (repartidores prioritarios)' : 'repartidores estándar'} en esta ciudad. Puedes crear el turno y agregarlos después.',
                    style: text.bodySmall,
                  )
                else
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final r in candidates)
                        FilterChip(
                          label: Text([r.name, r.employmentType.label, if (!r.isActive || !r.isVerified) 'inactivo o sin verificar'].join(' · ')),
                          selected: _riders.contains(r.id),
                          onSelected: (r.isActive && r.isVerified) ? (v) => setState(() => v ? _riders.add(r.id) : _riders.remove(r.id)) : null,
                        ),
                    ],
                  ),
              ],
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(_error!, style: text.bodySmall?.copyWith(color: AppColors.errorDark)),
              ],
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(text: _saving ? 'Guardando…' : 'Guardar', onPressed: _saving ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}

/// «Generadas», «Pendientes (08:45)», «No se generaron» o «Hoy no hay turno».
String _generationText(DeliveryShiftDto s) {
  final at = s.generatesAt == null ? '' : ' (${s.generatesAt})';
  return switch (s.generationToday) {
    ShiftGeneration.done => 'Generadas',
    ShiftGeneration.pending => 'Pendientes$at',
    ShiftGeneration.missed => 'No se generaron: usa «Generar ahora»',
    null => s.isActive ? 'Hoy no le toca' : 'Turno desactivado',
  };
}
