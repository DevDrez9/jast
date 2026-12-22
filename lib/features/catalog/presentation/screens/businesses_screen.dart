import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/json_utils.dart';
import '../../../../core/network/storage_repository.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../models/catalog_models.dart';
import '../models/catalog_mock_data.dart';

const _path = '/stores/me/businesses';
final businessesProvider = FutureProvider.autoDispose<List<StoreBusiness>>((
  ref,
) async {
  if (AppEnv.useMock) return const [];
  return asJsonList(
    await ref.watch(apiClientProvider).get(_path),
  ).map(StoreBusiness.fromJson).toList();
});
const _icons = {
  'shirt': (Icons.checkroom, 'Ropa'),
  'sparkles': (Icons.auto_awesome, 'Belleza'),
  'bag': (Icons.shopping_bag_outlined, 'Bolsos'),
  'shoe': (Icons.directions_walk, 'Calzado'),
  'home': (Icons.home_outlined, 'Hogar'),
  'phone': (Icons.smartphone, 'Tecnología'),
  'food': (Icons.restaurant, 'Comida'),
  'toy': (Icons.toys_outlined, 'Juguetes'),
  'tools': (Icons.build_outlined, 'Herramientas'),
  'store': (Icons.storefront, 'Tienda'),
};
const _colors = {
  'berry': 'Vino',
  'pink': 'Rosa',
  'purple': 'Morado',
  'brown': 'Café',
  'teal': 'Turquesa',
  'blue': 'Azul',
  'orange': 'Naranja',
};

class BusinessAvatar extends StatelessWidget {
  const BusinessAvatar(this.item, {super.key});
  final StoreBusiness item;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 24,
    backgroundColor: AppColors.business(item.color),
    child: item.logoUrl?.isNotEmpty == true
        ? ClipOval(
            child: AppNetworkImage(url: item.logoUrl!, width: 48, height: 48),
          )
        : Icon(
            (_icons[item.icon] ?? _icons['store']!).$1,
            color: AppColors.textInverse,
          ),
  );
}

class BusinessesScreen extends ConsumerStatefulWidget {
  const BusinessesScreen({super.key});
  @override
  ConsumerState<BusinessesScreen> createState() => _BusinessesState();
}

class _BusinessesState extends ConsumerState<BusinessesScreen> {
  bool busy = false;
  Future<void> mutate(Future<dynamic> Function(ApiClient) action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action(ref.read(apiClientProvider));
      if (mounted) {
        ref.invalidate(businessesProvider);
        ref.invalidate(publicStoreProvider(CatalogMockData.currentSellerId));
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(apiErrorText(e))));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit([StoreBusiness? b]) async {
    final body = await Navigator.of(
      context,
    ).push<Map<String, dynamic>>(MaterialPageRoute(builder: (_) => _Editor(b)));
    if (body != null && mounted)
      await mutate(
        (api) => b == null
            ? api.post(_path, data: body)
            : api.patch('$_path/${b.id}', data: body),
      );
  }

  Future<void> remove(StoreBusiness b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('¿Eliminar «${b.name}»?'),
        content: const Text('Sus productos quedarán en la tienda sin negocio.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      HapticFeedback.mediumImpact();
      await mutate((api) => api.delete('$_path/${b.id}'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(businessesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mis negocios')),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: busy || state.isLoading,
          child: state.when(
            loading: () => const ListRowSkeleton(),
            error: (e, _) => ErrorState.fromError(
              e,
              onRetry: () => ref.invalidate(businessesProvider),
            ),
            data: (items) => Column(
              children: [
                if (busy || state.isLoading) const LinearProgressIndicator(),
                Expanded(
                  child: items.isEmpty
                      ? EmptyState(
                          icon: Icons.storefront_outlined,
                          title: 'Aún no tienes negocios',
                          message: 'Agrupa productos dentro de tu tienda.',
                          actionText: 'Crear negocio',
                          onAction: () => edit(),
                        )
                      : ReorderableListView.builder(
                          buildDefaultDragHandles: false,
                          itemCount: items.length,
                          onReorder: (from, to) {
                            final ids = items.map((b) => b.id).toList();
                            ids.insert(
                              to > from ? to - 1 : to,
                              ids.removeAt(from),
                            );
                            HapticFeedback.selectionClick();
                            mutate(
                              (api) =>
                                  api.put('$_path/order', data: {'ids': ids}),
                            );
                          },
                          itemBuilder: (context, i) {
                            final b = items[i];
                            return ListTile(
                              key: ValueKey(b.id),
                              leading: BusinessAvatar(b),
                              title: Text(b.name),
                              onTap: () => edit(b),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Eliminar negocio',
                                    onPressed: () => remove(b),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                  ReorderableDragStartListener(
                                    index: i,
                                    child: const Tooltip(
                                      message: 'Arrastra para ordenar',
                                      child: SizedBox.square(
                                        dimension: 48,
                                        child: Icon(Icons.drag_handle),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                if (items.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.margin),
                    child: items.length >= 5
                        ? const Text('Alcanzaste el máximo de 5 negocios.')
                        : PrimaryButton(
                            text: 'Crear negocio',
                            onPressed: () => edit(),
                          ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor(this.item);
  final StoreBusiness? item;
  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.item?.name);
  late final description = TextEditingController(
    text: widget.item?.description,
  );
  late String color = _colors.containsKey(widget.item?.color)
      ? widget.item!.color
      : 'berry';
  late String icon = _icons.containsKey(widget.item?.icon)
      ? widget.item!.icon
      : 'store';
  late String? logo = widget.item?.logoUrl;
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    setState(() => busy = true);
    try {
      final file = await pickPhoto();
      if (file == null) return;
      if (await file.length() > 5 * 1024 * 1024)
        throw const FormatException('El logo supera los 5 MB.');
      if (mounted)
        logo = await ref
            .read(storageRepositoryProvider)
            .upload(file, UploadContext.profiles);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e is FormatException ? e.message : apiErrorText(e)),
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void save() {
    if (!form.currentState!.validate()) return;
    Navigator.pop(context, <String, dynamic>{
      'name': name.text.trim(),
      'description': description.text.trim().isEmpty
          ? null
          : description.text.trim(),
      'logoUrl': logo,
      'color': color,
      'icon': icon,
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.item == null ? 'Crear negocio' : 'Editar negocio'),
    ),
    body: SafeArea(
      child: AbsorbPointer(
        absorbing: busy,
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.margin),
            children: [
              Center(
                child: BusinessAvatar(
                  StoreBusiness(
                    id: '',
                    name: name.text,
                    color: color,
                    icon: icon,
                    logoUrl: logo,
                  ),
                ),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton(
                    onPressed: pick,
                    child: Text(logo == null ? 'Agregar logo' : 'Cambiar logo'),
                  ),
                  if (logo != null)
                    TextButton(
                      onPressed: () => setState(() => logo = null),
                      child: const Text('Quitar logo'),
                    ),
                ],
              ),
              const Text('Nombre'),
              TextFormField(
                controller: name,
                maxLength: 40,
                validator: (v) =>
                    (v ?? '').trim().runes.length < 2 ||
                        (v ?? '').trim().runes.length > 40
                    ? 'Usa entre 2 y 40 caracteres'
                    : null,
              ),
              const Text('Descripción (opcional)'),
              TextFormField(
                controller: description,
                maxLength: 200,
                maxLines: 3,
                validator: (v) => (v ?? '').runes.length > 200
                    ? 'Máximo 200 caracteres'
                    : null,
              ),
              const Text('Color'),
              Wrap(
                children: [
                  for (final e in _colors.entries)
                    IconButton(
                      tooltip: e.value,
                      isSelected: color == e.key,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => color = e.key);
                      },
                      icon: CircleAvatar(
                        backgroundColor: AppColors.business(e.key),
                        child: color == e.key
                            ? const Icon(
                                Icons.check,
                                color: AppColors.textInverse,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Text('Icono'),
              Wrap(
                children: [
                  for (final e in _icons.entries)
                    IconButton(
                      tooltip: e.value.$2,
                      isSelected: icon == e.key,
                      color: icon == e.key
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => icon = e.key);
                      },
                      icon: Icon(e.value.$1),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(text: 'Guardar', isLoading: busy, onPressed: save),
            ],
          ),
        ),
      ),
    ),
  );
}
