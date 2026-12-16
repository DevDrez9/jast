import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/seller_onboarding_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/status_labels.dart';

/// Checklist del onboarding del vendedor (02-funcionamiento §3). Se oculta
/// cuando la tienda ya puede publicar.
class SellerOnboardingCard extends ConsumerWidget {
  const SellerOnboardingCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(sellerReadinessProvider);
    if (r.isComplete) return const SizedBox.shrink();
    final deliveryEnabled = r.deliveryEnabled;
    final textTheme = Theme.of(context).textTheme;

    Widget step(int n, String title, String subtitle, bool done, String route, {bool waiting = false}) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          done
              ? Icons.check_circle
              : waiting
                  ? Icons.hourglass_top_rounded
                  : Icons.radio_button_unchecked,
          color: done ? AppColors.successDark : (waiting ? AppColors.warningDark : AppColors.textDisabled),
        ),
        title: Text('$n. $title', style: textTheme.labelLarge),
        subtitle: Text(subtitle, style: textTheme.bodySmall),
        trailing: done || waiting ? null : const Icon(Icons.chevron_right),
        onTap: done || waiting ? null : () => context.push(route),
      );
    }

    final kycWaiting = r.kycStatus == KycStatus.pending || r.kycStatus == KycStatus.manualReview;

    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, 0),
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Activa tu tienda (${r.doneSteps}/${r.totalSteps})', style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            r.totalSteps == 1 ? 'Completa el perfil para publicar productos.' : 'Para publicar productos necesitas los ${r.totalSteps} pasos.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
          ),
          step(
            1,
            deliveryEnabled ? 'Perfil y dirección de recojo' : 'Perfil de la tienda',
            deliveryEnabled ? 'Nombre, ciudad y dónde recoge el repartidor' : 'Nombre y ciudad',
            r.storeSetupDone,
            '/store/profile',
          ),
          if (r.sellerIdentityRequired) step(
            2,
            'Verificar identidad',
            kycWaiting ? 'En revisión: ${r.kycStatus.label}' : r.kycStatus.label,
            r.kycApproved,
            '/auth/kyc',
            waiting: kycWaiting,
          ),
          if (r.needsIdentity && !kycWaiting && r.storeSetupDone)
            FilledButton(
              onPressed: () => context.push('/auth/kyc'),
              child: const Text('Verificar identidad'),
            ),
          if (AppFeatures.paymentsEnabled)
            step(r.totalSteps, 'Cuenta bancaria', 'Donde recibes el dinero de tus ventas', r.hasBankAccount, '/store/bank-details'),
        ],
      ),
    );
  }
}
