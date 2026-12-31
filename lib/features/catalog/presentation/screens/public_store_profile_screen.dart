import 'package:flutter/services.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/widgets/jota_pressable.dart';
import 'businesses_screen.dart';
import '../widgets/store_videos_tab.dart';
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
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/utils/launchers.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../core/widgets/v4/jota_map.dart';
import '../models/catalog_mock_data.dart';
import '../widgets/purchase_coordination.dart';
import '../../../../core/widgets/report_sheet.dart';
import '../../../../core/widgets/user_block_actions.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/analytics_provider.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/whatsapp_logo.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/product_card.dart';
import '../models/catalog_models.dart';
import '../../../../core/providers/reviews_provider.dart';
import '../../../reviews/presentation/widgets/reviews_list_widget.dart';

/// Perfil público de una tienda: `GET /stores/:sellerId` (con `viewCount`)
/// y `GET /stores/:sellerId/catalog`.
class PublicStoreProfileScreen extends ConsumerStatefulWidget {
  const PublicStoreProfileScreen({
    super.key,
    required this.sellerId,
    this.initialTab = 0,
  });

  final String sellerId;
  final int initialTab;

  @override
  ConsumerState<PublicStoreProfileScreen> createState() =>
      _PublicStoreProfileScreenState();
}

class _PublicStoreProfileScreenState
    extends ConsumerState<PublicStoreProfileScreen> {
  late int tab = widget.initialTab.clamp(0, 3);
  String? businessId;
  bool savingPreference = false;
  bool _openingWhatsapp = false;
  int version = 0, reviewPage = 1;
  final tabsKey = GlobalKey();
  void select(int index) {
    HapticFeedback.selectionClick();
    setState(() => tab = index);
  }

  Future<void> refresh() async {
    setState(() {
      version++;
      reviewPage = 1;
    });
    ref.invalidate(followStatusProvider(widget.sellerId));
    ref.invalidate(storeReviewPageProvider);
    await Future.wait([
      ref.refresh(publicStoreProvider(widget.sellerId).future),
      if (AppFeatures.livesEnabled) _refreshLives(),
    ]).then<void>((_) {}, onError: (Object _, StackTrace __) {});
  }

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> notify(bool following, bool enabled) async {
    if (!following) {
      message('Sigue a la tienda para recibir avisos de sus lives.');
      return;
    }
    if (savingPreference) return;
    setState(() => savingPreference = true);
    final id = widget.sellerId;
    try {
      if (AppEnv.useApi) {
        await ref
            .read(apiClientProvider)
            .patch('/stores/$id/follow', data: {'notifyLives': !enabled});
      } else {
        final current = ref.read(followStatusProvider(id)).value;
        final demo = ref.read(demoFollowProvider.notifier);
        if (current != null)
          demo.state = {...demo.state, id: current.withNotifications(!enabled)};
      }
      if (!mounted) return;
      ref.invalidate(followStatusProvider(id));
      message(
        enabled ? 'Notificaciones desactivadas' : 'Notificaciones activadas',
      );
    } catch (e) {
      if (mounted) message(apiErrorText(e));
    } finally {
      if (mounted) setState(() => savingPreference = false);
    }
  }

  bool _moderationBusy = false;

  Future<void> _moderateUser(
    String action,
    String? userId,
    bool blocked,
  ) async {
    if (_moderationBusy) return;
    if (userId == null || userId.isEmpty) {
      showMissingModerationUser(context);
      return;
    }
    setState(() => _moderationBusy = true);
    try {
      if (action == 'report') {
        await showReportSheet(
          context,
          ref,
          entityType: SupportEntityType.user,
          relatedEntityId: userId,
        );
        return;
      }
      final changed = await changeUserBlock(
        context,
        ref,
        userId: userId,
        block: !blocked,
      );
      if (changed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              blocked ? 'Usuario desbloqueado.' : 'Usuario bloqueado.',
            ),
          ),
        );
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
    final backButton = GoRouter.maybeOf(context)?.canPop() == false
        ? BackButton(onPressed: () => context.go('/home'))
        : null;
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
    final pausedMessage = error is AppException && error.isStorePausedNotFound
        ? error.message
        : null;
    if (pausedMessage == null && storeAsync.isLoading && !storeAsync.hasValue) {
      return Scaffold(appBar: AppBar(leading: backButton), body: const ListRowSkeleton());
    }
    final seller = storeAsync.value;
    if (pausedMessage != null ||
        (seller == null && !storeAsync.hasError && !storeAsync.isLoading)) {
      return Scaffold(
        appBar: AppBar(leading: backButton),
        body: EmptyState(
          icon: Icons.storefront_outlined,
          title: pausedMessage == null
              ? 'Tienda no encontrada'
              : 'Tienda no disponible',
          message:
              pausedMessage ?? 'Puede que la tienda ya no esté activa en Jast.',
          actionText: 'Volver al catálogo',
          onAction: () => context.go('/home'),
        ),
      );
    }
    if (seller == null && storeAsync.isLoading) {
      return Scaffold(appBar: AppBar(leading: backButton), body: const ListRowSkeleton());
    }
    if (seller == null) {
      return Scaffold(
        appBar: AppBar(leading: backButton),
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
    final textTheme = Theme.of(context).textTheme;
    // POST /analytics/views { type: STORE, id } (1 cada 30 min; el dueño no cuenta).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted)
        ref
            .read(viewsProvider.notifier)
            .record(ViewTarget.store, sellerId, ownerSellerId: sellerId);
    });

    final onAir = AppFeatures.livesEnabled
        ? ref.watch(storeLiveNowProvider(sellerId)).value?.firstOrNull
        : null;
    final selected = seller.businesses
        .where((b) => b.id == businessId)
        .firstOrNull;
    final update = ref.watch(followUpdatesProvider)[sellerId];
    final status = ref.watch(followStatusProvider(sellerId));
    final follow = update?.status ?? status.value;
    final following = follow?.isFollowing == true;
    final enabled = following && (follow?.notifyLives ?? true);
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    final auth = ref.watch(authProvider);
    final ownStore = auth is AuthAuthenticated && auth.isSeller &&
        sellerId == CatalogMockData.currentSellerId;
    final actions = <Widget>[
      FollowButton(sellerId: sellerId, filled: true),
      OutlinedButton(
        onPressed: () {
          select(0);
          setState(() => businessId = null);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final target = tabsKey.currentContext;
            if (target != null) Scrollable.ensureVisible(target);
          });
          message('Elige un producto y abre el chat desde su detalle.');
        },
        child: const Text('Mensajes'),
      ),
    ];
    final staffStore = auth is AuthAuthenticated && auth.isStoreManager && sellerId == Session.staffSellerId;
    final whatsapp = seller.hasWhatsapp && !ownStore && !staffStore
        ? OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              foregroundColor: AppColors.textPrimary,
              textStyle: textTheme.labelMedium,
            ),
            icon: const WhatsappLogo(size: 18),
            label: const Text('WhatsApp'),
            onPressed: _openingWhatsapp ? null : () async {
              setState(() => _openingWhatsapp = true);
              try {
                await contactStoreOnWhatsapp(context, ref, sellerId: sellerId);
              } finally {
                if (mounted) setState(() => _openingWhatsapp = false);
              }
            },
          )
        : null;
    Widget pair(Widget left, Widget right) => Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      children: [left, right],
    );
    Widget stat(String count, String title) => Column(
      children: [
        Text(count, style: textTheme.titleMedium),
        Text(title, textAlign: TextAlign.center, style: textTheme.bodySmall),
      ],
    );
    final stats = [
      stat(
        '${follow?.followersCount ?? seller.followersCount ?? 0}',
        'Seguidores',
      ),
      stat('${seller.businesses.length}', 'Negocios'),
      JotaPressable(
        onTap: savingPreference || update?.pending == true
            ? null
            : () => notify(following, enabled),
        child: Semantics(
          toggled: enabled,
          button: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Column(
              children: [
                Icon(
                  enabled
                      ? Icons.notifications_active
                      : Icons.notifications_outlined,
                  color: enabled ? AppColors.primary : AppColors.textTertiary,
                ),
                Text(
                  'Notificaciones',
                  style: textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    ];
    final count = selected == null
        ? seller.productsCount
        : selected.productsCount;
    final labels = ['Productos', 'Videos', 'Reseñas', 'Acerca de'];
    return Scaffold(
      appBar: AppBar(
        leading: backButton,
        centerTitle: true,
        title: Text(
          seller.storeName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium?.copyWith(color: AppColors.textInverse),
        ),
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.textInverse,
        iconTheme: const IconThemeData(color: AppColors.textInverse),
        // «Compartir» solo si GET /config/share dice enabled.
        actions: [
          if (ref.watch(
                shareLinkProvider((productId: null, sellerId: sellerId, userId: null)),
              ) !=
              null)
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
              icon: const Icon(Icons.more_horiz),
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
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                        child: StoreBanner(url: seller.bannerUrl),
                      ),
                      Positioned(
                        left: AppSpacing.margin,
                        bottom: 0,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.surface,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            child: StoreLiveAvatar(
                              url: seller.storeIconUrl,
                              live: onAir,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.margin),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: AppSpacing.xs,
                                    children: [
                                      Text(
                                        seller.storeName,
                                        style: textTheme.headlineSmall,
                                      ),
                                      if (seller.isOfficial)
                                        const Icon(
                                          Icons.verified,
                                          color: AppColors.primary,
                                        ),
                                    ],
                                  ),
                                  if (seller.isOfficial)
                                    Text(
                                      'Tienda oficial verificada',
                                      style: textTheme.labelMedium?.copyWith(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  if (seller.city.isNotEmpty)
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.place_outlined,
                                          size: 18,
                                        ),
                                        Expanded(
                                          child: Text(
                                            '${seller.city}, Bolivia',
                                            style: textTheme.bodySmall,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.sizeOf(context).width * .4,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  if (seller.reviewsCount > 0) Wrap(
                                    children: [
                                      const Icon(
                                        Icons.star_rounded,
                                        color: AppColors.star,
                                      ),
                                      Text(
                                        formatRating(seller.rating),
                                        style: textTheme.titleMedium,
                                      ),
                                    ],
                                  ),
                                  Text(
                                    seller.reviewsCount == 0
                                        ? 'Sin reseñas'
                                        : '${seller.reviewsCount} ${seller.reviewsCount == 1 ? 'reseña' : 'reseñas'}',
                                    style: textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (seller.about.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.sm),
                            child: Text(seller.about),
                          ),
                        const SizedBox(height: AppSpacing.lg),
                        if (large)
                          Column(
                            children: [
                              stats[0],
                              const Divider(),
                              stats[1],
                              const Divider(),
                              stats[2],
                            ],
                          )
                        else
                          IntrinsicHeight(
                            child: Row(
                              children: [
                                Expanded(child: stats[0]),
                                const VerticalDivider(),
                                Expanded(child: stats[1]),
                                const VerticalDivider(),
                                Expanded(child: stats[2]),
                              ],
                            ),
                          ),
                        const SizedBox(height: AppSpacing.md),
                        if (large)
                          ...actions
                        else
                          Row(
                            children: [
                              Expanded(child: actions.first),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(child: actions.last),
                            ],
                          ),
                        if (whatsapp != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Align(alignment: Alignment.centerLeft, child: whatsapp),
                        ],
                        if (seller.businesses.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.lg),
                          pair(
                            Text(
                              'Nuestros negocios',
                              style: textTheme.titleMedium,
                            ),
                            Text(
                              'Explora nuestras tiendas',
                              style: textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final b in <StoreBusiness?>[
                                  null,
                                  ...seller.businesses,
                                ])
                                  Semantics(
                                    selected: b?.id == selected?.id,
                                    button: true,
                                    child: JotaPressable(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(() {
                                          businessId = b?.id;
                                          tab = 0;
                                        });
                                      },
                                      child: Container(
                                        width: large ? 144 : 88,
                                        padding: const EdgeInsets.all(
                                          AppSpacing.xs,
                                        ),
                                        decoration: BoxDecoration(
                                          border: Border(
                                            bottom: BorderSide(
                                              width: 2,
                                              color: b?.id == selected?.id
                                                  ? AppColors.primary
                                                  : AppColors.surface,
                                            ),
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            if (b == null)
                                              const CircleAvatar(
                                                radius: 24,
                                                backgroundColor:
                                                    AppColors.secondary,
                                                child: Icon(
                                                  Icons.apps,
                                                  color: AppColors.textInverse,
                                                ),
                                              )
                                            else
                                              BusinessAvatar(b),
                                            const SizedBox(
                                              height: AppSpacing.xs,
                                            ),
                                            Text(
                                              b?.name ?? 'Todos',
                                              textAlign: TextAlign.center,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: textTheme.labelMedium,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (AppFeatures.livesEnabled)
                    StoreLiveSections(
                      sellerId: sellerId,
                      filterName: selected?.name ??
                          (seller.businesses.isEmpty ? '' : 'Todos los negocios'),
                      onUpcoming: () => select(3),
                    ),
                ],
              ),
            ),
            PinnedHeaderSliver(
              child: Material(
                key: tabsKey,
                color: AppColors.secondary,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: MediaQuery.sizeOf(context).width,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (int i = 0; i < labels.length; i++)
                          Semantics(
                            selected: tab == i,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    width: 3,
                                    color: tab == i
                                        ? AppColors.primaryOnDark
                                        : AppColors.secondary,
                                  ),
                                ),
                              ),
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  foregroundColor: tab == i
                                      ? AppColors.textInverse
                                      : AppColors.textInverseMuted,
                                ),
                                onPressed: () => select(i),
                                child: Text(labels[i]),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.margin),
              sliver: SliverToBoxAdapter(
                child: switch (tab) {
                  1 => StoreVideosTab(
                    sellerId: sellerId,
                    businessId: selected?.id,
                  ),
                  2 => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${formatRating(seller.rating)} · ${seller.reviewsCount} reseñas',
                        style: textTheme.titleMedium,
                      ),
                      RatingStars(rating: seller.rating, size: 18),
                      const Divider(),
                      if (AppEnv.useMock)
                        ReviewsListWidget(
                          reviews: ref.watch(sellerReviewsProvider(sellerId)),
                          showProduct: true,
                        )
                      else
                        for (int page = 1; page <= reviewPage; page++)
                          ref
                              .watch(
                                storeReviewPageProvider((
                                  id: sellerId,
                                  page: page,
                                )),
                              )
                              .when(
                                loading: () => const ListRowSkeleton(),
                                error: (e, _) => ErrorState.fromError(
                                  e,
                                  onRetry: () => ref.invalidate(
                                    storeReviewPageProvider((
                                      id: sellerId,
                                      page: page,
                                    )),
                                  ),
                                ),
                                data: (data) => Column(
                                  children: [
                                    ReviewsListWidget(
                                      reviews: data.items,
                                      showProduct: true,
                                    ),
                                    if (page == reviewPage && data.more)
                                      OutlinedButton(
                                        onPressed: () =>
                                            setState(() => reviewPage++),
                                        child: const Text('Ver más reseñas'),
                                      ),
                                  ],
                                ),
                              ),
                    ],
                  ),
                  3 => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.sm,
                    children: [
                      Text('Sobre la tienda', style: textTheme.titleMedium),
                      if (seller.about.isNotEmpty) Text(seller.about),
                      if (seller.city.isNotEmpty)
                        Text('${seller.city}, Bolivia'),
                      if (seller.categories.isNotEmpty)
                        Text(
                          'Rubros · ${seller.categories.map((c) => c.name).join(', ')}',
                        ),
                      if (seller.createdAt != null)
                        Text('En Jast desde ${formatDate(seller.createdAt!)}'),
                      if (AppFeatures.livesEnabled)
                        StoreLiveSections(sellerId: sellerId),
                      if (seller.publicPoint case final point?) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          child: SizedBox(
                            height: AppSpacing.storeMapPreviewHeight,
                            child: IgnorePointer(
                              child: JotaMap(
                                key: ValueKey(point),
                                center: point,
                                marks: [MapMark(point)],
                                interactive: false,
                              ),
                            ),
                          ),
                        ),
                        if (seller.publicAddress case final address? when address.trim().isNotEmpty)
                          Text(address),
                        SecondaryButton(
                          text: 'Cómo llegar',
                          icon: Icons.directions_outlined,
                          onPressed: () => openDirections(context, point.lat, point.lng),
                        ),
                      ] else if (ownStore) ...[
                        const Text('Agrega tu ubicación para que te encuentren'),
                        SecondaryButton(
                          text: 'Configurar ubicación',
                          onPressed: () => context.push('/store/profile'),
                        ),
                      ],
                    ],
                  ),
                  _ => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      pair(
                        Text(
                          'Todos los productos',
                          style: textTheme.titleMedium,
                        ),
                        Text(
                          '${count ?? products.length} productos',
                          style: textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _CatalogByDay(
                        key: ValueKey((selected?.id, version)),
                        products: products,
                        sellerId: sellerId,
                        businessId: selected?.id,
                      ),
                    ],
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Catálogo de la tienda, lo más reciente primero
/// (`GET /stores/:sellerId/catalog?groupBy=day&cursor=`).
/// Con la API se piden más páginas con «Ver más productos».
class _CatalogByDay extends ConsumerStatefulWidget {
  const _CatalogByDay({
    super.key,
    this.businessId,
    required this.products,
    required this.sellerId,
  });
  final String? businessId;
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

  @override
  void initState() {
    super.initState();
    if (widget.businessId != null) _search();
  }

  bool get _filtered =>
      widget.businessId != null ||
      _query.isNotEmpty ||
      _category != null ||
      _sub != null;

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
      final result = await ref
          .read(catalogRepositoryProvider)
          .search(
            sellerId: widget.sellerId,
            businessId: widget.businessId,
            q: _query.isEmpty ? null : _query,
            categoryId: _category,
            subcategoryId: _sub,
            page: _page + 1,
            limit: 30,
            cursor: _cursor,
          )
          .timeout(kCatalogTimeout);
      if (!mounted || version != _version) return;
      ref.read(productsProvider.notifier).upsertAll(result.items);
      setState(() {
        _page++;
        _ids.addAll(result.items.map((p) => p.id));
        final cursor = result.nextCursor;
        _cursor = cursor != null && cursor.startsWith('m:') ? cursor : null;
        _more =
            result.items.isNotEmpty &&
            (_cursor != null || _page * 30 < result.total);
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

  @override
  Widget build(BuildContext context) {
    final sellerId = widget.sellerId;
    final products = !_filtered
        ? widget.products
        : widget.products.where((p) {
            if (AppEnv.useApi) return _ids.contains(p.id);
            return (widget.businessId == null ||
                    p.businessId == widget.businessId) &&
                matchesStoreProduct(p, _query, _category, _sub);
          }).toList();
    final pager = ref.watch(storeCatalogPagerProvider(sellerId));
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    final sorted = [...products]
      ..sort(
        (a, b) => (b.publishedAt ?? epoch).compareTo(a.publishedAt ?? epoch),
      );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
        if (_loading) const ListRowSkeleton(),
        if (_failed)
          TextButton(
            onPressed: _load,
            child: const Text('No se pudo buscar. Reintentar'),
          )
        else if (!_loading && sorted.isEmpty)
          Text(
            _filtered
                ? 'No hay productos con estos filtros.'
                : 'Sin productos activos',
          ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: productGridDelegate(context),
          itemCount: sorted.length,
          itemBuilder: (context, index) {
            final p = sorted[index];
            return ProductCard(
              product: p,
              heroPrefix: 'store',
              onTap: () => context.push('/product/${p.id}', extra: 'store'),
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_filtered && _more && !_loading && !_failed)
          OutlinedButton(
            onPressed: _load,
            child: const Text('Ver más productos'),
          ),
        if (!_filtered && pager.hasMore)
          Center(
            child: pager.loading
                ? const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: CircularProgressIndicator(),
                  )
                : OutlinedButton(
                    onPressed: () => ref
                        .read(storeCatalogPagerProvider(sellerId).notifier)
                        .loadMore(),
                    child: const Text('Ver más productos'),
                  ),
          ),
      ],
    );
  }
}
