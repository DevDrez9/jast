import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/storage_repository.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../models/catalog_models.dart';

/// Árbol de categorías (ADMIN, diales 2/2/8): `POST/PATCH/DELETE /categories`
/// y sus subcategorías (`POST /categories/:id/subcategories`,
/// `PATCH/DELETE /categories/subcategories/:id`) con las medidas
/// obligatorias por talla.
class CategoryManagementScreen extends ConsumerWidget {
  const CategoryManagementScreen({super.key});

  void _say(BuildContext context, String? error, String ok) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? ok)));
  }

  Future<void> _editCategory(BuildContext context, WidgetRef ref, [Category? category]) async {
    final result = await showModalBottomSheet<Category>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CategoryForm(category: category),
    );
    if (result == null || !context.mounted) return;
    final error = await ref.read(categoriesProvider.notifier).save(result);
    if (context.mounted) _say(context, error, category == null ? 'Categoría creada' : 'Categoría actualizada');
  }

  Future<void> _deleteCategory(BuildContext context, WidgetRef ref, Category c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Eliminar ${c.name}?'),
        content: const Text('No se puede si tiene productos publicados.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = await ref.read(categoriesProvider.notifier).remove(c.id);
    if (context.mounted) _say(context, error, 'Categoría eliminada');
  }

  Future<void> _editSubcategory(BuildContext context, WidgetRef ref, Category c, [Subcategory? sub]) async {
    final result = await showModalBottomSheet<Subcategory>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SubcategoryForm(categoryId: c.id, subcategory: sub, withMeasurements: c.requiresMeasurements),
    );
    if (result == null || !context.mounted) return;
    final error = await ref.read(categoriesProvider.notifier).saveSubcategory(c.id, result, isNew: sub == null);
    if (context.mounted) _say(context, error, sub == null ? 'Subcategoría creada' : 'Subcategoría actualizada');
  }

  Future<void> _deleteSubcategory(BuildContext context, WidgetRef ref, Category c, Subcategory s) async {
    final error = await ref.read(categoriesProvider.notifier).removeSubcategory(c.id, s.id);
    if (context.mounted) _say(context, error, 'Subcategoría eliminada');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categorías'),
        actions: [
          IconButton(tooltip: 'Nueva categoría', icon: const Icon(Icons.add), onPressed: () => _editCategory(context, ref)),
        ],
      ),
      body: categories.isEmpty
          ? EmptyState(
              icon: Icons.category_outlined,
              title: 'Sin categorías',
              message: 'Crea la primera para que las tiendas puedan publicar.',
              actionText: 'Nueva categoría',
              onAction: () => _editCategory(context, ref),
            )
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              itemCount: categories.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final c = categories[i];
                final images = [c.imageUrl, for (final s in c.subcategories) s.imageUrl]
                    .where((url) => url.isNotEmpty).toList();
                return ExpansionTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: ZoomImage(
                      urls: c.imageUrl.isEmpty ? const [] : images,
                      child: AppNetworkImage(url: c.imageUrl, width: 44, height: 44),
                    ),
                  ),
                  title: Text(c.name, style: textTheme.titleMedium),
                  subtitle: Text(
                    [
                      '${c.subcategories.length} ${c.subcategories.length == 1 ? 'subcategoría' : 'subcategorías'}',
                      if (c.requiresMeasurements) 'exige medidas',
                    ].join(' · '),
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                  ),
                  children: [
                    for (final s in c.subcategories)
                      ListTile(
                        dense: true,
                        leading: s.imageUrl.isEmpty ? null : ZoomImage(
                          urls: images, index: images.indexOf(s.imageUrl),
                          child: AppNetworkImage(url: s.imageUrl, width: 44, height: 44),
                        ),
                        contentPadding: const EdgeInsets.only(left: AppSpacing.xxl, right: AppSpacing.sm),
                        title: Text(s.name),
                        subtitle: s.measurementFields.isEmpty ? null : Text('Medidas: ${s.measurementFields.join(', ')}'),
                        onTap: () => _editSubcategory(context, ref, c, s),
                        trailing: IconButton(
                          tooltip: 'Eliminar',
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () => _deleteSubcategory(context, ref, c, s),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.xxl, 0, AppSpacing.sm, AppSpacing.sm),
                      child: Row(
                        children: [
                          TextButton.icon(
                            onPressed: () => _editSubcategory(context, ref, c),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Subcategoría'),
                          ),
                          const Spacer(),
                          IconButton(tooltip: 'Editar', icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _editCategory(context, ref, c)),
                          IconButton(
                            tooltip: 'Eliminar categoría',
                            icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.errorDark),
                            onPressed: () => _deleteCategory(context, ref, c),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm({this.category});
  final Category? category;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  late final _name = TextEditingController(text: widget.category?.name ?? '');
  late String _imageUrl = widget.category?.imageUrl ?? '';
  late bool _measurements = widget.category?.requiresMeasurements ?? false;
  bool _uploading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// API: POST /storage/upload (context: categories).
  Future<void> _pickImage() async {
    if (AppEnv.useMock) {
      setState(() => _imageUrl = 'https://images.unsplash.com/photo-1556228453-efd6c1ff04f6?w=200&fit=crop');
      return;
    }
    try {
      final file = await pickPhoto();
      if (file == null || !mounted) return;
      setState(() => _uploading = true);
      final url = await ref.read(storageRepositoryProvider).upload(file, UploadContext.categories);
      if (mounted) setState(() => _imageUrl = url);
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorText(e));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _save() {
    final name = _name.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Escribe un nombre');
      return;
    }
    final c = widget.category;
    Navigator.of(context).pop(Category(
      id: c?.id ?? 'c${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      imageUrl: _imageUrl,
      subcategories: c?.subcategories ?? const [],
      requiresMeasurements: _measurements,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.category == null ? 'Nueva categoría' : 'Editar categoría', style: textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: AppNetworkImage(url: _imageUrl.isEmpty ? null : _imageUrl, width: 64, height: 64),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  _uploading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                      : TextButton.icon(onPressed: _pickImage, icon: const Icon(Icons.photo_outlined), label: const Text('Cambiar imagen')),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nombre')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _measurements,
                onChanged: (v) => setState(() => _measurements = v),
                title: const Text('Exige medidas por talla'),
                subtitle: const Text('Ropa y calzado: el producto debe traer las medidas de cada talla'),
              ),
              if (_error != null) Text(_error!, style: textTheme.bodySmall?.copyWith(color: AppColors.errorDark)),
              const SizedBox(height: AppSpacing.md),
              FilledButton(onPressed: _uploading ? null : _save, child: const Text('Guardar')),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubcategoryForm extends StatefulWidget {
  const _SubcategoryForm({required this.categoryId, this.subcategory, required this.withMeasurements});
  final String categoryId;
  final Subcategory? subcategory;
  final bool withMeasurements;

  @override
  State<_SubcategoryForm> createState() => _SubcategoryFormState();
}

class _SubcategoryFormState extends State<_SubcategoryForm> {
  late final _name = TextEditingController(text: widget.subcategory?.name ?? '');
  late final _fields = TextEditingController(text: widget.subcategory?.measurementFields.join(', ') ?? '');
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _fields.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Escribe un nombre');
      return;
    }
    // «Ancho de pecho, largo» → ancho_de_pecho, largo (snake_case del backend).
    final fields = [
      for (final f in _fields.text.split(','))
        if (f.trim().isNotEmpty) f.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
    ];
    Navigator.of(context).pop(Subcategory(
      id: widget.subcategory?.id ?? 's${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      categoryId: widget.categoryId,
      measurementFields: widget.withMeasurements ? fields : const [],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.subcategory == null ? 'Nueva subcategoría' : 'Editar subcategoría', style: textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.md),
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nombre')),
              if (widget.withMeasurements) ...[
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _fields,
                  decoration: const InputDecoration(
                    labelText: 'Medidas obligatorias',
                    helperText: 'Separadas por coma, por ejemplo: pecho, largo, manga',
                  ),
                ),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(_error!, style: textTheme.bodySmall?.copyWith(color: AppColors.errorDark)),
                ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(onPressed: _save, child: const Text('Guardar')),
            ],
          ),
        ),
      ),
    );
  }
}
