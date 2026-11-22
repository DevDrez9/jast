import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/admin_provider.dart';
import '../../../../core/providers/notifications_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../notifications/domain/models/notification_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/widgets/app_network_image.dart';

/// Cola de KYC en revisión manual. Aprobar/rechazar cambia el estado del
/// usuario (y el de la sesión actual si es el mismo usuario).
class AdminKycScreen extends ConsumerWidget {
  const AdminKycScreen({super.key});

  Future<void> _resolve(BuildContext context, WidgetRef ref, AdminUser user, bool approved) async {
    HapticFeedback.mediumImpact();
    final status = approved ? KycStatus.approved : KycStatus.rejected;
    // API: PATCH /admin/kyc/:sellerId (el backend avisa al vendedor).
    final error = await resolveKyc(ref, user.id, status);
    if (!context.mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    if (AppEnv.useMock && user.id == kCurrentBuyerId) {
      ref.read(authProvider.notifier).updateKycStatus(status);
      // El backend avisa al vendedor por notificación (y email).
      ref.read(notificationsProvider.notifier).push(
        NotificationModel(
          id: 'kyc-${DateTime.now().millisecondsSinceEpoch}',
          title: approved ? 'Tu identidad fue verificada' : 'No pudimos verificar tu carnet',
          body: approved
              ? 'Agrega tu cuenta bancaria (si aún no lo hiciste) y ya puedes publicar productos.'
              : 'Sube fotos nítidas, sin reflejos y con los 4 bordes visibles.',
          category: 'Seguridad de la cuenta',
          type: NotificationType.security,
          createdAt: DateTime.now(),
        ),
      );
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('KYC de ${user.name} ${approved ? 'aprobado' : 'rechazado'}')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(kycQueueProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Verificación KYC')),
      body: queue.isEmpty
          ? const EmptyState(
              icon: Icons.verified_user_outlined,
              title: 'Cola vacía',
              message: 'No hay documentos en revisión manual.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.margin),
              itemCount: queue.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, i) {
                final u = queue[i];
                return Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(u.name, style: textTheme.headlineSmall)),
                          StatusBadge.kyc(u.kycStatus),
                        ],
                      ),
                      Text(
                        [u.contact, if (u.kycCiNumber != null) 'CI ${u.kycCiNumber}'].join(' · '),
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (u.kycPhotoUrl != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: AppNetworkImage(url: u.kycPhotoUrl!, height: 180),
                        )
                      else
                      Container(
                        height: 120,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.badge_outlined, size: 32, color: AppColors.textTertiary),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Carnet (anverso y reverso)',
                              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _resolve(context, ref, u, false),
                              style: OutlinedButton.styleFrom(foregroundColor: AppColors.errorDark),
                              child: const Text('Rechazar'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _resolve(context, ref, u, true),
                              child: const Text('Aprobar'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
