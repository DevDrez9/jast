import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_enums.dart';
import '../../core/network/dto/app_config.dart';
import '../../core/network/dto/sale_offer.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/primary_button.dart';
import '../catalog/presentation/models/catalog_models.dart';
import '../../core/providers/sale_offer_provider.dart';

class SaleOfferBubble extends StatelessWidget {
  const SaleOfferBubble({super.key, required this.offer, this.onPay});
  final SaleOfferDto offer;
  final VoidCallback? onPay;

  @override
  Widget build(BuildContext context) {
    final status = switch (offer.status) {
      SaleOfferStatus.pending when !offer.expiresAt.isAfter(DateTime.now()) => SaleOfferStatus.expired,
      _ => offer.status,
    };
    final label = switch (status) {
      SaleOfferStatus.pending => 'Pendiente de pago',
      SaleOfferStatus.paying => 'Pago en curso',
      SaleOfferStatus.paid => 'Pagada',
      SaleOfferStatus.cancelled => 'Cancelada',
      SaleOfferStatus.expired => 'Vencida',
    };
    final expiry = offer.expiresAt.toLocal();
    final time = TimeOfDay.fromDateTime(expiry).format(context);
    final theme = Theme.of(context).textTheme;
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tarjeta de venta · $label', style: theme.labelLarge),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: offer.imageUrl == null ? null : AppNetworkImage(url: offer.imageUrl, width: 48, height: 48),
              title: Text(offer.productTitle),
              subtitle: Text([
                if (offer.variantLabel != null) offer.variantLabel!,
                if (offer.size != null) 'Talla ${offer.size}',
                'Cantidad: ${offer.quantity}',
              ].join(' · ')),
            ),
            _PriceRow('Subtotal', offer.subtotal),
            _PriceRow('Tarifa por uso de la app', offer.serviceFeeAmount),
            _PriceRow('Total', offer.totalAmount),
            const SizedBox(height: AppSpacing.sm),
            Text('Vence el ${formatDate(expiry)} a las $time', style: theme.bodySmall),
            if (onPay != null && (status == SaleOfferStatus.pending ||
                (status == SaleOfferStatus.paying && offer.orderId != null))) ...[
              const SizedBox(height: AppSpacing.sm),
              PrimaryButton(text: status == SaleOfferStatus.paying ? 'Continuar pago' : 'Pagar', onPressed: onPay),
            ],
          ],
        ),
      ),
    );
  }
}

Future<({int quantity, ProductVariant? variant, String? size})?> showSaleOfferSheet(
  BuildContext context, Product product, AppConfigDto config,
) => showModalBottomSheet<({int quantity, ProductVariant? variant, String? size})>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  sheetAnimationStyle: AppMotion.reduced(context) ? AnimationStyle.noAnimation : AppMotion.sheetStyle,
  builder: (_) => SaleOfferSheet(product: product, config: config),
);

class SaleOfferSheet extends StatefulWidget {
  const SaleOfferSheet({super.key, required this.product, required this.config});
  final Product product;
  final AppConfigDto config;

  @override
  State<SaleOfferSheet> createState() => _SaleOfferSheetState();
}

class _SaleOfferSheetState extends State<SaleOfferSheet> {
  int _quantity = 1;
  ProductVariant? _variant;
  String? _size;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final variants = product.productVariants;
    final sizes = product.sizes;
    final textTheme = Theme.of(context).textTheme;
    final stock = math.min(product.stockAvailable, _variant?.stockAvailable ?? product.stockAvailable);
    final price = _variant?.price ?? product.price;
    final subtotal = price * _quantity;
    final fee = saleOfferFee(widget.config, subtotal);
    final canCreate = product.status == ProductStatus.active &&
        stock >= _quantity && price <= widget.config.maxProductPrice &&
        (variants.isEmpty || _variant != null) &&
        (sizes.isEmpty || sizes.contains(_size));
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Crear tarjeta de venta', style: Theme.of(context).textTheme.titleLarge),
            Text(product.title),
            if (variants.isNotEmpty)
              DropdownButtonFormField<ProductVariant>(
                decoration: const InputDecoration(labelText: 'Variante'),
                items: [
                  for (final variant in variants)
                    DropdownMenuItem(
                      value: variant,
                      enabled: variant.stockAvailable > 0 && variant.id != null,
                      child: Text(variant.size ?? 'Variante'),
                    ),
                ],
                onChanged: (variant) => setState(() {
                  _variant = variant;
                  _quantity = 1;
                }),
              ),
            if (sizes.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text('Elige la talla', style: textTheme.labelLarge),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final size in sizes)
                    ChoiceChip(
                      label: Text(size),
                      selected: size == _size,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _size = size),
                      side: BorderSide(
                        color: size == _size ? AppColors.primary : AppColors.border,
                      ),
                      labelStyle: textTheme.labelMedium?.copyWith(
                        color: size == _size ? AppColors.primaryDark : AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(child: Text('Cantidad · $stock disponibles')),
                IconButton(tooltip: 'Restar unidad', onPressed: _quantity > 1
                    ? () => setState(() => _quantity--) : null, icon: const Icon(Icons.remove)),
                Text('$_quantity'),
                IconButton(tooltip: 'Sumar unidad', onPressed: _quantity < stock
                    ? () => setState(() => _quantity++) : null, icon: const Icon(Icons.add)),
              ],
            ),
            _PriceRow('Precio publicado por unidad', price),
            _PriceRow('Subtotal', subtotal),
            _PriceRow('Tarifa por uso de la app', fee),
            _PriceRow('Total', subtotal + fee),
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              text: 'Enviar tarjeta',
              onPressed: canCreate
                  ? () => Navigator.pop(context, (quantity: _quantity, variant: _variant, size: _size))
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow(this.label, this.amount);
  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(formatBs(amount), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
      ],
    ),
  );
}
