import 'dart:async';
import '../widgets/store_filters.dart';
import '../../../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/earnings_provider.dart';
import '../../../../core/providers/orders_provider.dart' show canSeeProfitProvider;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/status_badge.dart';
import '../models/catalog_mock_data.dart';
import '../models/catalog_models.dart';
import '../../../../core/v4/store_paused_widgets.dart';
import '../../../../core/v4/v4_providers.dart' show storePausedProvider;
import '../../../../core/v4/v4_widgets.dart' show v4Snack;
import 'product_form_screen.dart';
import 'store_followers_screen.dart';
import '../../../lives/presentation/seller/seller_live_access.dart';
import '../../../../core/providers/store_provider.dart';
import '../../../../core/providers/seller_onboarding_provider.dart';
import '../../../../core/providers/share_provider.dart';
import '../../../../core/widgets/share_store_sheet.dart';
import '../widgets/seller_onboarding_card.dart';
import '../../../../core/widgets/app_drawer.dart';

/// "Mi tienda" del vendedor (diales 3/3/7). Filas en lugar de tarjetas
/// grandes. Publicar (`POST /products`) y reactivar (`PATCH /products/:id/status`)
/// exigen KYC aprobado, cuenta bancaria y cupo en el plan.
final _inventoryLoader = FutureProvider.autoDispose<void>(
  (ref) => ref.read(productsProvider.notifier).loadMine(allPages: true),
);

class MyProductsScreen extends ConsumerStatefulWidget {
  const MyProductsScreen({super.key});

  @override
  ConsumerState<MyProductsScreen> createState() => _MyProductsScreenState();
}

class _MyProductsScreenState extends ConsumerState<MyProductsScreen> {
  String _query = '';
  String? _category, _sub;
  final _searchText = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _searchText.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  /// Muestra el error del backend si falta KYC o cuenta bancaria.
  bool _blocked(BuildContext context, WidgetRef ref) {
    final readiness = ref.read(sellerReadinessProvider);
    final blocker = readiness.publishBlocker;
    if (blocker == null) return false;
    final needsProfile = !AppFeatures.paymentsEnabled && !readiness.needsIdentity;
    final (label, route) = needsProfile
        ? ('Completar perfil', '/store/profile')
        : !readiness.needsIdentity
        ? ('Agregar cuenta', '/store/bank-details')
        : ('Verificar', '/auth/kyc');
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(blocker),
          action: SnackBarAction(
            label: label,
            onPressed: () => context.push(route),
          ),
        ),
      );
    return true;
  }

  void _openForm(BuildContext context, WidgetRef ref, {Product? product}) {
    final paused = ref.read(storePausedProvider);
    if (product == null && (paused || _blocked(context, ref))) return;
    final tier = ref.read(storePlanProvider);
    final limit = tier.productLimit;
    final activeCount = ref.read(myProductsProvider).where((p) => p.status == ProductStatus.active).length;
    if (product == null && limit != null && activeCount >= limit) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Tu plan ${tier.label} permite $limit publicaciones activas.'),
            action: AppFeatures.paymentsEnabled ? SnackBarAction(label: 'Mejorar plan', onPressed: () => context.push('/subscriptions/plans')) : null,
          ),
        );
      return;
    }
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => ProductFormScreen(productToEdit: product)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inventory = ref.watch(_inventoryLoader);
    final products = ref.watch(myProductsProvider);
    final visible = products.where((p) => matchesStoreProduct(p, _query, _category, _sub)).toList();
    final plan = ref.watch(storePlanProvider);
    final planLabel = plan.label.startsWith('Plan') ? plan.label : 'Plan ${plan.label}';
    final active = products.where((p) => p.status == ProductStatus.active).length;
    final textTheme = Theme.of(context).textTheme;
    // `costPrice` / `unitProfit` / `marginPercent` (GET /products/mine): solo el dueño.
    final paused = ref.watch(storePausedProvider);
    final canSeeProfit = AppFeatures.paymentsEnabled && ref.watch(canSeeProfitProvider);
    const pausedBanner = Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, 0),
      child: StorePausedBanner(),
    );
    final commission = ref.watch(ownCommissionProvider);
    final withoutCost = products.where((p) => p.costPrice == null && p.status != ProductStatus.banned).length;

    // Menú ☰ solo en la pestaña (en /store/products se ve «atrás»).
    final isTab = GoRouterState.of(context).uri.path == '/store';
    final auth = ref.watch(authProvider);
    final managesStore = isTab &&
        auth is AuthAuthenticated &&
        auth.isSeller &&
        auth.activeRole == AppRole.seller;
    final livesAccess = AppFeatures.livesEnabled && managesStore
        ? const SellerLiveAccess()
        : null;
    final videosAccess = managesStore
        ? Center(
            child: TextButton.icon(
              onPressed: () => context.push('/store/videos'),
              icon: const Icon(Icons.video_library_outlined),
              label: const Text('Mis videos'),
            ),
          )
        : null;
    final sellerId = CatalogMockData.currentSellerId;
    final canShare = isTab && sellerId.isNotEmpty &&
        auth is AuthAuthenticated && auth.activeRole == AppRole.seller &&
        ref.watch(
          shareLinkProvider((productId: null, sellerId: sellerId, userId: null)),
        ) != null;
    final profile = canShare ? ref.watch(storeProfileProvider) : null;
    final shareStoreButton = profile == null
        ? null
        : Center(
            child: OutlinedButton.icon(
              onPressed: () => showShareStoreSheet(
                context,
                ref,
                sellerId: sellerId,
                storeName: profile.storeName,
                logoUrl: profile.logoUrl,
              ),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Compartir mi tienda'),
            ),
          );
    return Scaffold(
      drawer: isTab ? const AppDrawer() : null,
      appBar: AppBar(
        title: const Text('Mi tienda'),
        actions: [
          if (canSeeProfit)
            IconButton(
              tooltip: 'Ingresos',
              icon: const Icon(Icons.insights_outlined),
              onPressed: () => context.push('/store/earnings'),
            ),
          IconButton(
            tooltip: 'Mis ofertas',
            icon: const Icon(Icons.local_offer_outlined),
            onPressed: () => context.push('/offers'),
          ),
          IconButton(
            tooltip: 'Ver como comprador',
            icon: const Icon(Icons.visibility_outlined),
            onPressed: () => context.push('/store-profile/${CatalogMockData.currentSellerId}'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: paused ? null : () => _openForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Publicar'),
      ),
      body: products.isEmpty
          ? ListView(
              padding: const EdgeInsets.only(bottom: 120),
              children: [
                if (inventory.isLoading) const LinearProgressIndicator(),
                if (inventory.hasError)
                  TextButton(onPressed: () => ref.invalidate(_inventoryLoader), child: const Text('Reintentar carga del inventario')),
                if (paused) pausedBanner,
                if (livesAccess != null) livesAccess,
                if (videosAccess != null) videosAccess,
                if (isTab) const StoreFollowersTile(),
                if (shareStoreButton != null) shareStoreButton,
                const SellerOnboardingCard(),
                EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'Tu tienda está vacía',
                  message: paused
                      ? 'Podrás publicar productos cuando actives tu plan.'
                      : 'Publica tu primer producto. Tarda menos de 2 minutos.',
                  actionText: paused ? null : 'Publicar mi primer producto',
                  onAction: paused ? null : () => _openForm(context, ref),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 120),
              children: [
                if (paused) pausedBanner,
                if (livesAccess != null) livesAccess,
                if (videosAccess != null) videosAccess,
                if (isTab) const StoreFollowersTile(),
                if (shareStoreButton != null) shareStoreButton,
                const SellerOnboardingCard(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.margin, AppSpacing.margin, AppSpacing.sm),
                  child: Text(
                    plan.productLimit == null
                        ? '$active activos de ${products.length} publicados · $planLabel'
                        : '$active de ${plan.productLimit} activos permitidos · $planLabel',
                    style: textTheme.labelMedium?.copyWith(color: AppColors.textTertiary),
                  ),
                ),
                if (canSeeProfit && !paused && withoutCost > 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.margin, 0, AppSpacing.margin, AppSpacing.sm),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(AppRadius.md)),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, size: 18, color: AppColors.warningDark),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              withoutCost == 1
                                  ? '1 producto sin valor de compra. Cárgalo para ver tu ganancia real.'
                                  : '$withoutCost productos sin valor de compra. Cárgalo para ver tu ganancia real.',
                              style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
                  child: StoreFilters(
                    controller: _searchText,
                    products: products,
                    category: _category,
                    subcategory: _sub,
                    onQuery: (v) {
                      _debounce?.cancel();
                      _debounce = Timer(const Duration(milliseconds: 180), () => setState(() => _query = v));
                    },
                    onCategory: (category, sub) => setState(() {
                      _category = category;
                      _sub = sub;
                    }),
                  ),
                ),
                if (inventory.isLoading) const LinearProgressIndicator(),
                if (inventory.hasError)
                  TextButton(onPressed: () => ref.invalidate(_inventoryLoader), child: const Text('Reintentar carga del inventario'))
                else if (visible.isEmpty && !inventory.isLoading)
                  const Center(child: Text('No hay productos con estos filtros.')),
                Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border.symmetric(horizontal: BorderSide(color: AppColors.border)),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < visible.length; i++) ...[
                        if (i > 0) const Divider(indent: 88),
                        FadeSlideIn(
                          enabled: i < 6,
                          delay: AppMotion.stagger * i,
                          child: _InventoryRow(
                            product: visible[i],
                            profit: canSeeProfit && !paused ? productProfitOf(visible[i], commission) : null,
                            onEdit: () => _openForm(context, ref, product: visible[i]),
                            onToggle: paused && visible[i].status != ProductStatus.active ? null : () async {
                              final tier = ref.read(storePlanProvider);
                              final limit = tier.productLimit;
                              final activating = visible[i].status != ProductStatus.active;
                              if (activating && (ref.read(storePausedProvider) || _blocked(context, ref))) return;
                              if (activating && limit != null && active >= limit) {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text('Tu plan ${tier.label} permite $limit publicaciones activas.'),
                                      action: AppFeatures.paymentsEnabled ? SnackBarAction(
                                        label: 'Mejorar plan',
                                        onPressed: () => context.push('/subscriptions/plans'),
                                      ) : null,
                                    ),
                                  );
                                return;
                              }
                              HapticFeedback.selectionClick();
                              // PATCH /products/:id/status (el backend revalida KYC, banco y cupo).
                              final error = await ref.read(productsProvider.notifier).toggleStatus(visible[i].id);
                              if (error != null && context.mounted) {
                                v4Snack(context, error);
                              }
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _InventoryRow extends StatelessWidget {
  const _InventoryRow({required this.product, required this.onEdit, required this.onToggle, this.profit});
  final Product product;

  /// Ganancia por unidad al precio de lista (null para el encargado).
  final ProductProfit? profit;
  final VoidCallback onEdit;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isActive = product.status == ProductStatus.active;
    final isBanned = product.status == ProductStatus.banned;

    return JotaPressable(
      onTap: onEdit,
      semanticLabel: 'Editar ${product.title}',
      child: Container(
        color: AppColors.surface,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin, vertical: AppSpacing.md),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: AnimatedOpacity(
                duration: AppMotion.base,
                opacity: isActive ? 1 : 0.5,
                child: AppNetworkImage(url: product.coverImage, width: 60, height: 60, iconSize: 20),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Text(formatBs(product.finalPrice), style: AppTypography.price.copyWith(fontSize: 14)),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        product.isOutOfStock ? 'Sin stock' : 'Stock ${product.stockAvailable}',
                        style: textTheme.bodySmall?.copyWith(
                          color: product.isOutOfStock
                              ? AppColors.errorDark
                              : product.isLowStock
                                  ? AppColors.warningDark
                                  : AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                  if (profit case final pr?) ...[
                    const SizedBox(height: 2),
                    if (pr.unitProfit case final unitProfit?)
                      Text(
                        'Costo ${formatBs(pr.costPrice!)} · ${unitProfit < 0 ? 'Pierdes' : 'Ganas'} ${formatBs(unitProfit.abs())}'
                        '${pr.marginPercent == null ? '' : ' (${pr.marginPercent!.toStringAsFixed(pr.marginPercent! == pr.marginPercent!.truncateToDouble() ? 0 : 1)} %)'}',
                        style: textTheme.bodySmall?.copyWith(
                          color: unitProfit < 0 ? AppColors.errorDark : AppColors.successDark,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      Text(
                        'Carga el costo para ver tu ganancia · recibes ${formatBs(pr.unitNet)}',
                        style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark),
                      ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  StatusBadge.product(product.status),
                ],
              ),
            ),
            if (!isBanned)
              Switch(
                value: isActive,
                onChanged: onToggle == null ? null : (_) => onToggle!(),
              ),
          ],
        ),
      ),
    );
  }
}
