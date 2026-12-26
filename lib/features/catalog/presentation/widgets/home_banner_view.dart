import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dto/home_banner.dart';
import '../../../../core/providers/home_banner_provider.dart';
import '../../../../core/theme/app_spacing.dart';

class HomeBannerView extends ConsumerWidget {
  const HomeBannerView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homeBannerProvider);
    final banner = state.asData?.value;
    if (banner == null || !banner.endsAt.isAfter(DateTime.now())) {
      return const SizedBox.shrink();
    }
    return _ExpiringBanner(key: ValueKey(banner.endsAt), banner: banner);
  }
}

class _ExpiringBanner extends StatefulWidget {
  const _ExpiringBanner({super.key, required this.banner});

  final HomeBanner banner;

  @override
  State<_ExpiringBanner> createState() => _ExpiringBannerState();
}

class _ExpiringBannerState extends State<_ExpiringBanner> {
  late final Timer _expiry;
  bool _expired = false;

  @override
  void initState() {
    super.initState();
    _expiry = Timer(widget.banner.endsAt.difference(DateTime.now()), () {
      setState(() => _expired = true);
    });
  }

  @override
  void dispose() {
    _expiry.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_expired || !widget.banner.endsAt.isAfter(DateTime.now())) {
      return const SizedBox.shrink();
    }
    return HomeBannerArtwork(
      imageUrl: widget.banner.imageUrl,
      margin: const EdgeInsets.all(AppSpacing.margin),
      semanticLabel: 'Anuncio de Jast',
    );
  }
}

class HomeBannerArtwork extends StatelessWidget {
  const HomeBannerArtwork({
    super.key,
    required this.imageUrl,
    this.margin = EdgeInsets.zero,
    this.semanticLabel,
    this.loading = const SizedBox.shrink(),
    this.failure = const SizedBox.shrink(),
  });

  final String imageUrl;
  final EdgeInsets margin;
  final String? semanticLabel;
  final Widget loading;
  final Widget failure;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) return failure;
    final ImageProvider image;
    try {
      // En modo demo la foto subida se conserva en memoria.
      image = imageUrl.startsWith('data:')
          ? MemoryImage(UriData.parse(imageUrl).contentAsBytes())
          : NetworkImage(imageUrl);
    } on FormatException {
      return failure;
    }
    return Image(
      key: ValueKey(imageUrl),
      image: image,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => failure,
      frameBuilder: (_, child, frame, _) {
        if (frame == null) return loading;
        return Padding(
          padding: margin,
          child: Semantics(
            container: true,
            image: true,
            label: semanticLabel,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: AspectRatio(aspectRatio: homeBannerAspectRatio, child: child),
            ),
          ),
        );
      },
    );
  }
}
