import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_features.dart';
import '../../../../core/network/dto/dto.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'seller_live_widgets.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../application/lives_providers.dart';
import '../../domain/live_room_event.dart';
import '../widgets/live_chat.dart';
import '../widgets/live_glass.dart';
import '../widgets/live_top_likers.dart';

class LiveHostManage extends ConsumerWidget {
  const LiveHostManage({
    super.key,
    this.scrollController,
    required this.id,
    required this.showGifts,
    required this.onTab,
    required this.close,
    required this.product,
    required this.editCatalog,
    required this.changeProduct,
    required this.pin,
    required this.gifts,
    required this.topLikers,
    required this.topLikersVisible,
    required this.onTopLikersVisibility,
  });

  final String id;
  final bool showGifts;
  final ValueChanged<bool> onTab;
  final VoidCallback close;
  final LiveProductDto? product;
  final VoidCallback? editCatalog;
  final VoidCallback? changeProduct;
  final VoidCallback? pin;
  final List<LiveGift> gifts;
  final List<TopLiker> topLikers;
  final bool topLikersVisible;
  final Future<String?> Function(bool)? onTopLikersVisibility;

  final ScrollController? scrollController;
  @override
  Widget build(BuildContext context, WidgetRef ref) => LiveGlass(
    radius: AppRadius.lg,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Gestionar live',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textInverse,
                  ),
                ),
              ),
              LiveIcon(Icons.close, 'Cerrar gestión', close),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(
              child: _Tab(
                text: 'Productos',
                selected: !AppFeatures.liveGiftsEnabled || !showGifts,
                open: () => onTab(false),
              ),
            ),
            if (AppFeatures.liveGiftsEnabled)
              Expanded(
                child: _Tab(
                  text: 'Regalos',
                  selected: showGifts,
                  open: () => onTab(true),
                ),
              ),
          ],
        ),
        Expanded(
          child: ListView(
            controller: scrollController,
            key: ValueKey(showGifts),
            padding: const EdgeInsets.all(AppSpacing.sm),
            children: [
              if (AppFeatures.liveGiftsEnabled && showGifts)
                ..._giftRows(context, ref)
              else
                ..._productRows(context),
              const Divider(),
              Text(
                'Top corazones',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.textInverse,
                  fontWeight: FontWeight.w600,
                ),
              ),
              _TopLikersSwitch(
                visible: topLikersVisible,
                onChanged: onTopLikersVisibility,
              ),
              if (topLikers.isEmpty)
                const Text('Aún no hay corazones')
              else
                LiveTopLikersList(topLikers),
            ],
          ),
        ),
      ],
    ),
  );

  List<Widget> _productRows(BuildContext context) {
    final selected = product;
    return [
      if (editCatalog != null)
        LiveButton('Agregar productos', editCatalog, outlined: true),
      if (selected == null)
        const Text('El catálogo del live está vacío.')
      else ...[
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: AppNetworkImage(
                url: selected.imageUrl,
                width: 44,
                height: 44,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selected.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    formatBs(selected.currentPrice),
                    style: sellerLiveNumberStyle(
                      context,
                      color: AppColors.textInverse,
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuButton<bool>(
              tooltip: 'Opciones del producto',
              icon: const Icon(Icons.more_vert, color: AppColors.textInverse),
              onSelected: (choose) =>
                  choose ? changeProduct?.call() : pin?.call(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: true,
                  enabled: changeProduct != null,
                  child: const Text('Cambiar producto'),
                ),
                PopupMenuItem(
                  value: false,
                  enabled: pin != null,
                  child: Text(
                    selected.pinned ? 'Quitar fijado' : 'Fijar producto',
                  ),
                ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            Icon(
              Icons.circle,
              size: 8,
              color: selected.stockAvailable > 0
                  ? AppColors.success
                  : AppColors.error,
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(child: Text('Stock: ${selected.stockAvailable} unidades')),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        LiveButton(selected.pinned ? 'Quitar fijado' : 'Fijar producto', pin),
        LiveButton('Cambiar producto', changeProduct, outlined: true),
      ],
    ];
  }

  List<Widget> _giftRows(BuildContext context, WidgetRef ref) => [
    ...ref
        .watch(giftSummaryProvider(id))
        .when(
          loading: () => <Widget>[const ListRowSkeleton()],
          error: (_, _) => <Widget>[
            const Text('No se pudieron cargar los regalos'),
            LiveButton(
              'Reintentar',
              () => ref.invalidate(giftSummaryProvider(id)),
              outlined: true,
            ),
          ],
          data: (summary) => <Widget>[
            Text(
              '${summary.coins} monedas',
              style: sellerLiveNumberStyle(
                context,
                color: AppColors.textInverse,
                emphasized: true,
              ),
            ),
            Text(
              '${formatBs(summary.sellerAmount)} estimados',
              style: sellerLiveNumberStyle(
                context,
                color: AppColors.textInverse,
              ),
            ),
            if (summary.topSenders.isNotEmpty) ...[
              const Divider(),
              const Text('Quienes más regalaron'),
              for (final sender in summary.topSenders)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      LiveAvatar(
                        name: sender.displayName,
                        url: sender.avatarUrl,
                        size: 24,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(child: Text(sender.displayName)),
                      Text('${sender.coins} monedas'),
                    ],
                  ),
                ),
            ],
          ],
        ),
    const Divider(),
    const Text('Últimos regalos'),
    if (gifts.isEmpty) const Text('Los regalos nuevos aparecerán aquí.'),
    for (final gift in gifts)
      Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Text(
          '${liveGiftEmoji(gift.name)} ${gift.senderName} · ${gift.name} ×${gift.quantity}',
        ),
      ),
  ];
}

class _TopLikersSwitch extends StatefulWidget {
  const _TopLikersSwitch({required this.visible, required this.onChanged});

  final bool visible;
  final Future<String?> Function(bool)? onChanged;

  @override
  State<_TopLikersSwitch> createState() => _TopLikersSwitchState();
}

class _TopLikersSwitchState extends State<_TopLikersSwitch> {
  bool _pending = false;

  Future<void> _change(bool visible) async {
    final change = widget.onChanged;
    if (change == null || _pending) return;
    setState(() => _pending = true);
    final error = await change(visible);
    if (!mounted) return;
    setState(() => _pending = false);
    if (error != null) showSellerLiveError(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = !_pending && widget.onChanged != null;
    // Row propio: en el panel estrecho del modo horizontal, SwitchListTile
    // dibujaba el interruptor fuera de su zona táctil.
    return MergeSemantics(
      child: InkWell(
        onTap: enabled ? () => _change(!widget.visible) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Mostrar a los espectadores',
                  style: TextStyle(
                    color: enabled
                        ? AppColors.textInverse
                        : AppColors.textInverseMuted,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Switch(
                value: widget.visible,
                onChanged: enabled ? _change : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.text, required this.selected, required this.open});
  final String text;
  final bool selected;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: TextButton(
      style: TextButton.styleFrom(
        foregroundColor: selected
            ? AppColors.primaryOnDark
            : AppColors.textInverseMuted,
      ),
      onPressed: open,
      child: Text(text),
    ),
  );
}
