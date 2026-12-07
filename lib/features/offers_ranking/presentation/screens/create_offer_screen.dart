import 'package:flutter/material.dart';
import '../../../../core/v4/v4_widgets.dart' show v4Snack;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/offers_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../catalog/presentation/models/catalog_models.dart';
import '../../domain/offer_model.dart';

/// Crear oferta (POST /offers). Al guardar, el precio rebajado se ve en el
/// catálogo, el carrito y el checkout.
class CreateOfferScreen extends ConsumerStatefulWidget {
  const CreateOfferScreen({super.key, this.initialProductId});

  final String? initialProductId;

  @override
  ConsumerState<CreateOfferScreen> createState() => _CreateOfferScreenState();
}

class _CreateOfferScreenState extends ConsumerState<CreateOfferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _valueController = TextEditingController();
  final _limitController = TextEditingController();
  String? _productId;
  OfferDiscountType _type = OfferDiscountType.percentage;
  int _days = 7;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _productId = widget.initialProductId;
    _valueController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _valueController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  static Product? _find(List<Product> products, String? id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  double? get _value => double.tryParse(_valueController.text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    if (AppEnv.useMock) await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    HapticFeedback.lightImpact();
    final error = await ref.read(offersProvider.notifier).create(
          Offer(
            id: 'of${DateTime.now().millisecondsSinceEpoch}',
            productId: _productId!,
            discountType: _type,
            value: _value!,
            endDate: DateTime.now().add(Duration(days: _days)),
            unitLimit: int.tryParse(_limitController.text.trim()),
          ),
        );
    if (!mounted) return;
    if (error != null) {
      setState(() => _saving = false);
      v4Snack(context, error);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    messenger.showSnackBar(const SnackBar(content: Text('Oferta publicada. Ya se ve en el catálogo.')));
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(offerableProductsProvider);
    final textTheme = Theme.of(context).textTheme;

    if (products.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Nueva oferta')),
        body: EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'No tienes productos para ofertar',
          message: 'Necesitas productos activos y con stock.',
          actionText: 'Ir a mi tienda',
          onAction: () => context.push('/store'),
        ),
      );
    }

    final Product? selected = _find(products, _productId);
    final preview = (selected != null && _value != null && _value! > 0)
        ? Offer(id: '', productId: selected.id, discountType: _type, value: _value!, endDate: DateTime.now()).applyTo(selected.price)
        : null;

    Widget label(String t) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: Text(t, style: textTheme.labelMedium),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Nueva oferta')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            label('Producto'),
            DropdownButtonFormField<String>(
              initialValue: selected?.id,
              isExpanded: true,
              hint: const Text('Elige un producto'),
              items: [
                for (final p in products)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text('${p.title} · ${formatBs(p.price)}', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _productId = v),
              validator: (v) => v == null ? 'Elige un producto' : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            label('Tipo de descuento'),
            SegmentedButton<OfferDiscountType>(
              segments: const [
                ButtonSegment(value: OfferDiscountType.percentage, label: Text('Porcentaje'), icon: Icon(Icons.percent)),
                ButtonSegment(value: OfferDiscountType.fixedAmount, label: Text('Monto fijo'), icon: Icon(Icons.payments_outlined)),
              ],
              selected: {_type},
              onSelectionChanged: (v) {
                HapticFeedback.selectionClick();
                setState(() => _type = v.first);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            label(_type == OfferDiscountType.percentage ? 'Descuento (%)' : 'Descuento (Bs)'),
            TextFormField(
              controller: _valueController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                hintText: _type == OfferDiscountType.percentage ? 'Ej. 15' : 'Ej. 200',
                suffixText: _type == OfferDiscountType.percentage ? '%' : null,
                prefixText: _type == OfferDiscountType.fixedAmount ? 'Bs ' : null,
              ),
              validator: (_) {
                final v = _value;
                if (v == null || v <= 0) return 'Ingresa un descuento válido';
                if (_type == OfferDiscountType.percentage && v > 90) return 'Máximo 90%';
                if (_type == OfferDiscountType.fixedAmount && selected != null && v >= selected.price) {
                  return 'Debe ser menor al precio (${formatBs(selected.price)})';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            label('Duración'),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final d in const [3, 7, 15, 30])
                  ChoiceChip(
                    label: Text('$d días'),
                    selected: _days == d,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _days = d),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            label('Límite de unidades (opcional)'),
            TextFormField(
              controller: _limitController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(hintText: 'Sin límite'),
            ),
            if (selected != null && preview != null) ...[
              const SizedBox(height: AppSpacing.xl),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Así se verá en el catálogo', style: textTheme.labelMedium?.copyWith(color: AppColors.primaryDark)),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatBs(selected.price),
                          style: AppTypography.priceSm.copyWith(
                            decoration: TextDecoration.lineThrough,
                            decorationColor: AppColors.textDisabled,
                            color: AppColors.textDisabled,
                          ),
                        ),
                        Text(formatBs(preview), style: AppTypography.price),
                      ],
                    ),
                  ],
                ),
              ),
            ],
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
          child: PrimaryButton(text: 'Publicar oferta', isLoading: _saving, onPressed: _save),
        ),
      ),
    );
  }
}
