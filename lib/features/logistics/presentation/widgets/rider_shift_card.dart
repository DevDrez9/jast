import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/models/zone_models.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/v4/v4_providers.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/status_badge.dart';

// Turnos de reparto (05-11-2026): el admin arma el horario por ciudad y zona
// y pone a los repartidores en cada turno. El repartidor ya no elige nada:
// ve aquí si está en turno y cuándo es el próximo.

const _shortDays = ['', 'lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

/// `[1,2,3,4,5]` → «lun–vie»; `[1..7]` → «todos los días»; `[1,3,5]` →
/// «lun, mié, vie».
String shiftDaysText(List<int> days) {
  final d = {...days.where((x) => x >= 1 && x <= 7)}.toList()..sort();
  if (d.isEmpty) return 'sin días';
  if (d.length == 7) return 'todos los días';
  final parts = <String>[];
  var i = 0;
  while (i < d.length) {
    var j = i;
    while (j + 1 < d.length && d[j + 1] == d[j] + 1) {
      j++;
    }
    if (j - i >= 2) {
      parts.add('${_shortDays[d[i]]}–${_shortDays[d[j]]}');
    } else {
      for (var k = i; k <= j; k++) {
        parts.add(_shortDays[d[k]]);
      }
    }
    i = j + 1;
  }
  return parts.join(', ');
}

/// «hoy 14:00», «mañana 09:00» o «lun 10/11 09:00».
String shiftWhen(DateTime at) {
  final l = at.toLocal();
  final now = DateTime.now();
  final days = DateTime(l.year, l.month, l.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  final time = v4Time(l);
  if (days == 0) return 'hoy $time';
  if (days == 1) return 'mañana $time';
  return '${_shortDays[l.weekday]} ${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')} $time';
}

IconData shiftTypeIcon(ShiftType t) => switch (t) {
      ShiftType.pickup => Icons.storefront_outlined,
      ShiftType.delivery => Icons.home_work_outlined,
      ShiftType.priority => Icons.two_wheeler,
    };

/// Color del turno en hex: el de su zona; sin zona (toda la ciudad), uno
/// por tipo para distinguirlos en la vista semanal (antes todos guinda).
String shiftColorHex(DeliveryShiftDto s) => s.zone?.color ?? shiftTypeColorHex(s.type);

/// Color de un turno sin zona, según su tipo.
String shiftTypeColorHex(ShiftType t) => switch (t) {
      ShiftType.pickup => '#00695C',
      ShiftType.delivery => '#283593',
      ShiftType.priority => '#78011E',
    };

Color shiftColor(DeliveryShiftDto s) => Color(hexToArgb(shiftColorHex(s)));

/// Texto legible sobre [shiftColor].
Color shiftOnColor(DeliveryShiftDto s) => Color(hexToArgb(readableTextColor(shiftColorHex(s))));

/// Estado del turno del repartidor: «En turno: Recojo Sopocachi 09:00–11:00»
/// o «Fuera de turno · próximo: mañana 09:00», y la lista de sus turnos
/// (`GET /delivery/me/shifts`).
class RiderShiftCard extends ConsumerWidget {
  const RiderShiftCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myShiftsProvider);
    final text = Theme.of(context).textTheme;
    return async.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => const V4Card(child: LinearProgressIndicator()),
      error: (e, _) => V4Notice(
        tone: V4Tone.warning,
        icon: Icons.schedule,
        text: 'No pudimos cargar tus turnos.',
        action: TextButton(onPressed: () => ref.invalidate(myShiftsProvider), child: const Text('Reintentar')),
      ),
      data: (my) {
        final current = my.current;
        final upcoming = my.upcoming;
        return V4Card(
          borderColor: my.onDuty ? AppColors.successDark : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(my.onDuty ? Icons.play_circle_outline : Icons.schedule, color: my.onDuty ? AppColors.successDark : AppColors.textTertiary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(my.onDuty ? 'En turno' : 'Fuera de turno', style: text.titleMedium)),
                  StatusBadge(text: my.onDuty ? 'Activo' : 'Libre', type: my.onDuty ? BadgeType.success : BadgeType.neutral),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (current != null)
                Text('${current.title} · ${current.hours}', style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600))
              else if (upcoming != null)
                Text('Próximo: ${shiftWhen(upcoming.at.startAt)} · ${upcoming.shift.title}', style: text.bodyMedium)
              else if (my.shifts.isEmpty)
                Text('Aún no tienes turnos. El administrador te pone en un turno y te llega un aviso.', style: text.bodyMedium)
              else
                Text('No tienes turnos en los próximos 7 días.', style: text.bodyMedium),
              if (current != null) ...[
                const SizedBox(height: 2),
                Text(
                  switch (current.type) {
                    ShiftType.priority => 'Los envíos prioritarios de tu zona se te asignan solos a la moto libre más cercana.',
                    ShiftType.pickup => 'Tus rutas de recojo se arman 15 min antes del turno y se te asignan solas.',
                    ShiftType.delivery => 'Tus rutas de entrega se arman 15 min antes del turno y se te asignan solas.',
                  },
                  style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.sm),
                const V4Notice(icon: Icons.share_location, text: 'Mientras estás en turno se comparte tu ubicación con Jast.'),
              ],
              if (my.shifts.isNotEmpty)
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    title: Text('Mis turnos (${my.shifts.length})', style: text.labelLarge),
                    children: [for (final s in my.shifts) ShiftLine(shift: s)],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Una fila de turno: ícono del tipo con el color de la zona, nombre, días
/// y horas.
class ShiftLine extends StatelessWidget {
  const ShiftLine({super.key, required this.shift, this.onTap, this.trailing});
  final DeliveryShiftDto shift;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = shift;
    final color = shiftColor(s);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: color,
        child: Icon(shiftTypeIcon(s.type), size: 20, color: Color(hexToArgb(readableTextColor(s.zone?.color ?? '#212121')))),
      ),
      title: Text(s.title, style: TextStyle(color: s.isActive ? null : AppColors.textTertiary, decoration: s.isActive ? null : TextDecoration.lineThrough)),
      subtitle: Text(
        [
          '${shiftDaysText(s.weekdays)} · ${s.hours}',
          s.zone?.name ?? 'Toda la ciudad (${s.city})',
          if (!s.isActive) 'desactivado',
        ].join(' · '),
        style: text.bodySmall,
      ),
      trailing: trailing ?? (s.onNow ? const StatusBadge(text: 'En curso', type: BadgeType.success) : null),
    );
  }
}

/// Vuelve a llamar [onTick] cada [every] mientras está en pantalla (para
/// ver los envíos y rutas que el back asigna solo).
class PeriodicRefresh extends StatefulWidget {
  const PeriodicRefresh({super.key, required this.every, required this.onTick, required this.child});
  final Duration every;
  final VoidCallback onTick;
  final Widget child;

  @override
  State<PeriodicRefresh> createState() => _PeriodicRefreshState();
}

class _PeriodicRefreshState extends State<PeriodicRefresh> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.every, (_) {
      if (mounted) widget.onTick();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
