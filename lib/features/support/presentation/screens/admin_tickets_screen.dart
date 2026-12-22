import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/models/paged.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../../core/providers/support_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/config/app_env.dart';

BadgeType priorityBadge(String priority) => switch (priority) {
      'Crítica' => BadgeType.error,
      'Alta' => BadgeType.warning,
      'Media' => BadgeType.info,
      _ => BadgeType.neutral,
    };

BadgeType ticketStatusBadge(SupportTicketStatus s) => switch (s) {
      SupportTicketStatus.open => BadgeType.warning,
      SupportTicketStatus.inProgress => BadgeType.info,
      SupportTicketStatus.resolved => BadgeType.success,
      SupportTicketStatus.closed => BadgeType.neutral,
    };

/// Bandeja de tickets de soporte (operación, diales 2/2/8).
/// `GET /support/tickets?status=&entityType=&page=` → `{ data, total, page,
/// limit }` (50 por página). Cada ticket trae `related { storeName, amount,
/// buyerEmail, title }` para entenderlo sin abrirlo.
class AdminTicketsScreen extends ConsumerStatefulWidget {
  const AdminTicketsScreen({super.key});

  @override
  ConsumerState<AdminTicketsScreen> createState() => _AdminTicketsScreenState();
}

class _AdminTicketsScreenState extends ConsumerState<AdminTicketsScreen> {
  SupportTicketStatus? _status;

  /// Tipo: pedido, reseña, pago u «Otro problema» (GENERAL).
  SupportEntityType? _type;
  int _pages = 1;

  static String _typeLabel(SupportEntityType? t) => switch (t) {
        null => 'Todos los tipos',
        SupportEntityType.order => 'Pedidos',
        SupportEntityType.review => 'Reseñas',
        SupportEntityType.payment => 'Pagos',
        SupportEntityType.general => 'Otros problemas',
        SupportEntityType.user => 'Usuarios',
        SupportEntityType.product => 'Publicaciones',
        SupportEntityType.live => 'Lives',
        SupportEntityType.video => 'Videos',
      };

  Future<void> _loadMore() async {
    if (AppEnv.useApi) {
      // Pide la siguiente página al backend y la muestra.
      await ref.read(supportTicketsProvider.notifier).loadMore();
      if (mounted) setState(() => _pages++);
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 500)); // latencia del GET
    if (mounted) setState(() => _pages++);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(supportTicketsLoaderProvider); // API: GET /support/tickets
    final all = ref.watch(supportTicketsProvider);
    final filtered = all.where((t) => (_status == null || t.status == _status) && (_type == null || t.entityType == _type)).toList();
    final local = loadedPages(filtered, pages: _pages, limit: PageSizes.tickets);
    // API: si ya se mostró todo lo cargado pero el servidor tiene más, hay más.
    final remoteMore = ref.read(supportTicketsProvider.notifier).hasMoreRemote && local.data.length >= filtered.length;
    final page = remoteMore ? Paged(data: local.data, total: local.data.length + 1, page: 1, limit: local.data.isEmpty ? 1 : local.data.length) : local;
    final tickets = page.data;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Tickets de soporte')),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin, vertical: AppSpacing.sm + 2),
              children: [
                for (final s in <SupportTicketStatus?>[null, ...SupportTicketStatus.values])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(
                        s == null
                            ? 'Todos (${all.length})'
                            : '${s.label} (${all.where((t) => t.status == s).length})',
                      ),
                      selected: _status == s,
                      showCheckmark: false,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _status = s;
                          _pages = 1;
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
          Container(
            color: AppColors.surface,
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(AppSpacing.margin, 0, AppSpacing.margin, AppSpacing.sm),
              children: [
                for (final type in <SupportEntityType?>[null, ...SupportEntityType.values])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(type == null ? _typeLabel(type) : '${_typeLabel(type)} (${all.where((t) => t.entityType == type).length})'),
                      selected: _type == type,
                      showCheckmark: false,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _type = type;
                          _pages = 1;
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: tickets.isEmpty
                ? const EmptyState(icon: Icons.inbox_outlined, title: 'Sin tickets', message: 'No hay tickets con este filtro.')
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.margin),
                    itemCount: tickets.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, i) {
                      if (i == tickets.length) {
                        return LoadMoreFooter(
                          hasMore: page.hasMore,
                          onLoadMore: _loadMore,
                          shown: tickets.length,
                          total: page.total,
                          noun: page.total == 1 ? 'ticket' : 'tickets',
                        );
                      }
                      final t = tickets[i];
                      return JotaPressable(
                        onTap: () => context.push('/support/admin/ticket-detail/${t.id}'),
                        semanticLabel: shortenUuids(t.title),
                        child: Container(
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
                                  Text('#${formatShortId(t.id)}', style: AppTypography.mono),
                                  const SizedBox(width: AppSpacing.sm),
                                  StatusBadge(text: t.priority, type: priorityBadge(t.priority)),
                                  const Spacer(),
                                  Text(
                                    formatRelative(t.createdAt),
                                    style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(shortenUuids(t.title), style: textTheme.labelLarge),
                              const SizedBox(height: 2),
                              Text(
                                t.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodyMedium,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      [
                                        t.userName,
                                        if (t.shopName != null) t.shopName!,
                                        if (t.amount != null) formatBs(t.amount!),
                                      ].join('  ·  '),
                                      style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  StatusBadge(text: t.status.label, type: ticketStatusBadge(t.status)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
