import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/featured_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';

/// Destacados (admin): tarifas por día con cupos (`/admin/featured/rates`),
/// colocaciones (`/admin/featured/placements`, cancelar con reembolso
/// prorrateado) e ingresos (`/admin/featured/revenue`).
class AdminFeaturedScreen extends ConsumerWidget {
  const AdminFeaturedScreen({super.key});

  Future<void> _rateForm(BuildContext context, WidgetRef ref) async {
    var target = FeaturedTarget.product;
    BolivianDepartment? department;
    final price = TextEditingController();
    final slots = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Tarifa de destacados'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<FeaturedTarget>(
                  initialValue: target,
                  decoration: const InputDecoration(labelText: 'Tipo'),
                  items: [for (final t in FeaturedTarget.values) DropdownMenuItem(value: t, child: Text(t.label))],
                  onChanged: (v) => setLocal(() => target = v ?? target),
                ),
                DropdownButtonFormField<BolivianDepartment?>(
                  initialValue: department,
                  decoration: const InputDecoration(labelText: 'Departamento'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('General')),
                    for (final d in BolivianDepartment.values) DropdownMenuItem(value: d, child: Text(d.label)),
                  ],
                  onChanged: (v) => setLocal(() => department = v),
                ),
                TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Precio por día (Bs)')),
                TextField(controller: slots, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cupos (vacío = sin límite)')),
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
    final value = double.tryParse(price.text.replaceAll(',', '.'));
    if (ok != true || value == null || value <= 0) return;
    final error = await ref.read(featuredRatesProvider.notifier).upsert(
          target: target,
          department: department,
          pricePerDay: value,
          maxSlots: int.tryParse(slots.text),
        );
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref, FeaturedPlacement p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Cancelar el destacado?'),
        content: const Text('Se devuelve a la tienda lo proporcional a los días no usados.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Cancelar destacado')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = await ref.read(featuredPlacementsProvider.notifier).adminCancel(p.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Destacado cancelado con reembolso prorrateado')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(featuredPlacementsLoaderProvider); // API: GET /admin/featured/placements
    final rates = ref.watch(featuredRatesProvider);
    final placements = ref.watch(featuredPlacementsProvider);
    final revenue = ref.watch(featuredRevenueProvider);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Destacados')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadius.lg)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ingresos por destacados · últimos 30 días', style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted)),
                Text(formatBs(revenue.total), style: AppTypography.priceHero.copyWith(color: AppColors.textInverse)),
                Text(
                  '${revenue.count} ${revenue.count == 1 ? 'destacado pagado' : 'destacados pagados'}',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted),
                ),
              ],
            ),
          ),
          if (revenue.days.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            for (final d in revenue.days.take(7))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(child: Text(formatDate(d.date), style: textTheme.bodyMedium)),
                    Text('${d.count} ', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                    Text(formatBs(d.amount), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
                  ],
                ),
              ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(child: Text('Tarifas', style: textTheme.headlineSmall)),
              TextButton.icon(onPressed: () => _rateForm(context, ref), icon: const Icon(Icons.add), label: const Text('Tarifa')),
            ],
          ),
          for (final r in rates)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${r.target.label} · ${r.department?.label ?? 'General'}'),
              subtitle: Text('${r.maxSlots == null ? 'Sin límite' : '${r.maxSlots} cupos'} · ${r.minDays} a ${r.maxDays} días'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${formatBs(r.pricePerDay)}/día', style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
                  IconButton(
                    tooltip: 'Eliminar',
                    onPressed: () => ref.read(featuredRatesProvider.notifier).remove(r.id),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          Text('Colocaciones', style: textTheme.headlineSmall),
          for (final p in placements)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${CatalogMockData.sellerOf(p.sellerId)?.storeName ?? p.sellerId} · ${p.target == FeaturedTarget.product ? 'producto' : 'tienda'}',
              ),
              subtitle: Text('${p.days} días desde ${formatDate(p.startsAt)} · ${formatBs(p.amount)}'
                  '${p.refundedAmount > 0 ? ' · reembolsado ${formatBs(p.refundedAmount)}' : ''}'),
              trailing: p.effectiveStatus == PlacementStatus.active || p.effectiveStatus == PlacementStatus.scheduled
                  ? TextButton(onPressed: () => _cancel(context, ref, p), child: const Text('Cancelar'))
                  : StatusBadge(text: p.effectiveStatus.label, type: p.effectiveStatus.badge),
            ),
        ],
      ),
    );
  }
}
