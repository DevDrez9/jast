import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/dto/admin_daily_users.dart';
import '../../../../core/providers/admin_daily_users_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton.dart';

final _countFormat = NumberFormat.decimalPattern('es_BO');
const _noData = 'Sin datos';
const _plotHeight = 144.0;

String _count(int? value) => value == null ? _noData : _countFormat.format(value);

class AdminDailyUsersScreen extends ConsumerWidget {
  const AdminDailyUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(title: const Text('Usuarios diarios')),
    body: _DailyUsersBody(key: ValueKey(ref.watch(sessionScopeProvider))),
  );
}

class _DailyUsersBody extends ConsumerStatefulWidget {
  const _DailyUsersBody({super.key});

  @override
  ConsumerState<_DailyUsersBody> createState() => _DailyUsersBodyState();
}

class _DailyUsersBodyState extends ConsumerState<_DailyUsersBody> {
  int _period = 30;
  AdminDailyUsers? _previous;

  void _changePeriod(int days) {
    if (days == _period) return;
    HapticFeedback.selectionClick();
    final current = ref.read(adminDailyUsersProvider(_period)).value;
    setState(() {
      _previous = current ?? _previous;
      _period = days;
    });
  }

  Future<void> _refresh() async {
    try {
      final _ = await ref.refresh(adminDailyUsersProvider(_period).future);
    } catch (_) {
      // El provider muestra el error en la pantalla.
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = adminDailyUsersProvider(_period);
    final result = ref.watch(provider);
    final data = result.isLoading ? result.value ?? _previous : result.value;
    final error = result.isLoading ? null : result.error;
    final trackingSince = data?.trackingSince;
    final days = data?.days ?? const <DailyUsersDay>[];
    final theme = Theme.of(context).textTheme;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.margin),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error == null && data != null && trackingSince != null)
                    _Summary(summary: data.summary),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final days in dailyUserPeriods)
                        Semantics(
                          selected: days == _period,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              visualDensity: VisualDensity.standard,
                              backgroundColor: days == _period
                                  ? AppColors.primaryLight
                                  : AppColors.surface,
                              foregroundColor: days == _period
                                  ? AppColors.primaryDark
                                  : AppColors.textPrimary,
                            ),
                            onPressed: () => _changePeriod(days),
                            child: Text('$days días'),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (result.isLoading && data != null)
                    const LinearProgressIndicator(
                      color: AppColors.primary,
                      semanticsLabel: 'Cargando usuarios diarios',
                    ),
                  if (error != null)
                    if (error is AppException && error.statusCode == 404)
                      ErrorState(
                        message: 'Esta función todavía no está disponible en el servidor.',
                        onRetry: _refresh,
                      )
                    else
                      ErrorState.fromError(error, onRetry: _refresh)
                  else if (data == null)
                    const _DailyUsersSkeleton()
                  else if (trackingSince == null)
                    EmptyState(
                      icon: Icons.insights_outlined,
                      title: 'Usuarios por día',
                      message: 'Todavía no hay datos. Empezarán a aparecer cuando la gente abra la app.',
                      actionText: 'Actualizar',
                      onAction: _refresh,
                    )
                  else ...[
                    Text('Usuarios por día', style: theme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    if (days.isNotEmpty) _DailyUsersChart(days: days),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Cada persona cuenta una vez por día. '
                      'Contamos desde el ${formatDate(trackingSince, withYear: true)}.',
                      style: theme.bodySmall,
                    ),
                  ],
                  if (error == null && days.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text('Detalle por día', style: theme.titleMedium),
                  ],
                ],
              ),
            ),
          ),
          if (error == null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                0,
                AppSpacing.margin,
                AppSpacing.xl,
              ),
              sliver: SliverList.builder(
                itemCount: days.length,
                itemBuilder: (context, index) {
                  final day = days[days.length - 1 - index];
                  return _MetricRow(
                    label: formatDate(day.day, withYear: true),
                    value: day.users,
                    onTap: () => _showDay(context, day),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.summary});

  final DailyUsersSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Hoy', style: theme.titleMedium),
        Text(_count(summary.today), style: theme.displayLarge),
        Text('Ayer: ${_count(summary.yesterday)}', style: theme.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        _MetricRow(label: 'Compradores', value: summary.todayBuyers),
        _MetricRow(label: 'Vendedores', value: summary.todaySellers),
        _MetricRow(label: 'Sin iniciar sesión (aprox.)', value: summary.todayGuests),
        _MetricRow(label: 'Cuentas nuevas', value: summary.todayNewAccounts),
        const SizedBox(height: AppSpacing.lg),
        Text('Usuarios distintos', style: theme.titleMedium),
        _MetricRow(label: 'Últimos 7 días', value: summary.last7Days),
        _MetricRow(label: 'Últimos 30 días', value: summary.last30Days),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _DailyUsersChart extends StatelessWidget {
  const _DailyUsersChart({required this.days});

  final List<DailyUsersDay> days;

  @override
  Widget build(BuildContext context) {
    final peak = days.fold(0, (max, day) => math.max(max, day.users ?? 0));
    final maximum = math.max(1, peak);
    final textStyle = Theme.of(context).textTheme.bodySmall;
    final scale = MediaQuery.textScalerOf(context);
    final label = TextPainter(
      text: TextSpan(text: '00 xxx', style: textStyle),
      textDirection: Directionality.of(context),
      textScaler: scale,
      maxLines: 1,
    )..layout();
    final labelHeight = label.height.ceilToDouble();
    label.dispose();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: _plotHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_count(maximum), style: textStyle),
              Text('0', style: textStyle),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: SizedBox(
            height: _plotHeight + AppSpacing.xs + labelHeight,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              reverse: true,
              itemExtent: math.max(64.0, scale.scale(52)),
              itemCount: days.length,
              itemBuilder: (context, index) {
                final day = days[days.length - 1 - index];
                final users = day.users;
                void showDay() => _showDay(context, day);
                return Semantics(
                  key: ValueKey(('daily-users-bar', day.day)),
                  button: true,
                  label: '${formatDate(day.day, withYear: true)}, '
                      '${users == null ? _noData : '${_count(users)} usuarios'}',
                  onTap: showDay,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: showDay,
                    child: Column(
                      children: [
                        Container(
                          height: _plotHeight,
                          width: double.infinity,
                          alignment: Alignment.bottomCenter,
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: AppColors.border),
                            ),
                          ),
                          child: users == null
                              ? Text(_noData, textAlign: TextAlign.center, style: textStyle)
                              : Container(
                                  width: AppSpacing.lg,
                                  height: (_plotHeight - 1) * users / maximum,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(AppRadius.sm),
                                    ),
                                  ),
                                ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(formatDate(day.day, now: day.day), maxLines: 1, style: textStyle),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

void _showDay(BuildContext context, DailyUsersDay day) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    sheetAnimationStyle: AppMotion.reduced(context)
        ? AnimationStyle.noAnimation
        : AppMotion.sheetStyle,
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin, 0, AppSpacing.margin, AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              formatDate(day.day, withYear: true),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            _MetricRow(label: 'Usuarios', value: day.users),
            _MetricRow(label: 'Compradores', value: day.buyers),
            _MetricRow(label: 'Vendedores', value: day.sellers),
            _MetricRow(label: 'Sin iniciar sesión (aprox.)', value: day.guests),
            _MetricRow(label: 'Cuentas nuevas', value: day.newAccounts),
          ],
        ),
      ),
    ),
  );
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value, this.onTap});

  final String label;
  final int? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final row = Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(label, style: theme.bodyMedium)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 2,
            child: Text(
              _count(value),
              textAlign: TextAlign.end,
              style: theme.titleSmall,
            ),
          ),
        ],
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

class _DailyUsersSkeleton extends StatelessWidget {
  const _DailyUsersSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Cargando usuarios diarios',
    child: const SkeletonPulse(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 112, height: 40),
          ListRowSkeleton(),
          ListRowSkeleton(),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: _plotHeight),
        ],
      ),
    ),
  );
}
