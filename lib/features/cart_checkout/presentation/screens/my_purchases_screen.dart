import '../../../../core/config/app_features.dart';
import '../../../../core/network/dto/pending_handoff.dart';
import 'pending_handoff_screen.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/models/paged.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/providers/reviews_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';
import '../widgets/order_tile.dart';

/// Mis compras (gestión del comprador, diales 3/3/6).
/// `GET /orders/my-purchases?page=&limit=20` → `{ data, total, page, limit }`.
/// Cada ítem trae su `paymentIntent` y `product.seller`, así se agrupa **por
/// compra** (un QR = N productos de una o varias tiendas). Una compra sin
/// pagar se puede reabrir con `GET /payment-intents/:id`.
class MyPurchasesScreen extends ConsumerStatefulWidget {
  const MyPurchasesScreen({super.key});

  @override
  ConsumerState<MyPurchasesScreen> createState() => _MyPurchasesScreenState();
}

class _MyPurchasesScreenState extends ConsumerState<MyPurchasesScreen> {
  /// Páginas de `my-purchases` ya cargadas.
  int _pages = 1;

  /// Redibuja cada minuto para que «Compra Hace 4 min» avance.
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    // API: página 1 al día cada vez que se abre la pestaña.
    if (AppEnv.useApi) Future.microtask(() => ref.read(ordersProvider.notifier).loadPurchases());
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  /// Deslizar hacia abajo: vuelve a la página 1.
  Future<void> _refresh() async {
    if (AppEnv.useApi) await ref.read(ordersProvider.notifier).loadPurchases();
    if (mounted) setState(() => _pages = 1);
  }

  Future<void> _loadMore() async {
    if (AppEnv.useApi) {
      await ref.read(ordersProvider.notifier).loadPurchases(reset: false);
      if (mounted) setState(() => _pages++);
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 500)); // latencia del GET
    if (mounted) setState(() => _pages++);
  }

  @override
  Widget build(BuildContext context) {
    final purchases = ref.watch(myPurchasesProvider);
    final hasMore = ref.read(ordersProvider.notifier).purchasesHasMore;
    // API: todo lo cargado + «hay más» según el backend.
    final page = AppEnv.useApi
        ? Paged(data: purchases, total: hasMore ? purchases.length + 1 : purchases.length, page: 1, limit: purchases.isEmpty ? 1 : purchases.length)
        : loadedPages(purchases, pages: _pages);
    final intents = ref.watch(paymentIntentsProvider);
    PaymentIntent? intentOf(String id) {
      for (final i in intents) {
        if (i.id == id) return i;
      }
      return null;
    }

    final groups = groupPurchases(page.data, intentOf);
    final lastExpired = AppFeatures.paymentsEnabled ? ref.watch(lastExpiredProvider).value : null;
    final active = groups.where((g) => g.orders.any(orderIsActive)).toList();
    final finished = groups.where((g) => !g.orders.any(orderIsActive)).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/profile');
              }
            },
          ),
          title: const Text('Mis compras'),
          actions: [
            const PendingHandoffShortcut(role: HandoffRole.buyer),
            if (ref.watch(AppFeatures.deliveryEnabled)) IconButton(
              tooltip: 'Mis direcciones',
              icon: const Icon(Icons.location_on_outlined),
              onPressed: () => context.push('/account/addresses'),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'En curso (${active.length})'),
              Tab(text: 'Finalizadas (${finished.length})'),
            ],
          ),
        ),
        body: Column(
          children: [
            if (lastExpired != null && lastExpired.canReport)
              Material(
                color: AppColors.warningLight,
                child: ListTile(
                  leading: const Icon(Icons.timer_off_outlined, color: AppColors.warningDark),
                  title: Text(
                    'Un QR de ${formatBs(lastExpired.intent.totalAmount)} venció',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.warningDark),
                  ),
                  subtitle: const Text('¿Pagaste y no se confirmó? Repórtalo y lo verificamos.'),
                  trailing: const Icon(Icons.chevron_right, color: AppColors.warningDark),
                  onTap: () => context.push('/payments/report'),
                ),
              ),
            Expanded(
              child: TabBarView(
                children: [
                  _GroupsList(
                    groups: active,
                    page: page,
                    onLoadMore: _loadMore,
                    onRefresh: _refresh,
                    emptyTitle: 'No tienes compras en curso',
                  ),
                  _GroupsList(
                    groups: finished,
                    page: page,
                    onLoadMore: _loadMore,
                    onRefresh: _refresh,
                    emptyTitle: 'Aún no tienes compras finalizadas',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupsList extends ConsumerWidget {
  const _GroupsList({required this.groups, required this.page, required this.onLoadMore, required this.onRefresh, required this.emptyTitle});
  final List<PurchaseGroup> groups;
  final Paged<Order> page;
  final Future<void> Function() onLoadMore;
  final Future<void> Function() onRefresh;
  final String emptyTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (groups.isEmpty && !page.hasMore) {
      return EmptyState(
        icon: Icons.shopping_bag_outlined,
        title: emptyTitle,
        message: AppFeatures.deliveryAvailable
            ? 'Cuando compres algo, podrás seguir el envío, ver tu PIN de entrega y confirmar la recepción aquí.'
            : 'Acuerda el pago y la entrega con el vendedor por chat.',
        actionText: 'Explorar productos',
        onAction: () => context.go('/home'),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        AppSpacing.margin,
        AppSpacing.margin,
        AppSpacing.bottomNavClearance,
      ),
      itemCount: groups.length + 1,
      itemBuilder: (context, index) {
        if (index == groups.length) {
          return LoadMoreFooter(
            hasMore: page.hasMore,
            onLoadMore: onLoadMore,
            shown: page.data.length,
            total: page.total,
            noun: page.total == 1 ? 'pedido' : 'pedidos',
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: FadeSlideIn(
            enabled: index < 6,
            delay: AppMotion.stagger * index,
            child: _PurchaseCard(group: groups[index]),
          ),
        );
      },
      ),
    );
  }
}

/// Una compra (un QR): cabecera con fecha, tiendas y total; una fila por
/// producto; y «Pagar ahora» mientras el QR siga vigente.
class _PurchaseCard extends ConsumerWidget {
  const _PurchaseCard({required this.group});
  final PurchaseGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final reviewed = ref.watch(reviewsProvider).map((r) => r.orderId).toSet();
    final intent = group.intent;
    final stores = group.sellerIds.map((id) => CatalogMockData.sellerOf(id)?.storeName ?? 'Tienda').join(', ');
    final remaining = intent == null ? 0 : intent.qrExpiresAt.difference(DateTime.now()).inSeconds.clamp(0, 24 * 3600).toInt();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Compra ${formatRelative(group.createdAt)}', style: textTheme.labelLarge),
                      const SizedBox(height: 2),
                      Text(
                        '${group.orders.length} ${group.orders.length == 1 ? 'producto' : 'productos'} · $stores',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatBs(group.total), style: AppTypography.price.copyWith(fontSize: 15)),
                    if (AppFeatures.paymentsEnabled && intent != null && intent.status != IntentStatus.paid) ...[
                      const SizedBox(height: AppSpacing.xs),
                      // QR vencido en el reloj pero el back todavía no lo pasó a EXPIRED.
                      intent.isClockExpired
                          ? StatusBadge(text: IntentStatus.expired.label, type: IntentStatus.expired.badge)
                          : StatusBadge(text: intent.status.label, type: intent.status.badge),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const Divider(),
          for (var i = 0; i < group.orders.length; i++) ...[
            if (i > 0) const Divider(indent: AppSpacing.md, endIndent: AppSpacing.md),
            _OrderRow(
              order: group.orders[i],
              reviewed: reviewed.contains(group.orders[i].id),
            ),
          ],
          if (AppFeatures.paymentsEnabled && group.canPay) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.md),
              child: Row(
                children: [
                  const Icon(Icons.timer_outlined, size: 16, color: AppColors.warningDark),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _QrCountdown(
                      expiresAt: intent?.qrExpiresAt ?? DateTime.now().add(Duration(seconds: remaining)),
                      style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.push('/checkout/payment?intent=${group.intentId}'),
                    icon: const Icon(Icons.qr_code_2, size: 18),
                    label: const Text('Pagar ahora'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order, required this.reviewed});
  final Order order;
  final bool reviewed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // Reseña: solo cuando el pago ya se liberó al vendedor.
    final canReview = order.paymentStatus == PaymentStatus.releasedToSeller;
    return JotaPressable(
      onTap: () => context.push('/orders/${order.id}'),
      semanticLabel: '${order.title}, ${formatBs(order.totalAmount)}',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: AppNetworkImage(url: order.coverImage, width: 48, height: 48, iconSize: 18),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.labelLarge),
                  const SizedBox(height: 2),
                  Text(
                    [
                      '${order.unitCount} x ${formatBs(order.items.first.priceAtPurchase)}',
                      if (order.size != null) 'Talla ${order.size}',
                      order.sellerName,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      if (order.wasPaid && AppFeatures.deliveryAvailable)
                        StatusBadge.delivery(order.deliveryStatus)
                      else if (AppFeatures.paymentsEnabled)
                        StatusBadge.payment(order.paymentStatus),
                      // `shipment.deliveryType == PRIORITY`.
                      if (AppFeatures.deliveryAvailable && order.isPriority) StatusBadge.priority(),
                    ],
                  ),
                ],
              ),
            ),
            if (canReview)
              TextButton(
                onPressed: () => context.push('/reviews/leave/${order.id}'),
                child: Text(reviewed ? 'Editar reseña' : 'Reseñar'),
              )
            else
              const Icon(Icons.chevron_right, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}

/// Cuenta regresiva del QR en «Mis compras»: se actualiza cada segundo
/// (antes quedaba fija en el valor del primer dibujo).
class _QrCountdown extends StatefulWidget {
  const _QrCountdown({required this.expiresAt, this.style});
  final DateTime expiresAt;
  final TextStyle? style;

  @override
  State<_QrCountdown> createState() => _QrCountdownState();
}

class _QrCountdownState extends State<_QrCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.expiresAt.difference(DateTime.now()).inSeconds.clamp(0, 24 * 3600).toInt();
    return Text(
      left == 0 ? 'El QR venció' : 'El QR vence en ${formatCountdown(left)}',
      style: widget.style,
    );
  }
}
