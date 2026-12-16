import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_state.dart';
import '../config/app_features.dart';
import '../storage/storage_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

const sellerSignupRoute = '/auth/seller-courier-signup';

bool canShowSellerInvitation(AuthState auth) =>
    auth is AuthAuthenticated &&
    !auth.isSeller &&
    !auth.isAdmin &&
    !auth.isStoreManager &&
    !auth.isDelivery &&
    !auth.isWarehouseOperator &&
    !auth.roles.contains('SUPPORT');

String sellerInvitationDescription(bool identityRequired) => AppFeatures.paymentsEnabled
    ? 'Publica tu catálogo y cobra por QR.'
    : !identityRequired
    ? 'Abre tu tienda gratis y publica tus productos. Coordina el pago y la entrega por chat.'
    : 'Abre tu tienda gratis, verifica tu identidad y publica tus productos. '
          'Coordina el pago y la entrega por chat.';

class SellOnJastCard extends ConsumerWidget {
  const SellOnJastCard({super.key, this.onDismiss});

  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context).textTheme;
    final compact = onDismiss != null;
    return Container(
      margin: const EdgeInsets.all(AppSpacing.margin),
      padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryHover, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_outlined, color: Colors.white),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  compact ? 'Vende en Jast' : '¿Tienes algo que vender?',
                  style: (compact ? theme.titleMedium : theme.headlineSmall)
                      ?.copyWith(color: Colors.white),
                ),
              ),
              if (compact)
                IconButton(
                  tooltip: 'Ocultar invitación para vender',
                  color: Colors.white,
                  onPressed: onDismiss,
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              sellerInvitationDescription(ref.watch(AppFeatures.sellerIdentityRequired)),
              style: theme.bodyMedium?.copyWith(color: Colors.white),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryDark,
            ),
            onPressed: () => context.push(sellerSignupRoute),
            child: const Text('Empezar a vender'),
          ),
        ],
      ),
    );
  }
}

class SellOnJastBanner extends ConsumerStatefulWidget {
  const SellOnJastBanner({super.key});

  @override
  ConsumerState<SellOnJastBanner> createState() => _SellOnJastBannerState();
}

class _SellOnJastBannerState extends ConsumerState<SellOnJastBanner> {
  static const _dismissalKey = 'home_seller_invitation_dismissed';
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(sharedPreferencesProvider);
    if (_dismissed || (prefs.getBool(_dismissalKey) ?? false)) {
      return const SizedBox.shrink();
    }
    return SellOnJastCard(
      onDismiss: () async {
        setState(() => _dismissed = true);
        await prefs.setBool(_dismissalKey, true);
      },
    );
  }
}
