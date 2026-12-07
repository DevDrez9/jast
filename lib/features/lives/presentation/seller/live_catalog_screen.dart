import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/api/lives_api.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../catalog/presentation/models/catalog_models.dart';
import '../../application/live_room_controller.dart';
import '../../application/lives_providers.dart';
import '../../application/seller_live_mock.dart';
import '../../domain/live_room_state.dart';
import 'seller_live_widgets.dart';

final loadLiveSellerProducts = FutureProvider.autoDispose<void>(
  (ref) => ref.watch(productsProvider.notifier).loadMine(allPages: true),
);

final liveCatalogApiProvider = Provider<LivesApi?>(
  (ref) => AppEnv.useMock ? null : ref.watch(livesApiProvider),
);

class LiveCatalogScreen extends ConsumerWidget {
  const LiveCatalogScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(liveDetailProvider(id));
    return Scaffold(
      appBar: AppBar(title: const Text('Catálogo del live')),
      body: SafeArea(
        child: detail.when(
          loading: () => const SellerLiveSkeleton(),
          error: (error, _) => ErrorState.fromError(
            error,
            onRetry: () => ref.invalidate(liveDetailProvider(id)),
          ),
          data: (live) {
            final owner = AppEnv.useMock
                ? ref.read(sellerLiveMockProvider).owns(live)
                : live.isOwner;
            if (!owner || !['SCHEDULED', 'LIVE'].contains(live.status)) {
              return const EmptyState(
                title: 'Catálogo no disponible',
                message:
                    'Puedes cambiar el catálogo de un live en preparación o en vivo de tu tienda.',
              );
            }
            return LiveCatalogEditor(live: live);
          },
        ),
      ),
    );
  }
}

class LiveCatalogEditor extends ConsumerWidget {
  const LiveCatalogEditor({super.key, required this.live, this.inHost = false});

  final LiveDetailDto live;
  final bool inHost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(loadLiveSellerProducts)
        .when(
          loading: () => const SellerLiveSkeleton(),
          error: (error, _) => ErrorState.fromError(
            error,
            onRetry: () => ref.invalidate(loadLiveSellerProducts),
          ),
          data: (_) {
            final products = ref.watch(myProductsProvider);
            return _CatalogForm(
              live: live,
              products: inHost
                  ? products
                        .where((p) => p.status == ProductStatus.active)
                        .toList()
                  : products,
              inHost: inHost,
            );
          },
        );
  }
}

class _CatalogForm extends ConsumerStatefulWidget {
  const _CatalogForm({
    required this.live,
    required this.products,
    required this.inHost,
  });
  final LiveDetailDto live;
  final List<Product> products;
  final bool inHost;

  @override
  ConsumerState<_CatalogForm> createState() => _CatalogFormState();
}

class _CatalogFormState extends ConsumerState<_CatalogForm> {
  late final _rows = {
    for (final item in widget.live.products)
      item.productId: _CatalogRow(
        active: true,
        price: item.livePrice?.toString() ?? '',
        order: item.sortOrder.toString(),
      ),
  };
  bool _saving = false;
  bool _validate = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _validate = true);
    final products = {for (final p in widget.products) p.id: p};
    final selected = _rows.entries
        .where((entry) => entry.value.active)
        .toList();
    final live = widget.live;
    if (widget.inHost) {
      final room = ref.read(liveRoomProvider(live.id));
      if (!room.isOwner || room.ended || room.kicked) {
        showSellerLiveError(context, 'El live ya no está disponible.');
        return;
      }
      final pinnedId = room.pinnedProduct?.productId;
      if (pinnedId != null && !selected.any((row) => row.key == pinnedId)) {
        showSellerLiveError(context, 'Desfija el producto antes de quitarlo.');
        return;
      }
      if (selected.any((row) => !products.containsKey(row.key))) {
        showSellerLiveError(
          context,
          'Quita los productos que ya no están activos antes de guardar.',
        );
        return;
      }
    }
    if (selected.length > 100) {
      showSellerLiveError(context, 'Puedes activar hasta 100 productos.');
      return;
    }
    for (final entry in selected) {
      final row = entry.value;
      final product = products[entry.key];
      if ((!widget.inHost &&
              product != null &&
              row.priceError(product.price) != null) ||
          row.orderError != null) {
        return;
      }
    }
    setState(() => _saving = true);
    final items = [
      for (final entry in selected)
        LiveCatalogItemDto(
          productId: entry.key,
          livePrice: entry.value.amount,
          sortOrder: int.parse(entry.value.order),
          nullFields: {if (entry.value.amount == null) 'livePrice'},
        ),
    ];
    try {
      final api = ref.read(liveCatalogApiProvider);
      if (api == null) {
        final catalog = [
          for (final item in items)
            if (products[item.productId] case final product?)
              LiveProductDto(
                productId: product.id,
                title: product.title,
                imageUrl: product.coverImage,
                price: product.price,
                livePrice: item.livePrice,
                currentPrice: live.status == 'LIVE'
                    ? item.livePrice ?? product.finalPrice
                    : product.finalPrice,
                stockAvailable: product.stockAvailable,
                purchasable: product.canBuy,
                sizes:
                    live.products
                        .where((p) => p.productId == product.id)
                        .firstOrNull
                        ?.sizes ??
                    const [],
                pinned: live.pinnedProduct?.productId == product.id,
                sortOrder: item.sortOrder!,
              )
            else
              live.products.firstWhere(
                (product) => product.productId == item.productId,
              ),
        ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        final updated = LiveDetailDto.fromJson({
          ...live.toJson(),
          'productsCount': catalog.length,
          'products': catalog.map((p) => p.toJson()).toList(),
        });
        ref.read(sellerLiveMockProvider).save(updated);
        if (updated.status == 'LIVE' &&
            ref.read(liveRoomProvider(live.id)).isOwner) {
          ref
              .read(liveRoomProvider(live.id).notifier)
              .applyMockCatalog(updated);
        }
      } else {
        final room = widget.inHost
            ? ref.read(liveRoomProvider(live.id).notifier)
            : null;
        final updated = await api.setCatalog(
          live.id,
          SetLiveCatalogDto(items: items),
        );
        room?.applyCatalog(updated);
      }
      if (!mounted) return;
      ref.invalidate(liveDetailProvider(live.id));
      ref.invalidate(myLivesProvider);
      if (widget.inHost) {
        Navigator.of(context).pop(true);
      } else if (context.canPop()) {
        context.pop();
      } else {
        context.go('/store/lives');
      }
    } catch (error) {
      if (mounted) showSellerLiveError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = widget.products;
    final unavailable = widget.live.products.where(
      (item) => !products.any((p) => p.id == item.productId),
    );
    if (products.isEmpty && unavailable.isEmpty) {
      return EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Tu tienda no tiene productos',
        message: 'Publica un producto para agregarlo al catálogo del live.',
        actionText: widget.inHost ? null : 'Ir a mi tienda',
        onAction: widget.inHost ? null : () => context.push('/store'),
      );
    }
    return PopScope(
      canPop: !widget.inHost || !_saving,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.margin,
              ),
              children: [
                for (final product in products)
                  _product(
                    product.id,
                    product.title,
                    product.coverImage,
                    product.price,
                  ),
                for (final product in unavailable)
                  _product(
                    product.productId,
                    product.title,
                    product.imageUrl,
                    product.price,
                    editable: false,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.margin),
            child: PrimaryButton(
              text: 'Guardar catálogo',
              isLoading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ),
        ],
      ),
    );
  }

  Widget _product(
    String id,
    String name,
    String? image,
    double currentPrice, {
    bool editable = true,
  }) {
    final row = _rows.putIfAbsent(
      id,
      () => _CatalogRow(order: '${_rows.length.clamp(0, 1000)}'),
    );
    final pinned = widget.inHost && widget.live.pinnedProduct?.productId == id;
    return Column(
      key: ValueKey(id),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: AppNetworkImage(url: image, width: 48, height: 48),
          title: Text(name),
          subtitle: Text(
            pinned
                ? 'Fijado · Desfíjalo para quitarlo'
                : widget.inHost && !editable
                ? 'Ya no está activo en la tienda'
                : 'Precio actual: ${formatBs(currentPrice)} · ${row.active ? 'Activo' : 'Inactivo'}',
            style: sellerLiveNumberStyle(context),
          ),
          value: row.active,
          onChanged:
              _saving || pinned || (widget.inHost && !editable && !row.active)
              ? null
              : (active) => setState(() => row.active = active),
        ),
        if (row.active && editable && !widget.inHost) ...[
          const Text('Precio final en el live (opcional)'),
          TextFormField(
            initialValue: row.price,
            enabled: !_saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              prefixText: 'Bs ',
              helperText: liveCatalogDiscount(row.price, currentPrice),
              errorText: _validate ? row.priceError(currentPrice) : null,
            ),
            onChanged: (value) => setState(() => row.price = value),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text('Orden'),
          TextFormField(
            initialValue: row.order,
            enabled: !_saving,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              errorText: _validate ? row.orderError : null,
            ),
            onChanged: (value) => setState(() => row.order = value),
          ),
        ],
        const Divider(),
      ],
    );
  }
}

class _CatalogRow {
  _CatalogRow({this.active = false, this.price = '', required this.order});

  bool active;
  String price;
  String order;

  double? get amount => double.tryParse(price.trim().replaceAll(',', '.'));

  String? priceError(double current) => liveCatalogPriceError(price, current);

  String? get orderError {
    final value = int.tryParse(order);
    return value == null || value < 0 || value > 1000
        ? 'Ingresa un orden entre 0 y 1000.'
        : null;
  }
}
