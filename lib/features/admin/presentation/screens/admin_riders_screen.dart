import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/delivery_zones.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/city_picker.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/v4/v4_providers.dart';

/// Repartidores de la plataforma: `POST/GET /admin/delivery/riders`,
/// `PATCH /admin/delivery/riders/:id` (zona, vehículo, activo). 05-11-2026:
/// solo el admin los crea (personal propio o asociado) y los pone en turnos.
class AdminRidersScreen extends ConsumerWidget {
  const AdminRidersScreen({super.key});

  Future<void> _form(BuildContext context, [Rider? rider]) async {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: AppMotion.sheetStyle,
      builder: (_) => _RiderForm(rider: rider),
    );
    if (message != null && context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(ridersLoadProvider); // API: GET /admin/delivery/riders
    final riders = ref.watch(ridersProvider);
    final textTheme = Theme.of(context).textTheme;
    // Turnos de cada repartidor (`GET /admin/delivery/shifts`, una sola vez).
    final shifts = ref.watch(adminShiftsProvider((type: null, city: null, zoneId: null, riderId: null))).value ?? const <DeliveryShiftDto>[];
    List<DeliveryShiftDto> shiftsOf(String riderId) => [for (final s in shifts) if (s.riders.any((r) => r.id == riderId)) s];
    final byZone = <String, List<Rider>>{};
    for (final r in riders) {
      byZone.putIfAbsent(r.zone, () => []).add(r);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Repartidores'),
        actions: [
          IconButton(tooltip: 'Turnos', icon: const Icon(Icons.calendar_view_week_outlined), onPressed: () => context.push('/admin/shifts')),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(context),
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Nuevo'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, 96),
        children: [
          for (final entry in byZone.entries) ...[
            Text('Zona ${DeliveryZones.describeZone(entry.key)}', style: textTheme.labelMedium?.copyWith(color: AppColors.textTertiary)),
            const SizedBox(height: AppSpacing.sm),
            for (final r in entry.value)
              Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ListTile(
                  leading: Icon(_vehicleIcon(r.vehicleType, r.isStandard)),
                  title: Text(r.name),
                  subtitle: Text([
                    [r.riderType.label, r.employmentType.label, formatBoPhone(r.phone), r.city, if (r.vehicleType != null) r.vehicleType!, if (r.licensePlate != null) r.licensePlate!].join(' · '),
                    switch (shiftsOf(r.id)) {
                      [] => 'Sin turnos',
                      final list => 'Turnos: ${list.map((s) => '${s.title} (${s.hours})').join(', ')}',
                    },
                  ].join('\n')),
                  isThreeLine: true,
                  trailing: StatusBadge(
                    text: !r.isActive ? 'Inactivo' : (r.isVerified ? 'Activo' : 'Sin verificar'),
                    type: !r.isActive ? BadgeType.neutral : (r.isVerified ? BadgeType.success : BadgeType.warning),
                  ),
                  onTap: () => _form(context, r),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

class _RiderForm extends ConsumerStatefulWidget {
  const _RiderForm({this.rider});
  final Rider? rider;

  @override
  ConsumerState<_RiderForm> createState() => _RiderFormState();
}

class _RiderFormState extends ConsumerState<_RiderForm> {
  late final _email = TextEditingController(text: widget.rider?.email ?? '');
  final _password = TextEditingController();
  late final _phone = TextEditingController(text: widget.rider?.phone ?? '+591 ');
  late final _vehicle = TextEditingController(text: widget.rider?.vehicleType ?? '');
  late final _plate = TextEditingController(text: widget.rider?.licensePlate ?? '');
  late BolivianDepartment _department = widget.rider?.department ?? BolivianDepartment.laPaz;
  late String _city = widget.rider?.city ?? 'La Paz';
  late bool _active = widget.rider?.isActive ?? true;
  late RiderType _type = widget.rider?.riderType ?? RiderType.priority;
  late EmploymentType _employment = widget.rider?.employmentType ?? EmploymentType.staff;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _vehicle.dispose();
    _plate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final notifier = ref.read(ridersProvider.notifier);
    final current = widget.rider;
    if (_city.trim().isEmpty) {
      setState(() => _error = 'Elige la ciudad de reparto');
      return;
    }
    if (current == null) {
      // CreateRiderDto: email, phone, password, department, city, vehicleType?, licensePlate?
      if (!_email.text.contains('@') || _phone.text.replaceAll(RegExp(r'[^0-9]'), '').length < 8) {
        setState(() => _error = 'Completa correo y celular');
        return;
      }
      final error = await notifier.create(
        email: _email.text.trim(),
        phone: normalizeBoPhone(_phone.text),
        password: _password.text,
        department: _department,
        city: _city,
        vehicleType: _vehicle.text.trim().isEmpty ? null : _vehicle.text.trim(),
        licensePlate: _plate.text.trim().isEmpty ? null : _plate.text.trim(),
        riderType: _type,
        employmentType: _employment,
      );
      if (!mounted) return;
      if (error != null) {
        setState(() => _error = error);
        return;
      }
      Navigator.of(context).pop('Repartidor creado. Ya puede entrar con su celular.');
      return;
    }
    // UpdateRiderDto: no cambia correo ni celular.
    final error = await notifier.update(current.copyWith(
      department: _department,
      city: DeliveryZones.normalizeCity(_city),
      vehicleType: _vehicle.text.trim(),
      licensePlate: _plate.text.trim(),
      isActive: _active,
      riderType: _type,
      employmentType: _employment,
    ));
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop('Repartidor actualizado');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.rider == null ? 'Nuevo repartidor' : 'Editar repartidor', style: textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.lg),
              if (widget.rider == null) ...[
                TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Correo')),
                const SizedBox(height: AppSpacing.md),
                TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Celular (login)')),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Contraseña inicial', helperText: 'Mínimo 8 caracteres. El repartidor la usa para entrar.'),
                ),
              ] else
                Text('${widget.rider!.email ?? widget.rider!.name} · ${formatBoPhone(widget.rider!.phone)}', style: textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.md),
              // v4: prioritario (moto: envíos prioritarios asignados) o estándar
              // (rutas del depósito por turno).
              SegmentedButton<RiderType>(
                segments: [for (final t in RiderType.values) ButtonSegment(value: t, label: Text(t.label))],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              const SizedBox(height: AppSpacing.sm),
              // 05-11-2026: personal propio o asociado.
              SegmentedButton<EmploymentType>(
                segments: [for (final t in EmploymentType.values) ButtonSegment(value: t, label: Text(t.label))],
                selected: {_employment},
                onSelectionChanged: (s) => setState(() => _employment = s.first),
              ),
              if (widget.rider != null && (_type != widget.rider!.riderType || DeliveryZones.zoneOf(_city) != DeliveryZones.zoneOf(widget.rider!.city)))
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    'Al cambiar el tipo o la ciudad, sale solo de los turnos que ya no le corresponden.',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              CityPicker(
                department: _department,
                city: _city,
                onChanged: (d, c) => setState(() {
                  _department = d;
                  _city = c;
                }),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(controller: _vehicle, decoration: const InputDecoration(labelText: 'Vehículo (opcional)')),
              const SizedBox(height: AppSpacing.md),
              TextField(controller: _plate, decoration: const InputDecoration(labelText: 'Placa (opcional)')),
              if (widget.rider != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                  title: const Text('Activo'),
                  subtitle: const Text('Inactivo: sigue en sus turnos (tachado) pero no recibe rutas ni envíos'),
                ),
              if (_error != null) Text(_error!, style: textTheme.bodySmall?.copyWith(color: AppColors.errorDark)),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(text: 'Guardar', onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ícono según el vehículo (antes una moto para todos, también los autos).
IconData _vehicleIcon(String? vehicle, bool standard) {
  final v = (vehicle ?? '').toLowerCase();
  if (RegExp(r'auto|camion|camión|vagoneta|furg').hasMatch(v)) return Icons.directions_car_outlined;
  if (v.contains('bici')) return Icons.pedal_bike;
  if (v.contains('moto')) return Icons.two_wheeler_outlined;
  return standard ? Icons.route_outlined : Icons.two_wheeler_outlined;
}
