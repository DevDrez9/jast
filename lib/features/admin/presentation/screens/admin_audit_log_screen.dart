import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/providers/admin_provider.dart';
import 'package:jota_store/core/theme/app_colors.dart';
import 'package:jota_store/core/theme/app_spacing.dart';
import 'package:jota_store/core/utils/formatters.dart';

/// Auditoría (`GET /admin/audit-logs`). En demo, filas de ejemplo.
class AdminAuditLogScreen extends ConsumerWidget {
  const AdminAuditLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remote = AppEnv.useApi ? ref.watch(auditLogsProvider) : null;
    final names = {for (final u in ref.watch(adminUsersProvider)) u.id: u.name};
    final List<Map<String, String>> auditLogs = remote != null
        ? [
            for (final l in remote.value ?? const [])
              {
                'date': formatDateTime(l.createdAt),
                'admin': auditActor(l.changedBy, names),
                'action': l.action,
                'target': l.entityId.isEmpty || l.entityId.toUpperCase() == 'UNKNOWN'
                    ? l.entity
                    : '${l.entity} #${formatShortId(l.entityId)}',
              },
          ]
        : [
      {'date': '2026-09-17 10:30', 'admin': 'Admin1', 'action': 'BAN_USER', 'target': 'user_421'},
      {'date': '2026-09-17 11:15', 'admin': 'Admin2', 'action': 'APPROVE_KYC', 'target': 'seller_99'},
      {'date': '2026-09-17 12:00', 'admin': 'Admin1', 'action': 'RESOLVE_DISPUTE', 'target': 'order_1102'},
      {'date': '2026-09-17 13:45', 'admin': 'System', 'action': 'CREATE_PLAN', 'target': 'plan_premium'},
      {'date': '2026-09-17 14:10', 'admin': 'Admin3', 'action': 'CREATE_RIDER', 'target': 'rider_4'},
    ];

    return Scaffold(
      appBar: AppBar(
        // El `titleTextStyle` del tema (texto oscuro) pisaba `foregroundColor`:
        // el título y la flecha casi no se veían sobre el rojo.
        title: const Text('Log de auditoría', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textInverse)),
        iconTheme: const IconThemeData(color: AppColors.textInverse),
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.textInverse,
        elevation: 0,
      ),
      backgroundColor: AppColors.background,
      // Lista de tarjetas: la tabla de 4 columnas se cortaba a la derecha en
      // el teléfono y no se veía la acción.
      body: auditLogs.isEmpty
          ? Center(
              child: remote != null && remote.isLoading
                  ? const CircularProgressIndicator()
                  : const Text('Sin registros', style: TextStyle(color: AppColors.textTertiary)),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: auditLogs.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) {
                final log = auditLogs[i];
                return Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(AppRadius.full),
                              ),
                              child: Text(
                                log['action']!,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(log['date']!, style: const TextStyle(color: AppColors.textTertiary, fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(log['admin']!, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.secondary)),
                      Text(log['target']!, style: const TextStyle(color: AppColors.textTertiary)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
