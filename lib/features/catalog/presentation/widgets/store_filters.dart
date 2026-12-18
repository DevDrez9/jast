import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/catalog_models.dart';

bool matchesStoreProduct(Product product, String query, String? categoryId, String? subcategoryId) =>
    (categoryId == null || categoryId == product.categoryId) &&
    (subcategoryId == null || subcategoryId == product.subcategoryId) &&
    product.title.toLowerCase().contains(query.trim().toLowerCase());

class StoreFilters extends ConsumerWidget {
  const StoreFilters({
    super.key,
    required this.products,
    required this.controller,
    required this.category,
    required this.subcategory,
    required this.onQuery,
    required this.onCategory,
  });

  final List<Product> products;
  final TextEditingController controller;
  final String? category;
  final String? subcategory;
  final ValueChanged<String> onQuery;
  final void Function(String?, String?) onCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tree = ref.watch(categoriesProvider);
    final categories = {for (final p in products) p.categoryId};
    final subs = {for (final p in products) p.subcategoryId};
    return Column(children: [
      TextField(
        controller: controller,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Buscar en esta tienda',
        ),
        onChanged: onQuery,
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(spacing: AppSpacing.sm, children: [
            for (final c in tree) ...[
              if (categories.contains(c.id) || c.subcategories.any((s) => subs.contains(s.id)))
                ChoiceChip(
                  label: Text(c.name),
                  selected: category == c.id,
                  onSelected: (yes) => onCategory(yes ? c.id : null, null),
                ),
              for (final s in c.subcategories)
                if (subs.contains(s.id))
                  ChoiceChip(
                    label: Text(s.name),
                    selected: subcategory == s.id,
                    onSelected: (yes) => onCategory(null, yes ? s.id : null),
                  ),
            ],
          ]),
        ),
      ),
    ]);
  }
}
