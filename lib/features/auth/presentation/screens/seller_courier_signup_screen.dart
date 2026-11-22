import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/providers/seller_onboarding_provider.dart';

/// Upgrade de rol: vender (POST /users/upgrade-to-seller). Los
/// repartidores (rol DELIVERY) los crea el admin, no hay auto-registro.
class SellerCourierSignupScreen extends ConsumerWidget {
  const SellerCourierSignupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final isSeller = auth is AuthAuthenticated && auth.isSeller;
    final readiness = ref.watch(sellerReadinessProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Vender en Jast')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          Text('¿Cómo quieres participar en Jast?', style: textTheme.headlineLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Puedes comprar y vender con la misma cuenta.',
            style: textTheme.bodyLarge?.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: AppSpacing.xl),
          _RoleOption(
            icon: Icons.storefront_outlined,
            title: isSeller ? 'Ya eres vendedor' : 'Quiero vender',
            description: isSeller
                ? (readiness.isComplete
                    ? 'Tu tienda está activa.'
                    : 'Completa tu tienda: ${readiness.doneSteps} de ${readiness.totalSteps} pasos (perfil y recojo, identidad, cuenta bancaria).')
                : 'Publica tu catálogo y cobra por QR. Jast recoge y entrega tus pedidos. Pasos: perfil y dirección de recojo, verificar tu carnet y cuenta bancaria.',
            onTap: () async {
              // POST /users/upgrade-to-seller → tienda provisional → onboarding.
              if (!isSeller) {
                final error = await ref.read(authProvider.notifier).upgradeToSeller();
                if (!context.mounted) return;
                if (error != null) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
                  return;
                }
                context.push('/store/profile');
                return;
              }
              if (readiness.isComplete) {
                context.go('/store');
              } else if (!readiness.profileDone || !readiness.hasPickupAddress) {
                context.push('/store/profile');
              } else if (!readiness.kycApproved) {
                context.push('/auth/kyc');
              } else {
                context.push('/store/bank-details');
              }
            },
          ),
          // 05-11-2026: nadie se registra como repartidor; las cuentas las
          // crea el admin (personal propio o asociados).
        ],
      ),
    );
  }
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.icon,
    required this.title,
    required this.description,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return JotaPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(description, style: textTheme.bodyMedium),
                ],
              ),
            ),
            if (onTap != null) const Icon(Icons.chevron_right, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}
