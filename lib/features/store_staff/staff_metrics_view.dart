import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_env.dart';
import '../../core/network/api_call.dart';
import '../../core/providers/staff_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Filtros del desempeño en una sola fila (rango + granularidad).
class MetricsFilters extends StatelessWidget {
  const MetricsFilters({
    super.key,
    required this.range,
    required this.granularity,
    required this.onRange,
    required this.onGranularity,
  });

  final MetricsRange range;
  final MetricsGranularity granularity;
  final ValueChanged<MetricsRange> onRange;
  final ValueChanged<MetricsGranularity> onGranularity;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final r in MetricsRange.values) ...[
            ChoiceChip(
              label: Text(switch (r) {
                MetricsRange.today => 'Hoy',
                MetricsRange.week => '7 días',
                MetricsRange.month => '30 días',
              }),
              selected: r == range,
              onSelected: (_) => onRange(r),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          const SizedBox(width: AppSpacing.sm),
          SegmentedButton<MetricsGranularity>(
            segments: const [
              ButtonSegment(value: MetricsGranularity.hour, label: Text('Por hora')),
              ButtonSegment(value: MetricsGranularity.day, label: Text('Por día')),
            ],
            selected: {granularity},
            showSelectedIcon: false,
            onSelectionChanged: (s) => onGranularity(s.first),
          ),
        ],
      ),
    );
  }
}

/// Cifras clave + barras de mensajes respondidos (una sola serie).
class StaffMetricsView extends StatelessWidget {
  const StaffMetricsView({super.key, required this.metrics, required this.granularity});

  final StaffMetrics metrics;
  final MetricsGranularity granularity;

  String _duration(int seconds) =>
      seconds < 60 ? '$seconds s' : '${seconds ~/ 60} min${seconds % 60 == 0 ? '' : ' ${seconds % 60} s'}';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final max = metrics.buckets.fold<int>(1, (m, b) => b > m ? b : m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _Stat(label: 'Mensajes respondidos', value: '${metrics.messages}')),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _Stat(label: 'Conversaciones', value: '${metrics.conversations}')),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _Stat(label: 'Respuesta promedio', value: _duration(metrics.avgResponseSec))),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          granularity == MetricsGranularity.hour ? 'Mensajes por hora del día' : 'Mensajes por día',
          style: textTheme.labelLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 120,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < metrics.buckets.length; i++)
                Expanded(
                  child: Tooltip(
                    message: granularity == MetricsGranularity.hour
                        ? '${i.toString().padLeft(2, '0')}:00 · ${metrics.buckets[i]} mensajes'
                        : 'Día ${i + 1} · ${metrics.buckets[i]} mensajes',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Container(
                        height: metrics.buckets[i] == 0 ? 2 : 120 * metrics.buckets[i] / max,
                        decoration: BoxDecoration(
                          color: metrics.buckets[i] == 0 ? AppColors.border : AppColors.primary,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(granularity == MetricsGranularity.hour ? '00:00' : 'Inicio', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
            Text(granularity == MetricsGranularity.hour ? '23:00' : 'Hoy', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
          ],
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppTypography.price.copyWith(fontSize: 18, color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
        ],
      ),
    );
  }
}

/// Desempeño de demo (`mockMetricsFor`) o de la API ([staffMetricsProvider]).
class StaffMetricsSection extends ConsumerWidget {
  const StaffMetricsSection({
    super.key,
    required this.name,
    required this.range,
    required this.granularity,
    this.mine = false,
    this.staffUserId,
  });

  final String name;
  final MetricsRange range;
  final MetricsGranularity granularity;

  /// true: `GET /stores/staff/me/metrics` (encargado logueado).
  final bool mine;

  /// Encargado a consultar (dueño): `GET /stores/staff/metrics?staffUserId=`.
  final String? staffUserId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (AppEnv.useMock) {
      return StaffMetricsView(metrics: mockMetricsFor(name, range, granularity), granularity: granularity);
    }
    final async = ref.watch(staffMetricsProvider((mine: mine, staffUserId: staffUserId, range: range, granularity: granularity)));
    final textTheme = Theme.of(context).textTheme;
    return async.when(
      data: (m) => m == null
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Text('Sin respuestas en este período.', style: textTheme.bodyMedium?.copyWith(color: AppColors.textTertiary)),
            )
          : StaffMetricsView(metrics: m, granularity: granularity),
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Text(apiErrorText(e), style: textTheme.bodyMedium?.copyWith(color: AppColors.errorDark)),
      ),
    );
  }
}
