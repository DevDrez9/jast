import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/providers/support_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../support_whatsapp.dart';

/// «Ayuda y reclamos»: elegir qué reportar.
/// - Problema con un pedido → disputa (`ORDER`).
/// - Reportar una reseña → desde Mis reseñas (`REVIEW`).
/// - Otro problema → consulta `GENERAL` con tema (cuenta, cobros, repartidor, otro).
/// - Mis reclamos → `GET /support/my-tickets` con la respuesta de soporte.
class SupportHubScreen extends ConsumerWidget {
  const SupportHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final open = ref.watch(myTicketsProvider).where((t) => t.isOpen).length;
    final whatsapp = ref.watch(supportWhatsappUriProvider);

    Widget option(IconData icon, String title, String? subtitle, VoidCallback onTap, {Widget? trailing}) => Card(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
            leading: CircleAvatar(
              backgroundColor: AppColors.primaryLight,
              foregroundColor: AppColors.primaryDark,
              child: Icon(icon),
            ),
            title: Text(title, style: textTheme.labelLarge),
            subtitle: subtitle == null
                ? null
                : Text(subtitle, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
            trailing: trailing ?? const Icon(Icons.chevron_right, color: AppColors.textDisabled),
            onTap: onTap,
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Ayuda y reclamos')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          Text('¿En qué te ayudamos?', style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.md),
          if (whatsapp != null)
            option(
              Icons.chat_outlined,
              supportWhatsappLabel,
              null,
              () => openSupportWhatsapp(context, whatsapp),
            ),
          option(
            Icons.inventory_2_outlined,
            'Problema con un pedido',
            AppFeatures.paymentsEnabled
                ? 'Dañado, distinto o no llegó. Abre una disputa y tu pago queda congelado.'
                : 'Consulta qué hacer si tienes un problema con el vendedor.',
            () => context.push('/support/report'),
          ),
          option(
            Icons.rate_review_outlined,
            'Reportar una reseña',
            'Ofensiva, falsa o con datos de contacto. Elígela en Mis reseñas.',
            () => context.push('/reviews/my-reviews'),
          ),
          option(
            Icons.help_outline,
            'Otro problema',
            'Tu cuenta${AppFeatures.paymentsEnabled ? ', cobros de tu tienda' : ''}'
            '${AppFeatures.deliveryAvailable ? ', solicitud de repartidor' : ''} u otra consulta.',
            () => context.push('/support/report?kind=general'),
          ),
          const SizedBox(height: AppSpacing.md),
          option(
            Icons.fact_check_outlined,
            'Mis reclamos',
            'Estado y respuesta de soporte.',
            () => context.push('/support/mine'),
            trailing: open == 0 ? null : Badge(label: Text('$open'), child: const Icon(Icons.chevron_right, color: AppColors.textDisabled)),
          ),
        ],
      ),
    );
  }
}
