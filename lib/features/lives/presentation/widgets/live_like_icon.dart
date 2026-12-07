import 'package:flutter/material.dart';

class LiveLikeIcon extends StatelessWidget {
  const LiveLikeIcon({super.key, this.size, this.color});

  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ImageIcon(
    const AssetImage('assets/lives/kantuta_silhouette.png'),
    size: size,
    color: color,
  );
}

class LiveLikeFlower extends StatelessWidget {
  const LiveLikeFlower({super.key, this.size});

  final double? size;

  @override
  Widget build(BuildContext context) {
    final dimension = size ?? IconTheme.of(context).size ?? 24.0;
    return Image.asset(
      'assets/lives/kantuta.png',
      width: dimension,
      height: dimension,
      excludeFromSemantics: true,
    );
  }
}
