import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/config/app_env.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/mock/mock_backend.dart';
import '../../../core/models/delivery_profit_requests.dart';
import '../../../core/network/api/cart_api.dart';
import '../../../core/network/api/orders_api.dart';
import '../../../core/network/dto/dto.dart';
import '../../../core/network/mappers/commerce_dto_mappers.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/providers/catalog_provider.dart';
import '../../../core/providers/logistics_provider.dart';
import '../../../core/providers/orders_provider.dart';
import '../../catalog/presentation/models/catalog_models.dart';

/// Cotización del checkout con tipo de delivery:
/// `POST /cart/quote { addressId, deliveryType? }` o
/// `POST /orders/quote { productId, quantity, addressId, size?, deliveryType? }`.
///
/// Flujo de la pantalla: cotizar STANDARD → pintar `deliveryOptions` → si
/// elige PRIORITY, cotizar de nuevo con PRIORITY → pagar con el mismo tipo.
/// Con la API usa `CartApi` / `OrdersApi`; en mock, `OrdersNotifier.quote` +
/// `MockBackend.quote`. Las dos pasan por `CheckoutQuoteResponseDto` → mapper.
final checkoutQuoteRepositoryProvider = Provider<CheckoutQuoteRepository>(
  (ref) => AppEnv.useApi
      ? ApiCheckoutQuoteRepository(ref.watch(cartApiProvider), ref.watch(ordersApiProvider), ref)
      : MockCheckoutQuoteRepository(ref),
);

abstract interface class CheckoutQuoteRepository {
  Future<CheckoutQuote> quote(CheckoutRequest request);

  /// `POST /cart/checkout` o `POST /orders` con el mismo `deliveryType` que se
  /// cotizó. Todo o nada: si falla (400) no reserva stock ni genera QR.
  Future<PaymentIntentDetail> checkout(CheckoutRequest request);
}

String _buyerName(Ref ref) {
  final auth = ref.read(authProvider);
  return auth is AuthAuthenticated ? auth.name : '';
}

class ApiCheckoutQuoteRepository implements CheckoutQuoteRepository {
  ApiCheckoutQuoteRepository(this._cart, this._orders, this._ref);
  final CartApi _cart;
  final OrdersApi _orders;
  final Ref _ref;

  @override
  Future<CheckoutQuote> quote(CheckoutRequest request) async {
    final dto = request.fromCart
        ? await _cart.quote(request.toCartDto())
        : await _orders.quoteOrder(request.toQuoteOrderDto(), liveId: request.liveId);
    final liveProduct = request.liveId == null ? null : request.buyNow?.product;
    final unitPrice = dto.items.where((item) => item.productId == liveProduct?.id).firstOrNull?.unitPrice;
    if (liveProduct != null && unitPrice != null && unitPrice - liveProduct.finalPrice >= 0.01) {
      throw ValidationException('El precio del live cambió. Vuelve al live y revisa el producto.');
    }
    return dto.toDomain(productOf: (id) => id == liveProduct?.id
        ? liveProduct?.copyWith(price: unitPrice)
        : _ref.read(productByIdProvider(id)));
  }

  @override
  Future<PaymentIntentDetail> checkout(CheckoutRequest request) async {
    Product? productOf(String id) => _ref.read(productByIdProvider(id));
    final detail = request.fromCart
        ? (await _cart.checkout(request.toCartDto())).toDomain(buyerName: _buyerName(_ref), productOf: productOf)
        : (await _orders.createOrder(request.toCreateOrderDto())).toDomain(buyerName: _buyerName(_ref), productOf: productOf);
    // La pantalla de pago y «Mis compras» leen el QR del almacén.
    _ref.read(ordersProvider.notifier).applyDetail(detail);
    // El backend saca del carrito lo que se compró.
    if (request.fromCart) _ref.read(cartProvider.notifier).reload();
    return detail;
  }
}

class MockCheckoutQuoteRepository implements CheckoutQuoteRepository {
  MockCheckoutQuoteRepository(this._ref);
  final Ref _ref;

  Address _address(String id) {
    for (final a in _ref.read(addressesProvider)) {
      if (a.id == id) return a;
    }
    throw ServerException('Dirección no encontrada', statusCode: 404);
  }

  List<PurchaseLine> _lines(CheckoutRequest request) => request.buyNow != null
      ? [request.buyNow!]
      : [for (final i in _ref.read(cartProvider)) PurchaseLine(product: i.product, quantity: i.quantity, size: i.size)];

  @override
  Future<PaymentIntentDetail> checkout(CheckoutRequest request) async {
    final result = _ref.read(ordersProvider.notifier).checkout(
          lines: _lines(request),
          address: request.addressId == null ? null : _address(request.addressId!),
          fromCart: request.fromCart,
          deliveryType: request.deliveryType,
          liveId: request.liveId,
          reception: request.reception,
        );
    if (!result.ok) throw ValidationException(result.error ?? 'No se pudo generar el QR');
    return PaymentIntentDetail(intent: result.intent!, orders: result.orders, shipments: result.shipments);
  }

  @override
  Future<CheckoutQuote> quote(CheckoutRequest request) async {
    final address = request.addressId == null ? null : _address(request.addressId!);
    final orders = _ref.read(ordersProvider.notifier);
    // v4: dirección sin zona/pin o con la zona desactivada → 400 como el backend.
    final problem = address == null ? null : orders.addressProblem(address);
    if (problem != null) throw ValidationException(problem);
    final window = request.reception;
    if (window != null && window.error != null) throw ValidationException(window.error!);
    final lines = _lines(request);
    final quote = orders.quote(lines: lines, address: address, deliveryType: request.deliveryType, reception: window, liveId: request.liveId);
    if (address == null) return quote;
    final json = MockBackend.quote(quote, address: address);
    return CheckoutQuoteResponseDto.fromJson(json).toDomain(productOf: (id) =>
        request.liveId != null && request.buyNow?.product.id == id
            ? request.buyNow!.product
            : _ref.read(productByIdProvider(id)));
  }
}

/// Cotización lista para la pantalla. En mock se recalcula cuando cambian el
/// carrito, el catálogo (stock, precio), el recojo o las tarifas.
final checkoutQuoteProvider = FutureProvider.family<CheckoutQuote, CheckoutRequest>((ref, request) async {
  if (AppEnv.useMock) {
    ref.watch(cartProvider);
    ref.watch(productsProvider);
    ref.watch(storePickupsProvider);
    ref.watch(deliveryRatesProvider);
    ref.watch(intercityRatesProvider);
    ref.watch(addressesProvider);
  }
  return ref.watch(checkoutQuoteRepositoryProvider).quote(request);
});
