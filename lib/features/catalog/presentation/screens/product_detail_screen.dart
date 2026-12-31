import '../../../lives/presentation/widgets/follow_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/require_login.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/analytics_provider.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/favorites_provider.dart';
import '../../../../core/providers/moderation_provider.dart';
import '../../../../core/providers/share_provider.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/report_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/favorite_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/product_card.dart';
import '../models/catalog_mock_data.dart';
import '../models/catalog_models.dart';
import '../widgets/measurements_editor.dart';
import '../../../chat/open_chat.dart';
import '../widgets/purchase_coordination.dart';
import '../../../../core/providers/reviews_provider.dart';
import '../../../reviews/presentation/widgets/reviews_list_widget.dart';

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
  bool _openingChat = false;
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

  /// El comprador debe consultar un producto de otra tienda.
  bool _isOwnProduct(Product product) {
    final auth = ref.read(authProvider);
    final own = auth is AuthAuthenticated &&
        (auth.isSeller || auth.isStoreManager) &&
        product.sellerId == CatalogMockData.currentSellerId;
    if (own) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('No puedes comprar tus propios productos')));
    }
    return own;
  }

  @override
  Widget build(BuildContext context) {
    final backButton = GoRouter.maybeOf(context)?.canPop() == false
        ? BackButton(onPressed: () => context.go('/home'))
        : null;
    final product = ref.watch(productByIdProvider(widget.productId));
    // API: GET /products/:id refresca stock/oferta y abre enlaces directos.
    final detail = AppEnv.useApi ? ref.watch(productDetailProvider(widget.productId)) : null;
    final error = detail?.error;
    final pausedMessage = error is AppException && error.isStorePausedNotFound ? error.message : null;
    if (product == null && detail != null && detail.isLoading && pausedMessage == null) {
      return Scaffold(
        appBar: AppBar(leading: backButton),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (product == null || pausedMessage != null) {
      return Scaffold(
        appBar: AppBar(leading: backButton),
        body: EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'Producto no disponible',
          message: pausedMessage ?? 'Puede que el vendedor lo haya pausado o eliminado.',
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
    final shareLink = ref.watch(
      shareLinkProvider((productId: product.id, sellerId: null, userId: null)),
    );
    final auth = ref.watch(authProvider);
    final isAdmin = auth is AuthAuthenticated && auth.isAdmin;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: backButton,
        backgroundColor: AppColors.surface,
        actions: [
          if (shareLink != null)
            IconButton(
              tooltip: 'Compartir',
              icon: const Icon(Icons.share_outlined),
              onPressed: () => copyShareLink(context, shareLink, what: 'el producto'),
            ),
          IconButton(
            tooltip: 'Reportar publicación',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => showReportSheet(context, ref,
                entityType: SupportEntityType.product, relatedEntityId: product.id),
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
                if (audienceLabels[product.audience] case final label?)
                  Chip(label: Text(label)),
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
                        '${product.discountText} menos',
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
            child: ProductStoreRow(
              seller: seller,
              onOpenStore: () => context.push('/store-profile/${product.sellerId}'),
              followButton: FollowButton(
                sellerId: product.sellerId,
                followersCount: product.sellerFollowersCount ?? seller?.followersCount,
              ),
            ),
          ),
          if (product.measurements != null && !product.measurements!.isEmpty)
            _Section(
              title: 'Medidas por talla',
              child: MeasurementsTable(measurements: product.measurements!, labelFor: CatalogMockData.measurementLabel),
            ),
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
        openingChat: _openingChat,
        showChatNotice: !product.hasWhatsapp,
        onBuyNow: () async {
          if (_openingChat || _isOwnProduct(product)) return;
          setState(() => _openingChat = true);
          try {
            if (!await requireLogin(context, ref, reason: 'Inicia sesión para comprar.') ||
                !context.mounted || _isOwnProduct(product)) return;
            final current = AppEnv.useApi
                ? await ref.read(productDetailProvider(product.id).future)
                : product;
            if (!context.mounted || current == null || !current.canBuy) return;
            final channel = await choosePurchaseChannel(context, hasWhatsapp: current.hasWhatsapp);
            if (!context.mounted || channel == null) return;
            if (channel == PurchaseChannel.whatsapp) {
              await contactStoreOnWhatsapp(context, ref, sellerId: current.sellerId, product: current);
              return;
            }
            await openChat(context, ref, counterpartId: product.sellerId,
              counterpartName: seller?.storeName ?? 'Tienda', productId: current.id,
              productTitle: current.title);
          } catch (error) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage(error))));
            }
          } finally {
            if (mounted) setState(() => _openingChat = false);
          }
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
                final image = ZoomImage(
                  urls: images, index: i,
                  child: AppNetworkImage(url: images[i], iconSize: 56),
                );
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
        ? (Icons.inventory_2_outlined, AppColors.errorDark, 'Agotado')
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

class ProductStoreRow extends StatelessWidget {
  const ProductStoreRow({super.key, required this.seller, required this.onOpenStore, required this.followButton});
  final Widget followButton;
  final SellerData? seller;
  final VoidCallback onOpenStore;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final store = Row(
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
                      maxLines: 1,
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
              ),
            ],
          ),
        ),
      ],
    );
    const compact = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, 36)),
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.sm)),
      visualDensity: VisualDensity.compact,
    );
    final actions = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OutlinedButtonTheme(
            data: OutlinedButtonThemeData(style: compact.merge(OutlinedButtonTheme.of(context).style)),
            child: followButton,
          ),
          TextButton(style: compact, onPressed: onOpenStore, child: const Text('Ver tienda')),
        ],
      ),
    );
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      if (width < 120 + 180 * scale) {
        return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [store, actions]);
      }
      return Row(
        children: [
          Expanded(child: store),
          const SizedBox(width: AppSpacing.sm),
          ConstrainedBox(constraints: BoxConstraints(maxWidth: width - 120), child: actions),
        ],
      );
    });
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.disabled,
    this.disabledText = 'Producto agotado',
    required this.onBuyNow,
    required this.openingChat,
    required this.showChatNotice,
  });

  final bool disabled;
  final String disabledText;
  final VoidCallback onBuyNow;
  final bool openingChat;
  final bool showChatNotice;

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
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showChatNotice) ...[
                    Text(chatPurchaseNotice, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  PrimaryButton(
                    text: 'Comprar',
                    icon: Icons.shopping_bag_outlined,
                    isLoading: openingChat,
                    onPressed: onBuyNow,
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

enum _ModerationAction { ban, restore, delete }

class _AdminModerationState extends ConsumerState<_AdminModeration> {
  bool _busy = false;

  Future<void> _run(_ModerationAction action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => _ReasonDialog(action: action, title: widget.product.title),
    );
    if (!mounted) return;
    if (reason == null) {
      setState(() => _busy = false);
      return;
    }
    final moderation = ref.read(moderationProvider);
    if (action == _ModerationAction.delete) {
      final product = widget.product;
      final error = await moderation.delete(product, reason: reason);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Publicación eliminada')),
      );
      if (error != null) {
        setState(() => _busy = false);
      } else if (GoRouter.maybeOf(context) case final router?) {
        if (router.canPop()) {
          router.pop();
        } else {
          router.go('/home');
        }
      } else {
        Navigator.of(context).maybePop();
      }
      return;
    }
    final ban = action == _ModerationAction.ban;
    final result = await moderation.setStatus(widget.product, ban: ban, reason: reason);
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Row(
            spacing: AppSpacing.sm,
            children: [
              const Icon(Icons.admin_panel_settings_outlined, color: AppColors.textSecondary),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text('Moderación', style: textTheme.labelLarge),
                    StatusBadge.product(widget.product.status),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              OutlinedButton(
                onPressed: _busy ? null : () => _run(banned ? _ModerationAction.restore : _ModerationAction.ban),
                style: OutlinedButton.styleFrom(minimumSize: const Size.square(kMinInteractiveDimension)),
                child: Text(banned ? 'Restituir' : 'Bajar publicación'),
              ),
              OutlinedButton(
                onPressed: _busy ? null : () => _run(_ModerationAction.delete),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.square(kMinInteractiveDimension),
                  foregroundColor: AppColors.errorDark,
                ),
                child: const Text('Eliminar publicación'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({required this.action, required this.title});
  final _ModerationAction action;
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
    final (title, description, button) = switch (widget.action) {
      _ModerationAction.ban => (
        'Bajar publicación',
        '«${widget.title}» sale del catálogo, del buscador y de los carritos. La tienda no podrá reactivarla. Las órdenes ya pagadas siguen normal.',
        'Bajar',
      ),
      _ModerationAction.restore => (
        'Restituir publicación',
        '«${widget.title}» vuelve a publicarse si la tienda cumple los requisitos. Si no, queda pausada.',
        'Restituir',
      ),
      _ModerationAction.delete => (
        'Eliminar publicación',
        '«${widget.title}» se eliminará definitivamente del catálogo.',
        'Eliminar',
      ),
    };
    return AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(description),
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
              hintText: 'Ej. La publicación usa fotos sin permiso',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: ok ? () => Navigator.pop(context, _reason.text.trim()) : null,
          child: Text(button),
        ),
      ],
    );
  }
}
