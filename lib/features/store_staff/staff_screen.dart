import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/staff_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_badge.dart';
import 'staff_metrics_view.dart';

/// Encargados de la tienda (solo el dueño): `GET/POST/PATCH/DELETE
/// /stores/staff` y su desempeño (`GET /stores/staff/metrics`).
class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  MetricsRange _range = MetricsRange.week;
  MetricsGranularity _granularity = MetricsGranularity.hour;
  String? _selected;

  Future<void> _add() async {
    final result = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      sheetAnimationStyle: AppMotion.sheetStyle,
      builder: (_) => const _AddStaffForm(),
    );
    if (result != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result)));
  }

  Future<void> _remove(StaffMember m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Quitar a ${m.name}?'),
        content: const Text('Pierde el acceso a la tienda y su chat se cierra al instante.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final error = await ref.read(storeStaffProvider.notifier).remove(m.id);
    if (error != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final staff = ref.watch(storeStaffProvider);
    final active = staff.where((m) => m.isActive).length;
    final textTheme = Theme.of(context).textTheme;
    final notifier = ref.read(storeStaffProvider.notifier);
    final selected = staff.where((m) => m.id == _selected).firstOrNull ?? (staff.isEmpty ? null : staff.first);

    return Scaffold(
      appBar: AppBar(title: const Text('Encargados')),
      body: staff.isEmpty
          ? EmptyState(
              icon: Icons.groups_outlined,
              title: 'Sin encargados',
              message: 'Suma hasta $kMaxActiveStaff personas para responder el chat de la tienda y preparar pedidos.',
              actionText: 'Agregar encargado',
              onAction: _add,
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.margin),
              children: [
                Text('$active de $kMaxActiveStaff encargados activos', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                const SizedBox(height: AppSpacing.sm),
                for (final m in staff) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: m.id == selected?.id ? AppColors.primary : AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: AppColors.primaryLight,
                              child: Text(m.name[0].toUpperCase(), style: textTheme.labelLarge?.copyWith(color: AppColors.primaryDark)),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(m.name, style: textTheme.labelLarge),
                                  Text(m.email, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                                ],
                              ),
                            ),
                            StatusBadge(text: m.isActive ? 'Activo' : 'Inactivo', type: m.isActive ? BadgeType.success : BadgeType.neutral),
                          ],
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          value: m.isActive,
                          title: const Text('Acceso a la tienda'),
                          onChanged: (v) async {
                            final messenger = ScaffoldMessenger.of(context);
                            final error = await notifier.update(m.id, isActive: v);
                            if (error != null) messenger.showSnackBar(SnackBar(content: Text(error)));
                          },
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          value: m.canPrepareOrders,
                          title: const Text('Puede marcar pedidos como listos'),
                          onChanged: m.isActive ? (v) => notifier.update(m.id, canPrepareOrders: v) : null,
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Text('Desde ${formatDate(m.createdAt)}', style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                            ),
                            TextButton(onPressed: () => setState(() => _selected = m.id), child: const Text('Desempeño')),
                            TextButton(
                              onPressed: () => _remove(m),
                              style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
                              child: const Text('Quitar'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (selected != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text('Desempeño de ${selected.name}', style: textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.sm),
                  MetricsFilters(
                    range: _range,
                    granularity: _granularity,
                    onRange: (r) => setState(() => _range = r),
                    onGranularity: (g) => setState(() => _granularity = g),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  StaffMetricsSection(name: selected.name, range: _range, granularity: _granularity, staffUserId: selected.userId),
                ],
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
      bottomNavigationBar: staff.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(AppSpacing.margin),
              child: OutlinedButton.icon(
                onPressed: active >= kMaxActiveStaff ? null : _add,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: Text(active >= kMaxActiveStaff ? 'Llegaste al máximo de encargados activos' : 'Agregar encargado'),
              ),
            ),
    );
  }
}

class _AddStaffForm extends ConsumerStatefulWidget {
  const _AddStaffForm();

  @override
  ConsumerState<_AddStaffForm> createState() => _AddStaffFormState();
}

class _AddStaffFormState extends ConsumerState<_AddStaffForm> {
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _canPrepare = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_email.text.contains('@')) {
      HapticFeedback.mediumImpact();
      setState(() => _error = 'Ingresa un correo válido');
      return;
    }
    final error = await ref.read(storeStaffProvider.notifier).add(
          email: _email.text,
          phone: _phone.text.trim().isEmpty ? null : normalizeBoPhone(_phone.text),
          password: _password.text.isEmpty ? null : _password.text,
          canPrepareOrders: _canPrepare,
        );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop('Encargado agregado');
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
              Text('Nuevo encargado', style: textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Si el correo ya tiene cuenta en Jast, la vinculamos. Si no, creamos una con la contraseña que definas.',
                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Correo')),
              const SizedBox(height: AppSpacing.md),
              TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Celular (opcional)')),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Contraseña (solo para cuentas nuevas)'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _canPrepare,
                onChanged: (v) => setState(() => _canPrepare = v),
                title: Text('Puede marcar pedidos como listos', style: textTheme.labelLarge),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(_error!, style: textTheme.bodySmall?.copyWith(color: AppColors.errorDark)),
                ),
              PrimaryButton(text: 'Agregar', onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
