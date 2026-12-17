import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_network_image.dart';

class ChatAvatar extends StatelessWidget {
  const ChatAvatar({super.key, required this.name, required this.url, required this.radius});

  final String name;
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final src = url?.trim();
    final label = name.trim();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.surface,
      child: src == null || src.isEmpty
          ? Text(label.isEmpty ? '?' : String.fromCharCode(label.runes.first).toUpperCase(),
              style: TextStyle(fontSize: radius * .75, fontWeight: FontWeight.bold))
          : ClipOval(
              child: AppNetworkImage(url: src, width: radius * 2, height: radius * 2, iconSize: radius),
            ),
    );
  }
}
