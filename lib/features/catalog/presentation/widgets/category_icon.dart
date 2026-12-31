import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';

class CategoryIcon extends StatelessWidget {
  const CategoryIcon({
    super.key,
    required this.name,
    this.imageUrl,
    this.selected = false,
  });

  static const double diameter = 60;
  static const _icons = <String, IconData>{
    'ropa': Icons.checkroom_outlined,
    'calzado': Icons.directions_walk_outlined,
    'belleza': Icons.spa_outlined,
    'celular': Icons.smartphone_outlined,
    'computacion': Icons.computer_outlined,
    'pasteleria': Icons.cake_outlined,
    'comida': Icons.restaurant_outlined,
    'hogar': Icons.home_outlined,
    'mascota': Icons.pets_outlined,
    'auto': Icons.directions_car_outlined,
    'bebe': Icons.child_friendly_outlined,
    'juguete': Icons.toys_outlined,
    'deporte': Icons.sports_soccer_outlined,
    'libro': Icons.menu_book_outlined,
    'musica': Icons.music_note_outlined,
    'herramienta': Icons.handyman_outlined,
    'joyeria': Icons.diamond_outlined,
    'bolso': Icons.shopping_bag_outlined,
    'electro': Icons.electrical_services_outlined,
    'artesania': Icons.palette_outlined,
    'campamento': Icons.cabin_outlined,
    'servicio': Icons.miscellaneous_services_outlined,
  };

  final String name;
  final String? imageUrl;
  final bool selected;

  IconData get _fallbackIcon {
    if (name == 'Todos') return Icons.grid_view_rounded;
    final normalized = name.toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u');
    final words = normalized.split(RegExp(r'[^a-z]+'));
    for (final entry in _icons.entries) {
      if (words.any((word) => word.startsWith(entry.key))) return entry.value;
    }
    return Icons.category_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Icon(
        _fallbackIcon,
        color: selected ? AppColors.primary : AppColors.textSecondary,
        size: AppSpacing.xl,
      ),
    );
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        boxShadow: AppColors.cardShadow,
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: AppNetworkImage(
          url: imageUrl?.trim(),
          fit: BoxFit.contain,
          width: double.infinity,
          height: double.infinity,
          fallback: fallback,
        ),
      ),
    );
  }
}
