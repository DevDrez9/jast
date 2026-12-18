import '../../../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  void _showDeleteConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar mi cuenta', style: TextStyle(color: AppColors.error)),
        content: const Text('Esta acción es irreversible. ¿Estás seguro de que deseas eliminar tu cuenta permanentemente?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.textPrimary)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              // POST /users/delete-account: cierra sesión y el router lleva al login.
              final error = await ref.read(authProvider.notifier).deleteAccount();
              if (error != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
              }
            },
            child: const Text('Eliminar', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi cuenta / Privacidad')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Exportar mis datos'),
            subtitle: const Text('Una copia de tu cuenta, direcciones y actividad'),
            onTap: () async {
              // POST /users/export-data.
              final result = await ref.read(authProvider.notifier).exportData();
              if (!context.mounted) return;
              if (result.error != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.error!)));
                return;
              }
              await showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Tus datos'),
                  content: SingleChildScrollView(child: SelectableText(result.json ?? '', style: AppTypography.mono)),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: result.json ?? ''));
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Copiar'),
                    ),
                    TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cerrar')),
                  ],
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: AppColors.error),
            title: const Text('Eliminar cuenta', style: TextStyle(color: AppColors.error)),
            onTap: () => _showDeleteConfirmation(context, ref),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.security),
            title: const Text('Activar 2FA'),
            onTap: () => context.push('/auth/enable-2fa'),
          ),
          if (ref.watch(AppFeatures.sellerIdentityRequired))
          ListTile(
            leading: const Icon(Icons.verified_user),
            title: const Text('Verificación KYC'),
            onTap: () => context.push('/auth/kyc'),
          ),
          if (ref.watch(AppFeatures.deliveryEnabled))
          ListTile(
            leading: const Icon(Icons.store),
            title: const Text('Quiero vender en Jast'),
            onTap: () => context.push('/auth/seller-courier-signup'),
          ),
        ],
      ),
    );
  }
}
