import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/config/app_features.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/live_room_event.dart';
import 'live_gifts_panel.dart';
import 'live_glass.dart';
import 'live_like_icon.dart';

class LiveEffects extends StatefulWidget {
  const LiveEffects({
    super.key,
    required this.gift,
    required this.consume,
    required this.likes,
    this.tapOrigins = const {},
  });
  final LiveGift? gift;
  final ValueChanged<String> consume;
  final int likes;
  final Map<int, Offset> tapOrigins;

  @override
  State<LiveEffects> createState() => _LiveEffectsState();
}

class _LiveEffectsState extends State<LiveEffects> {
  static const _flowerSize = 40.0;
  final _random = Random();
  final _hearts = <int, ({double drift, Offset? origin})>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) _hearts.clear();
  }

  @override
  void didUpdateWidget(LiveEffects oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.likes <= oldWidget.likes || AppMotion.reduced(context)) return;
    final box = context.findRenderObject() as RenderBox?;
    final style = BuyerLiveStyle.of(context);
    final limit = style == null ? null : (style.lowRam ? 6 : 10);
    for (
      var i = limit == null
          ? oldWidget.likes + 1
          : max(oldWidget.likes + 1, widget.likes - limit + 1);
      i <= widget.likes;
      i++
    ) {
      while (limit != null && _hearts.length >= limit) {
        _hearts.remove(_hearts.keys.first);
      }
      final tap = widget.tapOrigins[i];
      _hearts[i] = (
        drift: (_random.nextDouble() - .65) * 70,
        origin: tap == null || box == null || !box.hasSize
            ? null
            : box.globalToLocal(tap) -
                  const Offset(_flowerSize / 2, _flowerSize / 2),
      );
    }
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          fit: StackFit.expand,
          children: [
            if (widget.gift case final gift? when AppFeatures.liveGiftsEnabled)
              _GiftMoment(
                key: ValueKey(gift.id),
                gift: gift,
                done: () => widget.consume(gift.id),
              ),
            if (!AppMotion.reduced(context))
              for (final heart in _hearts.entries)
                Positioned(
                  key: ValueKey(heart.key),
                  right: heart.value.origin == null ? AppSpacing.xxl : null,
                  bottom: heart.value.origin == null ? 64 : null,
                  left: heart.value.origin?.dx,
                  top: heart.value.origin?.dy,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 1100),
                    onEnd: () => setState(() => _hearts.remove(heart.key)),
                    child: const LiveLikeFlower(size: _flowerSize),
                    builder: (_, value, child) => Opacity(
                      opacity: 1 - value,
                      child: Transform.translate(
                        offset: Offset(
                          heart.value.drift * value,
                          -constraints.maxHeight * .63 * value,
                        ),
                        child: child,
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    ),
  );
}

class _GiftMoment extends StatefulWidget {
  const _GiftMoment({super.key, required this.gift, required this.done});
  final LiveGift gift;
  final VoidCallback done;

  @override
  State<_GiftMoment> createState() => _GiftMomentState();
}

class _GiftMomentState extends State<_GiftMoment> {
  Timer? _show;
  Timer? _end;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _show = Timer(
      const Duration(milliseconds: 1650),
      () => setState(() => _visible = false),
    );
    _end = Timer(const Duration(milliseconds: 1900), () => widget.done());
  }

  @override
  void dispose() {
    _show?.cancel();
    _end?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gift = widget.gift;
    final reduced = AppMotion.reduced(context);
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: AppMotion.base,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: AppMotion.base,
        curve: AppMotion.easeOut,
        builder: (context, value, _) => Opacity(
          opacity: value,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Align(
                alignment: const Alignment(-1, -.18),
                child: Transform.translate(
                  offset: Offset(reduced ? 0 : -40 * (1 - value), 0),
                  child: LiveGlass(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GiftArtwork(
                            name: gift.name,
                            url: gift.imageUrl,
                            size: 24,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Text(
                              '${gift.senderName} envió ${gift.name} ×${gift.quantity}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (!reduced)
                Center(
                  child: Transform.scale(
                    scale: .92 + value * .14,
                    child: GiftArtwork(
                      name: gift.name,
                      url: gift.imageUrl,
                      size: 76,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
