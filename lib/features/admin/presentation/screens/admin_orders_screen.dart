import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/enum_codec.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/providers/admin_orders_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/status_badge.dart';

/// Buscador de órdenes del admin (`GET /admin/orders`): para atender «mi
/// pedido #JST-98440 no llegó» sin ticket. Busca por código, id del pago o
/// del envío, correo o celular del comprador o de la tienda, o nombre de la
/// tienda; filtra por estado de entrega, de pago y fechas.
class AdminOrdersScreen extends ConsumerStatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  ConsumerState<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends ConsumerState<AdminOrdersScreen> {
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  AdminOrdersNotifier get _notifier => ref.read(adminOrdersProvider.notifier);

  void _onQuery(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      _notifier.search(ref.read(adminOrdersProvider).filter.copyWith(q: q));
    });
  }

  Future<void> _pickDates(AdminOrderFilter f) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: f.from != null && f.to != null ? DateTimeRange(start: f.from!, end: f.to!) : null,
      helpText: 'Fecha de creación',
    );
    if (range == null) return;
    _notifier.search(f.copyWith(from: range.start, to: range.end));
  }

  Future<void> _pickEnum<T extends Enum>(String title, List<T> values, String Function(T) label, T? current, void Function(T?) onPick) async {
    final picked = await showModalBottomSheet<Object>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
              child: Text(title, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            ListTile(
              title: const Text('Todos'),
              trailing: current == null ? const Icon(Icons.check, color: AppColors.primary) : null,
              onTap: () => Navigator.pop(ctx, 'all'),
            ),
            for (final v in values)
              ListTile(
                title: Text(label(v)),
                trailing: current == v ? const Icon(Icons.check, color: AppColors.primary) : null,
                onTap: () => Navigator.pop(ctx, v),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    onPick(picked is T ? picked : null);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(adminOrdersProvider);
    final f = s.filter;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Buscar órdenes')),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.sm, AppSpacing.margin, AppSpacing.sm),
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: _onQuery,
                  onSubmitted: (q) {
                    _debounce?.cancel();
                    _notifier.search(f.copyWith(q: q));
                  },
                  decoration: InputDecoration(
                    hintText: '#JST-…, correo, celular o tienda',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Borrar',
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _search.clear();
                              _notifier.search(f.copyWith(q: ''));
                              setState(() {});
                            },
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterChip(
                        label: f.paymentStatus == null ? 'Pago' : f.paymentStatus!.label,
                        active: f.paymentStatus != null,
                        onTap: () => _pickEnum<PaymentStatus>(
                          'Estado del pago',
                          PaymentStatus.values,
                          (v) => '${v.label} (${v.api})',
                          f.paymentStatus,
                          (v) => _notifier.search(v == null ? f.copyWith(clearPayment: true) : f.copyWith(paymentStatus: v)),
                        ),
                      ),
                      _FilterChip(
                        label: f.status == null ? 'Entrega' : f.status!.label,
                        active: f.status != null,
                        onTap: () => _pickEnum<DeliveryStatus>(
                          'Estado de entrega',
                          DeliveryStatus.values,
                          (v) => v.label,
                          f.status,
                          (v) => _notifier.search(v == null ? f.copyWith(clearStatus: true) : f.copyWith(status: v)),
                        ),
                      ),
                      _FilterChip(
                        label: 'Pago a tienda fallido',
                        active: f.payoutFailed,
                        onTap: () => _notifier.search(f.copyWith(payoutFailed: !f.payoutFailed)),
                      ),
                      _FilterChip(
                        label: f.from == null ? 'Fechas' : '${formatDate(f.from!)} – ${formatDate(f.to ?? f.from!)}',
                        active: f.from != null,
                        onTap: () => _pickDates(f),
                        onClear: f.from == null ? null : () => _notifier.search(f.copyWith(clearDates: true)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          if (s.loading && s.rows.isEmpty) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: s.error != null && s.rows.isEmpty
                ? ErrorState(message: s.error!, onRetry: _notifier.refresh)
                : s.rows.isEmpty && !s.loading
                    ? EmptyState(
                        icon: Icons.manage_search,
                        title: 'Sin órdenes',
                        message: f.isEmpty ? 'Todavía no hay órdenes.' : 'Ninguna orden coincide con la búsqueda.',
                      )
                    : RefreshIndicator(
                        onRefresh: _notifier.refresh,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(AppSpacing.margin),
                          itemCount: s.rows.length + 1,
                          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, i) {
                            if (i == s.rows.length) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                                child: Column(
                                  children: [
                                    Text('${s.rows.length} de ${s.total} ${s.total == 1 ? 'orden' : 'órdenes'}',
                                        style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                                    if (s.hasMore)
                                      TextButton(
                                        onPressed: s.loading ? null : _notifier.loadMore,
                                        child: Text(s.loading ? 'Cargando…' : 'Cargar más'),
                                      ),
                                  ],
                                ),
                              );
                            }
                            return _OrderRow(row: s.rows[i]);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.active, required this.onTap, this.onClear});
  final String label;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: InputChip(
          label: Text(label),
          selected: active,
          showCheckmark: false,
          onPressed: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          avatar: active ? null : const Icon(Icons.expand_more, size: 18),
          onDeleted: onClear,
        ),
      );
}

class _OrderRow extends ConsumerWidget {
  const _OrderRow({required this.row});
  final AdminOrderListItemDto row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final buyer = row.buyer;
    final seller = row.seller;
    String? handoffLabel;
    if (row.deliveryStatus == DeliveryStatus.awaitingHandoff &&
        row.paymentStatus != PaymentStatus.refunded) {
      // El listado no incluye las confirmaciones individuales de la entrega.
      ref.watch(adminOrderDetailProvider(row.id));
      handoffLabel =
          ref.watch(orderByIdProvider(row.id))?.coordinatedHandoffPendingLabel;
    }
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () => context.push('/orders/${row.id}?as=admin'),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: row.openTicketId != null ? AppColors.warning : AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: AppNetworkImage(url: row.product.imageUrl, width: 48, height: 48, iconSize: 18),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(formatOrderCode(row.id), style: AppTypography.mono),
                        Text(row.product.title.isEmpty ? 'Producto' : row.product.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.labelLarge),
                        Text(
                          '${seller.storeName.isEmpty ? 'Tienda' : seller.storeName} → ${buyer.displayName.isNotEmpty ? buyer.displayName : (buyer.email.isNotEmpty ? buyer.email : 'Comprador')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(formatBs(row.totalAmount), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
                      Text(formatDate(row.createdAt), style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge.payment(row.paymentStatus),
                  if (row.paymentStatus != PaymentStatus.refunded)
                    StatusBadge(
                      text: handoffLabel ?? row.deliveryStatus.label,
                      type: row.deliveryStatus.badge,
                    ),
                  if (row.shipment.deliveryType == DeliveryType.priority) StatusBadge.priority(),
                  if (row.product.status == ProductStatus.banned) StatusBadge.product(ProductStatus.banned),
                ],
              ),
              if (buyer.phone.isNotEmpty || buyer.email.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  [if (buyer.email.isNotEmpty) buyer.email, if (buyer.phone.isNotEmpty) buyer.phone].join(' · '),
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
              ],
              if (row.openTicketId != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => context.push('/support/admin/ticket-detail/${row.openTicketId}'),
                    icon: const Icon(Icons.gavel, size: 18),
                    label: const Text('Ver disputa'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
