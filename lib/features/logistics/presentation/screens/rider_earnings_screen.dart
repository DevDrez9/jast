import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/providers/rider_earnings_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/loading_indicator.dart';

/// Pestaña «Ganancias» del repartidor (`GET /delivery/me/earnings`).
///
/// Al repartidor se le paga **fuera de la app** (`paidOutsideApp`): `fees`
/// es el delivery que se cobró al comprador en sus envíos, no un saldo. Por
/// eso no se muestra como «Tu saldo», «Por cobrar» ni «Ganaste».
class RiderEarningsScreen extends ConsumerWidget {
  const RiderEarningsScreen({super.key});

  static final _ranges = <(String, RiderEarningsQuery Function(RiderEarningsGroupBy))>[
    ('7 días', (g) => RiderEarningsQuery.lastDays(7, groupBy: g)),
    ('30 días', (g) => RiderEarningsQuery.lastDays(30, groupBy: g)),
    ('Este mes', (g) => RiderEarningsQuery.month(0, groupBy: g)),
    ('Mes pasado', (g) => RiderEarningsQuery.month(1, groupBy: g)),
    ('90 días', (g) => RiderEarningsQuery.lastDays(90, groupBy: g)),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(riderEarningsQueryProvider);
    final async = ref.watch(riderEarningsProvider(query));
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Ganancias')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(riderEarningsProvider(query)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.sm, AppSpacing.margin, AppSpacing.bottomNavClearance),
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final (label, make) in _ranges)
                  ChoiceChip(
                    label: Text(label),
                    selected: make(query.groupBy) == query,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      ref.read(riderEarningsQueryProvider.notifier).state = make(query.groupBy);
                    },
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<RiderEarningsGroupBy>(
              segments: const [
                ButtonSegment(value: RiderEarningsGroupBy.day, label: Text('Por día'), icon: Icon(Icons.calendar_view_day_outlined)),
                ButtonSegment(value: RiderEarningsGroupBy.week, label: Text('Por semana'), icon: Icon(Icons.date_range_outlined)),
              ],
              selected: {query.groupBy},
              showSelectedIcon: false,
              onSelectionChanged: (s) {
                HapticFeedback.selectionClick();
                ref.read(riderEarningsQueryProvider.notifier).state = query.withGroupBy(s.first);
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${formatDate(query.from)} – ${formatDate(query.to)}',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
            const SizedBox(height: AppSpacing.md),
            async.when(
              loading: () => const Padding(padding: EdgeInsets.all(AppSpacing.xxl), child: Center(child: LoadingIndicator())),
              error: (e, _) => ErrorState.fromError(e, onRetry: () => ref.invalidate(riderEarningsProvider(query))),
              data: (data) => _Body(data: data, query: query),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.data, required this.query});
  final RiderEarningsDto data;
  final RiderEarningsQuery query;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final footer = Text(
      'Los pagos se coordinan con Jast fuera de la app. El monto es el delivery que pagaron los compradores en tus envíos; no es un saldo.',
      style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
    );
    if (data.isEmpty) {
      return Column(
        children: [
          const SizedBox(height: AppSpacing.xl),
          const Icon(Icons.two_wheeler, size: 44, color: AppColors.textDisabled),
          const SizedBox(height: AppSpacing.md),
          Text('Sin actividad en este rango', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Aquí verás tus entregas y recojos cuando completes envíos.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: AppSpacing.xl),
          footer,
        ],
      );
    }
    final points = data.filled(query);
    final week = query.groupBy == RiderEarningsGroupBy.week;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadius.lg)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Delivery cobrado en tus envíos', style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted)),
              const SizedBox(height: AppSpacing.xs),
              Text(formatBs(data.fees), style: AppTypography.priceHero.copyWith(color: AppColors.textInverse)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                [
                  '${data.deliveries} ${data.deliveries == 1 ? 'envío entregado' : 'envíos entregados'}',
                  if (data.priorityFees > 0) 'de eso, prioritario ${formatBs(data.priorityFees)}',
                ].join(' · '),
                style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _Stats(data: data),
        const SizedBox(height: AppSpacing.xl),
        Text(week ? 'Envíos entregados por semana' : 'Envíos entregados por día', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        _Bars(points: points, week: week),
        const SizedBox(height: AppSpacing.xl),
        Text('Detalle', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        for (final p in points.reversed)
          if (p.item != null) _PeriodRow(point: p, week: week),
        const SizedBox(height: AppSpacing.md),
        footer,
      ],
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.data});
  final RiderEarningsDto data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final items = <(String, int, IconData, Color)>[
      ('Envíos entregados', data.deliveries, Icons.inventory_2_outlined, AppColors.successDark),
      ('Entregas al comprador', data.dropoffs, Icons.home_outlined, AppColors.textSecondary),
      ('Recojos (prioritarios / directos)', data.pickups, Icons.storefront_outlined, AppColors.textSecondary),
      ('Recojos en tiendas de tus rutas', data.pickupStops, Icons.route_outlined, AppColors.textSecondary),
      ('Prioritarios', data.priorityDeliveries, Icons.bolt_outlined, AppColors.primaryDark),
      ('Entregas fallidas', data.failed, Icons.report_gmailerrorred, AppColors.errorDark),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - AppSpacing.sm) / 2;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final (label, value, icon, color) in items)
              Container(
                width: w,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 20, color: color),
                    const SizedBox(height: AppSpacing.xs),
                    Text('$value', style: textTheme.headlineMedium),
                    Text(label, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

const _months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

String _label(DateTime d, bool week) => week ? 'Semana del ${d.day} ${_months[d.month - 1]}' : '${d.day} ${_months[d.month - 1]}';

/// Barras simples de envíos entregados (los períodos sin actividad en cero).
class _Bars extends StatelessWidget {
  const _Bars({required this.points, required this.week});
  final List<RiderEarningsPoint> points;
  final bool week;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final max = points.fold<int>(0, (m, p) => p.deliveries > m ? p.deliveries : m);
    const height = 120.0;
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final p in points)
                  Expanded(
                    child: Tooltip(
                      message: '${_label(p.date, week)}: ${p.deliveries} · ${formatBs(p.fees)}',
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: points.length > 40 ? 0.5 : 1.5),
                        child: Container(
                          height: max == 0 ? 2 : (p.deliveries / max * (height - 4)).clamp(2, height).toDouble(),
                          decoration: BoxDecoration(
                            color: p.deliveries == 0 ? AppColors.border : AppColors.primary,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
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
              Text(points.isEmpty ? '' : _label(points.first.date, false), style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
              Text('máx. $max', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
              Text(points.isEmpty ? '' : _label(points.last.date, false), style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _PeriodRow extends StatelessWidget {
  const _PeriodRow({required this.point, required this.week});
  final RiderEarningsPoint point;
  final bool week;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final i = point.item!;
    final pickups = i.pickups + i.pickupStops;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_label(point.date, week), style: textTheme.labelLarge),
                Text(
                  [
                    '${i.deliveries} ${i.deliveries == 1 ? 'entregado' : 'entregados'}',
                    if (pickups > 0) '$pickups ${pickups == 1 ? 'recojo' : 'recojos'}',
                    if (i.priorityDeliveries > 0) '${i.priorityDeliveries} prioritario${i.priorityDeliveries == 1 ? '' : 's'}',
                    if (i.failed > 0) '${i.failed} fallida${i.failed == 1 ? '' : 's'}',
                  ].join(' · '),
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
          Text(formatBs(i.fees), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}
