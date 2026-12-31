import '../../../../core/config/app_features.dart';
import '../../../lives/presentation/widgets/live_discovery_widgets.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../lives/presentation/seller/seller_live_access.dart';
import '../../../../core/auth/require_login.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/featured_provider.dart';
import '../../../../core/providers/store_discovery_provider.dart';
import '../../../../core/providers/home_location_provider.dart';
import '../widgets/home_city_button.dart';
import '../../../../core/providers/notifications_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/bump_on_increase.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/product_card.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../offers_ranking/presentation/widgets/featured_stores_widget.dart';
import '../widgets/category_icon.dart';
import '../widgets/home_featured_widget.dart';
import '../widgets/home_store_wall.dart';
import '../models/catalog_models.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/sell_on_jast.dart';
import '../home_catalog_refresh.dart';
import '../widgets/home_banner_view.dart';

/// Home del comprador. Diales 4/4/6 (descubrimiento).
class HomeCatalogScreen extends ConsumerStatefulWidget {
  const HomeCatalogScreen({super.key});

  @override
  ConsumerState<HomeCatalogScreen> createState() => _HomeCatalogScreenState();
}

class _HomeCatalogScreenState extends ConsumerState<HomeCatalogScreen> {
  final _searchController = TextEditingController();
  final _refreshKey = GlobalKey<RefreshIndicatorState>();
  Timer? _debounce;
  Timer? _viewsRefresh;
  bool _drawerOpen = false;

  /// Índices que ya hicieron su entrada: los reciclados por scroll no re-animan.
  final _alreadyAnimated = <int>{};

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(searchQueryProvider);
    final memory = ref.read(homeScrollProvider);
    _scroll = ScrollController(initialScrollOffset: memory.offset, keepScrollOffset: false)
      ..addListener(() => memory.offset = _scroll.offset);
    if (AppEnv.useApi) {
      _viewsRefresh = Timer.periodic(const Duration(minutes: 5), (_) {
        if (!mounted || !_scroll.hasClients || _scroll.offset > 0 ||
            ModalRoute.isCurrentOf(context) != true ||
            WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
        ref.invalidate(homeFeaturedProductsProvider);
        ref.invalidate(homeOffersProvider);
        if (ref.read(catalogSortProvider) == CatalogSort.popular &&
            ref.read(catalogPagerProvider).page == 1 &&
            !ref.read(catalogFeedProvider).isLoading) {
          ref.invalidate(catalogFeedProvider);
        }
      });
    }
  }

  late final ScrollController _scroll;
  Future<void> _refresh() async {
    try {
      _alreadyAnimated.clear();
      // Si las categorías no llegaron al abrir la app, se piden de nuevo.
      ref.read(categoriesProvider.notifier).reloadIfEmpty();
      refreshHomeCatalog(ref);
      ref.invalidate(homeStoreWallProvider);
      await Future.wait<void>([
        ref.read(catalogFeedProvider.future),
        if (AppEnv.useApi) ref.read(homeFeaturedProductsProvider.future),
        ref.read(homeOffersProvider.future),
      ]);
    } catch (_) {
      // El proveedor muestra el error con reintento.
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _viewsRefresh?.cancel();
    _scroll.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      ref.read(searchQueryProvider.notifier).state = value;
    });
  }

  void _clearFilters() {
    _debounce?.cancel();
    _searchController.clear();
    ref.read(searchQueryProvider.notifier).state = '';
    ref.read(selectedCategoryProvider.notifier).state = 'Todos';
    ref.read(catalogAudienceProvider.notifier).state = null;
  }

  void _openProduct(Product product) {
    FocusScope.of(context).unfocus();
    context.push('/product/${product.id}', extra: 'catalog');
  }

  List<Widget> _productSlivers(List<Product> products, HomeLocation location, String? emptyLocal) {
    if (location.national) return [_grid(products, offset: 0)];
    final phases = location.catalogPhases;
    final groups = [for (final _ in phases) <Product>[]];
    for (final product in products) {
      final group = phases.indexWhere((phase) => phase.matches(product));
      groups[group].add(product);
    }

    Widget header(String title) => SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.md, AppSpacing.margin, AppSpacing.sm),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
    );

    final slivers = <Widget>[
      if (groups.first.isEmpty && emptyLocal != null) header(emptyLocal),
    ];
    var offset = 0;
    for (var i = 0; i < phases.length; i++) {
      final group = groups[i];
      if (group.isEmpty) continue;
      slivers.addAll([header(phases[i].title), _grid(group, offset: offset)]);
      offset += group.length;
    }
    return slivers;
  }

  Widget _grid(List<Product> products, {required int offset}) {
    final popular = ref.watch(catalogSortProvider) == CatalogSort.popular;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      sliver: SliverGrid(
        gridDelegate: productGridDelegate(context),
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final index = offset + i;
            final product = products[i];
            return FadeSlideIn(
              key: ValueKey(product.id),
              enabled: index < 8 && _alreadyAnimated.add(index),
              delay: AppMotion.stagger * (index < 8 ? index : 0),
              child: ProductCard(product: product, showViews: popular, onTap: () => _openProduct(product)),
            );
          },
          childCount: products.length,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeReselectProvider, (_, _) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
      unawaited(_refreshKey.currentState?.show() ?? _refresh());
    });
    ref.listen(homeLocationProvider, (previous, next) {
      if (next.source != HomeLocationSource.manual || previous?.searchKey == next.searchKey) return;
      ref.read(homeScrollProvider).offset = 0;
      _alreadyAnimated.clear();
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
    final catalog = ref.watch(filteredCatalogProvider);
    final auth = ref.watch(authProvider);
    final sellerMode = auth is AuthAuthenticated && auth.activeRole == AppRole.seller;
    final query = ref.watch(searchQueryProvider).trim();
    final hasSearch = ref.watch(selectedCategoryProvider) != 'Todos' || query.isNotEmpty;
    final isBrowsing = !hasSearch && ref.watch(catalogAudienceProvider) == null;
    final location = ref.watch(homeLocationProvider);
    final pager = ref.watch(catalogPagerProvider);
    final emptyLocal = !location.national && (AppEnv.useMock || pager.firstPhaseEmpty)
        ? (hasSearch ? 'No hay resultados en ${location.city}' : 'Todavía no hay productos en ${location.city}')
        : null;

    // Atrás de Android con una búsqueda o categoría activa: vuelve a la
    // portada en vez de cerrar la app.
    return PopScope(
      canPop: isBrowsing || _drawerOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || isBrowsing || _drawerOpen) return;
        FocusScope.of(context).unfocus();
        _clearFilters();
      },
      child: Scaffold(
      drawer: const AppDrawer(),
      onDrawerChanged: (isOpen) => setState(() => _drawerOpen = isOpen),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: AppSpacing.margin,
        title: _SearchBar(controller: _searchController, onChanged: _onSearchChanged),
        actions: const [
          _NotificationsAction(),
          SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: RefreshIndicator(
        key: _refreshKey,
        color: AppColors.primary,
        onRefresh: _refresh,
        child: NotificationListener<ScrollNotification>(
          // Scroll infinito: pide la siguiente página cerca del final.
          onNotification: (n) {
            if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 600) {
              ref.read(catalogPagerProvider.notifier).loadMore();
            }
            return false;
          },
          child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: _CategoryFilters()),
            if (isBrowsing)
              const SliverToBoxAdapter(child: HomeBannerView()),
            if (isBrowsing)
              const SliverToBoxAdapter(child: HomeOffers()),
            if (isBrowsing && catalog.hasValue)
              const SliverToBoxAdapter(child: HomeFeaturedProducts()),
            if (isBrowsing)
              const SliverToBoxAdapter(child: HomeStoreWall()),
            if (canShowSellerInvitation(auth))
              const SliverToBoxAdapter(child: SellOnJastBanner()),
            if (AppFeatures.livesEnabled && isBrowsing)
              const SliverToBoxAdapter(child: RecommendedLiveCarousel(title: 'Lives para ti')),
            if (AppFeatures.livesEnabled && query.isNotEmpty)
              SliverToBoxAdapter(child: RecommendedLiveCarousel(
                title: 'En vivo sobre "$query"', term: query,
              )),
            if (AppFeatures.livesEnabled && sellerMode) const SliverToBoxAdapter(child: SellerLiveAccess()),
            if (isBrowsing && catalog.hasValue)
              const SliverToBoxAdapter(child: FeaturedStoresWidget()),
            if (query.isNotEmpty)
              SliverToBoxAdapter(child: FeaturedStoresWidget(
                query: query,
                resultSellerIds: {
                  if (catalog.hasValue && !catalog.isLoading)
                    for (final product in catalog.value ?? const <Product>[]) product.sellerId,
                },
              )),
            if (catalog.hasValue) const SliverToBoxAdapter(child: CatalogSortBar()),
            ...catalog.when<List<Widget>>(
              loading: () => const [
                SliverToBoxAdapter(child: ProductGridSkeleton()),
              ],
              error: (error, _) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorState.fromError(
                    error,
                    onRetry: () {
                      ref.read(categoriesProvider.notifier).reloadIfEmpty();
                      ref.invalidate(catalogFeedProvider);
                    },
                  ),
                ),
              ],
              data: (products) => products.isEmpty
                  ? [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyState(
                          icon: Icons.search_off_rounded,
                          title: emptyLocal ?? 'Sin resultados',
                          message: 'No encontramos productos con esos filtros. Prueba con otra palabra o categoría.',
                          actionText: 'Ver todo el catálogo',
                          onAction: _clearFilters,
                        ),
                      ),
                    ]
                  : _productSlivers(products, location, emptyLocal),
            ),
            if (catalog.hasValue && !catalog.isLoading && pager.loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
                ),
              ),
            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.bottomNavClearance),
            ),
          ],
        ),
        ),
      ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          hintText: 'Buscar en Jast',
          filled: true,
          fillColor: AppColors.surfaceContainerLow,
          prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textTertiary),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Borrar búsqueda',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                  ),
          ),
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.full),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.full),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.full),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _CategoryFilters extends ConsumerWidget {
  const _CategoryFilters();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audience = ref.watch(catalogAudienceProvider);
    final tree = ref.watch(categoriesProvider);
    final selected = ref.watch(selectedCategoryProvider);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.margin),
            child: HomeCityButton(),
          ),
          if (ref.watch(catalogAudienceSupportedProvider))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
              child: PopupMenuButton<String>(
                onSelected: (v) => ref.read(catalogAudienceProvider.notifier).state = v.isEmpty ? null : v,
                itemBuilder: (_) => [
                  const PopupMenuItem(value: '', child: Text('Todos los públicos')),
                  for (final e in audienceLabels.entries)
                    PopupMenuItem(value: e.key, child: Text(e.value)),
                ],
                child: Chip(
                  avatar: const Icon(Icons.people_outline),
                  label: Text(audienceLabels[audience] ?? 'Público'),
                  deleteIcon: const Icon(Icons.close),
                  onDeleted: audience == null ? null : () => ref.read(catalogAudienceProvider.notifier).state = null,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none, // no recorta la sombra
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CategoryFilter(name: 'Todos', selected: selected == 'Todos'),
                for (final category in tree) ...[
                  const SizedBox(width: AppSpacing.xs),
                  _CategoryFilter(
                    key: ValueKey(category.id),
                    name: category.name,
                    imageUrl: category.imageUrl,
                    selected: selected == category.name,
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

class _CategoryFilter extends ConsumerWidget {
  const _CategoryFilter({super.key, required this.name, this.imageUrl, required this.selected});

  final String name;
  final String? imageUrl;
  final bool selected;

  /// Crece con el tamaño de letra del teléfono.
  static double _widthOf(BuildContext context) =>
      84 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);

  /// Achica la letra solo si la palabra más larga no entra ("Electrodomésticos"),
  /// para no partirla a la mitad.
  TextStyle _fit(BuildContext context, TextStyle style) {
    final width = _widthOf(context);
    final painter = TextPainter(textDirection: TextDirection.ltr, textScaler: MediaQuery.textScalerOf(context));
    var widest = 0.0;
    for (final word in name.split(' ')) {
      painter
        ..text = TextSpan(text: word, style: style)
        ..layout();
      if (painter.width > widest) widest = painter.width;
    }
    painter.dispose();
    if (widest <= width) return style;
    return style.copyWith(fontSize: style.fontSize! * (width - 1) / widest, letterSpacing: 0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = Theme.of(context).textTheme.labelMedium!.copyWith(
      color: selected ? AppColors.primary : AppColors.textSecondary,
      fontWeight: selected ? FontWeight.w700 : null,
    );
    void select() {
      if (selected) return;
      HapticFeedback.selectionClick();
      ref.read(selectedCategoryProvider.notifier).state = name;
    }

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: name,
      onTap: select,
      excludeSemantics: true,
      child: JotaPressable(
        onTap: select,
        child: SizedBox(
          width: _widthOf(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CategoryIcon(name: name, imageUrl: imageUrl, selected: selected),
              const SizedBox(height: AppSpacing.xs),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: _fit(context, label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationsAction extends ConsumerWidget {
  const _NotificationsAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logged = ref.watch(authProvider) is AuthAuthenticated;
    final unread = logged ? ref.watch(unreadNotificationsProvider) : 0;
    return IconButton(
      tooltip: 'Notificaciones',
      onPressed: () async {
        if (await requireLogin(context, ref, reason: 'Inicia sesión para ver los avisos de tus compras y ventas.') && context.mounted) {
          context.push('/notifications');
        }
      },
      icon: BumpOnIncrease(
        value: unread,
        child: Badge(
          isLabelVisible: unread > 0,
          label: Text(unread > 9 ? '9+' : '$unread'),
          child: const Icon(Icons.notifications_outlined, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
