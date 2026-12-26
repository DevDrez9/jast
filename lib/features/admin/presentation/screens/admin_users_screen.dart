import 'dart:async';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/api/sanctions_api.dart';
import '../../../../core/network/api_call.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/providers/admin_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/config/app_env.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _query = '';
  UserFilter _filter = UserFilter.all;
  List<AdminUser> _rows = [];
  bool _loading = false;
  bool _more = false;
  bool _saving = false;
  int _request = 0;
  Timer? _timer;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (AppEnv.useApi) _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool append = false}) async {
    _timer?.cancel();
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
      if (!append) _rows = [];
    });
    try {
      final result = await ref.read(sanctionsApiProvider).page(_filter, _query, _rows.length);
      if (!mounted || request != _request) return;
      if (result.fallback) {
        _filter = UserFilter.all;
        _notice('El servidor no admite este filtro. Se muestran todos los usuarios.');
      }
      _rows = [if (append && !result.fallback) ..._rows, ...result.users];
      _more = result.users.length == 100;
    } catch (e) {
      if (mounted && request == _request) _error = apiErrorText(e);
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  void _notice(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _confirm(AdminUser u, String action) async {
    int days = 7;
    bool reset = false;
    final activate = action == 'Reactivar' || action == 'Desbanear';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text('¿$action a ${u.name}?'),
          content: action == 'Suspender'
              ? DropdownButton<int>(
                  value: days,
                  items: [
                    for (final n in [1, 3, 7, 30, 0])
                      DropdownMenuItem(
                        value: n,
                        child: Text(
                          n == 0
                              ? 'Indefinida'
                              : n == 1
                              ? '1 día'
                              : '$n días',
                        ),
                      ),
                  ],
                  onChanged: (n) => update(() => days = n!),
                )
              : activate
              ? CheckboxListTile(
                  title: const Text('Reiniciar strikes'),
                  value: reset,
                  onChanged: (v) => update(() => reset = v!),
                )
              : Text(action == 'Banear' ? 'Perderá acceso a Jast de inmediato.' : 'Se eliminarán todos sus strikes.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirmar')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    HapticFeedback.mediumImpact();
    setState(() => _saving = true);
    final notifier = ref.read(adminUsersProvider.notifier);
    final error = await switch (action) {
      'Suspender' => notifier.suspend(u.id, days == 0 ? null : days),
      'Reiniciar strikes' => notifier.resetStrikes(u.id),
      _ => notifier.setStatus(u.id, action == 'Banear', resetStrikes: reset),
    };
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      _notice(error);
    } else if (AppEnv.useApi) {
      await _load();
    }
  }

  /// Id del usuario logueado (demo: el comprador de prueba).
  String get _me => AppEnv.useApi ? (Session.userId ?? '') : kCurrentBuyerId;

  /// Nombre, correo o celular. El celular se compara solo con dígitos:
  /// «70000002», «+591 70000002» y «59170000002» encuentran lo mismo (antes
  /// el celular no se buscaba).
  bool _matches(AdminUser u) {
    if (_query.isEmpty) return true;
    if (u.name.toLowerCase().contains(_query) || u.contact.toLowerCase().contains(_query)) return true;
    final digits = _query.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 4 && u.phone.replaceAll(RegExp(r'[^0-9]'), '').contains(digits);
  }

  @override
  Widget build(BuildContext context) {
    final users = AppEnv.useApi ? _rows : ref.watch(adminUsersProvider).where(_filter.matches).where(_matches).toList();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios y sanciones')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Buscar por celular, nombre o correo',
            ),
            onChanged: (v) {
              setState(() => _query = v.trim().toLowerCase());
              if (AppEnv.useApi) {
                _request++;
                _timer?.cancel();
                _timer = Timer(const Duration(milliseconds: 300), () => _load());
              }
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 8,
            children: [
              for (final f in UserFilter.values)
                ChoiceChip(
                  label: Text(f.label),
                  selected: _filter == f,
                  onSelected: (_) {
                    setState(() => _filter = f);
                    if (AppEnv.useApi) _load();
                  },
                ),
            ],
          ),
          if (_loading || _saving) const LinearProgressIndicator(),
          if (_error != null) TextButton(onPressed: () => _load(), child: Text('$_error · Reintentar')),
          if (!_loading && _error == null && users.isEmpty) const Text('Sin resultados'),
          for (final u in users)
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: u.isBanned ? AppColors.errorLight : AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(u.id == _me ? '${u.name} (tú)' : u.name, style: textTheme.labelLarge)),
                      StatusBadge(
                        text: switch (u.status) {
                          AccountStatus.active => 'Activo',
                          AccountStatus.banned => 'Baneado',
                          AccountStatus.suspended => 'Suspendido',
                          AccountStatus.pendingVerification => 'Pendiente',
                        },
                        type: u.isBanned
                            ? BadgeType.error
                            : u.status == AccountStatus.active
                            ? BadgeType.success
                            : BadgeType.warning,
                      ),
                    ],
                  ),
                  // Al eliminar una cuenta el servidor cambia su celular por «deleted_…».
                  if (u.phone.isNotEmpty && !u.phone.startsWith('deleted_'))
                    Text(
                      u.phone.replaceFirstMapped(RegExp(r'^\+591(\d{8})$'), (m) => '+591 ${m[1]}'),
                      style: textTheme.bodyMedium,
                    ),
                  Text(u.contact, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final r in u.roles) StatusBadge(text: apiRoleLabel(r), type: BadgeType.neutral),
                      StatusBadge.kyc(u.kycStatus),
                      StatusBadge(text: '${u.strikes} de 3 strikes', type: BadgeType.warning),
                    ],
                  ),
                  if (u.suspendedUntil != null)
                    Text('Suspendido hasta ${u.suspendedUntil!.toLocal().toString().substring(0, 16)}')
                  else if (u.status == AccountStatus.suspended)
                    const Text('Suspensión indefinida'),
                  if (u.id != _me && !u.roles.contains('ADMIN'))
                    Wrap(
                      children: [
                        for (final action in [
                          if (!u.isBanned) 'Suspender',
                          if (!u.isBanned) 'Banear',
                          if (u.isBanned)
                            'Desbanear'
                          else if (u.status == AccountStatus.suspended || u.suspendedUntil != null)
                            'Reactivar',
                          if (u.strikes > 0) 'Reiniciar strikes',
                        ])
                          TextButton(onPressed: _saving ? null : () => _confirm(u, action), child: Text(action)),
                      ],
                    ),
                ],
              ),
            ),
          if (_more && !_loading && _error == null)
            OutlinedButton(onPressed: () => _load(append: true), child: const Text('Cargar más usuarios')),
        ],
      ),
    );
  }
}
