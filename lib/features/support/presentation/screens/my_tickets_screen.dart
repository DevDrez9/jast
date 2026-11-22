import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/support_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/status_badge.dart';
import 'admin_tickets_screen.dart' show ticketStatusBadge;

/// Mis reclamos: disputas de pedidos, reportes de reseñas y de pagos que
/// abrió el usuario (`GET /support/my-tickets`), con cómo se resolvió
/// (`resolutionAction`, `resolutionNote`, `refundedAmount`, `resolvedAt`).
class MyTicketsScreen extends ConsumerWidget {
  const MyTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(supportTicketsLoaderProvider); // API: vuelve a pedir la lista
    final tickets = [...ref.watch(myTicketsProvider)]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis reclamos')),
      body: tickets.isEmpty
          ? EmptyState(
              icon: Icons.support_agent_outlined,
              title: 'No tienes reclamos',
              message: 'Aquí verás las disputas de tus pedidos, los reportes y las consultas que envíes, con la respuesta de Jast.',
              actionText: 'Ir a Ayuda y reclamos',
              onAction: () => context.push('/support'),
            )
          : RefreshIndicator(
              onRefresh: () => ref.read(supportTicketsProvider.notifier).load(),
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.margin),
                itemCount: tickets.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, i) {
                  final t = tickets[i];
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
                            if (t.isGeneral) ...[
                              const Icon(Icons.help_outline, size: 18, color: AppColors.textTertiary),
                              const SizedBox(width: AppSpacing.xs),
                            ],
                            Expanded(child: Text(shortenUuids(t.title), style: text.labelLarge)),
                            const SizedBox(width: AppSpacing.sm),
                            StatusBadge(text: t.status.label, type: ticketStatusBadge(t.status)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(formatDateTime(t.createdAt), style: text.bodySmall?.copyWith(color: AppColors.textTertiary)),
                        const SizedBox(height: AppSpacing.sm),
                        Text(shortenUuids(t.description), style: text.bodyMedium),
                        if (t.imageUrls.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.xs,
                            children: [
                              for (final url in t.imageUrls)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(AppRadius.md),
                                  child: AppNetworkImage(url: url, width: 56, height: 56, iconSize: 18),
                                ),
                            ],
                          ),
                        ],
                        if (t.resolution != null || t.refundedAmount != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Respuesta de Jast', style: text.labelMedium),
                                if (t.resolution != null) Text(t.resolution!, style: text.bodySmall),
                                if (t.refundedAmount != null && t.refundedAmount! > 0)
                                  Text('Te devolvimos ${formatBs(t.refundedAmount!)}', style: text.bodySmall?.copyWith(color: AppColors.successDark)),
                              ],
                            ),
                          ),
                        ],
                        if (t.orderId != null)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => context.push('/orders/${t.orderId}'),
                              child: const Text('Ver pedido'),
                            ),
                          ),
                        if (t.isGeneral && t.isOpen)
                          Text(
                            'Soporte te responderá aquí y te avisaremos con una notificación.',
                            style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
                          ),
                        if (t.status == SupportTicketStatus.open && t.orderId != null)
                          Text(
                            'Mientras esté abierto, el pago queda congelado.',
                            style: text.bodySmall?.copyWith(color: AppColors.textTertiary),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}
