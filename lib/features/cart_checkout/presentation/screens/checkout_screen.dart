import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/cart_provider.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/models/delivery_profit_requests.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/checkout_quote_repository.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/v4/zone_widgets.dart';
import '../../../account/addresses_screen.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';
import '../../../catalog/presentation/models/catalog_models.dart';

/// "Comprar ahora" desde el detalle: `POST /orders { productId, quantity,
/// addressId }` sin pasar por el carrito.
const coordinatedDeliveryNotice = 'La entrega la coordinas con el vendedor por chat. El dinero se libera cuando los dos confirmen la entrega';

class BuyNowRequest {
  const BuyNowRequest({required this.product, this.quantity = 1, this.size, this.liveId});
  final Product product;
  final int quantity;
  final String? size;
  final String? liveId;
}

/// Lo que el checkout pasa a la pantalla de pago: el QR del checkout.
class PaymentArgs {
  const PaymentArgs({required this.intentId, this.returnToLive = false, this.liveId});
  final String intentId;
  final bool returnToLive;
  final String? liveId;
}

/// Checkout v3 (pantalla de dinero: diales 2/2/5):
/// 1. Elegir la dirección de entrega (`addressId`).
/// 2. Cotizar: `POST /cart/quote { addressId }` o `POST /orders/quote`
///    (productos + envío por zona, sin QR ni reserva). Lo que no se puede
///    comprar llega en `errors[]` y se marca en su producto. Se recotiza al
///    cambiar la dirección o el carrito.
/// 3. Delivery normal o prioritario (`deliveryOptions`): el prioritario se
///    deshabilita con su `reason` si no aplica; al elegirlo se recotiza con
///    `deliveryType: PRIORITY` y se paga con el mismo tipo.
/// 4. «Generar QR» solo con `canCheckout`: el checkout es todo o nada y
///    genera **un solo QR** por productos + envío.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, this.buyNow});

  final BuyNowRequest? buyNow;

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String? _addressId;
  bool _submitting = false;

  /// Lo que eligió el comprador. Si el prioritario deja de aplicar (otra
  /// dirección, otro carrito) se cotiza y se paga normal.
  DeliveryType _deliveryType = DeliveryType.standard;

  /// v4: horario de recepción solo para esta compra (si no, el de la
  /// dirección). Tiene que cruzarse 60 min con la franja 14:00–19:00.
  ReceptionWindow? _reception;

  List<PurchaseLine> _lines() {
    final buyNow = widget.buyNow;
    if (buyNow != null) return [PurchaseLine(product: buyNow.product, quantity: buyNow.quantity, size: buyNow.size)];
    return [for (final i in ref.watch(cartProvider)) PurchaseLine(product: i.product, quantity: i.quantity, size: i.size)];
  }

  Address? _address(List<Address> all) {
    for (final a in all) {
      if (a.id == _addressId) return a;
    }
    return ref.read(defaultAddressProvider);
  }

  Future<void> _pickAddress() async {
    final id = await context.push<String>('/account/addresses?select=1&selected=${_addressId ?? ''}');
    if (id != null && mounted) setState(() => _addressId = id);
  }

  /// Qué hacer según el error: antes siempre decía «Quita ese producto o elige
  /// otra dirección», también cuando fallaba el cobro (QR o pasarela).
  static String _checkoutHint(String? error) {
    final e = (error ?? '').toLowerCase();
    if (e.contains('stock') && !e.contains('liberado')) return 'No se creó ningún pedido. Baja la cantidad o quita ese producto.';
    if (e.contains('direcci') || e.contains('zona') || e.contains('cobertura')) return 'No se creó ningún pedido. Elige otra dirección.';
    if (e.contains('qr') || e.contains('pago') || e.contains('cobro') || e.contains('servidor')) {
      return 'No se creó ningún pedido ni se te cobró nada. El cobro no está disponible ahora: intenta de nuevo en unos minutos.';
    }
    return 'No se creó ningún pedido. Intenta de nuevo; si sigue igual, revisa los productos y la dirección.';
  }

  /// Mensaje del back + qué hacer, sin repetir: con PAYMENT_PROVIDER_ERROR
  /// el back ya dice «intenta de nuevo en unos minutos» (prueba 30-10).
  static String _checkoutMessage(String? error) {
    final e = (error ?? '').toLowerCase();
    final payment = e.contains('cobro no está disponible') || e.contains('payment_provider') || e.contains('pasarela');
    if (payment) return 'El cobro no está disponible en este momento. No se creó ningún pedido ni se te cobró nada. Intenta de nuevo en unos minutos.';
    final hint = _checkoutHint(error);
    return (error == null || error.trim().isEmpty) ? hint : '$error\n\n$hint';
  }

  /// `POST /cart/checkout` o `POST /orders` (vía CheckoutQuoteRepository)
  /// con el mismo `deliveryType` que se cotizó.
  Future<void> _submit(CheckoutRequest request) async {
    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 700)); // latencia del POST
    if (!mounted) return;
    String? error;
    PaymentIntentDetail? result;
    try {
      result = await ref.read(checkoutQuoteRepositoryProvider).checkout(request);
    } catch (e) {
      error = errorMessage(e);
    }
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result == null) {
      HapticFeedback.mediumImpact();
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('No se pudo generar el QR'),
          content: Text(_checkoutMessage(error)),
          actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Entendido'))],
        ),
      );
      return;
    }
    if (!mounted) return;
    context.pushReplacement('/checkout/payment', extra: PaymentArgs(intentId: result.intent.id, returnToLive: request.liveId != null, liveId: request.liveId));
  }

  @override
  Widget build(BuildContext context) {
    final lines = _lines();
    final textTheme = Theme.of(context).textTheme;
    final config = ref.watch(appConfigProvider);
    final deliveryEnabled = ref.watch(AppFeatures.deliveryEnabled);
    final address = deliveryEnabled ? _address(ref.watch(addressesProvider)) : null;

    if (lines.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Finalizar compra')),
        body: EmptyState(
          icon: Icons.shopping_cart_outlined,
          title: 'No hay nada para pagar',
          message: 'Tu carrito está vacío.',
          actionText: 'Explorar productos',
          onAction: () => context.go('/home'),
        ),
      );
    }

    // Cotización vía CheckoutQuoteRepository (API: POST /cart/quote u
    // /orders/quote; mock: MockBackend → CheckoutQuoteResponseDto → mapper).
    // 1) Normal: trae las dos opciones con su precio (`deliveryOptions`).
    // 2) Si eligió prioritario y está disponible, se recotiza con PRIORITY.
    // En mock el provider recotiza solo al cambiar carrito, stock o tarifas.
    final buyNow = widget.buyNow;
    final request = config.isLoading || (deliveryEnabled && address == null)
        ? null
        : CheckoutRequest(
            addressId: address?.id,
            liveId: buyNow?.liveId,
            buyNow: buyNow == null ? null : PurchaseLine(product: buyNow.product, quantity: buyNow.quantity, size: buyNow.size),
          ).withReception(deliveryEnabled && _reception?.error == null ? _reception : null);
    final baseAsync = request == null ? null : ref.watch(checkoutQuoteProvider(request));
    final baseQuote = baseAsync?.value;
    final deliveryType =
        _deliveryType.isPriority && (baseQuote?.priorityAvailable ?? false) ? DeliveryType.priority : DeliveryType.standard;
    final quoteAsync = request == null || !deliveryType.isPriority
        ? baseAsync
        : ref.watch(checkoutQuoteProvider(request.withDeliveryType(DeliveryType.priority)));
    final quote = quoteAsync?.value;
    final quoting = quoteAsync?.isLoading ?? false;
    final quoteError = quoteAsync?.hasError ?? false ? errorMessage(quoteAsync!.error!) : null;
    final canPay = quote != null && quote.canCheckout && !quoting && !_submitting;
    final blocked = [
      if (quote != null)
        for (final l in lines)
          if (quote.errorFor(l) case final message?) (line: l, message: message),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Finalizar compra')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          if (deliveryEnabled) ...[
            Text('¿Dónde lo recibes?', style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.md),
            if (address == null)
              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Agrega una dirección para calcular el envío.', style: textTheme.bodyMedium),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: () => AddressesScreen.openForm(context, ref),
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: const Text('Agregar dirección'),
                    ),
                  ],
                ),
              )
            else
              _Card(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_outlined, color: AppColors.primary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(address.title, style: textTheme.labelLarge),
                          const SizedBox(height: 4),
                          if (address.zone != null) ZoneChip(zone: address.zone!, dense: true),
                          const SizedBox(height: 2),
                          Text(address.oneLine, style: textTheme.bodySmall),
                          Text(
                            [formatBoPhone(address.phone), if (address.reception != null) 'Recibes ${address.reception!.label}'].join(' · '),
                            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                          ),
                          if (address.needsUpdate) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Esta dirección es de antes: falta su zona o el punto en el mapa.',
                              style: textTheme.bodySmall?.copyWith(color: AppColors.warningDark),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(padding: EdgeInsets.zero),
                              onPressed: () => AddressesScreen.openForm(context, ref, address),
                              icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
                              label: const Text('Completar dirección'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    TextButton(onPressed: _pickAddress, child: const Text('Cambiar')),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.xl),
          ],
          if (blocked.isNotEmpty) ...[
            _BlockedLines(
              blocked: blocked,
              fromCart: widget.buyNow == null,
              onRemove: (l) => ref.read(cartProvider.notifier).removeLine(l.product.id, l.size),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (quoteError != null) ...[
            Text(quoteError, style: textTheme.bodySmall?.copyWith(color: AppColors.errorDark)),
            if (address != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => AddressesScreen.openForm(context, ref, address),
                  icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
                  label: const Text('Editar dirección'),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
          ] else if (quote == null && (quoting || config.isLoading)) ...[
            const Center(child: Padding(padding: EdgeInsets.all(AppSpacing.lg), child: LoadingIndicator())),
          ],
          if (deliveryEnabled && baseQuote != null && baseQuote.items.isNotEmpty) ...[
            _DeliveryTypeSelector(
              options: baseQuote.deliveryOptions,
              selected: deliveryType,
              standardEstimate: baseQuote.firstEstimate,
              priorityEstimate: deliveryType.isPriority ? quote?.shipments.firstOrNull : null,
              onChanged: (t) => setState(() => _deliveryType = t),
            ),
            if (!deliveryType.isPriority && address != null)
              ReceptionWindowInput(
                title: 'Recibir esta compra en otro horario',
                hint: address.reception == null
                    ? 'Por defecto recibes entre ${kDeliveryWindow.label}.'
                    : 'Tu dirección dice ${address.reception!.label}. Cámbialo solo para esta compra.',
                value: _reception,
                onChanged: (w) => setState(() => _reception = w),
              ),
            if (quote?.deliveryError case final error?) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(error, style: textTheme.bodySmall?.copyWith(color: AppColors.errorDark)),
            ],
            const SizedBox(height: AppSpacing.md),
          ],
          if (deliveryEnabled && quote != null)
            for (final q in quote.shipments) ...[
              _ShipmentPreview(quote: q, destCity: address?.city ?? ''),
              const SizedBox(height: AppSpacing.md),
            ],
          if (deliveryEnabled && address == null)
            for (final l in lines) _LineRow(line: l),
          const SizedBox(height: AppSpacing.md),
          if (!deliveryEnabled)
            for (final store in quote?.stores ?? <CheckoutStoreSummary>[]) ...[
              Text(store.storeName, style: textTheme.titleMedium),
              for (final line in lines.where((line) => line.product.sellerId == store.sellerId))
                _LineRow(line: line),
              _Summary(
                itemsTotal: store.itemsAmount,
                deliveryTotal: null,
                serviceFee: store.serviceFeeAmount,
                coordinated: true,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          _Summary(
            coordinated: !deliveryEnabled,
            itemsTotal: quote?.itemsAmount ?? lines.fold<double>(0, (s, l) => s + l.total),
            deliveryTotal: quote?.deliveryAmount,
            serviceFee: quote?.serviceFeeAmount,
            serviceFeePerProduct: quote?.serviceFeePerProduct ?? 1,
            partial: blocked.isNotEmpty,
          ),
          const SizedBox(height: AppSpacing.md),
          if (deliveryEnabled) Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.verified_user_outlined, size: 18, color: AppColors.successDark),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Pagas todo con un solo QR. Jast retiene el dinero hasta que el repartidor te entrega el pedido con tu PIN o tu QR; '
                  'después tienes 24 horas para reportar cualquier problema.',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary, height: 1.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.md, AppSpacing.margin, AppSpacing.md),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!deliveryEnabled && !config.isLoading) ...[
                Text(coordinatedDeliveryNotice, style: textTheme.bodySmall),
                const SizedBox(height: AppSpacing.sm),
              ],
              PrimaryButton(
                text: 'Generar QR de pago',
                icon: Icons.qr_code_2,
                isLoading: _submitting,
                onPressed: canPay ? () => _submit(request!.withDeliveryType(deliveryType)) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «hoy», «mañana» o «el 16/10» a partir de `YYYY-MM-DD`.
String niceDay(String? isoDay) {
  final d = isoDay == null ? null : DateTime.tryParse(isoDay);
  if (d == null) return 'pronto';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = DateTime(d.year, d.month, d.day).difference(today).inDays;
  if (diff == 0) return 'hoy';
  if (diff == 1) return 'mañana';
  return 'el ${formatDate(d)}';
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

/// El bloqueo se arregla cambiando de dirección (zona sin cobertura).
bool _isAddressProblem(String message) {
  final m = message.toLowerCase();
  return m.contains('direcci') || m.contains('zona') || m.contains('cobertura') || m.contains('no llega') || m.contains('envío a');
}

/// Productos que hoy no se pueden comprar (`errors[]` de la cotización),
/// cada uno con el mensaje del backend. Mientras haya alguno no se puede
/// generar el QR (el checkout es todo o nada).
class _BlockedLines extends StatelessWidget {
  const _BlockedLines({required this.blocked, required this.fromCart, required this.onRemove});
  final List<({PurchaseLine line, String message})> blocked;
  final bool fromCart;
  final ValueChanged<PurchaseLine> onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline, size: 20, color: AppColors.errorDark),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  blocked.length == 1 ? 'Un producto no se puede comprar' : '${blocked.length} productos no se pueden comprar',
                  style: textTheme.labelLarge?.copyWith(color: AppColors.errorDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final b in blocked)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: AppNetworkImage(url: b.line.product.coverImage, width: 40, height: 40, iconSize: 16),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(b.message, style: textTheme.bodySmall?.copyWith(color: AppColors.errorDark)),
                  ),
                  if (fromCart)
                    TextButton(
                      onPressed: () => onRemove(b.line),
                      style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
                      child: const Text('Quitar'),
                    ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          // Cambiar de dirección solo ayuda si el bloqueo es por la zona; con
          // el límite de ventas de la tienda o sin stock no sirve.
          Text(
            blocked.any((b) => _isAddressProblem(b.message))
                ? (fromCart ? 'Quítalos del carrito o prueba con otra dirección para poder pagar.' : 'Prueba con otra dirección o vuelve al producto.')
                : (fromCart ? 'Quítalos del carrito para pagar el resto.' : 'Este producto no se puede comprar ahora. Vuelve al producto o elige otro.'),
            style: textTheme.bodySmall?.copyWith(color: AppColors.errorDark),
          ),
        ],
      ),
    );
  }
}

/// Selector «Normal / Prioritario» con el precio de cada opción
/// (`deliveryOptions`). El prioritario no promete plazos: solo se prepara y
/// se reparte primero.
class _DeliveryTypeSelector extends StatelessWidget {
  const _DeliveryTypeSelector({required this.options, required this.selected, required this.onChanged, this.standardEstimate, this.priorityEstimate});
  final List<DeliveryOption> options;
  final DeliveryType selected;
  final ValueChanged<DeliveryType> onChanged;

  /// v4: fecha y franja de entrega estándar (vía depósito).
  final ShipmentQuote? standardEstimate;

  /// v4: minutos de viaje estimados del prioritario.
  final ShipmentQuote? priorityEstimate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tipo de envío', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        for (final o in options) ...[
          _DeliveryOptionTile(
            option: o,
            selected: o.type == selected,
            estimate: o.type.isPriority ? priorityEstimate : standardEstimate,
            onTap: o.available ? () => onChanged(o.type) : null,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _DeliveryOptionTile extends StatelessWidget {
  const _DeliveryOptionTile({required this.option, required this.selected, this.onTap, this.estimate});
  final DeliveryOption option;
  final bool selected;
  final VoidCallback? onTap;
  final ShipmentQuote? estimate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final enabled = onTap != null;
    final isPriority = option.type.isPriority;
    final subtitle = !enabled
        ? (option.reason ?? 'No disponible')
        : isPriority
            ? 'Directo de la tienda a tu puerta, sin pasar por el depósito. Una sola tienda, misma ciudad.'
                '${estimate?.estimatedTravelMinutes == null ? '' : ' Viaje de ~${estimate!.estimatedTravelMinutes} min.'}'
            : estimate?.estimatedDeliveryDate == null
                ? 'Pasa por el depósito de Jast y sale en la ruta de la tarde (${kDeliveryWindow.label}).'
                : 'Llega ${niceDay(estimate!.estimatedDeliveryDate)} entre ${(estimate!.deliveryWindow ?? kDeliveryWindow).label}. Pasa por el depósito de Jast.';
    final fg = enabled ? AppColors.textPrimary : AppColors.textDisabled;
    return Material(
      color: selected ? AppColors.primaryLight : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 20,
                color: selected ? AppColors.primary : (enabled ? AppColors.textTertiary : AppColors.textDisabled),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (isPriority) ...[
                          Icon(Icons.bolt_rounded, size: 16, color: enabled ? AppColors.warningDark : AppColors.textDisabled),
                          const SizedBox(width: 2),
                        ],
                        Text(option.type.label, style: textTheme.labelLarge?.copyWith(color: fg)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(color: enabled ? AppColors.textTertiary : AppColors.textDisabled),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                option.deliveryAmount == null ? '—' : formatBs(option.deliveryAmount!),
                style: AppTypography.priceSm.copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un envío: las tiendas de la misma zona viajan juntas y pagan un delivery.
class _ShipmentPreview extends StatelessWidget {
  const _ShipmentPreview({required this.quote, required this.destCity});
  final ShipmentQuote quote;
  final String destCity;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final stores = quote.sellerIds.map((id) => CatalogMockData.sellerOf(id)?.storeName ?? 'Tienda').join(', ');
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(quote.isIntercity ? Icons.local_shipping_outlined : Icons.delivery_dining_outlined, size: 20, color: AppColors.primaryDark),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  shipmentRouteLabel(isIntercity: quote.isIntercity, originCity: quote.originCity, destCity: destCity),
                  style: textTheme.labelLarge,
                ),
              ),
              if (quote.deliveryType.isPriority) ...[
                StatusBadge.priority(),
                const SizedBox(width: AppSpacing.sm),
              ],
              Text(formatBs(quote.totalFee), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            quote.isIntercity
                ? 'Desde $stores · llega en ~${quote.estimatedDays ?? 2} ${quote.estimatedDays == 1 ? 'día' : 'días'}'
                : !quote.deliveryType.isPriority && quote.estimatedDeliveryDate != null
                    ? 'Desde $stores · llega ${niceDay(quote.estimatedDeliveryDate)} (${(quote.deliveryWindow ?? kDeliveryWindow).label})'
                : quote.sellerIds.length > 1
                    ? '$stores · un solo delivery para ${quote.sellerIds.length} tiendas'
                    : 'Desde $stores',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
          ),
          const Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.sm), child: Divider()),
          for (final l in quote.lines) _LineRow(line: l),
        ],
      ),
    );
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({required this.line});
  final PurchaseLine line;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: AppNetworkImage(url: line.product.coverImage, width: 44, height: 44, iconSize: 18),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.product.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.labelLarge),
                Text(
                  ['${line.quantity} x ${formatBs(line.product.finalPrice)}', if (line.size != null) 'Talla ${line.size}'].join('  ·  '),
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
          Text(formatBs(line.total), style: AppTypography.priceSm.copyWith(color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.itemsTotal, required this.deliveryTotal, this.serviceFee, this.serviceFeePerProduct = 1, this.partial = false, this.coordinated = false});

  final bool coordinated;
  final double itemsTotal;
  final double? deliveryTotal;

  /// v4: 1 Bs por producto distinto (no se devuelve en disputas).
  final double? serviceFee;
  final double serviceFeePerProduct;

  /// Hay productos con error: el total no los incluye.
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget row(String label, String value, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Text(label, style: strong ? textTheme.labelLarge : textTheme.bodyLarge?.copyWith(color: AppColors.textTertiary)),
              const Spacer(),
              Text(
                value,
                style: strong
                    ? AppTypography.price.copyWith(fontSize: 18)
                    : AppTypography.priceSm.copyWith(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        );

    return _Card(
      child: Column(
        children: [
          row('Productos', formatBs(itemsTotal)),
          if (!coordinated) row('Envío', deliveryTotal == null ? '—' : formatBs(deliveryTotal!)),
          if ((serviceFee ?? 0) > 0)
            row(
              coordinated || serviceFeePerProduct <= 0 ? 'Tarifa por uso de la app' :
                  'Tarifa de servicio (${formatBs(serviceFeePerProduct)} × ${(serviceFee! / serviceFeePerProduct).round()})',
              formatBs(serviceFee!),
            ),
          const Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.sm), child: Divider()),
          row('Total a pagar', formatBs(itemsTotal + (deliveryTotal ?? 0) + (serviceFee ?? 0)), strong: true),
          if (partial)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Sin contar los productos que no se pueden comprar.',
                style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
              ),
            ),
        ],
      ),
    );
  }
}
