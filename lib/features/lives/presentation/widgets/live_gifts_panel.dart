import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/config/app_features.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/jota_pressable.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../application/live_room_controller.dart';
import '../../application/lives_providers.dart';
import '../../domain/live_room_event.dart';
import '../../domain/live_room_state.dart';
import 'live_glass.dart';

class LiveGiftsPanel extends ConsumerStatefulWidget {
  const LiveGiftsPanel({
    super.key,
    this.scrollController,
    required this.id,
    required this.room,
    required this.login,
    required this.coins,
    required this.message,
  });

  final String id;
  final LiveRoomState room;
  final Future<bool> Function(String) login;
  final VoidCallback coins;
  final ValueChanged<String> message;

  final ScrollController? scrollController;
  @override
  ConsumerState<LiveGiftsPanel> createState() => _LiveGiftsPanelState();
}

class _LiveGiftsPanelState extends ConsumerState<LiveGiftsPanel> {
  String? _selected;
  int _quantity = 1;
  bool _sending = false;

  Future<void> _send(GiftTypeDto? gift) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      if (ref.read(sessionScopeProvider) == null || !widget.room.canInteract) {
        if (!await widget.login('Inicia sesión para enviar regalos.') ||
            !mounted) {
          return;
        }
        await ref.read(liveRoomProvider(widget.id).notifier).ready;
        if (!mounted) return;
        if (!ref.read(liveRoomProvider(widget.id)).canInteract) {
          widget.message(
            'Espera a que se conecte el live y vuelve a intentar.',
          );
          return;
        }
      }
      if (gift == null) return;
      final error = await ref
          .read(liveRoomProvider(widget.id).notifier)
          .sendGift(gift.id, _quantity);
      if (!mounted) return;
      if (error != null) {
        widget.message(error);
      } else {
        await HapticFeedback.mediumImpact();
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AppFeatures.liveGiftsEnabled) return const SizedBox.shrink();
    final catalog = ref.watch(giftsCatalogProvider);
    final gifts =
        catalog.value?.data.where((gift) => gift.isActive != false).toList() ??
        const <GiftTypeDto>[];
    final selection =
        gifts.where((gift) => gift.id == _selected).firstOrNull ??
        gifts.firstOrNull;
    final signedIn = ref.watch(sessionScopeProvider) != null;
    final wallet = signedIn ? ref.watch(coinWalletProvider) : null;
    final balance = wallet?.value?.balance;

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: widget.scrollController,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Envía un regalo y apoya la transmisión',
                      maxLines: 2,
                    ),
                  ),
                  LiveIcon(
                    Icons.info_outline,
                    'Acerca de los regalos',
                    () => widget.message(
                      'Usa tus monedas para enviar regalos a la tienda.',
                    ),
                  ),
                ],
              ),
              if (catalog.isLoading)
                const SkeletonPulse(
                  child: SkeletonBox(height: 130, radius: AppRadius.lg),
                ),
              if (catalog.hasError)
                LiveButton(
                  'Reintentar',
                  () => ref.invalidate(giftsCatalogProvider),
                  outlined: true,
                ),
              if (!catalog.isLoading && !catalog.hasError && gifts.isEmpty)
                const Text('Por ahora no hay regalos disponibles.'),
              if (gifts.isNotEmpty)
                GridView.builder(
                  shrinkWrap: true,
                  primary: false,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisExtent: 92,
                    mainAxisSpacing: AppSpacing.xs,
                    crossAxisSpacing: AppSpacing.xs,
                  ),
                  itemCount: gifts.length,
                  itemBuilder: (context, index) {
                    final gift = gifts[index];
                    return Semantics(
                      selected: selection?.id == gift.id,
                      child: JotaPressable(
                        onTap: () => setState(() => _selected = gift.id),
                        child: LiveGlass(
                          radius: AppRadius.md,
                          blur: false,
                          selected: selection?.id == gift.id,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GiftArtwork(
                                name: gift.name,
                                url: gift.imageUrl,
                                size: 24,
                              ),
                              Text(
                                gift.name,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: AppColors.textInverse),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.monetization_on,
                                    size: 13,
                                    color: AppColors.star,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text('${gift.coins}'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Row(
            children: [
              const Expanded(child: Text('Cantidad')),
              LiveStepper(
                value: _quantity,
                maximum: 99,
                onChanged: (value) => setState(() => _quantity = value),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            0,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: widget.coins,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textInverse,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                  ),
                  child: balance != null
                      ? Text(
                          '🪙 Saldo: ${NumberFormat.decimalPattern('en').format(balance)}',
                        )
                      : wallet?.isLoading == true
                      ? const SkeletonPulse(
                          child: SkeletonBox(width: 76, height: 12),
                        )
                      : Text(
                          signedIn
                              ? 'Saldo no disponible'
                              : 'Inicia sesión para regalar',
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              LiveButton(
                _sending ? 'Enviando' : 'Enviar',
                _sending || (signedIn && selection == null)
                    ? null
                    : () => _send(selection),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class GiftArtwork extends StatelessWidget {
  const GiftArtwork({
    super.key,
    required this.name,
    required this.url,
    required this.size,
  });
  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: url?.isNotEmpty == true
        ? AppNetworkImage(url: url, fit: BoxFit.contain)
        : FittedBox(child: Text(liveGiftEmoji(name))),
  );
}

class LiveStepper extends StatelessWidget {
  const LiveStepper({
    super.key,
    required this.value,
    required this.maximum,
    required this.onChanged,
  });
  final int value, maximum;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => LiveGlass(
    radius: AppRadius.md,
    blur: false,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        LiveIcon(
          Icons.remove,
          'Reducir cantidad',
          value > 1 ? () => _change(value - 1) : null,
        ),
        SizedBox(
          width: AppSpacing.lg,
          child: Text('$value', textAlign: TextAlign.center),
        ),
        LiveIcon(
          Icons.add,
          'Aumentar cantidad',
          value < maximum ? () => _change(value + 1) : null,
        ),
      ],
    ),
  );

  void _change(int next) {
    HapticFeedback.selectionClick();
    onChanged(next);
  }
}
