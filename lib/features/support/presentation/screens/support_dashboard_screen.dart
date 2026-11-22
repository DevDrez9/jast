import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/support_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/theme/app_colors.dart';
import 'package:jota_store/core/theme/app_spacing.dart';
import 'package:jota_store/core/theme/app_typography.dart';
import 'package:jota_store/core/widgets/primary_button.dart';

class SupportDashboardScreen extends ConsumerWidget {
  const SupportDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(supportTicketsLoaderProvider); // API: GET /support/tickets
    final tickets = ref.watch(supportTicketsProvider);
    int count(SupportTicketStatus s) => tickets.where((t) => t.status == s).length;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Soporte Dashboard', style: AppTypography.textTheme.headlineMedium),
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Métricas en Vivo', style: AppTypography.textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Text('Actualizado hace 1m', style: AppTypography.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.primaryContainer.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadius.lg)),
                  child: Row(
                    children: [
                      const Icon(Icons.public, size: 14, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Text('Nacional', style: AppTypography.textTheme.labelMedium?.copyWith(color: AppColors.primary)),
                    ],
                  ),
                )
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.1,
              children: [
                _buildKpiCard('Tickets abiertos', '${count(SupportTicketStatus.open)}', AppColors.primary, Icons.inbox, 'Activos'),
                _buildKpiCard('En revisión', '${count(SupportTicketStatus.inProgress)}', AppColors.warning, Icons.hourglass_top, 'Atendiendo'),
                _buildKpiCard('Resueltos', '${count(SupportTicketStatus.resolved)}', AppColors.success, Icons.check_circle, 'Completados'),
                _buildKpiCard('Tiempo Prom.', '24m', AppColors.secondarySurface, Icons.timer, 'SLA'),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            
            PrimaryButton(
              text: 'Abrir Panel de Tickets',
              onPressed: () => context.push('/support/admin/tickets'),
            ),
            const SizedBox(height: AppSpacing.lg),
            
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                boxShadow: [BoxShadow(color: AppColors.shadow.withValues(alpha: 0.04), blurRadius: 8)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bolt, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text('Acciones Rápidas', style: AppTypography.textTheme.headlineMedium),
                    ],
                  ),
                  const Divider(height: 24),
                  _buildQuickAction(context, Icons.report_problem, 'Simular Comprador (Reporte)', '/support/report'),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard(String title, String value, Color color, IconData icon, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadius.normal)),
                child: Icon(icon, color: color, size: 16),
              ),
              Text(subtitle, style: AppTypography.textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: AppTypography.textTheme.headlineLarge?.copyWith(fontSize: 28, color: color)),
              const SizedBox(height: 4),
              Text(title, style: AppTypography.textTheme.labelMedium?.copyWith(color: AppColors.textPrimary)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildQuickAction(BuildContext context, IconData icon, String label, String route) {
    return InkWell(
      onTap: () => context.push(route),
      borderRadius: BorderRadius.circular(AppRadius.normal),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(AppRadius.normal)),
              child: Icon(icon, size: 16, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppTypography.textTheme.bodyMedium)),
            const Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
