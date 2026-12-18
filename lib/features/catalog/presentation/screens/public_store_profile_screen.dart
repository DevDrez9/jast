import '../../../../core/config/app_env.dart';
import '../../data/catalog_repository.dart';
import '../../../../core/config/app_features.dart';
import 'dart:async';

import '../../../lives/application/live_discovery.dart';
import '../../../lives/presentation/widgets/follow_button.dart';
import '../../../lives/presentation/widgets/live_discovery_widgets.dart';
import '../widgets/store_banner.dart';
import '../widgets/store_filters.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/share_provider.dart';
import '../../../../core/widgets/share_store_sheet.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/require_login.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/widgets/report_sheet.dart';
import '../../../../core/widgets/user_block_actions.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/analytics_provider.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/product_card.dart';
import '../models/catalog_mock_data.dart';
import '../models/catalog_models.dart';
import '../../../chat/open_chat.dart';
import '../../../../core/providers/reviews_provider.dart';
import '../../../reviews/presentation/widgets/reviews_list_widget.dart';

/// Perfil público de una tienda: `GET /stores/:sellerId` (con `viewCount`)
/// y `GET /stores/:sellerId/catalog`.
class PublicStoreProfileScreen extends ConsumerStatefulWidget {
  const PublicStoreProfileScreen({super.key, required this.sellerId, this.initialTab = 0});

  final String sellerId;
  final int initialTab;

  @override
  ConsumerState<PublicStoreProfileScreen> createState() => _PublicStoreProfileScreenState();
}

class _PublicStoreProfileScreenState extends ConsumerState<PublicStoreProfileScreen> {
  bool _moderationBusy = false;

  Future<void> _moderateUser(String action, String? userId, bool blocked) async {
    if (_moderationBusy) return;
    if (userId == null || userId.isEmpty) {
      showMissingModerationUser(context);
      return;
    }
    setState(() => _moderationBusy = true);
    try {
      if (action == 'report') {
        await showReportSheet(context, ref,
            entityType: SupportEntityType.user, relatedEntityId: userId);
        return;
      }
      final changed = await changeUserBlock(context, ref,
          userId: userId, block: !blocked);
      if (changed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(blocked ? 'Usuario desbloqueado.' : 'Usuario bloqueado.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _moderationBusy = false);
    }
  }
  bool _covered = false;

  Future<void> _refreshLives() async {
    final id = widget.sellerId;
    // Los providers muestran sus propios errores y permiten reintentar.
    await Future.wait([
      ref.refresh(storeLiveNowProvider(id).future),
      ref.refresh(storeUpcomingLivesProvider(id).future),
      ref.refresh(storeLiveSchedulesProvider(id).future),
    ]).then<void>((_) {}, onError: (Object _, StackTrace __) {});
  }

  @override
  Widget build(BuildContext context) {
    final sellerId = widget.sellerId;
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (!current) _covered = true;
    if (current && _covered) {
      _covered = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (AppFeatures.livesEnabled && mounted) unawaited(_refreshLives());
      });
    }
    // GET /stores/:sellerId + GET /products?sellerId= (en mock, local).
    final storeAsync = ref.watch(publicStoreProvider(sellerId));
    final error = storeAsync.error;
    final pausedMessage = error is AppException && error.isStorePausedNotFound ? error.message : null;
    if (pausedMessage == null && storeAsync.isLoading && CatalogMockData.sellerOf(sellerId) == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    final seller = storeAsync.value ?? CatalogMockData.sellerOf(sellerId);
    if (pausedMessage != null || (seller == null && !storeAsync.hasError && !storeAsync.isLoading)) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.storefront_outlined,
          title: pausedMessage == null ? 'Tienda no encontrada' : 'Tienda no disponible',
          message: pausedMessage ?? 'Puede que la tienda ya no esté activa en Jast.',
          actionText: 'Volver al catálogo',
          onAction: () => context.go('/home'),
        ),
      );
    }
    if (seller == null && storeAsync.isLoading) {
      return Scaffold(appBar: AppBar(), body: const ListRowSkeleton());
    }
    if (seller == null) {
      return Scaffold(
        appBar: AppBar(),
        body: ErrorState.fromError(
          storeAsync.error!,
          onRetry: () => ref.invalidate(publicStoreProvider(sellerId)),
        ),
      );
    }
    final userId = seller.userId;
    final blocks = userId != null ? ref.watch(blockedUsersProvider) : null;
    final blocked = blocks?.value?.any((user) => user.id == userId) ?? false;
    final products = ref.watch(storeProductsProvider(sellerId));
    final reviews = ref.watch(sellerReviewsProvider(sellerId));
    final storeViews = ref.watch(viewsProvider)['store:$sellerId'] ?? 0;
    final textTheme = Theme.of(context).textTheme;
    // POST /analytics/views { type: STORE, id } (1 cada 30 min; el dueño no cuenta).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) ref.read(viewsProvider.notifier).record(ViewTarget.store, sellerId, ownerSellerId: sellerId);
    });

    final onAir = AppFeatures.livesEnabled ? ref.watch(storeLiveNowProvider(sellerId)).value?.firstOrNull : null;

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      child: Scaffold(
        body: RefreshIndicator(
          notificationPredicate: (notification) =>
              notification.metrics.axis == Axis.vertical && notification.depth <= 2,
          onRefresh: _refreshLives,
          child: NestedScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            headerSliverBuilder: (context, _) => [
              SliverAppBar(
                pinned: true,
                // Barra (56) + pestañas (48) + datos de la tienda, que crecen
                // con el tamaño de letra del teléfono (antes se encimaban con
                // las pestañas).
                expandedHeight: kToolbarHeight + kTextTabBarHeight +
                    MediaQuery.sizeOf(context).width / 3 +
                    176 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6),
                backgroundColor: AppColors.secondary,
                foregroundColor: AppColors.textInverse,
                iconTheme: const IconThemeData(color: AppColors.textInverse),
                // «Compartir» solo si GET /config/share dice enabled.
                actions: [
                  if (ref.watch(shareLinkProvider((productId: null, sellerId: sellerId))) != null)
                    IconButton(
                      tooltip: 'Compartir tienda',
                      icon: const Icon(Icons.share_outlined),
                      onPressed: () => showShareStoreSheet(
                        context,
                        ref,
                        sellerId: sellerId,
                        storeName: seller.storeName,
                        logoUrl: seller.storeIconUrl,
                      ),
                    ),
                  if (userId == null || userId != Session.userId)
                    PopupMenuButton<String>(
                      tooltip: 'Más opciones',
                      enabled: !_moderationBusy,
                      onSelected: (action) => _moderateUser(action, userId, blocked),
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'report', child: Text('Reportar')),
                        PopupMenuItem(
                          value: 'block',
                          child: Text(blocked ? 'Desbloquear' : 'Bloquear'),
                        ),
                      ],
                    ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    color: AppColors.secondary,
                    padding: EdgeInsets.fromLTRB(
                      0,
                      MediaQuery.paddingOf(context).top + kToolbarHeight,
                      0,
                      kTextTabBarHeight,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            StoreBanner(url: seller.bannerUrl),
                            Positioned(
                              left: AppSpacing.margin,
                              bottom: AppSpacing.sm,
                              child: StoreLiveAvatar(
                                url: seller.storeIconUrl,
                                live: onAir,
                              ),
                            ),
                          ],
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
                            child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                seller.storeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.headlineSmall?.copyWith(color: AppColors.textInverse),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                children: [
                                  if (seller.isOfficial) ...[
                                    const Icon(Icons.verified, color: AppColors.primaryOnDark, size: 16),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      'Tienda oficial',
                                      style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                  ],
                                  const Icon(Icons.place_outlined, color: AppColors.textInverseMuted, size: 14),
                                  const SizedBox(width: 2),
                                  Flexible(
                                    child: Text(
                                      seller.city,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: [
                                  _Stat(value: formatRating(seller.rating), label: '${seller.reviewsCount} reseñas', icon: Icons.star_rounded),
                                  const SizedBox(width: AppSpacing.lg),
                                  _Stat(value: '${products.length}', label: 'productos'),
                                  const SizedBox(width: AppSpacing.lg),
                                  _Stat(value: '${seller.viewCount + storeViews}', label: 'visitas'),
                                ],
                              ),
                            ],
                          ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
                          child: FollowButton(sellerId: sellerId, followersCount: seller.followersCount, onDark: true),
                        ),
                      ],
                    ),
                  ),
                ),
                bottom: const TabBar(
                  labelColor: AppColors.textInverse,
                  unselectedLabelColor: AppColors.textInverseMuted,
                  indicatorColor: AppColors.primaryOnDark,
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(text: 'Productos'),
                    Tab(text: 'Reseñas'),
                    Tab(text: 'Acerca de'),
                  ],
                ),
              ),
              if (seller.categories.isNotEmpty)
                SliverToBoxAdapter(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
                  child: Wrap(spacing: AppSpacing.sm, children: [
                    for (final c in seller.categories) Chip(label: Text(c.name)),
                  ]),
                )),
              if (AppFeatures.livesEnabled)
              SliverToBoxAdapter(child: StoreLiveSections(sellerId: sellerId)),
            ],
            body: TabBarView(
              children: [
                products.isEmpty
                    ? const EmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: 'Sin productos activos',
                        message: 'Esta tienda todavía no publicó productos.',
                      )
                    : _CatalogByDay(products: products, sellerId: sellerId),
                ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.margin),
                  children: [
                    if (reviews.isNotEmpty) ...[
                      Row(
                        children: [
                          Text(
                            formatRating(reviews.fold<int>(0, (s, r) => s + r.rating) / reviews.length),
                            style: textTheme.displayMedium,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RatingStars(
                                rating: reviews.fold<int>(0, (s, r) => s + r.rating) / reviews.length,
                                size: 18,
                              ),
                              Text(
                                '${reviews.length} ${reviews.length == 1 ? 'reseña' : 'reseñas'} de compradores',
                                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Divider(),
                    ],
                    ReviewsListWidget(reviews: reviews, showProduct: true),
                  ],
                ),
                ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.margin),
                  children: [
                    // El backend no guarda descripción de la tienda (solo en mock antiguo).
                    if (seller.about.trim().isNotEmpty) ...[
                      Text('Sobre la tienda', style: textTheme.headlineSmall),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        seller.about,
                        style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary, height: 1.5),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    Text('Dirección', style: textTheme.headlineSmall),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on_outlined, color: AppColors.textTertiary, size: 20),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            [seller.address, seller.city].where((e) => e.trim().isNotEmpty).join(', '),
                            style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    OutlinedButton.icon(
                      // El chat se abre sobre un producto (`POST /chat/sessions { productId }`).
                      onPressed: () async {
                        if (!await requireLogin(context, ref, reason: 'Inicia sesión para escribirle a la tienda.') || !context.mounted) return;
                        openChat(
                          context,
                          ref,
                          counterpartId: sellerId,
                          counterpartName: seller.storeName,
                          productId: products.isEmpty ? null : products.first.id,
                          productTitle: products.isEmpty ? '' : products.first.title,
                        );
                      },
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: const Text('Escribir a la tienda'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Catálogo agrupado por fecha de publicación
/// (`GET /stores/:sellerId/catalog?groupBy=day&cursor=`).
/// Con la API se piden más páginas con «Ver más productos».
class _CatalogByDay extends ConsumerStatefulWidget {
  const _CatalogByDay({required this.products, required this.sellerId});
  final List<Product> products;
  final String sellerId;

  @override
  ConsumerState<_CatalogByDay> createState() => _CatalogByDayState();
}

class _CatalogByDayState extends ConsumerState<_CatalogByDay> {
  final _searchText = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String? _category, _sub;
  int _version = 0, _page = 0;
  bool _loading = false, _more = false, _failed = false;
  final _ids = <String>{};
  String? _cursor;

  bool get _filtered => _query.isNotEmpty || _category != null || _sub != null;

  @override
  void dispose() {
    _searchText.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _search({bool delay = false}) {
    _debounce?.cancel();
    _version++;
    setState(() {
      _ids.clear();
      _page = 0;
      _cursor = null;
      _failed = _more = false;
      _loading = _filtered && AppEnv.useApi;
    });
    if (!_loading) return;
    if (delay) {
      _debounce = Timer(const Duration(milliseconds: 300), _load);
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final version = _version;
    setState(() {
      _failed = false;
      _loading = true;
    });
    try {
      final result = await ref.read(catalogRepositoryProvider).search(
        sellerId: widget.sellerId,
        q: _query.isEmpty ? null : _query,
        categoryId: _category,
        subcategoryId: _sub,
        page: _page + 1,
        limit: 30,
        cursor: _cursor,
      ).timeout(kCatalogTimeout);
      if (!mounted || version != _version) return;
      ref.read(productsProvider.notifier).upsertAll(result.items);
      setState(() {
        _page++;
        _ids.addAll(result.items.map((p) => p.id));
        final cursor = result.nextCursor;
        _cursor = cursor != null && cursor.startsWith('m:') ? cursor : null;
        _more = result.items.isNotEmpty && (_cursor != null || _page * 30 < result.total);
        _loading = false;
      });
    } catch (_) {
      if (!mounted || version != _version) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  String _dayLabel(DateTime d) {
    final today = DateTime.now();
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(d.year, d.month, d.day);
    final diff = a.difference(b).inDays;
    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    return formatDate(d);
  }

  @override
  Widget build(BuildContext context) {
    final sellerId = widget.sellerId;
    final products = !_filtered ? widget.products : widget.products.where((p) {
      if (AppEnv.useApi && !(_loading && _page == 0)) return _ids.contains(p.id);
      return matchesStoreProduct(p, _query, _category, _sub);
    }).toList();
    final pager = ref.watch(storeCatalogPagerProvider(sellerId));
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    final sorted = [...products]..sort((a, b) => (b.publishedAt ?? epoch).compareTo(a.publishedAt ?? epoch));
    final groups = <String, List<Product>>{};
    for (final p in sorted) {
      groups.putIfAbsent(p.publishedAt == null ? 'Antes' : _dayLabel(p.publishedAt!), () => []).add(p);
    }
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.margin),
      children: [
        StoreFilters(
          controller: _searchText,
          products: widget.products,
          category: _category,
          subcategory: _sub,
          onQuery: (v) {
            _query = v.trim();
            _search(delay: true);
          },
          onCategory: (category, sub) {
            _category = category;
            _sub = sub;
            _search();
          },
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_failed)
          TextButton(onPressed: _load, child: const Text('No se pudo buscar. Reintentar'))
        else if (!_loading && groups.isEmpty)
          const Text('No hay productos con estos filtros.'),
        for (final entry in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              '${groups.length > 1 ? 'Publicación: ${entry.key} · ' : ''}'
              '${entry.value.length} ${entry.value.length == 1 ? 'producto' : 'productos'}',
              style: textTheme.labelMedium?.copyWith(color: AppColors.textTertiary),
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: productGridDelegate(context),
            itemCount: entry.value.length,
            itemBuilder: (context, index) {
              final p = entry.value[index];
              return ProductCard(
                product: p,
                heroPrefix: 'store',
                onTap: () => context.push('/product/${p.id}', extra: 'store'),
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (_filtered && _more && !_loading && !_failed)
          OutlinedButton(onPressed: _load, child: const Text('Ver más productos')),
        if (!_filtered && pager.hasMore)
          Center(
            child: pager.loading
                ? const Padding(padding: EdgeInsets.all(AppSpacing.md), child: CircularProgressIndicator())
                : OutlinedButton(
                    onPressed: () => ref.read(storeCatalogPagerProvider(sellerId).notifier).loadMore(),
                    child: const Text('Ver más productos'),
                  ),
          ),
      ],
    );
  }
}


class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.icon});
  final String value;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: AppColors.star),
              const SizedBox(width: 2),
            ],
            Text(value, style: textTheme.labelLarge?.copyWith(color: AppColors.textInverse)),
          ],
        ),
        Text(label, style: textTheme.bodySmall?.copyWith(color: AppColors.textInverseMuted, fontSize: 11)),
      ],
    );
  }
}
