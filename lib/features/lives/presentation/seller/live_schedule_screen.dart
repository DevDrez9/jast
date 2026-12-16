import '../../../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dto/live_programming.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/v4/v4_widgets.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../application/live_programming.dart';
import '../widgets/live_discovery_widgets.dart';
import 'seller_live_widgets.dart';

class SellerLiveGate extends ConsumerWidget {
  const SellerLiveGate({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
    ref.watch(sellerLiveEligibilityProvider).when(
      loading: () => const SellerLiveSkeleton(),
      error: (error, _) => ErrorState.fromError(error,
        onRetry: () => ref.read(resetLiveEligibilityProvider)()),
      data: (requirement) => requirement.blocked
          ? LiveRequirementsBlock(requirement: requirement)
          : child,
    );
}

class LiveRequirementsBlock extends ConsumerWidget {
  const LiveRequirementsBlock({super.key, required this.requirement});
  final LiveFollowerRequirementDto requirement;

  Future<void> _openPlan(BuildContext context, WidgetRef ref) async {
    await context.push('/subscriptions/mine');
    if (context.mounted) ref.read(resetLiveEligibilityProvider)();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.margin),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.live_tv_outlined),
          const SizedBox(height: AppSpacing.md),
          Text('Tu tienda aún no puede hacer lives', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          V4Card(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(requirement.needsPlan
                      ? Icons.radio_button_unchecked : Icons.check_circle_outline),
                  title: const Text('Plan al día'),
                ),
                if (requirement.needsPlan) ...[
                  const V4Notice(
                    text: AppFeatures.paymentsEnabled
                        ? 'Tu plan venció o no está activo. Págalo para volver a hacer lives.'
                        : 'Tu plan no está activo. Contacta con soporte para reactivarlo.',
                    tone: V4Tone.warning,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (AppFeatures.paymentsEnabled)
                  PrimaryButton(
                    text: 'Ir a Mi plan',
                    onPressed: () => _openPlan(context, ref),
                  ),
                ],
                if (requirement.required > 0)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(requirement.needsFollowers
                        ? Icons.radio_button_unchecked : Icons.check_circle_outline),
                    title: Text(requirement.followersCount == null
                        ? 'Se requieren ${requirement.required} seguidores'
                        : '${requirement.followersCount} de ${requirement.required} seguidores'),
                  ),
                if (requirement.needsFollowers) ...[
                  LinearProgressIndicator(
                    value: requirement.followersCount == null
                        ? null
                        : (requirement.followersCount! / requirement.required)
                            .clamp(0.0, 1.0).toDouble(),
                  ),
                  TextButton(
                    onPressed: () => ref.read(resetLiveEligibilityProvider)(),
                    child: const Text('Actualizar seguidores'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class LiveWeekdayChips extends StatelessWidget {
  const LiveWeekdayChips({super.key, required this.days, required this.onChanged});
  final Set<int> days;
  final ValueChanged<Set<int>>? onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    children: [
      for (var index = 0; index < liveWeekdays.length; index++)
        FilterChip(
          label: Text(liveWeekdays[index]),
          selected: days.contains(index + 1),
          onSelected: onChanged == null ? null : (selected) => onChanged!({
            for (final day in days) if (day != index + 1) day,
            if (selected) index + 1,
          }),
        ),
    ],
  );
}

class MyLiveSchedulesScreen extends ConsumerWidget {
  const MyLiveSchedulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Mis horarios')),
    body: SellerLiveGate(child: ref.watch(sellerSchedulesProvider).when(
      loading: () => const SellerLiveSkeleton(),
      error: (error, _) => ErrorState.fromError(error,
        onRetry: () => ref.invalidate(sellerSchedulesProvider)),
      data: (schedules) => schedules.isEmpty
        ? EmptyState(title: 'Aún no tienes horarios', message: 'Elige los días en que harás lives.',
            actionText: 'Crear horario', onAction: () => context.push('/store/lives/schedules/new'))
        : ListView(children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.margin),
              child: PrimaryButton(text: 'Crear horario', onPressed: () => context.push('/store/lives/schedules/new')),
            ),
            for (final schedule in schedules) _ScheduleRow(key: ValueKey(schedule.id), schedule: schedule),
          ]),
    )),
  );
}

class _ScheduleRow extends ConsumerStatefulWidget {
  const _ScheduleRow({super.key, required this.schedule});
  final LiveScheduleDto schedule;

  @override
  ConsumerState<_ScheduleRow> createState() => _ScheduleRowState();
}

class _ScheduleRowState extends ConsumerState<_ScheduleRow> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted && !ref.read(captureLiveEligibilityProvider)(error)) showSellerLiveError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar horario'),
        content: const Text('También se cancelarán los lives futuros de este horario.'),
        actions: [
          TextButton(onPressed: () => context.pop(false), child: const Text('Volver')),
          FilledButton(onPressed: () => context.pop(true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busy) return;
    await _run(() => ref.read(deleteLiveScheduleProvider)(widget.schedule.id));
  }

  @override
  Widget build(BuildContext context) {
    final schedule = widget.schedule;
    return Column(
      children: [
        SwitchListTile(
          title: Text(schedule.title),
          subtitle: Text('${formatLiveWeekdays(schedule.weekdays)} · ${schedule.startTime}\n'
            '${schedule.isActive ? 'Activo' : schedule.missedCount >= 3 ? 'Pausado por tres ausencias consecutivas' : 'Pausado'}'),
          value: schedule.isActive,
          onChanged: _busy ? null : (active) => _run(
            () => ref.read(saveLiveScheduleProvider)({'isActive': active}, id: schedule.id),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(onPressed: _busy ? null : () => context.push(
              '/store/lives/schedules/edit', extra: schedule), child: const Text('Editar')),
            TextButton(onPressed: _busy ? null : _delete, child: const Text('Eliminar')),
          ],
        ),
        const Divider(),
      ],
    );
  }
}

class LiveScheduleFormScreen extends ConsumerStatefulWidget {
  const LiveScheduleFormScreen({super.key, this.schedule, this.title});
  final LiveScheduleDto? schedule;
  final String? title;

  @override
  ConsumerState<LiveScheduleFormScreen> createState() => _LiveScheduleFormScreenState();
}

class _LiveScheduleFormScreenState extends ConsumerState<LiveScheduleFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.schedule?.title ?? widget.title ?? '');
  late Set<int> _days = widget.schedule?.weekdays.toSet() ?? {};
  late DateTime _from = widget.schedule?.startsOn ?? DateUtils.dateOnly(DateTime.now());
  late DateTime? _until = widget.schedule?.endsOn;
  late TimeOfDay _time = _parseTime(widget.schedule?.startTime);
  bool _busy = false;

  TimeOfDay _parseTime(String? value) {
    final parts = value?.split(':');
    if (parts == null || parts.length != 2) return const TimeOfDay(hour: 20, minute: 0);
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _date(DateTime value) => DateTime.utc(value.year, value.month, value.day).toIso8601String().substring(0, 10);
  String _clock(TimeOfDay value) => '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  Future<void> _pickDate(bool end) async {
    final current = end ? _until ?? _from : _from;
    final date = await showDatePicker(
      context: context,
      initialDate: DateUtils.dateOnly(current),
      firstDate: end ? DateUtils.dateOnly(_from) : DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 5, 12, 31),
    );
    if (date == null || !mounted) return;
    setState(() {
      if (end) {
        _until = date;
      } else {
        _from = date;
        if (_until?.isBefore(date) == true) _until = null;
      }
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_days.isEmpty) {
      showSellerLiveError(context, 'Elige al menos un día.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(saveLiveScheduleProvider)({
        'title': _title.text.trim(),
        'weekdays': _days.toList()..sort(),
        'startTime': _clock(_time),
        'startsOn': _date(_from),
        if (_until case final end?) 'endsOn': _date(end)
        else if (widget.schedule?.endsOn != null) 'endsOn': null,
      }, id: widget.schedule?.id);
      if (mounted) context.pop(true);
    } catch (error) {
      if (mounted && !ref.read(captureLiveEligibilityProvider)(error)) showSellerLiveError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.schedule == null ? 'Horario recurrente' : 'Editar horario')),
    body: SellerLiveGate(child: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          const Text('Título'),
          TextFormField(controller: _title, maxLength: 100, enabled: !_busy,
            validator: (value) => value == null || value.trim().isEmpty ? 'Ingresa un título' : null),
          const Text('Días de la semana'),
          LiveWeekdayChips(days: _days, onChanged: _busy ? null : (days) => setState(() => _days = days)),
          ListTile(
            title: const Text('Hora de Bolivia'),
            subtitle: Text(_clock(_time)),
            onTap: _busy ? null : () async {
              final time = await showTimePicker(context: context, initialTime: _time);
              if (mounted && time != null) setState(() => _time = time);
            },
          ),
          ListTile(title: const Text('Desde'), subtitle: Text(_date(_from)), onTap: _busy ? null : () => _pickDate(false)),
          ListTile(title: const Text('Hasta'), subtitle: Text(_until == null ? 'Sin fecha de fin' : _date(_until!)),
            onTap: _busy ? null : () => _pickDate(true),
            trailing: _until == null ? null : IconButton(
              tooltip: 'Quitar fecha de fin', onPressed: _busy ? null : () => setState(() => _until = null),
              icon: const Icon(Icons.close))),
          PrimaryButton(text: 'Guardar horario', isLoading: _busy, onPressed: _busy ? null : _save),
        ],
      ),
    )),
  );
}
