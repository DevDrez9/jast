import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../cart_checkout/presentation/screens/checkout_screen.dart';
import '../../../catalog/presentation/models/catalog_models.dart';
import '../../application/live_room_controller.dart';
import 'live_catalog_panel.dart';
import 'live_gifts_panel.dart';
import 'live_glass.dart';

Future<BuyNowRequest?> showLiveProduct(
  BuildContext context, {
  required LiveDetailDto live,
  required LiveProductDto product,
}) => showModalBottomSheet<BuyNowRequest>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppColors.liveBackdrop,
  sheetAnimationStyle: AppMotion.reduced(context)
      ? AnimationStyle.noAnimation
      : AppMotion.sheetStyle,
  builder: (context) => DefaultTextStyle.merge(
    style: const TextStyle(color: AppColors.textInverse),
    child: _LiveProductSheet(live: live, initial: product),
  ),
);

BuyNowRequest livePurchase(
  LiveDetailDto live,
  LiveProductDto item,
  Product? details, {
  int quantity = 1,
  String? size,
}) {
  final product =
      details ??
      Product(
        id: item.productId,
        title: item.title,
        price: item.currentPrice,
        imageUrls: [if (item.imageUrl case final url?) url],
        sellerId: live.store.id,
        subcategoryId: '',
        department: live.store.city ?? '',
        city: live.store.city ?? '',
        stockAvailable: item.stockAvailable,
        variants: item.sizes,
        purchasable: item.purchasable,
      );
  return BuyNowRequest(
    product: product.copyWith(
      price: item.currentPrice,
      clearOffer: true,
      stockAvailable: item.stockAvailable,
      purchasable: item.purchasable,
    ),
    quantity: quantity,
    size: size,
    liveId: live.id,
  );
}

class _LiveProductSheet extends ConsumerStatefulWidget {
  const _LiveProductSheet({required this.live, required this.initial});
  final LiveDetailDto live;
  final LiveProductDto initial;

  @override
  ConsumerState<_LiveProductSheet> createState() => _LiveProductSheetState();
}

class _LiveProductSheetState extends ConsumerState<_LiveProductSheet> {
  int _quantity = 1;
  int _photo = 0;
  String? _size;

  @override
  Widget build(BuildContext context) {
    final id = widget.initial.productId;
    final room = ref.watch(liveRoomProvider(widget.live.id));
    final current = room.catalog
        .where((item) => item.productId == id)
        .firstOrNull;
    final item = current ?? widget.initial;
    final detail = AppEnv.useApi ? ref.watch(productDetailProvider(id)) : null;
    final product = detail?.value ?? ref.watch(productByIdProvider(id));
    final images = {
      if (item.imageUrl case final url? when url.isNotEmpty) url,
      ...?product?.imageUrls,
    }.toList();
    final sizes = item.sizes.isEmpty
        ? product?.sizes ?? const <String>[]
        : item.sizes;
    final size = sizes.contains(_size)
        ? _size
        : sizes.length == 1
        ? sizes.single
        : null;
    final quantity = _quantity.clamp(
      1,
      item.stockAvailable < 1 ? 1 : item.stockAvailable,
    );
    final canBuy =
        !room.ended &&
        !room.kicked &&
        current != null &&
        item.purchasable &&
        item.stockAvailable > 0 &&
        (size != null || (sizes.isEmpty && product?.requiresSize != true));

    return SafeArea(
      top: false,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin,
          0,
          AppSpacing.margin,
          AppSpacing.md,
        ),
        children: [
          SizedBox(
            height: 144,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: PageView.builder(
                    itemCount: images.isEmpty ? 1 : images.length,
                    onPageChanged: (value) => setState(() => _photo = value),
                    itemBuilder: (_, index) => AppNetworkImage(
                      url: images.elementAtOrNull(index),
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                if (images.length > 1)
                  Positioned(
                    bottom: AppSpacing.sm,
                    right: AppSpacing.sm,
                    child: LiveGlass(
                      blur: false,
                      radius: AppRadius.full,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Text(
                          '${_photo.clamp(0, images.length - 1) + 1} / ${images.length}',
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            item.title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: AppColors.textInverse),
          ),
          LivePrice(item, hero: true),
          if (detail?.hasError == true)
            LiveButton(
              'Reintentar cargar detalles',
              () => ref.invalidate(productDetailProvider(id)),
              outlined: true,
            ),
          if (sizes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            const Text('Talla'),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final option in sizes)
                  ChoiceChip(
                    label: Text(option),
                    backgroundColor: AppColors.liveGlass,
                    selectedColor: AppColors.primary,
                    labelStyle: const TextStyle(color: AppColors.textInverse),
                    selected: size == option,
                    onSelected: (_) => setState(() => _size = option),
                  ),
              ],
            ),
          ],
          Row(
            children: [
              const Expanded(child: Text('Cantidad')),
              LiveStepper(
                value: quantity,
                maximum: item.stockAvailable,
                onChanged: (value) => setState(() => _quantity = value),
              ),
            ],
          ),
          if (room.ended)
            const Text('El live terminó.')
          else if (item.isReserved)
            const LiveReservedBadge()
          else if (!item.purchasable ||
              item.stockAvailable == 0 ||
              current == null)
            const Text('Este producto ya no está disponible.'),
          if (!widget.live.isOwner &&
              !room.isOwner &&
              room.detail?.isOwner != true)
            LiveButton(
              '¡Mío!',
              canBuy
                  ? () => Navigator.pop(
                      context,
                      livePurchase(
                        widget.live,
                        item,
                        product,
                        size: size,
                        quantity: quantity,
                      ),
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}
