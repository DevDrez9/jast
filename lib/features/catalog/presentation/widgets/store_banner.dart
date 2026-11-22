import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_network_image.dart';

class StoreBanner extends StatelessWidget {
  const StoreBanner({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final source = url;
    return AspectRatio(
      aspectRatio: 3,
      child: switch (source) {
        null || '' => const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.secondary, AppColors.primary],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ),
          ),
        ),
        _ when source.startsWith('data:image/png;base64,') => Image.memory(
          base64Decode(source.substring('data:image/png;base64,'.length)),
          fit: BoxFit.cover,
        ),
        _ => AppNetworkImage(url: source),
      },
    );
  }
}
