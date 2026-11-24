import '../../../../core/config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/constants/enum_codec.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/network/storage_repository.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/seller_onboarding_provider.dart';
import '../../../../core/providers/store_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/v4/store_paused_widgets.dart';
import '../../../../core/v4/v4_providers.dart' show storePausedProvider;
import '../../../../core/v4/v4_widgets.dart' show v4Confirm, v4Snack;
import '../models/catalog_mock_data.dart';
import '../models/catalog_models.dart';
import '../widgets/measurements_editor.dart';

/// Publicar / editar producto. Las fotos se suben en dos pasos en el backend
/// (POST /storage/upload-multiple, context: products); aquí son mock.
class ProductFormScreen extends ConsumerStatefulWidget {
  final Product? productToEdit;

  const ProductFormScreen({super.key, this.productToEdit});

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  static const _maxImages = 5;

  final _formKey = GlobalKey<FormState>();
  final List<String> _images = [];
  final List<_VariantFields> _variants = [];

  late final TextEditingController _titleCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _greetingCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stockCtrl;

  /// Valor de compra / capital por unidad (`costPrice`, opcional y privado).
  late final TextEditingController _costCtrl;
  late String _categoryId;
  String? _subcategoryId;
  late BolivianDepartment _department;
  late bool _isActive;
  ProductMeasurements? _measurements;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.productToEdit;
    _titleCtrl = TextEditingController(text: p?.title ?? '');
    _priceCtrl = TextEditingController(text: p == null ? '' : _plainNumber(p.price));
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _greetingCtrl = TextEditingController(text: p?.chatGreeting ?? '');
    _cityCtrl = TextEditingController(text: p?.city ?? '');
    _stockCtrl = TextEditingController(text: p?.stockAvailable.toString() ?? '1');
    _costCtrl = TextEditingController(text: p?.costPrice == null ? '' : _plainNumber(p!.costPrice!));
    final categories = ref.read(categoriesProvider);
    _categoryId = (p?.categoryId.isNotEmpty ?? false)
        ? p!.categoryId
        : (categories.isEmpty ? '' : categories.first.id);
    _subcategoryId = (p?.subcategoryId.isNotEmpty ?? false) ? p!.subcategoryId : null;
    // Producto nuevo: el departamento y la ciudad de la tienda (antes
    // arrancaba siempre en Santa Cruz).
    final store = ref.read(storeProfileProvider);
    _department = p == null
        ? store.department
        : BolivianDepartment.values.firstWhere(
            (d) => d.label == p.department || d.api == p.department,
            orElse: () => store.department,
          );
    if (p == null && _cityCtrl.text.isEmpty) _cityCtrl.text = store.city;
    _isActive = p?.status != ProductStatus.paused;
    _measurements = p?.measurements;
    if (p != null) _images.addAll(p.imageUrls);
    for (final variant in p?.productVariants ?? const <ProductVariant>[]) {
      _variants.add(_VariantFields(variant));
    }
    _initialSnapshot = _snapshot();
  }

  /// Para preguntar antes de salir con cambios sin guardar.
  late final String _initialSnapshot;
  String _snapshot() => [
        _titleCtrl.text, _priceCtrl.text, _descCtrl.text, _greetingCtrl.text, _cityCtrl.text, _stockCtrl.text,
        _costCtrl.text, _images.join('|'), _categoryId, _subcategoryId ?? '', _department.name,
        _measurements?.sizes.toString() ?? '',
        for (final variant in _variants) ...[variant.size.text, variant.price.text, variant.stock.text],
      ].join('\u0001');

  Future<bool> _confirmDiscard() async {
    if (_saving || _snapshot() == _initialSnapshot) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Salir sin guardar?'),
        content: const Text('Se pierden los cambios de este producto.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Seguir editando')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Salir')),
        ],
      ),
    );
    return ok ?? false;
  }

  String _plainNumber(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  @override
  void dispose() {
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    _costCtrl.dispose();
    _descCtrl.dispose();
    _greetingCtrl.dispose();
    _cityCtrl.dispose();
    _stockCtrl.dispose();
    for (final variant in _variants) { variant.dispose(); }
    super.dispose();
  }

  bool _uploading = false;

  /// Mock: imagen de ejemplo. API: elegir foto → POST /storage/upload
  /// (context=products) → se guarda la URL (máx. 5 por producto).
  Future<void> _pickMockImage() async {
    if (_images.length >= _maxImages || _uploading) return;
    HapticFeedback.lightImpact();
    if (AppEnv.useMock) {
      setState(() {
        _images.add('https://picsum.photos/seed/jota-${DateTime.now().millisecondsSinceEpoch}/500/500');
      });
      return;
    }
    final file = await pickPhoto();
    if (file == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      final url = await ref.read(storageRepositoryProvider).upload(file, UploadContext.products);
      if (mounted) setState(() => _images.add(url));
    } catch (e) {
      if (mounted) {
        // 413: "File too large" (máx. 5 MB) · 429: demasiadas subidas.
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
    if (mounted) setState(() => _uploading = false);
  }

  /// Acepta `1250`, `1250.5`, `1.250,50` y `1250,50`.
  double? _parsePrice(String raw) {
    var text = raw.trim().replaceAll(' ', '');
    if (text.contains(',')) {
      text = text.replaceAll('.', '').replaceAll(',', '.');
    } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(text)) {
      text = text.replaceAll('.', '');
    }
    return double.tryParse(text);
  }

  String _maxPriceMessage(num max) =>
      'El precio máximo por producto es ${formatBs(max).substring(3)} Bs';

  Future<void> _save() async {
    if (_saving) return;
    await ref.read(appConfigProvider.future);
    if (!mounted || _saving || ref.read(storePausedProvider)) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      // Antes no decía nada (por ejemplo, una medida fuera de rango).
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Revisa los campos marcados en rojo')),
      );
      return;
    }
    if (_images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agrega al menos una foto')),
      );
      return;
    }
    setState(() => _saving = true);

    final existing = widget.productToEdit;
    final status = _isActive ? ProductStatus.active : ProductStatus.paused;
    final notifier = ref.read(productsProvider.notifier);
    final data = Product(
      id: existing?.id ?? 'p${DateTime.now().millisecondsSinceEpoch}',
      title: _titleCtrl.text.trim(),
      price: _parsePrice(_priceCtrl.text)!,
      imageUrls: List.of(_images),
      sellerId: existing?.sellerId ?? CatalogMockData.currentSellerId,
      categoryId: _categoryId,
      // CreateProductDto exige subcategoryId (las subcategorías vienen de GET /categories).
      subcategoryId: _subcategoryId ?? existing?.subcategoryId ?? 'sub_$_categoryId',
      department: _department.label,
      city: _cityCtrl.text.trim(),
      stockAvailable: int.parse(_stockCtrl.text.trim()),
      status: status,
      activeOffer: existing?.activeOffer,
      description: _descCtrl.text.trim(),
      chatGreeting: _greetingCtrl.text.trim().isEmpty ? null : _greetingCtrl.text.trim(),
      variants: existing?.variants ?? const [],
      productVariants: [
        for (final variant in _variants)
          ProductVariant(
            id: variant.id,
            size: variant.size.text.trim().isEmpty ? null : variant.size.text.trim(),
            price: _parsePrice(variant.price.text),
            stockAvailable: int.parse(variant.stock.text.trim()),
          ),
      ],
      isNew: existing == null,
      // Solo si la subcategoría admite medidas (ropa y calzado).
      measurements: CatalogMockData.fieldsFor(_subcategoryId ?? existing?.subcategoryId, _categoryId).isEmpty ? null : _measurements,
      publishedAt: existing?.publishedAt ?? DateTime.now(),
      viewCount: existing?.viewCount ?? 0,
      // Vacío = sin valor de compra (al editar se manda `costPrice: null`).
      costPrice: _parsePrice(_costCtrl.text),
      commissionPercentage: existing?.commissionPercentage,
    );
    // POST /products (siempre ACTIVE) o PATCH /products/:id (+ /status).
    final error = existing == null
        ? await notifier.create(data.copyWith(status: ProductStatus.active))
        : await notifier.saveEdits(data, previousStatus: existing.status);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      // Ej.: "Debes tener el KYC aprobado antes de publicar productos."
      v4Snack(context, error);
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text(existing == null ? 'Producto publicado' : 'Cambios guardados')),
    );
  }

  Future<void> _deleteProduct(Product product) async {
    final confirmed = await v4Confirm(
      context,
      title: '¿Eliminar producto?',
      message: 'Se eliminará «${product.title}» de tu tienda.',
      confirm: 'Eliminar',
      destructive: true,
    );
    if (!confirmed || !mounted || _saving) return;
    setState(() => _saving = true);
    final error = await ref.read(productsProvider.notifier).delete(product.id);
    if (!mounted) return;
    setState(() => _saving = false);
    v4Snack(context, error, 'Producto eliminado');
    if (error == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.productToEdit;
    final isEditing = product != null;
    if (ref.watch(storePausedProvider)) {
      return StorePausedScreen(
        title: isEditing ? 'Editar producto' : 'Publicar producto',
        explanation: 'Activa tu plan para publicar o editar productos.',
        action: product == null ? null : TextButton(
          onPressed: _saving ? null : () => _deleteProduct(product),
          child: const Text('Eliminar producto'),
        ),
      );
    }
    final textTheme = Theme.of(context).textTheme;

    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: Text(text, style: textTheme.labelMedium),
        );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmDiscard() && mounted) navigator.pop();
      },
      child: Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Editar producto' : 'Publicar producto')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            Text('Fotos', style: textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Hasta $_maxImages fotos. La primera es la portada.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _images.length < _maxImages ? _images.length + 1 : _maxImages,
                separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
                itemBuilder: (context, index) {
                  if (index == _images.length) {
                    return Semantics(
                      button: true,
                      label: 'Agregar foto',
                      child: InkWell(
                        onTap: _pickMockImage,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Ink(
                          width: 96,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: AppColors.primary),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add_a_photo_outlined, color: AppColors.primaryDark),
                              const SizedBox(height: AppSpacing.xs),
                              Text('Agregar', style: textTheme.labelMedium?.copyWith(color: AppColors.primaryDark)),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: AppNetworkImage(url: _images[index], width: 96, height: 96, iconSize: 24),
                      ),
                      if (index == 0)
                        Positioned(
                          left: AppSpacing.xs,
                          bottom: AppSpacing.xs,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.secondary,
                              borderRadius: BorderRadius.circular(AppRadius.full),
                            ),
                            child: Text(
                              'Portada',
                              style: textTheme.labelMedium?.copyWith(color: AppColors.textInverse, fontSize: 10),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: IconButton(
                          tooltip: 'Quitar foto',
                          onPressed: () => setState(() => _images.removeAt(index)),
                          icon: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(color: AppColors.scrim, shape: BoxShape.circle),
                            child: const Icon(Icons.close, size: 14, color: AppColors.textInverse),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            label('Título'),
            TextFormField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 80,
              decoration: const InputDecoration(
                hintText: 'Ej. Licuadora Oster 10 velocidades',
                errorMaxLines: 3,
              ),
              validator: (v) => (v == null || v.trim().length < 5) ? 'Escribe un título de al menos 5 caracteres' : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      label('Precio'),
                      TextFormField(
                        controller: _priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(prefixText: 'Bs ', hintText: '0'),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final price = _parsePrice(v ?? '');
                          if (price == null || !price.isFinite || price <= 0) return 'Precio inválido';
                          final max = ref.read(appConfigProvider).value?.maxProductPrice ?? 30000;
                          if (price > max) return _maxPriceMessage(max);
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      label('Stock'),
                      TextFormField(
                        controller: _stockCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        validator: (v) => int.tryParse(v ?? '') == null ? 'Requerido' : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            label('Valor de compra por unidad (opcional)'),
            TextFormField(
              controller: _costCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                prefixText: 'Bs ',
                hintText: 'Lo que te costó cada unidad',
                helperText: 'Solo lo ves tú. No sale en el catálogo ni en las compras.',
              ),
              onChanged: (_) => setState(() {}),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                final cost = _parsePrice(v);
                if (cost == null || cost < 0) return 'Valor inválido';
                if ((cost * 100).roundToDouble() != cost * 100) return 'Máximo 2 decimales';
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            _ProfitPreview(
              price: _parsePrice(_priceCtrl.text),
              cost: _parsePrice(_costCtrl.text),
              commission: widget.productToEdit?.commissionPercentage ?? ref.watch(storePlanProvider).commission,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_variants.isNotEmpty) label('Variantes'),
            for (final variant in _variants)
              Padding(
                key: ObjectKey(variant),
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(controller: variant.size, decoration: const InputDecoration(labelText: 'Talla de la variante')),
                    TextFormField(
                      controller: variant.stock,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Stock de la variante'),
                      validator: (value) => (int.tryParse(value?.trim() ?? '') ?? -1) < 0 ? 'Stock inválido' : null,
                    ),
                    TextFormField(
                      controller: variant.price,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Precio de la variante', prefixText: 'Bs '),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final price = _parsePrice(value);
                        if (price == null || !price.isFinite || price <= 0) return 'Precio inválido';
                        final max = ref.read(appConfigProvider).value?.maxProductPrice ?? 30000;
                        return price > max ? _maxPriceMessage(max) : null;
                      },
                    ),
                    if (variant.id == null)
                      TextButton(
                        onPressed: () {
                          setState(() => _variants.remove(variant));
                          WidgetsBinding.instance.addPostFrameCallback((_) => variant.dispose());
                        },
                        child: const Text('Quitar variante'),
                      ),
                  ],
                ),
              ),
            OutlinedButton.icon(
              onPressed: () => setState(() => _variants.add(_VariantFields(const ProductVariant(stockAvailable: 0)))),
              icon: const Icon(Icons.add),
              label: const Text('Agregar variante'),
            ),
            const SizedBox(height: AppSpacing.lg),
            label('Categoría'),
            DropdownButtonFormField<String>(
              initialValue: ref.watch(categoriesProvider).any((c) => c.id == _categoryId) ? _categoryId : null,
              hint: const Text('Elige una categoría'),
              validator: (v) => v == null ? 'Elige una categoría' : null,
              items: [
                for (final c in ref.watch(categoriesProvider))
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() {
                _categoryId = v ?? _categoryId;
                _subcategoryId = null;
              }),
            ),
            // Subcategoría (obligatoria en el backend) cuando la categoría las tiene.
            Builder(builder: (context) {
              final subs = [
                for (final c in ref.watch(categoriesProvider))
                  if (c.id == _categoryId) ...c.subcategories,
              ];
              if (subs.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: DropdownButtonFormField<String>(
                  initialValue: subs.any((s) => s.id == _subcategoryId) ? _subcategoryId : null,
                  hint: const Text('Elige una subcategoría'),
                  validator: (v) => v == null ? 'Elige una subcategoría' : null,
                  items: [for (final s in subs) DropdownMenuItem(value: s.id, child: Text(s.name))],
                  onChanged: (v) => setState(() => _subcategoryId = v),
                ),
              );
            }),
            Builder(builder: (context) {
              final fields = CatalogMockData.fieldsFor(_subcategoryId ?? widget.productToEdit?.subcategoryId, _categoryId);
              if (fields.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg),
                child: MeasurementsEditor(
                  key: ValueKey(fields.map((f) => f.key).join()),
                  fields: fields,
                  initial: _measurements,
                  onChanged: (m) => _measurements = m,
                ),
              );
            }),
            const SizedBox(height: AppSpacing.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      label('Departamento'),
                      DropdownButtonFormField<BolivianDepartment>(
                        initialValue: _department,
                        isExpanded: true,
                        items: [
                          for (final d in BolivianDepartment.values)
                            DropdownMenuItem(value: d, child: Text(d.label)),
                        ],
                        onChanged: (v) => setState(() => _department = v ?? _department),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      label('Ciudad'),
                      TextFormField(
                        controller: _cityCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(hintText: 'Ej. Montero'),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            label('Mensaje automático para el comprador'),
            TextFormField(
              controller: _greetingCtrl,
              maxLength: 500,
              maxLines: 3,
              decoration: const InputDecoration(
                helperText: 'Opcional. Se envía al iniciar el chat del producto.',
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _greetingCtrl,
              builder: (context, value, _) => value.text.trim().isEmpty
                  ? const SizedBox.shrink()
                  : ListTile(title: const Text('Vista previa'), subtitle: Text(value.text.trim())),
            ),
            const SizedBox(height: AppSpacing.lg),
            label('Descripción'),
            TextFormField(
              controller: _descCtrl,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Estado, garantía, qué incluye, medidas...',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // POST /products siempre crea ACTIVE; pausar/reactivar es
            // PATCH /products/:id/status (solo al editar).
            if (widget.productToEdit != null)
            SwitchListTile(
              value: _isActive,
              onChanged: (v) {
                if (v && widget.productToEdit?.status != ProductStatus.active) {
                  final blocker = ref.read(sellerReadinessProvider).publishBlocker;
                  if (blocker != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(blocker)));
                    return;
                  }
                  final limit = ref.read(storePlanProvider).productLimit;
                  final active = ref.read(myProductsProvider).where((p) => p.status == ProductStatus.active).length;
                  if (limit != null && active >= limit) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Has alcanzado el límite de productos activos de tu plan actual')),
                    );
                    return;
                  }
                }
                setState(() => _isActive = v);
              },
              contentPadding: EdgeInsets.zero,
              title: Text('Visible en el catálogo', style: textTheme.labelLarge),
              subtitle: Text(
                _isActive ? 'Los compradores lo pueden ver y comprar' : 'Pausado: nadie lo ve hasta que lo actives',
                style: textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.md, AppSpacing.margin, AppSpacing.md),
        child: SafeArea(
          top: false,
          child: PrimaryButton(
            text: isEditing ? 'Guardar cambios' : 'Publicar producto',
            isLoading: _saving,
            onPressed: _save,
          ),
        ),
      ),
      ),
    );
  }
}

/// «Ganas Bs X por unidad» en vivo: `price − comisión del plan − costPrice`
/// (al precio de lista, sin oferta; igual que `unitProfit` del backend).
class _ProfitPreview extends StatelessWidget {
  const _ProfitPreview({required this.price, required this.cost, required this.commission});
  final double? price;
  final double? cost;
  final double commission;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = price;
    if (p == null || p <= 0) return const SizedBox.shrink();
    final profit = ProductProfit.calc(price: p, costPrice: cost, commissionPercent: commission);
    final unitProfit = profit.unitProfit;
    final (bg, fg, icon, text) = unitProfit == null
        ? (
            AppColors.surfaceContainerLow,
            AppColors.textSecondary,
            Icons.info_outline,
            'Recibes ${formatBs(profit.unitNet)} por unidad (comisión ${_pct(commission)} %). '
                'Carga el valor de compra para ver tu ganancia.',
          )
        : profit.isLoss
            ? (
                AppColors.errorLight,
                AppColors.errorDark,
                Icons.trending_down,
                'Pierdes ${formatBs(-unitProfit)} por unidad. Recibes ${formatBs(profit.unitNet)} tras la comisión de ${_pct(commission)} %.',
              )
            : (
                AppColors.successLight,
                AppColors.successDark,
                Icons.trending_up,
                'Ganas ${formatBs(unitProfit)} por unidad (margen ${_pct(profit.marginPercent ?? 0)} %). '
                    'Recibes ${formatBs(profit.unitNet)} tras la comisión de ${_pct(commission)} %.',
              );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: textTheme.bodySmall?.copyWith(color: fg))),
        ],
      ),
    );
  }

  static String _pct(double v) => v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

class _VariantFields {
  _VariantFields(ProductVariant variant)
      : id = variant.id,
        size = TextEditingController(text: variant.size ?? ''),
        stock = TextEditingController(text: variant.stockAvailable.toString()),
        price = TextEditingController(text: variant.price?.toString() ?? '');

  final String? id;
  final TextEditingController size;
  final TextEditingController stock;
  final TextEditingController price;

  void dispose() {
    size.dispose();
    stock.dispose();
    price.dispose();
  }
}
