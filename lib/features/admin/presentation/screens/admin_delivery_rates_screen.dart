import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/models/delivery_profit_requests.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';

/// Tarifas de envío: local (`/admin/delivery/rates`: por ciudad → por
/// departamento → general) e interciudad (`/admin/delivery/intercity-rates`:
/// por par de departamentos). Sin tarifa, el checkout falla.
class AdminDeliveryRatesScreen extends ConsumerWidget {
  const AdminDeliveryRatesScreen({super.key});

  /// Crear o editar ([existing]) una tarifa local. `priorityFee` vacío =
  /// sin delivery prioritario en esa zona (se manda `null`).
  Future<void> _localForm(BuildContext context, WidgetRef ref, {DeliveryRate? existing}) async {
    BolivianDepartment? department = existing?.department;
    final city = TextEditingController(text: existing?.city ?? '');
    String money(double? v) => v == null ? '' : (v == v.truncateToDouble() ? v.toInt().toString() : v.toString());
    final fee = TextEditingController(text: money(existing?.fee));
    final priority = TextEditingController(text: money(existing?.priorityFee));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? 'Tarifa local' : 'Editar tarifa · ${existing.scope}'),
          content: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<BolivianDepartment?>(
                initialValue: department,
                decoration: const InputDecoration(labelText: 'Departamento'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('General (todo el país)')),
                  for (final d in BolivianDepartment.values) DropdownMenuItem(value: d, child: Text(d.label)),
                ],
                onChanged: (v) => setLocal(() => department = v),
              ),
              if (department != null)
                TextField(controller: city, decoration: const InputDecoration(labelText: 'Ciudad (vacío = todo el departamento)')),
              TextField(controller: fee, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Costo fijo (Bs)')),
              TextField(
                controller: priority,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Delivery prioritario (Bs)',
                  helperText: 'Vacío = sin prioritario. No puede ser menor que el costo fijo.',
                  helperMaxLines: 2,
                ),
              ),
            ],
          ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
            TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Guardar')),
          ],
        ),
      ),
    );
    final value = double.tryParse(fee.text.replaceAll(',', '.'));
    if (ok != true || value == null || value <= 0) return;
    final priorityText = priority.text.trim().replaceAll(',', '.');
    final priorityValue = priorityText.isEmpty ? null : double.tryParse(priorityText);
    if (priorityText.isNotEmpty && (priorityValue == null || priorityValue < 0)) return;
    // POST /admin/delivery/rates (`priorityFee: null` = sin prioritario).
    final error = await ref.read(deliveryRatesProvider.notifier).save(DeliveryRateInput(
          department: department,
          city: department == null ? null : city.text,
          fee: value,
          isActive: existing?.isActive ?? true,
          priorityFee: priorityValue,
        ));
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _intercityForm(BuildContext context, WidgetRef ref) async {
    var origin = BolivianDepartment.laPaz;
    var dest = BolivianDepartment.santaCruz;
    final shipping = TextEditingController();
    final extra = TextEditingController();
    final days = TextEditingController(text: '2');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Tarifa interciudad'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<BolivianDepartment>(
                  initialValue: origin,
                  decoration: const InputDecoration(labelText: 'Origen'),
                  items: [for (final d in BolivianDepartment.values) DropdownMenuItem(value: d, child: Text(d.label))],
                  onChanged: (v) => setLocal(() => origin = v ?? origin),
                ),
                DropdownButtonFormField<BolivianDepartment>(
                  initialValue: dest,
                  decoration: const InputDecoration(labelText: 'Destino'),
                  items: [for (final d in BolivianDepartment.values) DropdownMenuItem(value: d, child: Text(d.label))],
                  onChanged: (v) => setLocal(() => dest = v ?? dest),
                ),
                TextField(controller: shipping, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Transporte entre ciudades (Bs)')),
                TextField(controller: extra, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Delivery extra en destino (Bs)')),
                TextField(controller: days, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Días estimados')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
            TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Guardar')),
          ],
        ),
      ),
    );
    final s = double.tryParse(shipping.text.replaceAll(',', '.'));
    final e = double.tryParse(extra.text.replaceAll(',', '.')) ?? 0;
    final d = int.tryParse(days.text) ?? 2;
    if (ok != true || s == null || origin == dest) return;
    final error = await ref.read(intercityRatesProvider.notifier).upsert(origin: origin, dest: dest, shippingFee: s, extraDeliveryFee: e, estimatedDays: d);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final local = ref.watch(deliveryRatesProvider);
    final intercity = ref.watch(intercityRatesProvider);
    final textTheme = Theme.of(context).textTheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tarifas de envío'),
          bottom: const TabBar(tabs: [Tab(text: 'Local'), Tab(text: 'Interciudad')]),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(AppSpacing.margin),
              children: [
                Text(
                  'Se usa la de la ciudad de origen; si no hay, la del departamento; si no, la general. '
                  'Varias tiendas de una zona pagan un solo delivery (la tarifa más alta). '
                  'Con tarifa prioritaria, el comprador puede elegir delivery prioritario en envíos dentro de la misma ciudad.',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final r in local)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(r.scope),
                    subtitle: Text([
                      r.department == null || r.city == null ? (r.isActive ? 'Activa' : 'Inactiva') : r.department!.label,
                      // `priorityFee`: null = sin prioritario.
                      r.priorityFee == null ? 'Sin prioritario' : 'Prioritario ${formatBs(r.priorityFee!)}',
                    ].join(' · ')),
                    onTap: () => _localForm(context, ref, existing: r),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(formatBs(r.fee), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
                        IconButton(
                          tooltip: 'Eliminar',
                          onPressed: () => ref.read(deliveryRatesProvider.notifier).delete(r.id),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(onPressed: () => _localForm(context, ref), icon: const Icon(Icons.add), label: const Text('Agregar o reemplazar tarifa')),
              ],
            ),
            ListView(
              padding: const EdgeInsets.all(AppSpacing.margin),
              children: [
                Text(
                  'Costo = tarifa local de origen + transporte + delivery extra en destino. Sin tarifa para el par, el checkout responde «No hay envíos disponibles entre estas ciudades».',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final r in intercity)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${r.originDepartment.label} → ${r.destDepartment.label}'),
                    subtitle: Text('Transporte ${formatBs(r.shippingFee)} + destino ${formatBs(r.extraDeliveryFee)} · ${r.estimatedDays} días'),
                    trailing: IconButton(
                      tooltip: 'Eliminar',
                      onPressed: () => ref.read(intercityRatesProvider.notifier).remove(r.id),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(onPressed: () => _intercityForm(context, ref), icon: const Icon(Icons.add), label: const Text('Agregar o reemplazar tarifa')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
