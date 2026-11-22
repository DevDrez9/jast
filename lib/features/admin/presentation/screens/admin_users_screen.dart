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

/// Usuarios y sanciones. 3 strikes = baneo. Banear al usuario de la sesión
/// actual lo expulsa al instante (igual que el backend).
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _query = '';
  bool _loadingAll = false;

  /// `GET /admin/users` no tiene búsqueda: al escribir se piden las páginas
  /// que faltan (máx. 10) para buscar en todos y no solo en los 100 primeros.
  Future<void> _loadAllForSearch() async {
    final notifier = ref.read(adminUsersProvider.notifier);
    if (_loadingAll || !notifier.hasMore) return;
    setState(() => _loadingAll = true);
    for (var i = 0; i < 10 && notifier.hasMore; i++) {
      await notifier.loadMore();
    }
    if (mounted) setState(() => _loadingAll = false);
  }

  Future<void> _toggleBan(AdminUser u) async {
    final banning = !u.isBanned;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(banning ? '¿Banear a ${u.name}?' : '¿Reactivar a ${u.name}?'),
        content: Text(
          banning
              ? (u.id == _me
                  ? 'Es tu propia cuenta de prueba: se cerrará la sesión de inmediato.'
                  : 'Perderá acceso a Jast de inmediato.')
              : 'Podrá volver a usar su cuenta.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: banning ? AppColors.errorDark : AppColors.primary),
            child: Text(banning ? 'Banear' : 'Reactivar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    HapticFeedback.mediumImpact();
    final error = await ref.read(adminUsersProvider.notifier).setStatus(u.id, banning);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    if (banning && u.id == _me) {
      ref.read(authProvider.notifier).logout();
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
    ref.watch(adminUsersLoaderProvider); // API: GET /admin/users
    final users = ref
        .watch(adminUsersProvider)
        .where(_matches)
        .toList();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios y sanciones')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar por nombre, celular o correo'),
            onChanged: (v) {
              setState(() => _query = v.trim().toLowerCase());
              if (_query.isNotEmpty) _loadAllForSearch();
            },
          ),
          const SizedBox(height: AppSpacing.md),
          if (_loadingAll) const LinearProgressIndicator(),
          if (users.isEmpty && _query.isNotEmpty && !_loadingAll)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Text(
                ref.read(adminUsersProvider.notifier).hasMore
                    ? 'Sin resultados entre los usuarios cargados. Toca «Cargar más» para buscar en el resto.'
                    : 'Sin resultados para «$_query».',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.textTertiary),
              ),
            ),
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
                      Expanded(
                        child: Text(
                          u.id == _me ? '${u.name} (tú)' : u.name,
                          style: textTheme.labelLarge,
                        ),
                      ),
                      if (u.isBanned)
                        const StatusBadge(text: 'Baneado', type: BadgeType.error)
                      else
                        const StatusBadge(text: 'Activo', type: BadgeType.success),
                    ],
                  ),
                  Text(u.contact, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final r in u.roles) StatusBadge(text: apiRoleLabel(r), type: BadgeType.neutral),
                      StatusBadge.kyc(u.kycStatus),
                      if (u.strikes > 0)
                        StatusBadge(text: '${u.strikes} de 3 strikes', type: BadgeType.warning),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Los strikes los suma el filtro del chat; el admin solo los reinicia.
                      if (AppEnv.useApi && u.strikes > 0)
                        TextButton(
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final error = await ref.read(adminUsersProvider.notifier).resetStrikes(u.id);
                            messenger.showSnackBar(SnackBar(content: Text(error ?? 'Strikes reiniciados')));
                          },
                          child: const Text('Reiniciar strikes'),
                        )
                      else if (AppEnv.useMock && !u.isBanned)
                        TextButton(
                          onPressed: () => ref.read(adminUsersProvider.notifier).addStrike(u.id),
                          child: const Text('Agregar strike'),
                        ),
                      TextButton(
                        onPressed: () => _toggleBan(u),
                        style: TextButton.styleFrom(
                          foregroundColor: u.isBanned ? AppColors.primary : AppColors.errorDark,
                        ),
                        child: Text(u.isBanned ? 'Reactivar' : 'Banear'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          // Con búsqueda ya se pidieron todos: el botón solo sin filtro.
          if (_query.isEmpty && ref.read(adminUsersProvider.notifier).hasMore)
            Center(
              child: OutlinedButton(
                onPressed: () async {
                  await ref.read(adminUsersProvider.notifier).loadMore();
                  if (mounted) setState(() {});
                },
                child: const Text('Cargar más usuarios'),
              ),
            ),
        ],
      ),
    );
  }
}
