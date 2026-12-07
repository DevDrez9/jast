import '../../../../core/network/dto/pending_handoff.dart';
import 'pending_handoff_screen.dart';
import '../../../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/store_provider.dart' show myPayoutsProvider, releasedFromPayouts;
import '../../../../core/models/paged.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/realtime/realtime_events.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/providers/catalog_provider.dart' show errorMessage;
import '../../data/sales_repository.dart';
import '../widgets/order_tile.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/v4/store_paused_widgets.dart';
import '../../../../core/v4/v4_providers.dart' show storePausedProvider;

/// Ventas del vendedor (diales 3/3/7: gestión, más densidad, poco movimiento).
/// `GET /orders/my-sales?page=&limit=20` → `{ data, total, page, limit }`,
/// cada venta con `buyer.displayName`, talla, `netAmount` y `readyBy`. Los
/// avisos `newPaidOrder` y `shipmentUpdated` refrescan la lista.
class MySalesScreen extends ConsumerStatefulWidget {
  const MySalesScreen({super.key});

  @override
  ConsumerState<MySalesScreen> createState() => _MySalesScreenState();
}

class _MySalesScreenState extends ConsumerState<MySalesScreen> {
  int _pages = 1;

  /// Chip «Prioritarios» (`?deliveryType=PRIORITY`); null = todas.
  DeliveryType? _filter;

  Future<void> _loadMore() async {
    await Future<void>.delayed(const Duration(milliseconds: 500)); // latencia del GET
    if (mounted) setState(() => _pages++);
  }

  @override
  Widget build(BuildContext context) {
    // Venta nueva pagada: aviso en pantalla (en la API llega por Socket.IO).
    final deliveryEnabled = ref.watch(AppFeatures.deliveryEnabled);
    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (_, next) {
      final event = next.value;
      if (event is NewPaidOrderEvent && event.sellerId == CatalogMockData.currentSellerId) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(deliveryEnabled
              ? 'Tienes una venta nueva pagada. Prepárala y márcala como lista.'
              : 'Tienes una venta nueva pagada.')));
      }
    });
    final paused = ref.watch(storePausedProvider);
    final all = ref.watch(mySalesProvider);
    final canSeeProfit = ref.watch(canSeeProfitProvider);
    // GET /orders/my-sales?page=&limit=&deliveryType= vía SalesRepository
    // (mock: MockBackend → SalesListResponseDto → mapper).
    final pageAsync = ref.watch(mySalesPagesProvider((deliveryType: deliveryEnabled ? _filter : null, pages: _pages)));
    final page = pageAsync.value ?? loadedPages(const <Order>[], pages: _pages);
    final sales = page.data;
    final textTheme = Theme.of(context).textTheme;
    // Solo se prepara lo pagado (HELD_IN_ESCROW) y aún no marcado como listo.
    final pendingShipments = all.where((o) =>
        o.paymentStatus == PaymentStatus.heldInEscrow &&
        o.deliveryStatus == DeliveryStatus.awaitingStore &&
        o.readyAt == null).length;
    final pendingPriority = all.where((o) =>
        o.isPriority &&
        o.paymentStatus == PaymentStatus.heldInEscrow &&
        o.deliveryStatus == DeliveryStatus.awaitingStore &&
        o.readyAt == null).length;
    // Mismas cuentas que «Mis cobros»: custodia = pagado sin liberar (incluye
    // disputas y pagos en curso); liberado = lo transferido (`my-payouts`).
    final summary = ref.watch(mySalesSummaryProvider).value;
    final inEscrow = summary?.held ?? all
        .where((o) =>
            o.paymentStatus == PaymentStatus.heldInEscrow ||
            o.paymentStatus == PaymentStatus.disputed ||
            o.paymentStatus == PaymentStatus.processingPayout)
        .fold<double>(0, (s, o) => s + o.netForSeller);
    final payouts = AppEnv.useApi ? ref.watch(myPayoutsProvider).value : null;
    final released = summary?.released ?? (payouts != null
        ? releasedFromPayouts(payouts)
        : all.where((o) => o.paymentStatus == PaymentStatus.releasedToSeller).fold<double>(0, (s, o) => s + o.netForSeller));

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Mis ventas'),
        actions: [
          if (AppFeatures.paymentsEnabled)
            const PendingHandoffShortcut(role: HandoffRole.seller),
          // Ingresos y ganancia: solo el dueño (al encargado el backend le da 403).
          if (AppFeatures.paymentsEnabled && canSeeProfit)
            IconButton(
              tooltip: 'Ingresos',
              icon: const Icon(Icons.insights_outlined),
              onPressed: () => context.push('/store/earnings'),
            ),
          if (AppFeatures.paymentsEnabled)
          IconButton(
            tooltip: 'Mis cobros',
            icon: const Icon(Icons.payments_outlined),
            onPressed: () => context.push('/store/payments'),
          ),
        ],
      ),
      body: all.isEmpty && !paused
          ? EmptyState(
              icon: Icons.bar_chart_outlined,
              title: 'Todavía no tienes ventas',
              message: 'Publica productos y compártelos para recibir tus primeros pedidos.',
              actionText: 'Publicar producto',
              onAction: () => context.push('/store'),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                AppSpacing.margin,
                AppSpacing.margin,
                AppSpacing.bottomNavClearance,
              ),
              children: [
                if (paused) ...[
                  const StorePausedBanner(),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (AppFeatures.paymentsEnabled)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _Metric(
                            label: 'En custodia',
                            value: formatBs(inEscrow),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        Container(width: 1, height: 40, color: AppColors.secondarySurface),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: _Metric(
                            label: 'Liberado',
                            value: formatBs(released),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (deliveryEnabled && pendingShipments > 0) ...[
                  const SizedBox(height: AppSpacing.md),
                  // Wrap: en pantallas angostas el badge baja de línea.
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.inventory_2_outlined, size: 16, color: AppColors.warningDark),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            pendingShipments == 1
                                ? '1 pedido por marcar como listo'
                                : '$pendingShipments pedidos por marcar como listos',
                            style: textTheme.labelMedium?.copyWith(color: AppColors.warningDark),
                          ),
                        ],
                      ),
                      if (pendingPriority > 0)
                        StatusBadge.priority(text: '$pendingPriority prioritario${pendingPriority == 1 ? '' : 's'}'),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    ChoiceChip(
                      label: const Text('Todas'),
                      selected: _filter == null,
                      onSelected: (_) => setState(() {
                        _filter = null;
                        _pages = 1;
                      }),
                    ),
                    if (deliveryEnabled) ChoiceChip(
                      avatar: const Icon(Icons.bolt_rounded, size: 16, color: AppColors.warningDark),
                      label: const Text('Prioritarios'),
                      selected: _filter == DeliveryType.priority,
                      onSelected: (_) => setState(() {
                        _filter = DeliveryType.priority;
                        _pages = 1;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (pageAsync.isLoading && pageAsync.value == null)
                  const Padding(padding: EdgeInsets.all(AppSpacing.xl), child: Center(child: LoadingIndicator()))
                else if (pageAsync.hasError)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: Text(
                      errorMessage(pageAsync.error!),
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(color: AppColors.errorDark),
                    ),
                  )
                else if (sales.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: Text(
                      deliveryEnabled && _filter != null ? 'No tienes ventas con delivery prioritario.' : 'No tienes ventas.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(color: AppColors.textTertiary),
                    ),
                  ),
                for (var i = 0; i < sales.length; i++) ...[
                  FadeSlideIn(
                    enabled: i < 6,
                    delay: AppMotion.stagger * i,
                    child: OrderTile(
                      order: sales[i],
                      asSeller: true,
                      showDelivery: deliveryEnabled,
                      showProfit: canSeeProfit && sales[i].showProfit,
                      onTap: () => context.push('/orders/${sales[i].id}?as=store'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                LoadMoreFooter(
                  hasMore: page.hasMore,
                  onLoadMore: _loadMore,
                  shown: sales.length,
                  total: page.total,
                  noun: page.total == 1 ? 'venta' : 'ventas',
                ),
              ],
            ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: AppTypography.price.copyWith(color: AppColors.textInverse, fontSize: 18)),
      ],
    );
  }
}
