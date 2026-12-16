import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/seller_onboarding_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/sell_on_jast.dart';

class SellerCourierSignupScreen extends ConsumerStatefulWidget {
  const SellerCourierSignupScreen({super.key});

  @override
  ConsumerState<SellerCourierSignupScreen> createState() =>
      _SellerCourierSignupScreenState();
}

class _SellerCourierSignupScreenState
    extends ConsumerState<SellerCourierSignupScreen> {
  final _ciKey = GlobalKey<FormFieldState<String>>();
  bool _upgrading = false;

  Future<void> _startSelling() async {
    final field = _ciKey.currentState;
    if (field == null || !field.validate()) return;
    final auth = ref.read(authProvider.notifier);
    setState(() => _upgrading = true);
    final error = await auth.upgradeToSeller(ci: field.value!.trim());
    if (!mounted) return;
    setState(() => _upgrading = false);
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final user = ref.read(authProvider);
    if (user is! AuthAuthenticated || !user.isSeller) return;
    auth.setRole(AppRole.seller);
    context.push('/store/profile');
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final isSeller = auth is AuthAuthenticated && auth.isSeller;
    final readiness = isSeller ? ref.watch(sellerReadinessProvider) : null;
    final deliveryEnabled = ref.watch(AppFeatures.deliveryEnabled);
    final bool identityRequired = readiness?.sellerIdentityRequired ??
        ref.watch(AppFeatures.sellerIdentityRequired);
    final textTheme = Theme.of(context).textTheme;

    final (label, route) = switch (readiness) {
      SellerReadiness(isComplete: true) => ('Ir a mi tienda', '/store'),
      SellerReadiness(storeSetupDone: false) => (
        'Completar perfil de la tienda',
        '/store/profile',
      ),
      SellerReadiness(needsIdentity: true) => (
        'Verificar identidad',
        '/auth/kyc',
      ),
      SellerReadiness() => ('Agregar cuenta bancaria', '/store/bank-details'),
      null => ('Empezar a vender', null),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Vender en Jast')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.storefront_outlined,
                  size: 40,
                  color: Colors.white,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Abre tu tienda en Jast',
                  style: textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  sellerInvitationDescription(identityRequired),
                  style: textTheme.bodyLarge?.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SignupStep(
            number: 1,
            title: 'Perfil de la tienda',
            description: deliveryEnabled
                ? 'Elige un nombre y registra tu ubicación de recojo.'
                : 'Elige un nombre y la ciudad de tu tienda.',
          ),
          if (identityRequired) const _SignupStep(
            number: 2,
            title: 'Verificar identidad',
            description:
                'Ten tu carnet a mano para verificar tu identidad con Didit.',
          ),
          if (AppFeatures.paymentsEnabled)
            _SignupStep(
              number: identityRequired ? 3 : 2,
              title: 'Cuenta bancaria',
              description: 'Agrega la cuenta donde recibirás tus cobros.',
            ),
          const SizedBox(height: AppSpacing.lg),
          if (!isSeller) ...[
            TextFormField(
              key: _ciKey,
              enabled: !_upgrading,
              decoration: const InputDecoration(
                labelText: 'Cédula de Identidad (C.I.) *',
                hintText: 'Ej. 8492041',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Requerido para vender'
                  : RegExp(r'^\d{5,12}([- ]?[A-Za-z0-9]{1,3})?$').hasMatch(value.trim()) ? null : 'Número de carnet inválido',
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed:
                _upgrading || (!isSeller && !canShowSellerInvitation(auth))
                ? null
                : route == null
                ? _startSelling
                : () {
                    ref.read(authProvider.notifier).setRole(AppRole.seller);
                    if (route == '/store') {
                      context.go(route);
                    } else {
                      context.push(route);
                    }
                  },
            child: Text(_upgrading ? 'Abriendo tu tienda…' : label),
          ),
        ],
      ),
    );
  }
}

class _SignupStep extends StatelessWidget {
  const _SignupStep({
    required this.number,
    required this.title,
    required this.description,
  });

  final int number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: CircleAvatar(
      backgroundColor: AppColors.primaryLight,
      foregroundColor: AppColors.primaryDark,
      child: Text('$number'),
    ),
    title: Text(title, style: Theme.of(context).textTheme.titleMedium),
    subtitle: Text(description),
  );
}
