import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/providers/earnings_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/widgets/loading_indicator.dart';

/// Ingresos de la tienda (`GET /stores/me/earnings`): totales, liberado /
/// retenido / en disputa, gráfico por día o mes y top de productos por
/// ganancia. Solo el dueño: al encargado el backend le responde 403 y la
/// pantalla muestra ese mensaje.
class StoreEarningsScreen extends ConsumerWidget {
  const StoreEarningsScreen({super.key});

  static final _ranges = <(String, EarningsQuery Function())>[
    ('7 días', () => EarningsQuery.lastDays(7)),
    ('30 días', () => EarningsQuery.lastDays(30)),
    ('90 días', () => EarningsQuery.lastDays(90)),
    ('12 meses', () {
      final now = DateTime.now();
      return EarningsQuery(
        from: DateTime(now.year, now.month - 11, 1),
        to: DateTime(now.year, now.month, now.day),
        groupBy: EarningsGroupBy.month,
      );
    }),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!AppFeatures.paymentsEnabled) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ingresos')),
        body: const Center(
          child: Text('Coordina el cobro directamente con tus compradores por chat.', textAlign: TextAlign.center),
        ),
      );
    }
    final query = ref.watch(earningsQueryProvider);
    final async = ref.watch(storeEarningsProvider(query));
    return Scaffold(
      appBar: AppBar(title: const Text('Ingresos')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.sm, AppSpacing.margin, AppSpacing.xxl),
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final (label, make) in _ranges)
                ChoiceChip(
                  label: Text(label),
                  selected: make() == query,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    ref.read(earningsQueryProvider.notifier).state = make();
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          async.when(
            loading: () => const Padding(padding: EdgeInsets.all(AppSpacing.xxl), child: Center(child: LoadingIndicator())),
            error: (e, _) => e is AppException && e.statusCode == 403 && e.message != EarningsErrors.ownerOnly
                ? const _EarningsLocked()
                : ErrorState.fromError(e, onRetry: () => ref.invalidate(storeEarningsProvider(query))),
            data: (data) => _EarningsBody(data: data),
          ),
        ],
      ),
    );
  }
}

/// v4: el reporte es un beneficio del plan (`EARNINGS_REPORT`).
class _EarningsLocked extends StatelessWidget {
  const _EarningsLocked();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        children: [
          const Icon(Icons.lock_outline, size: 40, color: AppColors.primaryDark),
          const SizedBox(height: AppSpacing.md),
          Text('Reporte de ganancias', style: text.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Ve cuánto vendiste, cuánto ganaste después de costos y comisión, y qué productos rinden más. '
            'Viene incluido en los planes PRO y OFICIAL.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: () => context.push('/subscriptions/plans'),
            icon: const Icon(Icons.workspace_premium_outlined),
            label: const Text('Ver planes'),
          ),
        ],
      ),
    );
  }
}

class _EarningsBody extends StatelessWidget {
  const _EarningsBody({required this.data});
  final StoreEarnings data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final t = data.totals;
    if (t.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: Column(
          children: [
            const Icon(Icons.insights_outlined, size: 40, color: AppColors.textDisabled),
            const SizedBox(height: AppSpacing.md),
            Text('Sin ventas pagadas en este período', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Las ventas cuentan desde que el comprador paga el QR.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hero(totals: t),
        if (t.missingCost) ...[
          const SizedBox(height: AppSpacing.md),
          _MissingCost(totals: t),
        ],
        const SizedBox(height: AppSpacing.md),
        _Breakdown(totals: t),
        const SizedBox(height: AppSpacing.md),
        _ByStatus(data: data),
        const SizedBox(height: AppSpacing.xl),
        Text(
          data.groupBy == EarningsGroupBy.day ? 'Ingreso neto por día' : 'Ingreso neto por mes',
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        _NetChart(points: data.filledSeries, groupBy: data.groupBy),
        const SizedBox(height: AppSpacing.xl),
        Text('Productos con más ganancia', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        for (final p in data.topProducts) _TopProductRow(product: p),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Cuenta las ventas pagadas por fecha de pago (hora de Bolivia); las reembolsadas no cuentan. '
          'El delivery no es ingreso de la tienda.',
          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
        ),
      ],
    );
  }
}

String _pct(double? v) => v == null ? '—' : '${v.toStringAsFixed(v == v.truncateToDouble() ? 0 : 1)} %';

/// Ganancia real: el número principal. Si ninguna venta tiene costo,
/// el héroe es el ingreso neto.
class _Hero extends StatelessWidget {
  const _Hero({required this.totals});
  final EarningsTotals totals;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final profit = totals.profit;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            profit == null ? 'Ingreso neto' : 'Ganancia real',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatBs(profit ?? totals.netAmount),
            style: AppTypography.priceHero.copyWith(color: AppColors.textInverse),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            [
              if (profit != null) 'Margen ${_pct(totals.marginPercent)}',
              '${totals.orders} ${totals.orders == 1 ? 'venta' : 'ventas'}',
              '${totals.units} ${totals.units == 1 ? 'unidad' : 'unidades'}',
            ].join(' · '),
            style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted),
          ),
        ],
      ),
    );
  }
}

class _MissingCost extends StatelessWidget {
  const _MissingCost({required this.totals});
  final EarningsTotals totals;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final n = totals.ordersWithoutCost;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.warningDark),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Carga el valor de compra para ver la ganancia completa. '
              '$n ${n == 1 ? 'venta no tiene' : 'ventas no tienen'} costo (${formatBs(totals.netWithoutCost)} de ingreso neto sin contar en la ganancia).',
              style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ventas brutas → comisión → neto → inversión.
class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.totals});
  final EarningsTotals totals;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget row(String label, String value, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: strong ? textTheme.labelLarge : textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              ),
              Text(value, style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary, fontSize: strong ? 15 : 13)),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          row('Ventas brutas', formatBs(totals.grossSales)),
          row('Comisión de Jast', '− ${formatBs(totals.commission)}'),
          row('Ingreso neto', formatBs(totals.netAmount), strong: true),
          row('Inversión (valor de compra)', '− ${formatBs(totals.costAmount)}'),
          const Divider(),
          row('Ganancia real', totals.profit == null ? '—' : formatBs(totals.profit!), strong: true),
        ],
      ),
    );
  }
}

/// `byStatus`: liberado (ya pagado), retenido (escrow o en pago) y en disputa.
class _ByStatus extends StatelessWidget {
  const _ByStatus({required this.data});
  final StoreEarnings data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final items = [
      ('Liberado', 'Ya pagado a tu cuenta', data.released, Icons.check_circle_outline, AppColors.successDark),
      ('Retenido', 'En custodia o en proceso de pago', data.held, Icons.lock_outline, AppColors.textSecondary),
      ('En disputa', 'Se resuelve con soporte', data.disputed, Icons.gavel_outlined, AppColors.errorDark),
    ];
    return Column(
      children: [
        for (final (label, hint, totals, icon, color) in items)
          if (label != 'En disputa' || totals.orders > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: textTheme.labelLarge),
                        Text(
                          '$hint · ${totals.orders} ${totals.orders == 1 ? 'venta' : 'ventas'}',
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                  Text(formatBs(totals.netAmount), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
                ],
              ),
            ),
      ],
    );
  }
}

const _monthNames = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

String _periodLabel(EarningsPoint p, EarningsGroupBy g) {
  final d = p.date;
  return g == EarningsGroupBy.day ? '${d.day} ${_monthNames[d.month - 1]}' : '${_monthNames[d.month - 1]} ${d.year}';
}

/// Barras del ingreso neto por período (una serie: el título la nombra).
/// Tocar o arrastrar sobre el gráfico muestra el detalle del período.
class _NetChart extends StatefulWidget {
  const _NetChart({required this.points, required this.groupBy});
  final List<EarningsPoint> points;
  final EarningsGroupBy groupBy;

  @override
  State<_NetChart> createState() => _NetChartState();
}

class _NetChartState extends State<_NetChart> {
  int? _selected;

  int get _defaultIndex {
    for (var i = widget.points.length - 1; i >= 0; i--) {
      if (!widget.points[i].totals.isEmpty) return i;
    }
    return widget.points.length - 1;
  }

  void _pick(double dx, double width) {
    if (widget.points.isEmpty || width <= 0) return;
    final i = (dx / width * widget.points.length).floor().clamp(0, widget.points.length - 1);
    if (i != _selected) {
      HapticFeedback.selectionClick();
      setState(() => _selected = i);
    }
  }

  @override
  void didUpdateWidget(covariant _NetChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points.length != widget.points.length) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final points = widget.points;
    if (points.isEmpty) return const SizedBox.shrink();
    final selected = (_selected ?? _defaultIndex).clamp(0, points.length - 1);
    final maxNet = points.fold<double>(0, (m, p) => p.totals.netAmount > m ? p.totals.netAmount : m);
    final gap = points.length > 45 ? 1.0 : 2.0;
    final sel = points[selected];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Detalle del período elegido (equivale al tooltip).
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_periodLabel(sel, widget.groupBy), style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                  Text(formatBs(sel.totals.netAmount), style: AppTypography.price.copyWith(color: AppColors.textPrimary, fontSize: 18)),
                ],
              ),
            ),
            Text(
              [
                '${sel.totals.orders} ${sel.totals.orders == 1 ? 'venta' : 'ventas'}',
                if (sel.totals.profit != null) 'ganancia ${formatBs(sel.totals.profit!)}',
              ].join(' · '),
              style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, c) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _pick(d.localPosition.dx, c.maxWidth),
            onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx, c.maxWidth),
            child: Container(
              height: 140,
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < points.length; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: gap / 2),
                        child: Container(
                          height: maxNet <= 0 ? 0 : (points[i].totals.netAmount / maxNet * 136).clamp(0, 136).toDouble(),
                          decoration: BoxDecoration(
                            color: i == selected ? AppColors.primaryDark : AppColors.primary.withValues(alpha: 0.55),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Text(_periodLabel(points.first, widget.groupBy), style: textTheme.labelSmall?.copyWith(color: AppColors.textTertiary)),
            const Spacer(),
            Text(_periodLabel(points.last, widget.groupBy), style: textTheme.labelSmall?.copyWith(color: AppColors.textTertiary)),
          ],
        ),
      ],
    );
  }
}

class _TopProductRow extends StatelessWidget {
  const _TopProductRow({required this.product});
  final EarningsTopProduct product;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final t = product.totals;
    final profit = t.profit;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: AppNetworkImage(url: product.imageUrl, width: 44, height: 44, iconSize: 18),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.labelLarge),
                Text(
                  '${t.units} ${t.units == 1 ? 'unidad' : 'unidades'} · neto ${formatBs(t.netAmount)}',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                profit == null ? 'Sin costo' : formatBs(profit),
                style: profit == null
                    ? textTheme.bodySmall?.copyWith(color: AppColors.warningDark)
                    : AppTypography.priceSm.copyWith(color: profit < 0 ? AppColors.errorDark : AppColors.textPrimary),
              ),
              if (profit != null)
                Text(_pct(t.marginPercent), style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
            ],
          ),
        ],
      ),
    );
  }
}
