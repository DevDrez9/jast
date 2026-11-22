import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/zone_models.dart';
import '../../providers/home_location_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../v4/v4_providers.dart';

/// Chip con el color de la zona (el mismo de la etiqueta y el estante).
class ZoneChip extends StatelessWidget {
  const ZoneChip({super.key, required this.zone, this.showCode = true, this.dense = false});
  final DeliveryZone zone;
  final bool showCode;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final bg = Color(zone.colorValue);
    final fg = Color(zone.textColorValue);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 6 : 10, vertical: dense ? 2 : 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.full)),
      child: Text(
        showCode ? '${zone.code} · ${zone.name}' : zone.name,
        style: TextStyle(color: fg, fontSize: dense ? 11 : 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Elegir ciudad y zona de reparto (`GET /delivery-zones`). Solo se ven las
/// zonas activas; una dirección vieja con zona inactiva tiene que cambiarla.
class ZonePicker extends ConsumerStatefulWidget {
  const ZonePicker({super.key, required this.value, required this.onChanged, this.errorText, this.label = 'Zona de entrega'});

  final DeliveryZone? value;
  final ValueChanged<DeliveryZone> onChanged;
  final String? errorText;
  final String label;

  @override
  ConsumerState<ZonePicker> createState() => _ZonePickerState();
}

class _ZonePickerState extends ConsumerState<ZonePicker> {
  String? _city;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final zones = ref.watch(allZonesProvider);
    return zones.when(
      loading: () => const Padding(padding: EdgeInsets.all(AppSpacing.md), child: LinearProgressIndicator()),
      error: (e, _) => TextButton.icon(
        onPressed: () => ref.invalidate(allZonesProvider),
        icon: const Icon(Icons.refresh),
        label: const Text('No cargaron las zonas. Reintentar'),
      ),
      data: (all) {
        final cities = <String>{for (final z in all) z.city}.toList()..sort();
        // Sin zona elegida, arranca en la ciudad del inicio (o La Paz).
        final home = ref.watch(homeLocationProvider).city;
        final preferred = cities.contains(home) ? home : (cities.contains('La Paz') ? 'La Paz' : (cities.isEmpty ? null : cities.first));
        final city = _city ?? widget.value?.city ?? preferred;
        final inCity = all.where((z) => z.city == city).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        final currentInactive = widget.value != null && !all.any((z) => z.id == widget.value!.id);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.label, style: text.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final c in cities) ...[
                    ChoiceChip(label: Text(c), selected: c == city, onSelected: (_) => setState(() => _city = c)),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final z in inCity)
                  _ZoneOption(zone: z, selected: z.id == widget.value?.id, onTap: () => widget.onChanged(z)),
              ],
            ),
            if (currentInactive)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  'La zona ${widget.value!.name} ya no tiene reparto. Elige otra.',
                  style: text.bodySmall?.copyWith(color: AppColors.errorDark),
                ),
              ),
            if (widget.errorText != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(widget.errorText!, style: text.bodySmall?.copyWith(color: AppColors.errorDark)),
              ),
          ],
        );
      },
    );
  }
}

class _ZoneOption extends StatelessWidget {
  const _ZoneOption({required this.zone, required this.selected, required this.onTap});
  final DeliveryZone zone;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(zone.colorValue);
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.full),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: color, width: selected ? 2 : 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!selected) ...[
              Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 6),
            ],
            Text(
              zone.name,
              style: TextStyle(
                color: selected ? Color(zone.textColorValue) : AppColors.textPrimary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horario de recepción opcional (`receptionFrom`/`receptionTo`, mínimo
/// 60 min). El reparto estándar es de 14:00 a 19:00: el horario tiene que
/// cruzarse al menos una hora con esa franja.
class ReceptionWindowInput extends StatelessWidget {
  const ReceptionWindowInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.title = 'Solo puedo recibir en un horario',
    this.hint = 'El reparto estándar llega entre 14:00 y 19:00.',
  });

  final ReceptionWindow? value;
  final ValueChanged<ReceptionWindow?> onChanged;
  final String title;
  final String hint;

  Future<String?> _pick(BuildContext context, String current) async {
    final m = ReceptionWindow.minutesOf(current);
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m < 0 ? 15 : m ~/ 60, minute: m < 0 ? 0 : m % 60),
      builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t == null) return null;
    return ReceptionWindow.format(t.hour * 60 + t.minute);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final v = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(title, style: text.labelLarge),
          subtitle: Text(hint),
          value: v != null,
          onChanged: (on) => onChanged(on ? const ReceptionWindow('15:00', '18:00') : null),
        ),
        if (v != null) ...[
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.schedule, size: 18),
                  label: Text('Desde ${v.from}'),
                  onPressed: () async {
                    final f = await _pick(context, v.from);
                    if (f != null) onChanged(ReceptionWindow(f, v.to));
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.schedule, size: 18),
                  label: Text('Hasta ${v.to}'),
                  onPressed: () async {
                    final t = await _pick(context, v.to);
                    if (t != null) onChanged(ReceptionWindow(v.from, t));
                  },
                ),
              ),
            ],
          ),
          if (v.error != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(v.error!, style: text.bodySmall?.copyWith(color: AppColors.errorDark)),
            ),
        ],
      ],
    );
  }
}
