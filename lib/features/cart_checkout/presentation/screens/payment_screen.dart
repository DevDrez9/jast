import '../../../chat/open_chat.dart';
import '../widgets/qr_countdown.dart';
import '../../../../core/config/app_features.dart';
import '../../../../core/models/delivery_profit_requests.dart';
import '../../../../core/providers/cart_provider.dart';
import '../../../../core/providers/chat_provider.dart';
import '../../../../core/providers/catalog_provider.dart';
import '../../data/orders_repository.dart';
import '../../data/checkout_quote_repository.dart';
import 'dart:async';

import 'package:dio/dio.dart' show DioException;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json_utils.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/v4/v4_providers.dart' show v4RefreshProvider;
import '../../../../core/constants/app_enums.dart';
import '../../../../core/providers/admin_provider.dart';
import '../../../../core/providers/featured_provider.dart';
import '../../../../core/providers/logistics_provider.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/realtime/realtime_events.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../widgets/payment_qr.dart';
import 'checkout_screen.dart';

/// Pago con un solo QR que vence en la fecha indicada por el servidor.
/// Se alimenta de `GET /payment-intents/:id` (`PaymentIntentDetailDto`), así
/// se puede reabrir desde Mis compras o una notificación sin perder el QR.
/// - El front no confirma el pago: lo confirma la pasarela por webhook. La
///   app escucha `paymentConfirmed` (Socket.IO) y, sin socket, consulta
///   `GET /payment-intents/:id` cada 3 a 5 s hasta `status = PAID`.
/// - Mientras no pague puede cancelar: se cancela todo el checkout.
/// - Si vence, el stock se libera; si el comprador dice que pagó, puede
///   reportarlo («¿Ya pagaste?»).
/// También sirve para el QR de un destacado (`purpose: FEATURED`).
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, this.args});

  final PaymentArgs? args;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  Timer? _ticker;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    // Cada segundo: cuenta regresiva. Con la API, además, polling a
    // GET /payment-intents/:id cada 4 s (respaldo de `paymentConfirmed`).
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      final id = widget.args?.intentId;
      final intent = id == null ? null : ref.read(intentByIdProvider(id));
      if (AppEnv.useApi) {
        if (id != null && !_navigated && t.tick % 4 == 0 && (intent == null || intent.isAwaiting)) {
          ref.read(ordersProvider.notifier).loadIntent(id);
        }
      } else if (intent != null && intent.isClockExpired) {
        ref.read(ordersProvider.notifier).expireOverdueQrs();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _maybeFinish(PaymentIntent intent) {
    if (_navigated || intent.status != IntentStatus.paid) return;
    _navigated = true;
    _ticker?.cancel();
    HapticFeedback.mediumImpact();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (intent.purpose == PaymentPurpose.featured) {
        // GET /featured/placements/mine otra vez: la lista seguía en «Esperando pago».
        ref.invalidate(featuredPlacementsLoaderProvider);
        ref.read(featuredPlacementsProvider.notifier).load();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pago recibido: tu destacado ya está programado')));
        context.go('/store/featured');
      } else if (intent.purpose == PaymentPurpose.subscription) {
        // El plan nuevo (comisión, límites, beneficios) llega con `/users/me`.
        ref.read(authProvider.notifier).refreshMe();
        ref.read(v4RefreshProvider.notifier).state++;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pago recibido: tu plan ya está activo')));
        context.go('/subscriptions/mine');
      } else {
        final orders = ref.read(ordersOfIntentProvider(intent.id));
        final coordinated = orders.where((order) => order.isCoordinated).firstOrNull;
        if (coordinated != null) {
          final item = coordinated.items.first;
          final sessions = ref.read(chatSessionsProvider.notifier);
          await sessions.load();
          if (!mounted) return;
          final chatId = ref.read(chatSessionsProvider).where((chat) => chat.orderId == coordinated.id).firstOrNull?.id;
          await openChat(
            context, ref,
            counterpartId: coordinated.sellerId,
            counterpartName: coordinated.sellerName,
            chatId: chatId,
            productId: item.product.id,
            productTitle: item.product.title,
            orderId: coordinated.id,
            replace: true,
          );
          return;
        }
        if (widget.args?.returnToLive == true) {
          context.pushReplacement('/checkout/success?returnToLive=1', extra: intent.id);
        } else {
          context.go('/checkout/success', extra: intent.id);
        }
      }
    });
  }

  bool _regenerating = false;

  Future<void> _regenerate(PaymentIntent intent, List<Order> orders) async {
    if (_regenerating) return;
    if (intent.purpose == PaymentPurpose.featured) {
      context.go('/store/featured');
      return;
    }
    if (intent.purpose == PaymentPurpose.subscription) {
      context.go('/subscriptions/plans');
      return;
    }
    final lines = [for (final order in orders) ...order.items];
    if (lines.isEmpty) return;
    setState(() => _regenerating = true);
    final cart = ref.read(cartProvider.notifier);
    final repository = ref.read(cartRepositoryProvider);
    final checkout = ref.read(checkoutQuoteRepositoryProvider);
    final notifier = ref.read(ordersProvider.notifier);
    try {
      await ref.read(appConfigProvider.future);
      if (!mounted) return;
      if (AppEnv.useApi && intent.isAwaiting) {
        final fresh = await notifier.loadIntent(intent.id);
        if (!mounted || fresh?.intent.status == IntentStatus.paid) return;
        if (fresh?.intent.status != IntentStatus.expired) {
          throw StateError('Espera a que se libere el producto y vuelve a intentar.');
        }
      }
      final liveId = widget.args?.liveId;
      final deliveryEnabled = ref.read(AppFeatures.deliveryEnabled);
      final line = lines.singleOrNull;
      final product = line == null ? null : (ref.read(productByIdProvider(line.product.id)) ?? line.product);
      final buyNow = line == null || product == null ? null :
          BuyNowRequest(product: product, quantity: line.quantity, size: line.size, liveId: liveId);
      if (buyNow == null) {
        if (AppEnv.useApi) await cart.reload();
        if (!mounted) return;
        for (final line in lines) {
          final existing = ref.read(cartProvider).where(
            (item) => item.product.id == line.product.id && item.size == line.size,
          ).firstOrNull;
          final quantity = line.quantity - (existing?.quantity ?? 0);
          if (quantity <= 0) continue;
          if (AppEnv.useApi) {
            await repository.add(line.product.id, quantity, size: line.size);
          } else {
            final product = ref.read(productByIdProvider(line.product.id)) ?? line.product;
            final error = cart.addItem(product, quantity: quantity, size: line.size);
            if (error != null) throw StateError(error);
          }
          if (!mounted) return;
        }
        if (AppEnv.useApi) await cart.reload();
        if (!mounted) return;
        final current = ref.read(cartProvider);
        final sameItems = current.length == lines.length && lines.every((line) =>
            current.any((item) => item.product.id == line.product.id &&
                item.size == line.size && item.quantity == line.quantity));
        if (!sameItems) {
          context.pushReplacement('/cart');
          return;
        }
      }
      if (deliveryEnabled) {
        context.pushReplacement('/checkout', extra: buyNow);
        return;
      }
      final request = CheckoutRequest(
        liveId: liveId,
        buyNow: buyNow == null ? null : PurchaseLine(
          product: buyNow.product, quantity: buyNow.quantity, size: buyNow.size,
        ),
      );
      final quote = await checkout.quote(request);
      if (!mounted) return;
      if (!quote.canCheckout || (quote.totalAmount - intent.totalAmount).abs() >= 0.01) {
        context.pushReplacement('/checkout', extra: buyNow);
        return;
      }
      final result = await checkout.checkout(request);
      if (!mounted) return;
      context.pushReplacement('/checkout/payment', extra: PaymentArgs(
        intentId: result.intent.id, returnToLive: widget.args?.returnToLive ?? false, liveId: liveId,
      ));
    } catch (error) {
      if (AppEnv.useApi) await cart.reload();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error is StateError ? error.message.toString() : error.toString())));
    } finally {
      if (mounted) setState(() => _regenerating = false);
    }
  }

  Future<void> _cancel(PaymentIntent intent, int orderCount) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Cancelar la compra?'),
        content: Text(
          intent.purpose != PaymentPurpose.checkout
              ? 'Se anula el QR de ${formatBs(intent.totalAmount)}.'
              : 'Se anula el QR de ${formatBs(intent.totalAmount)} y ${orderCount == 1 ? 'el producto vuelve' : 'los $orderCount productos vuelven'} a estar disponibles.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('No')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final error = await ref.read(ordersProvider.notifier).cancelIntent(intent.id);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Compra cancelada. No se cobró nada.')));
  }

  @override
  Widget build(BuildContext context) {
    final intentId = widget.args?.intentId;
    // API: GET /payment-intents/:id al abrir (QR, órdenes y envíos).
    final loading = intentId != null && ref.watch(intentLoaderProvider(intentId)).isLoading;
    final detail = intentId == null ? null : ref.watch(paymentIntentDetailProvider(intentId));
    // `paymentConfirmed` llega antes que el polling: pasa directo al éxito.
    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (_, next) {
      final event = next.value;
      if (event is PaymentConfirmedEvent && event.paymentIntentId == intentId) {
        final fresh = ref.read(intentByIdProvider(event.paymentIntentId));
        if (fresh != null) _maybeFinish(fresh);
      }
    });
    final intent = detail?.intent;
    if ((detail == null || intent == null) && loading) {
      return Scaffold(appBar: AppBar(title: const Text('Pagar con QR')), body: const Center(child: CircularProgressIndicator()));
    }
    if (detail == null || intent == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pagar con QR')),
        body: EmptyState(
          icon: Icons.qr_code_2,
          title: 'No hay un pago pendiente',
          message: 'Tus compras están en Mis compras.',
          actionText: 'Ver mis compras',
          onAction: () => context.go('/purchases'),
        ),
      );
    }

    _maybeFinish(intent);
    final orders = detail.orders;
    final shipments = detail.shipments;
    final textTheme = Theme.of(context).textTheme;
    final testTools = ref.watch(testToolsEnabledProvider) && AppEnv.useMock;
    final canSimulatePayment = kDebugMode &&
        AppEnv.useApi &&
        intent.isAwaiting &&
        ref.watch(_fakePaymentProvider).asData?.value == true;
    final expired = intent.status == IntentStatus.expired ||
        (intent.isAwaiting && !DateTime.now().isBefore(intent.qrExpiresAt));
    final awaiting = intent.isAwaiting && !expired;
    final coordinated = orders.any((order) => order.isCoordinated);
    final isFeatured = intent.purpose == PaymentPurpose.featured;
    final isPlan = intent.purpose == PaymentPurpose.subscription;
    final isPlatform = isFeatured || isPlan;
    // Con la API solo se anula un QR de compra (POST /orders/:id/cancel);
    // el de destacado o plan vence solo.
    final canCancel = !isPlatform || AppEnv.useMock;

    return Scaffold(
      appBar: AppBar(title: Text(isPlan ? 'Pagar plan' : isFeatured ? 'Pagar destacado' : 'Pagar con QR')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          Center(child: Text(formatBs(intent.totalAmount, forceDecimals: true), style: AppTypography.priceHero)),
          const SizedBox(height: AppSpacing.xs),
          Center(
            child: Text(
              isPlan
                  ? 'Plan de vendedor pagado a Jast'
                  : isFeatured
                      ? 'Destacado pagado a Jast'
                      : coordinated ? 'Productos y tarifa por uso de la app' : 'Productos + envío + tarifa de servicio, en un solo QR',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (awaiting) ...[
            Text(
              'Escanea el QR con la app de tu banco (BNB, BCP, Unión, Mercantil...).',
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            PaymentQrView(data: intent.qrImage),
            const SizedBox(height: AppSpacing.md),
            Center(child: QrCountdown(expiresAt: intent.qrExpiresAt)),
            // Pagar desde este mismo celular: la app del banco lee el QR
            // de la galería.
            if ((intent.qrImage ?? '').isNotEmpty)
              Center(child: PaymentQrSaveButton(data: intent.qrImage!, name: 'jota-qr-${intent.id}')),
          ] else
            _StatusPanel(intent: intent, expired: expired),
          const SizedBox(height: AppSpacing.xl),
          if (!isPlatform)
            _Breakdown(intent: intent, orders: orders, shipments: shipments),
          // Back en modo simulado (QR `JAST-PAGO-SIMULADO|…`): confirmar el
          // pago con POST /dev/payments/:id/confirm. Solo build de depuración.
          if (canSimulatePayment && awaiting) ...[
            const SizedBox(height: AppSpacing.md),
            Center(child: _DevConfirmButton(intentId: intent.id)),
          ],
          if (testTools && (intent.isAwaiting || intent.status == IntentStatus.expired || intent.status == IntentStatus.cancelled)) ...[
            const SizedBox(height: AppSpacing.md),
            _TestTools(intent: intent),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            isPlatform
                ? 'Este pago va directo a la plataforma. Si el QR vence y igual pagaste, repórtalo desde aquí.'
                : coordinated ? coordinatedDeliveryNotice : 'No cierres el pago en tu banco a medias. Cuando el banco confirme, el pedido pasa solo a «Pagado (protegido)»: '
                    'el dinero queda en custodia hasta que el repartidor te lo entregue.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary, height: 1.5),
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
          child: awaiting
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                        const SizedBox(width: AppSpacing.sm),
                        Text('Esperando confirmación del banco…', style: textTheme.labelLarge),
                      ],
                    ),
                    if (canCancel)
                      TextButton(
                        onPressed: () => _cancel(intent, orders.length),
                        style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
                        child: const Text('Cancelar compra'),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Text(
                          'Si no lo pagas, el QR se anula solo al vencer.',
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                        ),
                      ),
                  ],
                )
              : expired
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PrimaryButton(
                          text: 'Generar nuevo QR',
                          icon: Icons.qr_code_2,
                          isLoading: _regenerating,
                          onPressed: _regenerating ? null : () => _regenerate(intent, orders),
                        ),
                        TextButton(onPressed: () => context.push('/payments/report'), child: const Text('¿Ya pagaste? Repórtalo')),
                      ],
                    )
                  : SecondaryButton(
                      text: isPlan ? 'Ver mi plan' : isFeatured ? 'Ver mis destacados' : 'Ver mis compras',
                      onPressed: () => context.go(isPlan ? '/subscriptions/mine' : isFeatured ? '/store/featured' : '/purchases'),
                    ),
        ),
      ),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.intent, required this.expired});
  final bool expired;
  final PaymentIntent intent;

  @override
  Widget build(BuildContext context) {
    final (icon, color, bg, text) = switch (intent.status) {
      IntentStatus.paid => (Icons.check_circle_outline, AppColors.successDark, AppColors.successLight, 'Pago recibido. Tu dinero queda protegido.'),
      IntentStatus.cancelled => (Icons.block, AppColors.textSecondary, AppColors.surfaceContainerLow, 'Cancelaste esta compra. No se cobró nada.'),
      IntentStatus.refunded || IntentStatus.partiallyRefunded => (
          Icons.undo_rounded,
          AppColors.primaryDark,
          AppColors.primaryLight,
          'Devolvimos ${formatBs(intent.refundedAmount)} a tu cuenta.'
        ),
      _ => (
          Icons.timer_off_outlined,
          AppColors.warningDark,
          AppColors.warningLight,
          expired && intent.purpose == PaymentPurpose.checkout
              ? 'El QR venció, el producto volvió a estar disponible'
              : 'El QR venció'
        ),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color))),
        ],
      ),
    );
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.intent, required this.orders, required this.shipments});
  final PaymentIntent intent;
  final List<Order> orders;
  final List<Shipment> shipments;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget row(String label, String value, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Expanded(child: Text(label, style: strong ? textTheme.labelLarge : textTheme.bodyMedium)),
              Text(value, style: (strong ? AppTypography.price : AppTypography.priceSm).copyWith(color: AppColors.textPrimary)),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Detalle', style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          for (final o in orders)
            row('${o.unitCount} x ${o.title}${o.size == null ? '' : ' · Talla ${o.size}'}', formatBs(o.totalAmount)),
          const Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.sm), child: Divider()),
          for (final s in shipments)
            row(
              '${shipmentRouteLabel(isIntercity: s.isIntercity, originCity: s.originCity, destCity: s.destCity)}${s.isPriority ? ' · prioritario' : ''}',
              formatBs(s.totalFee),
            ),
          if (intent.serviceFeeAmount > 0)
            row(orders.any((order) => order.isCoordinated) ? 'Tarifa por uso de la app' : 'Tarifa de servicio', formatBs(intent.serviceFeeAmount)),
          const Padding(padding: EdgeInsets.symmetric(vertical: AppSpacing.sm), child: Divider()),
          row('Total', formatBs(intent.totalAmount), strong: true),
        ],
      ),
    );
  }
}

/// Solo en modo pruebas (mock): simula lo que hacen la pasarela y el cron.
class _TestTools extends ConsumerWidget {
  const _TestTools({required this.intent});
  final PaymentIntent intent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(ordersProvider.notifier);
    void say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.sm,
      children: [
        TextButton.icon(
          onPressed: () => say(notifier.simulatePaymentWebhook(intent.id)),
          icon: const Icon(Icons.science_outlined, size: 18),
          label: Text(intent.isAwaiting ? 'Simular pago' : 'Simular pago tardío'),
        ),
        if (intent.isAwaiting)
          TextButton.icon(
            onPressed: () => notifier.simulateQrExpiry(intent.id),
            icon: const Icon(Icons.timer_off_outlined, size: 18),
            label: const Text('Simular vencimiento'),
          ),
      ],
    );
  }
}

/// Solo depuración contra el back en modo simulado: dispara el mismo flujo
/// que el webhook de la pasarela (`POST /dev/payments/:intentId/confirm`).
final _fakePaymentProvider = FutureProvider.autoDispose<bool>((ref) async {
  final mode = asJson(await ref.watch(apiClientProvider).get('/dev/payments/mode'));
  return mode['provider'] == 'fake';
});

class _DevConfirmButton extends ConsumerStatefulWidget {
  const _DevConfirmButton({required this.intentId});
  final String intentId;

  @override
  ConsumerState<_DevConfirmButton> createState() => _DevConfirmButtonState();
}

class _DevConfirmButtonState extends ConsumerState<_DevConfirmButton> {
  bool _busy = false;

  Future<void> _confirm() async {
    setState(() => _busy = true);
    String? error;
    try {
      await ref.read(dioProvider).post('/dev/payments/${widget.intentId}/confirm');
    } on DioException catch (e) {
      final data = e.response?.data;
      error = 'No se pudo simular el pago (${e.response?.statusCode ?? 'sin respuesta'})'
          '${data is Map && data['message'] != null ? ': ${data['message']}' : ''}';
    } catch (e) {
      error = apiErrorText(e);
    }
    if (error == null) await ref.read(ordersProvider.notifier).loadIntent(widget.intentId);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Pago simulado confirmado')));
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: _busy ? null : _confirm,
        icon: const Icon(Icons.science_outlined, size: 18),
        label: Text(_busy ? 'Confirmando…' : 'Simular pago (dev)'),
      );
}
