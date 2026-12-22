import 'businesses_screen.dart';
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
  static const _maxImages = 10;
  double? _progress;
  String? _businessId;
  static const _maxVariants = 100;
  static const _maxStoredPrice = 99999999.99;
  static final _variantId = RegExp(
    r'^(?:[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}|00000000-0000-0000-0000-000000000000|ffffffff-ffff-ffff-ffff-ffffffffffff)$',
    caseSensitive: false,
  );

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
  String? _audience;
  late BolivianDepartment _department;
  late bool _isActive;
  ProductMeasurements? _measurements;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.productToEdit;
    _businessId=p?.businessId;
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
    _audience = audienceLabels.containsKey(p?.audience) ? p?.audience : null;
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
    _isActive = p == null || p.status == ProductStatus.active;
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
        _costCtrl.text, _images.join('|'), _businessId ?? '', _categoryId, _subcategoryId ?? '', _department.name,
        _audience ?? '',
        _measurements?.sizes.toString() ?? '', _measurements?.notes ?? '',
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

  Future<void> _pickImages() async {
    if (_images.length >= _maxImages || _uploading) return;
    HapticFeedback.lightImpact();
    if (AppEnv.useMock) {
      setState(() {
        _images.add('https://picsum.photos/seed/jota-${DateTime.now().millisecondsSinceEpoch}/500/500');
      });
      return;
    }
    setState(() => _uploading = true);
    try {
      final remaining=_maxImages-_images.length;
      final files=await pickProductPhotos(remaining);
      if(!mounted || files.isEmpty)return;
      final storage=ref.read(storageRepositoryProvider);
      final errors=await uploadProductPhotos(files,remaining:remaining,
        send:(batch)=>storage.uploadMany(batch,UploadContext.products),
        progress:(urls,done,total){if(mounted)setState((){_images.addAll(urls);_progress=done/total;});});
      if(mounted && errors.isNotEmpty)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(errors.toSet().join(' '))));
    } catch (_) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No se pudieron elegir las fotos. Vuelve a intentarlo.')));
    } finally {
      if (mounted) setState(() { _uploading=false; _progress=null; });
    }
  }

  /// Acepta `1250`, `1250.5`, `1.250,50` y `1250,50`.
  double? _parsePrice(String raw) {
    var text = raw.trim().replaceAll(' ', '');
    if (text.contains(',')) {
      text = text.replaceAll('.', '').replaceAll(',', '.');
    } else if (RegExp(r'^[1-9]\d{0,2}(\.\d{3})+$').hasMatch(text)) {
      text = text.replaceAll('.', '');
    }
    return double.tryParse(text);
  }

  String _maxPriceMessage(num max) =>
      'El precio máximo por producto es ${formatBs(max).substring(3)} Bs';

  String? _validatePrice(String? raw, {bool optional = false, bool isCost = false}) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty) return optional ? null : 'Ingresa el precio';
    final value = _parsePrice(text);
    if (value == null || !value.isFinite || value < 0) {
      return isCost ? 'Valor de compra inválido' : 'Precio inválido';
    }
    if (optional && double.parse(value.toStringAsFixed(2)) != value) {
      return 'Máximo 2 decimales';
    }
    if (value > _maxStoredPrice) return 'Máximo 99.999.999,99 Bs';
    if (isCost) return null;
    final max = ref.read(appConfigProvider).value?.maxProductPrice ?? 30000;
    return value > max ? _maxPriceMessage(max) : null;
  }

  String? _validateStock(String? raw, int minimum) {
    final stock = int.tryParse(raw?.trim() ?? '', radix: 10);
    if (stock == null || stock < minimum) return 'Ingresa un stock entero de $minimum o más';
    return stock > 2147483647 ? 'Máximo 2147483647 unidades' : null;
  }

  String? _validateImages() {
    if (_uploading) return 'Espera a que termine la carga de la foto';
    if (_images.isEmpty) return 'Agrega al menos una foto';
    if (_images.length > _maxImages) return 'Máximo $_maxImages fotos';
    for (final image in _images) {
      final url = Uri.tryParse(image);
      if (url == null ||
          !const {'http', 'https'}.contains(url.scheme) ||
          url.host.isEmpty ||
          RegExp(r'\s').hasMatch(image)) {
        return 'Cada foto debe tener un enlace HTTP o HTTPS válido';
      }
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    await ref.read(appConfigProvider.future);
    if (!mounted || _saving || ref.read(storePausedProvider)) return;
    final form = _formKey.currentState;
    if (form == null) return;
    final invalidFields = form.validateGranularly();
    if (invalidFields.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Revisa los campos marcados en rojo')),
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final fields = invalidFields.where((field) => field.mounted).toList();
      if (fields.isEmpty) return;
      Offset position(FormFieldState<Object?> field) =>
          (field.context.findRenderObject()! as RenderBox).localToGlobal(Offset.zero);
      fields.sort((a, b) {
        final first = position(a);
        final second = position(b);
        final vertical = first.dy.compareTo(second.dy);
        return vertical == 0 ? first.dx.compareTo(second.dx) : vertical;
      });
      await Scrollable.ensureVisible(
        fields.first.context,
        alignment: 0.1,
        duration: const Duration(milliseconds: 250),
      );
      return;
    }
    final existing = widget.productToEdit;
    if (existing == null || (_isActive && existing.status == ProductStatus.paused)) {
      final blocker = ref.read(sellerReadinessProvider).publishBlocker;
      final limit = ref.read(storePlanProvider).productLimit;
      final active = ref.read(myProductsProvider).where((p) => p.status == ProductStatus.active).length;
      final message = blocker ?? (limit != null && active >= limit
          ? 'Has alcanzado el límite de productos activos de tu plan actual'
          : null);
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        return;
      }
    }
    setState(() => _saving = true);
    final status = existing?.status == ProductStatus.banned
        ? ProductStatus.banned
        : _isActive ? ProductStatus.active : ProductStatus.paused;
    final notifier = ref.read(productsProvider.notifier);
    final data = Product(
      id: existing?.id ?? 'p${DateTime.now().millisecondsSinceEpoch}',
      title: _titleCtrl.text.trim(),
      price: _parsePrice(_priceCtrl.text)!,
      imageUrls: List.of(_images),
      businessId:_businessId,
      clearBusiness:existing?.businessId!=null && _businessId==null,
      sellerId: existing?.sellerId ?? CatalogMockData.currentSellerId,
      categoryId: _categoryId,
      audience: _audience,
      // CreateProductDto exige subcategoryId (las subcategorías vienen de GET /categories).
      subcategoryId: _subcategoryId!,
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
      measurements: _measurements,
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
    final businesses=ref.watch(businessesProvider).value ?? const <StoreBusiness>[];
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
    final categories = ref.watch(categoriesProvider);
    final storeCategoryId = ref.watch(storeProfileProvider).storeCategoryId;
    final category = categories.where((c) => c.id == _categoryId).firstOrNull;
    final subs = category?.subcategories ?? const <Subcategory>[];
    final subcategory = subs.where((s) => s.id == _subcategoryId).firstOrNull;
    final measurementKeys = subcategory?.measurementFields ?? const <String>[];
    final hasMeasurements = measurementKeys.isNotEmpty ||
        (category?.requiresMeasurements ?? false) ||
        categories.any((c) => c.id == storeCategoryId && c.requiresMeasurements);
    final requiresMeasurements = hasMeasurements && ref.watch(AppFeatures.productMeasurementsRequired);
    final measurementFields = measurementKeys.isNotEmpty
        ? measurementKeys
        : hasMeasurements ? const ['largo', 'ancho'] : const <String>[];
    final savedVariantSizes = [
      for (final variant in product?.productVariants ?? const <ProductVariant>[])
        if (variant.size != null && variant.size!.isNotEmpty) variant.size!,
    ];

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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        child: Form(
          key: _formKey,
          child: ListBody(
          children: [
            FormField<Object>(
              validator: (_) => _validateImages(),
              builder: (field) => InputDecorator(
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  errorText: field.errorText,
                  errorMaxLines: 2,
                ),
                child: Text('Fotos (obligatorias)', style: textTheme.headlineSmall),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Hasta $_maxImages fotos. La primera es la portada.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 144,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _images.length < _maxImages ? _images.length + 1 : _images.length,
                separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
                itemBuilder: (context, index) {
                  if (index == _images.length) {
                    return Semantics(
                      button: true,
                      label: 'Agregar foto',
                      child: InkWell(
                        onTap: _uploading || _saving ? null : _pickImages,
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
                  return SizedBox(width:96,child:Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: AppNetworkImage(url: _images[index], width: 96, height: 96, iconSize: 24),
                      ),
                      Positioned(bottom:0,left:0,child:Row(children:[
                        IconButton(tooltip:'Mover a la izquierda',onPressed:index==0 || _saving || _uploading?null:()=>setState(()=>_images.insert(index-1,_images.removeAt(index))),icon:const Icon(Icons.arrow_back)),
                        IconButton(tooltip:'Mover a la derecha',onPressed:index==_images.length-1 || _saving || _uploading?null:()=>setState(()=>_images.insert(index+1,_images.removeAt(index))),icon:const Icon(Icons.arrow_forward)),
                      ])),
                      if(index>0)Positioned(left:0,top:0,child:IconButton.filled(tooltip:'Elegir portada',onPressed:_saving || _uploading?null:()=>setState(()=>_images.insert(0,_images.removeAt(index))),icon:const Icon(Icons.star_outline))),
                      if (index == 0)
                        Positioned(
                          left: AppSpacing.xs,
                          bottom: 48 + AppSpacing.xs,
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
                          onPressed: _saving || _uploading ? null : () => setState(() => _images.removeAt(index)),
                          icon: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(color: AppColors.scrim, shape: BoxShape.circle),
                            child: const Icon(Icons.close, size: 14, color: AppColors.textInverse),
                          ),
                        ),
                      ),
                    ],
                  ));
                },
              ),
            ),
            if(_uploading)LinearProgressIndicator(value:_progress,semanticsLabel:'Subiendo fotos'),
            if(businesses.isNotEmpty)...[
              label('Negocio'),
              DropdownButtonFormField<String>(isExpanded:true,
                initialValue:businesses.any((b)=>b.id==_businessId)?_businessId:'',
                items:[const DropdownMenuItem(value:'',child:Text('Sin negocio')),for(final b in businesses)DropdownMenuItem(value:b.id,child:Text(b.name,overflow:TextOverflow.ellipsis))],
                onChanged:(id)=>setState(()=>_businessId=id==''?null:id)),
            ],
            const SizedBox(height: AppSpacing.xl),
            label('Título (obligatorio)'),
            TextFormField(
              controller: _titleCtrl,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 80,
              decoration: const InputDecoration(
                hintText: 'Ej. Licuadora Oster 10 velocidades',
                errorMaxLines: 3,
              ),
              validator: (v) {
                final length = v?.trim().characters.length ?? 0;
                if (length < 5) return 'Escribe un título de al menos 5 caracteres';
                return length > 80 ? 'Máximo 80 caracteres' : null;
              },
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
                      label('Precio (obligatorio)'),
                      TextFormField(
                        controller: _priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(prefixText: 'Bs ', hintText: '0'),
                        onChanged: (_) => setState(() {}),
                        validator: _validatePrice,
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
                      label('Stock (obligatorio)'),
                      TextFormField(
                        controller: _stockCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        validator: (v) => _validateStock(v, 1),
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
              validator: (v) => _validatePrice(v, optional: true, isCost: true),
            ),
            const SizedBox(height: AppSpacing.sm),
            _ProfitPreview(
              price: _parsePrice(_priceCtrl.text),
              cost: _parsePrice(_costCtrl.text),
              commission: widget.productToEdit?.commissionPercentage ?? ref.watch(storePlanProvider).commission,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_variants.isNotEmpty)
              FormField<Object>(
                validator: (_) => _variants.length > _maxVariants
                    ? 'Máximo $_maxVariants variantes'
                    : null,
                builder: (field) => InputDecorator(
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    errorText: field.errorText,
                  ),
                  child: label('Variantes'),
                ),
              ),
            for (final variant in _variants)
              Padding(
                key: ObjectKey(variant),
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: variant.size,
                      decoration: const InputDecoration(labelText: 'Talla de la variante'),
                      validator: (_) => !AppEnv.useMock &&
                              variant.id != null && !_variantId.hasMatch(variant.id!)
                          ? 'Identificador de variante inválido'
                          : null,
                    ),
                    TextFormField(
                      controller: variant.stock,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Stock de la variante'),
                      validator: (value) => _validateStock(value, 0),
                    ),
                    TextFormField(
                      controller: variant.price,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Precio de la variante', prefixText: 'Bs '),
                      validator: (value) => _validatePrice(value, optional: true),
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
              onPressed: _variants.length >= _maxVariants
                  ? null
                  : () => setState(() => _variants.add(_VariantFields(const ProductVariant(stockAvailable: 0)))),
              icon: const Icon(Icons.add),
              label: const Text('Agregar variante'),
            ),
            const SizedBox(height: AppSpacing.lg),
            label('¿Para quién es?'),
            DropdownButtonFormField<String>(
              initialValue: _audience ?? '',
              items: [
                const DropdownMenuItem(value: '', child: Text('Sin especificar')),
                for (final entry in audienceLabels.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (v) => setState(() => _audience = v == '' ? null : v),
            ),
            const SizedBox(height: AppSpacing.lg),
            label('Categoría'),
            DropdownButtonFormField<String>(
              initialValue: category?.id,
              hint: const Text('Elige una categoría'),
              validator: (_) => category == null
                  ? 'Elige una categoría'
                  : subs.isEmpty ? 'Esta categoría no tiene subcategorías disponibles' : null,
              items: [
                for (final c in categories)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() {
                _categoryId = v ?? _categoryId;
                _subcategoryId = null;
              }),
            ),
            // Subcategoría (obligatoria en el backend) cuando la categoría las tiene.
            Builder(builder: (context) {
              if (subs.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: DropdownButtonFormField<String>(
                  key: ValueKey(_categoryId),
                  initialValue: subcategory?.id,
                  decoration: const InputDecoration(labelText: 'Subcategoría (obligatoria)'),
                  validator: (_) => subcategory == null ? 'Elige una subcategoría' : null,
                  items: [for (final s in subs) DropdownMenuItem(value: s.id, child: Text(s.name))],
                  onChanged: (v) => setState(() => _subcategoryId = v),
                ),
              );
            }),
            Builder(builder: (context) {
              if (subcategory == null || (!hasMeasurements && _measurements == null)) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg),
                child: MeasurementsEditor(
                  fields: [
                    for (final key in measurementFields)
                      MeasurementField(key: key, label: CatalogMockData.measurementLabel(key)),
                  ],
                  isRequired: requiresMeasurements,
                  variantSizes: savedVariantSizes,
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
                      label('Departamento (obligatorio)'),
                      DropdownButtonFormField<BolivianDepartment>(
                        initialValue: _department,
                        validator: (v) => v == null ? 'Elige un departamento' : null,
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
                      label('Ciudad (obligatoria)'),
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
            Text(
              'Opcional. Se envía al iniciar el chat del producto.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            TextFormField(
              controller: _greetingCtrl,
              maxLength: 500,
              maxLines: 3,
              validator: (v) => (v?.trim().runes.length ?? 0) > 500 ? 'Máximo 500 caracteres' : null,
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _greetingCtrl,
              builder: (context, value, _) => value.text.trim().isEmpty
                  ? const SizedBox.shrink()
                  : ListTile(title: const Text('Vista previa'), subtitle: Text(value.text.trim())),
            ),
            const SizedBox(height: AppSpacing.lg),
            label('Descripción (obligatoria)'),
            TextFormField(
              controller: _descCtrl,
              validator: (v) => (v?.trim().isEmpty ?? true) ? 'Ingresa una descripción' : null,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Estado, garantía, qué incluye, medidas...',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // POST /products siempre crea ACTIVE; pausar/reactivar es
            // PATCH /products/:id/status (solo al editar).
            if (product != null && product.status != ProductStatus.banned)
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
    if (p == null || !p.isFinite || p <= 0 || p > 99999999.99) {
      return const SizedBox.shrink();
    }
    final c = cost;
    final validCost = c != null && c.isFinite && c >= 0 && c <= 99999999.99;
    final profit = ProductProfit.calc(
      price: p,
      costPrice: validCost ? c : null,
      commissionPercent: commission,
    );
    if (!(profit.marginPercent?.isFinite ?? true)) return const SizedBox.shrink();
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
