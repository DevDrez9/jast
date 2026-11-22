import '../../../lives/presentation/widgets/follow_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/require_login.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/providers/cart_provider.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/analytics_provider.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/favorites_provider.dart';
import '../../../../core/providers/moderation_provider.dart';
import '../../../../core/providers/share_provider.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/bump_on_increase.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/favorite_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/product_card.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../models/catalog_mock_data.dart';
import '../models/catalog_models.dart';
import '../widgets/measurements_editor.dart';
import '../../../chat/open_chat.dart';
import '../../../cart_checkout/presentation/screens/checkout_screen.dart';
import '../../../../core/providers/reviews_provider.dart';
import '../../../reviews/presentation/widgets/reviews_list_widget.dart';
import '../../../cart_checkout/data/checkout_quote_repository.dart';
import '../../../../core/models/delivery_profit_requests.dart';

/// Detalle de producto. Un CTA primario ("Comprar ahora"); agregar al carrito
/// es secundario tonal; contactar es un ícono.
class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.heroPrefix = 'catalog',
  });

  final String productId;
  final String heroPrefix;

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _imageIndex = 0;
  /// Talla elegida. v3: obligatoria si el producto tiene tallas (no se
  /// preselecciona para que el comprador la elija a conciencia).
  String? _size;

  @override
  void initState() {
    super.initState();
    // POST /analytics/views { type: PRODUCT, id } al abrir (sin bloquear).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = ref.read(productByIdProvider(widget.productId));
      if (p != null) ref.read(viewsProvider.notifier).record(ViewTarget.product, p.id, ownerSellerId: p.sellerId);
    });
  }

  /// El backend no deja comprar ni agregar al carrito un producto propio.
  bool _isOwnProduct(Product product) {
    final auth = ref.read(authProvider);
    final own = auth is AuthAuthenticated && auth.isSeller && product.sellerId == CatalogMockData.currentSellerId;
    if (own) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('No puedes comprar tu propio producto')));
    }
    return own;
  }

  /// Sin talla no se puede agregar ni comprar un producto con tallas.
  bool _missingSize(Product product) {
    if (!product.requiresSize || _size != null) return false;
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Elige tu talla primero')));
    return true;
  }

  Future<void> _addToCart(Product product, {bool goToCart = false}) async {
    if (_isOwnProduct(product) || _missingSize(product)) return;
    // Sin cuenta se puede mirar; para comprar hay que entrar (y sigue aquí).
    if (!await requireLogin(context, ref, reason: 'Inicia sesión o crea tu cuenta para agregar productos al carrito y comprar.')) return;
    if (!mounted) return;
    final error = ref.read(cartProvider.notifier).addItem(product, size: _size);
    if (error != null) {
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    HapticFeedback.lightImpact();
    if (goToCart) {
      context.push('/cart');
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Agregado al carrito'),
          // Con 4 s el aviso se iba antes de alcanzar a tocar «Ver carrito».
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Ver carrito',
            onPressed: () {
              if (mounted) context.push('/cart');
            },
          ),
        ),
      );
  }


  @override
  Widget build(BuildContext context) {
    final product = ref.watch(productByIdProvider(widget.productId));
    // API: GET /products/:id refresca stock/oferta y abre enlaces directos.
    final detail = AppEnv.useApi ? ref.watch(productDetailProvider(widget.productId)) : null;
    if (product == null && detail != null && detail.isLoading) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    if (product == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'Producto no disponible',
          message: 'Puede que el vendedor lo haya pausado o eliminado.',
          actionText: 'Volver al catálogo',
          onAction: () => context.go('/home'),
        ),
      );
    }

    final seller = CatalogMockData.sellerOf(product.sellerId);
    final isFavorite = ref.watch(authProvider) is AuthAuthenticated && ref.watch(favoritesProvider.select((ids) => ids.contains(product.id)));
    final selectedSize = _size;
    final reviews = ref.watch(productReviewsProvider(product.id));
    final reviewCount = reviews.length;
    final (avgRating, _) = ref.watch(productRatingProvider(product.id));
    final textTheme = Theme.of(context).textTheme;
    // «Compartir» solo si GET /config/share dice enabled.
    final shareLink = ref.watch(shareLinkProvider((productId: product.id, sellerId: null)));
    final auth = ref.watch(authProvider);
    final isAdmin = auth is AuthAuthenticated && auth.isAdmin;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        actions: [
          if (shareLink != null)
            IconButton(
              tooltip: 'Compartir',
              icon: const Icon(Icons.share_outlined),
              onPressed: () => copyShareLink(context, shareLink, what: 'el producto'),
            ),
          FavoriteButton(
            isFavorite: isFavorite,
            withBackground: false,
            size: 22,
            onToggle: () async {
              if (await requireLogin(context, ref, reason: 'Inicia sesión para guardar productos y verlos después.')) {
                ref.read(favoritesProvider.notifier).toggleFavorite(product.id);
              }
            },
          ),
          const _CartIconButton(),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _Gallery(
            product: product,
            heroPrefix: widget.heroPrefix,
            index: _imageIndex,
            onChanged: (i) => setState(() => _imageIndex = i),
          ),
          if (isAdmin) _AdminModeration(product: product),
          _Section(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: AppColors.star, size: 18),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      reviewCount == 0
                          ? 'Sin reseñas aún'
                          : '${formatRating(avgRating)} · $reviewCount ${reviewCount == 1 ? 'reseña' : 'reseñas'}',
                      style: textTheme.bodyMedium?.copyWith(color: AppColors.textTertiary),
                    ),
                    const Spacer(),
                    Text(product.city, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(product.title, style: textTheme.headlineLarge),
                const SizedBox(height: AppSpacing.md),
                if (product.hasOffer)
                  Row(
                    children: [
                      Text(
                        formatBs(product.price),
                        style: AppTypography.priceSm.copyWith(
                          fontSize: 14,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: AppColors.textDisabled,
                          color: AppColors.textDisabled,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${product.discountPercent}% menos',
                        style: textTheme.labelMedium?.copyWith(color: AppColors.errorDark),
                      ),
                    ],
                  ),
                Text(formatBs(product.finalPrice), style: AppTypography.priceHero),
                const SizedBox(height: AppSpacing.md),
                _StockLine(product: product),
              ],
            ),
          ),
          if (product.sizes.isNotEmpty)
            _Section(
              title: selectedSize == null ? 'Elige tu talla' : 'Talla $selectedSize',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final v in product.sizes)
                        ChoiceChip(
                          label: Text(v),
                          selected: v == selectedSize,
                          showCheckmark: false,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _size = v);
                          },
                          side: BorderSide(
                            color: v == selectedSize ? AppColors.primary : AppColors.border,
                          ),
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: v == selectedSize ? AppColors.primaryDark : AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  if (product.measurements?.sizes[selectedSize ?? ''] case final m? when m.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      m.entries.map((e) => '${CatalogMockData.measurementLabel(e.key)} ${e.value.toStringAsFixed(0)} cm').join(' · '),
                      style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                    ),
                  ],
                ],
              ),
            ),
          _Section(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StoreRow(
              seller: seller,
              onOpenStore: () => context.push('/store-profile/${product.sellerId}'),
              onContact: () async {
                if (!await requireLogin(context, ref, reason: 'Inicia sesión para escribirle a la tienda.') || !context.mounted) return;
                openChat(
                  context,
                  ref,
                  counterpartId: product.sellerId,
                  counterpartName: seller?.storeName ?? 'Tienda',
                  productId: product.id,
                  productTitle: product.title,
                );
              },
                ),
                FollowButton(sellerId: product.sellerId, followersCount: product.sellerFollowersCount ?? seller?.followersCount),
              ],
            ),
          ),
          if (product.measurements != null && !product.measurements!.isEmpty)
            _Section(
              title: 'Medidas por talla',
              child: MeasurementsTable(measurements: product.measurements!, labelFor: CatalogMockData.measurementLabel),
            ),
          _ShippingEstimate(product: product),
          if (product.description.isNotEmpty)
            _Section(
              title: 'Descripción',
              child: Text(
                product.description,
                style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary, height: 1.5),
              ),
            ),
          _Section(
            title: reviewCount == 0 ? 'Reseñas' : 'Reseñas ($reviewCount)',
            trailing: reviewCount > 2
                ? TextButton(
                    onPressed: () => context.push('/store-profile/${product.sellerId}?tab=reviews'),
                    child: const Text('Ver todas'),
                  )
                : null,
            child: ReviewsListWidget(reviews: reviews, limit: 2),
          ),
          const SizedBox(height: 120),
        ],
      ),
      bottomNavigationBar: _BottomActions(
        disabled: !product.canBuy,
        disabledText: product.isOutOfStock ? 'Producto agotado' : 'No disponible por ahora',
        onAddToCart: () => _addToCart(product),
        // POST /orders: compra directa de este producto, sin carrito.
        onBuyNow: () async {
          if (_isOwnProduct(product) || _missingSize(product)) return;
          if (!await requireLogin(context, ref, reason: 'Inicia sesión o crea tu cuenta para comprar este producto.') || !context.mounted) return;
          HapticFeedback.lightImpact();
          context.push(
            '/checkout',
            extra: BuyNowRequest(product: product, size: _size),
          );
        },
      ),
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.product,
    required this.heroPrefix,
    required this.index,
    required this.onChanged,
  });

  final Product product;
  final String heroPrefix;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final images = product.imageUrls.isEmpty ? <String>[''] : product.imageUrls;
    return Container(
      color: AppColors.surface,
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          children: [
            PageView.builder(
              itemCount: images.length,
              onPageChanged: onChanged,
              itemBuilder: (context, i) {
                final image = AppNetworkImage(url: images[i], iconSize: 56);
                return i == 0
                    ? Hero(tag: productHeroTag(product.id, prefix: heroPrefix), child: image)
                    : image;
              },
            ),
            if (images.length > 1)
              Positioned(
                bottom: AppSpacing.md,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < images.length; i++)
                      AnimatedContainer(
                        duration: AppMotion.fast,
                        curve: AppMotion.easeOut,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == index ? 16 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == index ? AppColors.primary : AppColors.border,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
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

class _StockLine extends StatelessWidget {
  const _StockLine({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (IconData icon, Color color, String text) = product.isOutOfStock
        ? (Icons.remove_shopping_cart_outlined, AppColors.errorDark, 'Agotado')
        : !product.purchasable
            ? (Icons.block_outlined, AppColors.errorDark, product.unavailableReason ?? 'No se puede comprar por ahora')
            : product.isLowStock
            ? (Icons.inventory_2_outlined, AppColors.warningDark, 'Últimas ${product.stockAvailable} unidades')
            : (Icons.check_circle_outline, AppColors.successDark, 'Stock disponible: ${product.stockAvailable}');
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpacing.xs),
        Flexible(child: Text(text, style: textTheme.labelMedium?.copyWith(color: color))),
      ],
    );
  }
}

/// Envío estimado a la dirección predeterminada (lo entrega un repartidor
/// de JOTA). El costo real se calcula al generar el QR.
class _ShippingEstimate extends ConsumerWidget {
  const _ShippingEstimate({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final address = ref.watch(defaultAddressProvider);
    final textTheme = Theme.of(context).textTheme;
    if (address == null) return const SizedBox.shrink();
    if (AppEnv.useApi) return _RemoteShippingEstimate(product: product, address: address);
    final quote = quoteShipping(
      lines: [PurchaseLine(product: product, quantity: 1)],
      address: address,
      pickups: ref.watch(storePickupsProvider),
      rates: ref.watch(deliveryRatesProvider),
      intercity: ref.watch(intercityRatesProvider),
    );
    final q = quote.shipments.isEmpty ? null : quote.shipments.first;
    return _Section(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(q?.isIntercity ?? false ? Icons.local_shipping_outlined : Icons.delivery_dining_outlined, color: AppColors.primaryDark),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  q == null ? 'Envío no disponible a ${address.city}' : 'Envío a ${address.city}: ${formatBs(q.totalFee)} aprox.',
                  style: textTheme.labelLarge,
                ),
                Text(
                  q == null
                      ? (quote.error ?? '')
                      : q.isIntercity
                          ? 'Interciudad desde ${q.originCity}, llega en ~${q.estimatedDays ?? 2} días. Lo entrega un repartidor de Jast con tu PIN.'
                          : quote.priorityTotalFee != null
                              ? 'Envío local. Prioritario: ${formatBs(quote.priorityTotalFee!)} (se prepara y reparte primero).'
                              : 'Envío local. Lo entrega un repartidor de Jast con tu PIN.',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Con la API las tarifas son del admin: la estimación sale de
/// `POST /orders/quote { productId, quantity: 1, size?, addressId }`.
class _RemoteShippingEstimate extends ConsumerWidget {
  const _RemoteShippingEstimate({required this.product, required this.address});
  final Product product;
  final Address address;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final request = CheckoutRequest(
      addressId: address.id,
      buyNow: PurchaseLine(product: product, quantity: 1, size: product.sizes.isEmpty ? null : product.sizes.first),
    );
    final quote = ref.watch(checkoutQuoteProvider(request)).value;
    if (quote == null) return const SizedBox.shrink();
    final q = quote.shipments.isEmpty ? null : quote.shipments.first;
    final priority = quote.optionOf(DeliveryType.priority);
    return _Section(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(q?.isIntercity ?? false ? Icons.local_shipping_outlined : Icons.delivery_dining_outlined, color: AppColors.primaryDark),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  q == null ? 'Envío no disponible a ${address.city}' : 'Envío a ${address.city}: ${formatBs(quote.deliveryAmount)} aprox.',
                  style: textTheme.labelLarge,
                ),
                Text(
                  q == null
                      ? (quote.errors.isEmpty ? '' : quote.errors.first.message)
                      : q.isIntercity
                          ? 'Interciudad desde ${q.originCity}, llega en ~${q.estimatedDays ?? 2} días. Lo entrega un repartidor de Jast con tu PIN.'
                          : priority != null && priority.available && priority.deliveryAmount != null
                              ? 'Envío local. Prioritario: ${formatBs(priority.deliveryAmount!)} (se prepara y reparte primero).'
                              : 'Envío local. Lo entrega un repartidor de Jast con tu PIN.',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.child, this.title, this.trailing});
  final Widget child;
  final String? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      color: AppColors.surface,
      padding: const EdgeInsets.all(AppSpacing.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(child: Text(title!, style: Theme.of(context).textTheme.headlineSmall)),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          child,
        ],
      ),
    );
  }
}

class _StoreRow extends StatelessWidget {
  const _StoreRow({required this.seller, required this.onOpenStore, required this.onContact});
  final SellerData? seller;
  final VoidCallback onOpenStore;
  final VoidCallback onContact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        ClipOval(
          child: AppNetworkImage(url: seller?.storeIconUrl, width: 48, height: 48, iconSize: 20),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      seller?.storeName ?? 'Tienda',
                      style: textTheme.labelLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (seller?.isOfficial ?? false) ...[
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(Icons.verified, size: 16, color: AppColors.primary),
                  ],
                ],
              ),
              Text(
                seller?.city ?? '',
                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Chatear con la tienda',
          onPressed: onContact,
          icon: const Icon(Icons.chat_bubble_outline, color: AppColors.primary),
        ),
        TextButton(onPressed: onOpenStore, child: const Text('Ver tienda')),
      ],
    );
  }
}

class _CartIconButton extends ConsumerWidget {
  const _CartIconButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(authProvider) is AuthAuthenticated ? ref.watch(cartCountProvider) : 0;
    return IconButton(
      tooltip: 'Carrito',
      onPressed: () async {
        if (await requireLogin(context, ref, reason: 'Inicia sesión para ver tu carrito y comprar.') && context.mounted) context.push('/cart');
      },
      icon: BumpOnIncrease(
        value: count,
        child: Badge(
          isLabelVisible: count > 0,
          backgroundColor: AppColors.primary,
          label: Text(count > 9 ? '9+' : '$count'),
          child: const Icon(Icons.shopping_cart_outlined),
        ),
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.disabled,
    this.disabledText = 'Producto agotado',
    required this.onAddToCart,
    required this.onBuyNow,
  });

  final bool disabled;
  final String disabledText;
  final VoidCallback onAddToCart;
  final VoidCallback onBuyNow;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.md, AppSpacing.margin, AppSpacing.md),
      child: SafeArea(
        top: false,
        child: disabled
            ? PrimaryButton(text: disabledText)
            : Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      text: 'Al carrito',
                      icon: Icons.add_shopping_cart,
                      isTonal: true,
                      onPressed: onAddToCart,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PrimaryButton(text: 'Comprar ahora', onPressed: onBuyNow),
                  ),
                ],
              ),
      ),
    );
  }
}


/// Admin: «Bajar publicación» (ACTIVE o PAUSED) o «Restituir» (BANNED), con
/// motivo de 5 a 500 caracteres que se le envía a la tienda
/// (`PATCH /admin/products/:id/status`).
class _AdminModeration extends ConsumerStatefulWidget {
  const _AdminModeration({required this.product});
  final Product product;

  @override
  ConsumerState<_AdminModeration> createState() => _AdminModerationState();
}

class _AdminModerationState extends ConsumerState<_AdminModeration> {
  bool _busy = false;

  Future<void> _run(bool ban) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => _ReasonDialog(ban: ban, title: widget.product.title),
    );
    if (reason == null || !mounted) return;
    setState(() => _busy = true);
    final result = await ref.read(moderationProvider).setStatus(widget.product, ban: ban, reason: reason);
    if (!mounted) return;
    setState(() => _busy = false);
    final text = result.error ??
        (ban
            ? 'Publicación bajada: salió del catálogo y de los carritos.'
            : result.status == ProductStatus.active
                ? 'Restituido y publicado'
                : 'Restituido, quedó pausado (la tienda no tiene cupo, cuenta bancaria o identidad verificada)');
    if (result.error == null) HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final banned = widget.product.status == ProductStatus.banned;
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.md, AppSpacing.margin, 0),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: banned ? AppColors.errorLight : AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.admin_panel_settings_outlined, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Moderación', style: textTheme.labelLarge),
                const SizedBox(height: 2),
                StatusBadge.product(widget.product.status),
              ],
            ),
          ),
          _busy
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
              : banned
                  ? FilledButton.tonal(onPressed: () => _run(false), child: const Text('Restituir'))
                  : OutlinedButton(
                      onPressed: () => _run(true),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.errorDark),
                      child: const Text('Bajar publicación'),
                    ),
        ],
      ),
    );
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({required this.ban, required this.title});
  final bool ban;
  final String title;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final len = _reason.text.trim().length;
    final ok = len >= ProductModeration.minReason && len <= ProductModeration.maxReason;
    return AlertDialog(
      title: Text(widget.ban ? 'Bajar publicación' : 'Restituir publicación'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.ban
                ? '«${widget.title}» sale del catálogo, del buscador y de los carritos. La tienda no podrá reactivarla. Las órdenes ya pagadas siguen normal.'
                : '«${widget.title}» vuelve a publicarse si la tienda cumple los requisitos; si no, queda pausada.',
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _reason,
            autofocus: true,
            maxLines: 3,
            maxLength: ProductModeration.maxReason,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Motivo (se le envía a la tienda)',
              hintText: 'Ej. Las fotos muestran un número de contacto',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: ok ? () => Navigator.pop(context, _reason.text.trim()) : null,
          child: Text(widget.ban ? 'Bajar' : 'Restituir'),
        ),
      ],
    );
  }
}
