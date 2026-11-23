import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show debugPrint;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../../features/catalog/presentation/models/catalog_models.dart';
import '../../features/notifications/domain/models/notification_model.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../config/app_env.dart';
import '../config/app_features.dart';
import '../network/dto/app_config.dart';
import '../mock/mock_backend.dart';
import '../mock/fixtures/handoff_fixtures.dart';
import '../network/dto/pending_handoff.dart';
import '../mock/v4/mock_v4.dart';
import '../constants/delivery_zones.dart';
import '../mock/mock_seeds.dart';
import '../models/delivery_profit_requests.dart';
import '../network/api/admin_api.dart';
import '../network/api/admin_orders_api.dart';
import '../network/api/admin_payment_intents_api.dart';
import '../network/api/delivery_admin_api.dart';
import '../network/api/delivery_api.dart';
import '../network/api/orders_api.dart';
import '../network/api/payment_intents_api.dart';
import '../network/api_call.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../network/dto/dto.dart';
import '../network/json_utils.dart';
import '../network/mappers/catalog_dto_mappers.dart';
import '../network/mappers/commerce_dto_mappers.dart';
import '../constants/enum_codec.dart';
import '../constants/app_enums.dart';
import '../realtime/realtime_events.dart';
import '../utils/formatters.dart';
import '../utils/status_labels.dart';
import '../../features/logistics/data/delivery_repository.dart' show deliveryReportByQueryProvider;
import 'catalog_provider.dart';
import 'chat_provider.dart';
import 'featured_provider.dart';
import 'logistics_provider.dart';
import 'notifications_provider.dart';
import 'support_provider.dart';

export '../models/commerce_models.dart';
export 'logistics_provider.dart' show ShippingQuote, quoteShipping;

// Motor de compra v3:
// checkout → un QR (PaymentIntent) por productos + envío → envíos por zona
// (Shipment) → la tienda marca listo → el repartidor recoge y entrega con el
// PIN → 24 h para reclamar → pago al vendedor.
//
// Modo demo: todo corre en memoria con las reglas del backend (`_mock…`).
// Modo servidor: los mismos almacenes ([ordersProvider],
// [paymentIntentsProvider], [shipmentsProvider]) funcionan como caché de lo
// que responde la API (`/orders`, `/payment-intents`, `/delivery/*`,
// `/admin/delivery/*`, `/admin/payment-intents/*`): cada acción llama al
// endpoint y vuelve a pedir la entidad para que la pantalla vea el estado
// real.

/// Id del comprador logueado en la fase mock.
const String kCurrentBuyerId = 'user_1';

/// Id del comprador logueado: mock → [kCurrentBuyerId]; API →
/// `buyerProfile.id` de GET /users/me.
String get currentBuyerKey => AppEnv.useApi ? (Session.buyerId ?? '') : kCurrentBuyerId;

/// v4: tarifa de servicio por producto distinto (`SERVICE_FEE_PER_PRODUCT`).
const double kServiceFeePerProduct = 1;

String? _validateSize(Product product, String? size) {
  final sizes = product.sizes;
  if (sizes.isEmpty) return size == null ? null : '"${product.title}" no tiene tallas';
  if (size == null || size.trim().isEmpty) return 'Elige una talla de "${product.title}"';
  if (!sizes.contains(size)) return 'La talla $size no existe para "${product.title}"';
  return null;
}

/// Vigencia del QR (backend: 15 min).
const Duration kOrderQrLifetime = Duration(minutes: 5);

/// Ventana para reclamar después de la entrega (`ESCROW_CONFIRMATION_HOURS`).
const Duration kConfirmationWindow = Duration(hours: 24);

/// Un pago tardío recupera la compra hasta 48 h después de vencer el QR.
const Duration kLatePaymentRecovery = Duration(hours: 48);

/// Se puede reportar el pago de un QR vencido hasta 7 días después.
const Duration kLatePaymentClaim = Duration(days: 7);

/// Acciones de resolución de disputas / tickets (ResolveTicketDto).
enum ResolutionAction { refundBuyer, partialRefund, releaseToSeller, removeReview, dismiss }

/// Resultado de `POST /admin/payment-intents/:id/verify`.
enum VerifyResult { recovered, refunded, confirmed }

/// Respuesta del checkout: el QR, los envíos y las órdenes, o el error que
/// nombra el producto o la tienda que falló (todo o nada).
class CheckoutResult {
  const CheckoutResult({this.intent, this.orders = const [], this.shipments = const [], this.error});
  final PaymentIntent? intent;
  final List<Order> orders;
  final List<Shipment> shipments;
  final String? error;
  bool get ok => intent != null && error == null;
}

/// `GET /payment-intents/me/last-expired`.
class LastExpiredInfo {
  const LastExpiredInfo({required this.intent, required this.canReport, this.reason});
  final PaymentIntent intent;
  final bool canReport;
  final String? reason;
}

// ── Almacenes ─────────────────────────────────────────────────────────

final paymentIntentsProvider = StateProvider<List<PaymentIntent>>((ref) {
  ref.watch(sessionScopeProvider);
  return AppEnv.useMock ? _mockIntents() : const [];
});
final shipmentsProvider = StateProvider<List<Shipment>>((ref) {
  ref.watch(sessionScopeProvider);
  return AppEnv.useMock ? _mockShipments() : const [];
});

/// Se incrementa cuando cambian las ventas en el servidor (venta pagada,
/// pedido listo, envío actualizado): «Mis ventas» vuelve a pedir la lista.
final salesRefreshProvider = StateProvider<int>((ref) => 0);

final intentByIdProvider = Provider.family<PaymentIntent?, String>((ref, id) {
  for (final i in ref.watch(paymentIntentsProvider)) {
    if (i.id == id) return i;
  }
  return null;
});

final shipmentByIdProvider = Provider.family<Shipment?, String>((ref, id) {
  for (final s in ref.watch(shipmentsProvider)) {
    if (s.id == id) return s;
  }
  return null;
});

/// Órdenes (OrderTicket). Cada método devuelve el mensaje de error exacto
/// del backend o null si se aplicó.
class OrdersNotifier extends StateNotifier<List<Order>> {
  OrdersNotifier(this._ref, {bool loggedIn = false}) : super(AppEnv.useMock ? _mockOrders() : const []) {
    if (AppEnv.useMock) {
      // Simula el cron del backend que vence los QR no pagados.
      _cron = Timer.periodic(const Duration(seconds: 20), (_) => expireOverdueQrs());
    } else if (loggedIn) {
      // Mis compras (y sus QR) al iniciar sesión.
      loadPurchases();
    }
  }

  final Ref _ref;
  Timer? _cron;
  final _random = Random();
  // Demo: los ids nuevos siguen al mayor de los datos de ejemplo (si no,
  // un QR nuevo reutilizaba `PI-1010` y mezclaba órdenes de otra compra).
  late int _orderSeq = _nextSeq(state.map((o) => o.id), 'ORD-', 98440);
  late int _intentSeq = _nextSeq(_ref.read(paymentIntentsProvider).map((i) => i.id), 'PI-', 1010);
  late int _shipmentSeq = _nextSeq(_ref.read(shipmentsProvider).map((s) => s.id), 'SH-', 510);

  static int _nextSeq(Iterable<String> ids, String prefix, int min) {
    var next = min;
    for (final id in ids) {
      if (!id.startsWith(prefix)) continue;
      final n = int.tryParse(id.substring(prefix.length));
      if (n != null && n >= next) next = n + 1;
    }
    return next;
  }

  @override
  void dispose() {
    _cron?.cancel();
    super.dispose();
  }

  // ── Helpers ─────────────────────────────────────────────────────────

  Order? _byId(String id) {
    for (final o in state) {
      if (o.id == id) return o;
    }
    return null;
  }

  List<PaymentIntent> get _intents => _ref.read(paymentIntentsProvider);
  List<Shipment> get _shipments => _ref.read(shipmentsProvider);

  PaymentIntent? _intent(String id) {
    for (final i in _intents) {
      if (i.id == id) return i;
    }
    return null;
  }

  Shipment? _shipment(String id) {
    for (final s in _shipments) {
      if (s.id == id) return s;
    }
    return null;
  }

  void _putIntent(PaymentIntent intent) {
    final list = _intents;
    final exists = list.any((i) => i.id == intent.id);
    _ref.read(paymentIntentsProvider.notifier).state =
        exists ? [for (final i in list) i.id == intent.id ? intent : i] : [intent, ...list];
  }

  void _putShipment(Shipment shipment) {
    final list = _shipments;
    final exists = list.any((s) => s.id == shipment.id);
    _ref.read(shipmentsProvider.notifier).state =
        exists ? [for (final s in list) s.id == shipment.id ? shipment : s] : [shipment, ...list];
  }

  void _replace(Order order) {
    state = [for (final o in state) o.id == order.id ? order : o];
  }

  List<Order> _ordersOfIntent(String intentId) => state.where((o) => o.paymentIntentId == intentId).toList();
  List<Order> _ordersOfShipment(String shipmentId) => state.where((o) => o.shipmentId == shipmentId).toList();

  String _firstOrderLink(String shipmentId) {
    final orders = _ordersOfShipment(shipmentId);
    return orders.isEmpty ? '/purchases' : '/orders/${orders.first.id}';
  }

  /// El envío cambia y cada orden copia el estado en `deliveryStatus`.
  /// Emite `shipmentUpdated` (comprador y tiendas del envío).
  void _setShipment(Shipment shipment, {Order Function(Order)? orderChange}) {
    final previous = _shipment(shipment.id);
    _putShipment(shipment);
    state = [
      for (final o in state)
        if (o.shipmentId == shipment.id)
          (orderChange?.call(o) ?? o).copyWith(deliveryStatus: shipment.status)
        else
          o,
    ];
    if (previous?.status != shipment.status) {
      _ref.read(realtimeBusProvider).emit(ShipmentUpdatedEvent(
            shipmentId: shipment.id,
            paymentIntentId: shipment.paymentIntentId,
            status: shipment.status,
            orders: [for (final o in _ordersOfShipment(shipment.id)) (id: o.id, deliveryStatus: o.deliveryStatus)],
            updatedAt: DateTime.now(),
          ));
    }
  }

  void _notify(String title, String body, {NotificationType type = NotificationType.logistics, String category = 'Pedidos', String? link}) {
    _ref.read(notificationsProvider.notifier).notify(title, body, type: type, category: category, link: link);
  }

  /// Reserva (delta negativo) o devuelve (delta positivo) stock.
  void _adjustStock(String productId, int delta, {String? size}) {
    final products = _ref.read(productsProvider);
    for (final p in products) {
      if (p.id == productId) {
        final variants = size == null ? p.productVariants : [
          for (final variant in p.productVariants)
            if (variant.size == size)
              ProductVariant(id: variant.id, size: variant.size, price: variant.price,
                stockAvailable: variant.stockAvailable + delta)
            else variant,
        ];
        _ref.read(productsProvider.notifier).update(p.copyWith(
          stockAvailable: p.stockAvailable + delta, productVariants: variants,
        ));
        return;
      }
    }
    final stock = _ref.read(mockLiveStockProvider.notifier);
    final available = stock.state[productId];
    if (available != null) {
      stock.state = {...stock.state, productId: available + delta};
    }
  }

  Product? _liveProduct(String productId) {
    for (final p in _ref.read(productsProvider)) {
      if (p.id == productId) return p;
    }
    return null;
  }

  String _buyerName() {
    final auth = _ref.read(authProvider);
    return auth is AuthAuthenticated ? auth.name : 'Comprador';
  }

  String _pin() => (100000 + _random.nextInt(900000)).toString();

  // ── Cotización (POST /cart/quote y POST /orders/quote) ──────────────

  /// Mismo cálculo que el checkout, sin reservar stock ni generar QR y sin
  /// cortar en el primer error. Valida cada producto (activo, no propio,
  /// talla, stock **único por producto** sumando sus tallas), la tienda
  /// (dirección de recojo) y la tarifa de envío.
  ///
  /// [deliveryType] (body `deliveryType?`): siempre devuelve las dos opciones
  /// en `deliveryOptions` para armar el selector. Si se pide PRIORITY y no
  /// aplica, los montos salen STANDARD, `deliveryError` trae el motivo y
  /// `canCheckout` es false.
  CheckoutQuote quote({
    required List<PurchaseLine> lines,
    required Address? address,
    DeliveryType deliveryType = DeliveryType.standard,
    ReceptionWindow? reception,
    String? liveId,
  }) =>
      _buildQuote(lines, address, deliveryType, reception, liveId);

  /// v4: la dirección necesita zona activa y pin. Mismos textos que el
  /// backend (el checkout y la cotización responden 400).
  String? addressProblem(Address address) {
    if (address.needsUpdate || address.zone == null || address.pin == null) return CheckoutV4Errors.addressNeedsUpdate;
    if (!_ref.read(mockV4Provider).isZoneActive(address.zone!.id)) return CheckoutV4Errors.zoneInactive;
    return null;
  }

  CheckoutQuote _buildQuote(List<PurchaseLine> lines, Address? address,
      [DeliveryType deliveryType = DeliveryType.standard, ReceptionWindow? reception, String? liveId, double? saleOfferServiceFee]) {
    final auth = _ref.read(authProvider);
    final isSeller = auth is AuthAuthenticated && auth.isSeller;
    final errors = <QuoteError>[];
    final unitsByProduct = <String, int>{};
    for (final l in lines) {
      unitsByProduct[l.product.id] = (unitsByProduct[l.product.id] ?? 0) + l.quantity;
    }
    final valid = <PurchaseLine>[];
    for (final l in lines) {
      final current = _liveProduct(l.product.id);
      final p = saleOfferServiceFee != null
          ? (current ?? l.product).copyWith(price: l.product.price, clearOffer: true)
          : liveId == null || current == null
          ? current ?? (liveId == null ? l.product : l.product.copyWith(
              stockAvailable: _ref.read(mockLiveStockProvider)[l.product.id],
            ))
          : current.copyWith(price: l.product.finalPrice, clearOffer: true);
      String? problem;
      if (isSeller && p.sellerId == CatalogMockData.currentSellerId) {
        problem = 'No puedes comprar tu propio producto';
      } else if (p.status != ProductStatus.active || (liveId != null && !p.purchasable)) {
        problem = '"${p.title}" no está disponible para compra';
      } else if (_validateSize(p, l.size) case final sizeError?) {
        problem = sizeError;
      } else if ((unitsByProduct[p.id] ?? 0) > p.stockAvailable) {
        problem = 'Stock insuficiente para "${p.title}"';
      }
      if (problem != null) {
        errors.add(QuoteError(productId: p.id, size: l.size, message: problem));
      } else {
        valid.add(PurchaseLine(product: p, quantity: l.quantity, size: l.size));
      }
    }
    if (address == null) {
      final totals = <String, double>{};
      for (final line in valid) {
        totals.update(line.product.sellerId, (amount) => amount + line.total, ifAbsent: () => line.total);
      }
      final config = _ref.read(appConfigProvider).value ?? AppConfigDto.defaults;
      final stores = <CheckoutStoreSummary>[
        for (final entry in totals.entries)
          (
            sellerId: entry.key,
            storeName: CatalogMockData.sellerOf(entry.key)?.storeName ?? 'Tienda',
            itemsAmount: entry.value,
            serviceFeeAmount: saleOfferServiceFee ?? config.serviceFeeTiers.firstWhere(
              (tier) => tier.upTo == null || entry.value <= tier.upTo!,
            ).fee.toDouble(),
          ),
      ];
      return CheckoutQuote(
        coordinated: true,
        items: valid,
        errors: errors,
        stores: stores,
        itemsAmount: totals.values.fold<double>(0, (sum, amount) => sum + amount),
        serviceFeeAmount: stores.fold<double>(0, (sum, store) => sum + store.serviceFeeAmount),
      );
    }
    final mock = _ref.read(mockV4Provider);
    final pickups = _ref.read(storePickupsProvider);
    final livePickups = {...pickups};
    if (liveId != null) {
      for (final line in valid) {
        final product = line.product;
        final pickup = pickups.values.where((item) => item.city == product.city).firstOrNull;
        if (pickup != null) livePickups.putIfAbsent(product.sellerId, () => pickup);
      }
    }
    ShippingQuote ship(DeliveryType type) => quoteShipping(
          lines: valid,
          address: address,
          pickups: livePickups,
          rates: _ref.read(deliveryRatesProvider),
          intercity: _ref.read(intercityRatesProvider),
          deliveryType: type,
          warehouseByArea: mock.warehouseAreas(),
          reception: reception,
        );
    final standard = ship(DeliveryType.standard);
    // 05-11-2026: el prioritario solo se ofrece si **ahora** hay motos en
    // turno para la zona de la tienda.
    final noMotos = standard.priorityAvailable &&
        !standard.shipments.every((q) => q.sellerIds.every((id) {
              final pickup = livePickups[id];
              return mock.priorityRidersOnShift(city: pickup?.city ?? q.originCity, zoneId: pickup?.pickupZone?.id);
            }));
    // 05-11 noche (BT2): con motos en turno pero todas ocupadas tampoco se ofrece.
    final allBusy = standard.priorityAvailable &&
        !noMotos &&
        !standard.shipments.every((q) => q.sellerIds.every((id) {
              final pickup = livePickups[id];
              return mock.priorityFreeRiderOnShift(city: pickup?.city ?? q.originCity, zoneId: pickup?.pickupZone?.id);
            }));
    final priorityAvailable = standard.priorityAvailable && !noMotos && !allBusy;
    final priorityReason = priorityAvailable
        ? null
        : (noMotos
            ? PriorityDeliveryErrors.noRidersOnShift
            : (allBusy ? PriorityDeliveryErrors.allRidersBusy : (standard.priorityError ?? PriorityDeliveryErrors.notInCity)));
    final usePriority = deliveryType.isPriority && priorityAvailable;
    final shipping = usePriority ? ship(DeliveryType.priority) : standard;
    errors.addAll(shipping.lineErrors);
    final items = [for (final q in shipping.shipments) ...q.lines];
    final itemsAmount = items.fold<double>(0, (s, l) => s + l.total);
    // v4: 1 Bs por producto distinto (la cantidad y la talla no suman).
    const perProduct = kServiceFeePerProduct;
    final serviceFee = {for (final l in items) l.product.id}.length * perProduct;
    final priorityFee = standard.priorityTotalFee;
    String? deliveryError;
    if (deliveryType.isPriority && !usePriority) {
      deliveryError = priorityReason;
    } else if (!deliveryType.isPriority && !standard.standardAvailable) {
      deliveryError = standard.standardError;
    }
    return CheckoutQuote(
      items: items,
      shipments: shipping.shipments,
      errors: errors,
      itemsAmount: itemsAmount,
      deliveryAmount: shipping.totalFee,
      serviceFeeAmount: serviceFee,
      serviceFeePerProduct: perProduct,
      dropoffZone: address.zone,
      reception: reception ?? address.reception,
      deliveryType: usePriority ? DeliveryType.priority : DeliveryType.standard,
      deliveryError: deliveryError,
      deliveryOptions: [
        DeliveryOption(
          type: DeliveryType.standard,
          available: standard.standardAvailable,
          reason: standard.standardError,
          deliveryAmount: standard.standardAvailable ? standard.totalFee : null,
          totalAmount: standard.standardAvailable ? itemsAmount + standard.totalFee + serviceFee : null,
        ),
        DeliveryOption(
          type: DeliveryType.priority,
          available: priorityAvailable,
          reason: priorityReason,
          deliveryAmount: priorityFee,
          totalAmount: priorityFee == null ? null : itemsAmount + priorityFee + serviceFee,
        ),
      ],
    );
  }

  // ── Checkout (POST /orders y POST /cart/checkout) ───────────────────

  /// Todo o nada: si la cotización tiene algún error no se crea nada y se
  /// devuelve el error que nombra el producto o la tienda. Si no, reserva
  /// stock y genera **un QR de 15 min** por productos + envíos, con una
  /// orden por producto **y talla**.
  ///
  /// [deliveryType]: el mismo que se cotizó. Si es PRIORITY y no aplica
  /// responde 400 con el motivo y no reserva stock ni genera QR.
  CheckoutResult checkout({
    required List<PurchaseLine> lines,
    required Address? address,
    DeliveryType deliveryType = DeliveryType.standard,
    ReceptionWindow? reception,
    String? liveId,
    double? saleOfferServiceFee,
  }) {
    if (lines.isEmpty) return const CheckoutResult(error: 'No hay productos para comprar');
    final addressError = address == null ? null : addressProblem(address);
    if (addressError != null) return CheckoutResult(error: addressError);
    final quote = _buildQuote(lines, address, deliveryType, reception, liveId, saleOfferServiceFee);
    if (!quote.canCheckout) {
      return CheckoutResult(
        error: quote.errors.isNotEmpty
            ? quote.errors.first.message
            : (quote.deliveryError ?? 'No hay productos para comprar'),
      );
    }

    final now = DateTime.now();
    final intent = PaymentIntent(
      id: 'PI-${_intentSeq++}',
      purpose: PaymentPurpose.checkout,
      ownerId: currentBuyerKey,
      itemsAmount: quote.itemsAmount,
      deliveryAmount: quote.deliveryAmount,
      serviceFeeAmount: quote.serviceFeeAmount,
      status: IntentStatus.awaitingPayment,
      createdAt: now,
      qrExpiresAt: now.add(Duration(minutes:
        (_ref.read(appConfigProvider).value ?? AppConfigDto.defaults).qrTtlMinutes['checkout'] ??
            kOrderQrLifetime.inMinutes,
      )),
    );
    final window = reception ?? address?.reception;
    final feeCharged = <String>{};
    final mock = _ref.read(mockV4Provider);

    final buyerName = _buyerName();
    final shipments = <Shipment>[];
    final orders = <Order>[];
    if (address != null) {
      for (final q in quote.shipments) {
        final shipment = Shipment(
          id: 'SH-${_shipmentSeq++}',
          paymentIntentId: intent.id,
          status: DeliveryStatus.awaitingStore,
          isIntercity: q.isIntercity,
          originDepartment: q.originDepartment,
          originCity: q.originCity,
          destDepartment: address.department,
          destCity: address.city,
          buyerId: currentBuyerKey,
          buyerName: buyerName,
          dropoffZone: address.zone,
          dropoffLat: address.lat,
          dropoffLng: address.lng,
          receptionFrom: window?.from,
          receptionTo: window?.to,
          dropoffReference: address.reference,
          dropoffPhone: address.phone,
          deliveryFee: q.deliveryFee,
          intercityFee: q.intercityFee,
          estimatedDays: q.estimatedDays,
          createdAt: now,
          deliveryType: q.deliveryType,
          // Estándar v4: pasa por el depósito del área (y el de destino si es interciudad).
          originWarehouseId: q.deliveryType.isPriority ? null : q.warehouseId,
          destWarehouseId: q.deliveryType.isPriority || !q.isIntercity ? null : mock.warehouseAreas()[DeliveryZones.zoneOf(address.city)]?.id,
          estimatedDispatchDate: q.estimatedDispatchDate == null ? null : DateTime.tryParse(q.estimatedDispatchDate!),
        );
        shipments.add(shipment);
        for (final l in q.lines) {
          orders.add(Order(
            id: 'ORD-${_orderSeq++}',
            buyerId: currentBuyerKey,
            buyerName: buyerName,
            sellerId: l.product.sellerId,
            items: [OrderItem(product: l.product, quantity: l.quantity, priceAtPurchase: l.product.finalPrice, size: l.size)],
            totalAmount: l.total, // la oferta activa se aplica sola
            createdAt: now,
            paymentIntentId: intent.id,
            shipmentId: shipment.id,
            // Comisión congelada al comprar (el payout la usa aunque cambie el plan).
            commissionPercentage: _commissionOf(l.product.sellerId),
            deliveryType: q.deliveryType,
            // Valor de compra copiado al vender: cambiarlo después no altera la venta.
            unitCost: l.product.costPrice,
            showProfit: l.product.sellerId == CatalogMockData.currentSellerId,
            serviceFeeAmount: feeCharged.add(l.product.id) ? quote.serviceFeePerProduct : 0,
          ));
        }
      }
    } else {
      for (final line in quote.items) {
        final sellerId = line.product.sellerId;
        orders.add(Order(
          id: 'ORD-${_orderSeq++}',
          buyerId: currentBuyerKey,
          buyerName: buyerName,
          sellerId: sellerId,
          items: [OrderItem(product: line.product, quantity: line.quantity, priceAtPurchase: line.product.finalPrice, size: line.size)],
          totalAmount: line.total,
          createdAt: now,
          paymentIntentId: intent.id,
          shipmentId: '',
          fulfillmentMode: 'COORDINATED',
          showProfit: sellerId == CatalogMockData.currentSellerId,
          unitCost: line.product.costPrice,
          serviceFeeAmount: feeCharged.add(sellerId)
              ? quote.stores.firstWhere((store) => store.sellerId == sellerId).serviceFeeAmount
              : 0,
        ));
      }
    }

    _putIntent(intent);
    for (final s in shipments) {
      _putShipment(s);
    }
    state = [...orders, ...state];
    for (final l in quote.items) {
      _adjustStock(l.product.id, -l.quantity, size: l.size);
      // La compra vincula (o crea) el chat comprador-tienda del producto.
      if (saleOfferServiceFee == null) {
        _ref.read(chatSessionsProvider.notifier).openOrCreate(
              counterpartId: l.product.sellerId,
              counterpartName: CatalogMockData.sellerOf(l.product.sellerId)?.storeName ?? 'Tienda',
              productId: l.product.id,
              productTitle: l.product.title,
            );
      }
    }
    return CheckoutResult(intent: intent, orders: orders, shipments: shipments);
  }

  /// Comisión del plan de la tienda al momento de comprar (v4: la de su
  /// suscripción vigente o la opción NONE de su plan).
  double _commissionOf(String sellerId) => _ref.read(mockV4Provider).commissionOf(sellerId);

  // ── QR: pago, cancelación y vencimiento ─────────────────────────────

  /// Pago confirmado: todas las órdenes del QR a la vez pasan a
  /// HELD_IN_ESCROW y cada envío recibe su PIN.
  void _markPaid(PaymentIntent intent) {
    final paidAt = DateTime.now();
    _putIntent(intent.copyWith(status: IntentStatus.paid, paidAt: paidAt));
    final bus = _ref.read(realtimeBusProvider);
    if (intent.purpose == PaymentPurpose.featured) {
      final placementId = intent.featuredPlacementId;
      if (placementId != null) _ref.read(featuredPlacementsProvider.notifier).markPaid(placementId);
      bus.emit(PaymentConfirmedEvent(paymentIntentId: intent.id, purpose: intent.purpose, status: IntentStatus.paid, paidAt: paidAt));
      return;
    }
    if (intent.purpose == PaymentPurpose.subscription) {
      // v4: el pago de una suscripción activa el plan (o programa la renovación).
      _ref.read(mockV4Provider).onSubscriptionPaid(intent.id);
      bus.emit(PaymentConfirmedEvent(paymentIntentId: intent.id, purpose: intent.purpose, status: IntentStatus.paid, paidAt: paidAt));
      _notify('Pago de suscripción confirmado', 'Tu plan ya está activo.', type: NotificationType.finance, category: 'Plan',
          link: '/subscriptions/mine');
      return;
    }
    for (final s in _shipments.where((s) => s.paymentIntentId == intent.id).toList()) {
      _putShipment(s.copyWith(status: DeliveryStatus.awaitingStore, deliveryCode: _pin()));
    }
    state = [
      for (final o in state)
        o.paymentIntentId == intent.id
            ? o.copyWith(paymentStatus: PaymentStatus.heldInEscrow, deliveryStatus: o.isCoordinated ? DeliveryStatus.awaitingHandoff : DeliveryStatus.awaitingStore, wasPaid: true)
            : o,
    ];
    final orders = _ordersOfIntent(intent.id);
    for (final o in orders) {
      _ref.read(chatSessionsProvider.notifier).markSaleConcluded(o.sellerId, o.items.first.product.id, orderId: o.isCoordinated ? o.id : null);
      if (o.sellerId == CatalogMockData.currentSellerId) {
        if (o.isCoordinated) {
          _notify('Nueva venta: ${o.title}', 'Coordina la entrega con el comprador por chat.',
              type: NotificationType.finance, category: 'Ventas', link: '/orders/${o.id}?as=seller');
        } else if (o.isPriority) {
          // Backend: «Pedido prioritario pagado» en lugar de «Nuevo pedido pagado».
          _notify('Pedido prioritario pagado', '${o.title}: el comprador eligió delivery prioritario. Prepáralo cuanto antes y márcalo como listo.',
              type: NotificationType.finance, category: 'Ventas', link: '/orders/${o.id}?as=seller');
        } else {
          _notify('Nueva venta: ${o.title}', 'El pago está protegido. Prepara el pedido y márcalo como listo para que lo recoja el repartidor.',
              type: NotificationType.finance, category: 'Ventas', link: '/orders/${o.id}?as=seller');
        }
      }
    }
    if (orders.isNotEmpty) {
      _notify('Pago exitoso', 'Recibimos ${formatBs(intent.totalAmount)}. Tu dinero queda protegido hasta que recibas el pedido.',
          type: NotificationType.finance, category: 'Pago QR', link: '/orders/${orders.first.id}');
    }
    final orderIds = [for (final o in orders) o.id];
    bus.emit(PaymentConfirmedEvent(
      paymentIntentId: intent.id,
      purpose: intent.purpose,
      status: IntentStatus.paid,
      paidAt: paidAt,
      orderIds: orderIds,
    ));
    for (final sellerId in {for (final o in orders) o.sellerId}) {
      bus.emit(NewPaidOrderEvent(paymentIntentId: intent.id, sellerId: sellerId, paidAt: paidAt, orderIds: orderIds));
    }
  }

  /// QR vencido o cancelado sin cobro: órdenes REFUNDED y stock devuelto.
  void _voidIntent(PaymentIntent intent, IntentStatus status) {
    _putIntent(intent.copyWith(status: status));
    if (intent.purpose == PaymentPurpose.subscription) {
      _ref.read(mockV4Provider).onSubscriptionPaymentVoided(intent.id);
      return;
    }
    if (intent.purpose == PaymentPurpose.featured) {
      final placementId = intent.featuredPlacementId;
      if (placementId != null) {
        _ref.read(featuredPlacementsProvider.notifier).markUnpaid(placementId, cancelled: status == IntentStatus.cancelled);
      }
      return;
    }
    for (final o in _ordersOfIntent(intent.id)) {
      if (!o.isAwaitingPayment) continue;
      _replace(o.copyWith(paymentStatus: PaymentStatus.refunded));
      for (final i in o.items) {
        _adjustStock(i.product.id, i.quantity, size: i.size);
      }
    }
  }

  /// POST /orders/:id/cancel: cancela **todo el checkout** (todas las
  /// órdenes de ese QR) mientras no se haya pagado.
  String? _mockCancelCheckout(String orderId) {
    final o = _byId(orderId);
    if (o == null) return 'Orden no encontrada';
    final intent = _intent(o.paymentIntentId);
    if (intent == null || !intent.isAwaiting) return 'Solo se pueden cancelar órdenes que aún no fueron pagadas';
    _voidIntent(intent, IntentStatus.cancelled);
    return null;
  }

  /// Cancela un QR por su id (destacados, o desde la pantalla de pago).
  String? _mockCancelIntent(String intentId) {
    final intent = _intent(intentId);
    if (intent == null || !intent.isAwaiting) return 'Este QR ya no se puede cancelar';
    _voidIntent(intent, IntentStatus.cancelled);
    return null;
  }

  /// Cron del backend (`cancelAbandonedOrders`): QR vencidos → EXPIRED.
  /// Con la API lo hace el servidor: no se toca nada local.
  void expireOverdueQrs() {
    if (AppEnv.useApi) return;
    for (final i in List.of(_intents)) {
      if (i.isClockExpired) _voidIntent(i, IntentStatus.expired);
    }
  }

  /// Pruebas: vence el QR ahora sin esperar los 15 min.
  void simulateQrExpiry(String intentId) {
    final intent = _intent(intentId);
    if (intent == null || !intent.isAwaiting) return;
    _voidIntent(intent, IntentStatus.expired);
  }

  /// Simula el webhook de la pasarela (`POST /orders/webhook/payment`).
  /// - QR vigente → pagado.
  /// - QR vencido hace < 48 h y con stock → **recupera la compra**.
  /// - Sin stock, producto pausado, más de 48 h o QR cancelado → devuelve el dinero.
  /// Devuelve un texto para mostrar en pruebas.
  String simulatePaymentWebhook(String intentId) {
    final intent = _intent(intentId);
    if (intent == null) return 'QR no encontrado';
    switch (intent.status) {
      case IntentStatus.awaitingPayment:
        _markPaid(intent);
        return 'Pago confirmado';
      case IntentStatus.expired:
        return _latePayment(intent) == VerifyResult.recovered
            ? 'Pago tardío: se recuperó la compra'
            : 'Pago tardío: se devolvió el dinero';
      case IntentStatus.cancelled:
        _refundIntent(intent, 'El QR estaba cancelado cuando llegó tu pago.');
        return 'QR cancelado: se devolvió el dinero';
      default:
        return 'Este QR ya estaba pagado';
    }
  }

  VerifyResult _latePayment(PaymentIntent intent) {
    final tooLate = DateTime.now().difference(intent.qrExpiresAt) > kLatePaymentRecovery;
    String? problem;
    if (tooLate) problem = 'Pasaron más de 48 horas desde que venció el QR.';
    if (intent.purpose == PaymentPurpose.checkout && problem == null) {
      for (final o in _ordersOfIntent(intent.id)) {
        final p = _liveProduct(o.items.first.product.id);
        if (p == null || p.status != ProductStatus.active) {
          problem = '"${o.title}" ya no está disponible.';
          break;
        }
        if (p.stockAvailable < o.unitCount) {
          problem = '"${o.title}" se quedó sin stock.';
          break;
        }
      }
    }
    if (problem != null) {
      _refundIntent(intent, problem);
      return VerifyResult.refunded;
    }
    if (intent.purpose == PaymentPurpose.checkout) {
      for (final o in _ordersOfIntent(intent.id)) {
        _adjustStock(o.items.first.product.id, -o.unitCount, size: o.items.first.size);
      }
      state = [
        for (final o in state) o.paymentIntentId == intent.id ? o.copyWith(paymentStatus: PaymentStatus.awaitingQr) : o,
      ];
    }
    _markPaid(intent);
    _notify('Recuperamos tu compra', 'Tu pago llegó después de que venciera el QR, pero los productos seguían disponibles.',
        type: NotificationType.finance, category: 'Pago QR');
    return VerifyResult.recovered;
  }

  void _refundIntent(PaymentIntent intent, String reason) {
    _putIntent(intent.copyWith(status: IntentStatus.refunded, refundedAmount: intent.totalAmount));
    _notify('Devolvimos tu pago', '$reason Te devolvimos ${formatBs(intent.totalAmount)} por la pasarela.',
        type: NotificationType.finance, category: 'Pago QR');
  }

  // ── QR vencido: «ya pagué» ──────────────────────────────────────────

  /// GET /payment-intents/me/last-expired: el último QR vencido del usuario
  /// (compra o destacado). Solo se puede reportar el último, hasta 7 días.
  LastExpiredInfo? lastExpired() {
    final owners = {currentBuyerKey, CatalogMockData.currentSellerId};
    final expired = _intents.where((i) => owners.contains(i.ownerId) && i.status == IntentStatus.expired).toList()
      ..sort((a, b) => b.qrExpiresAt.compareTo(a.qrExpiresAt));
    if (expired.isEmpty) return null;
    final last = expired.first;
    if (last.reportTicketId != null) {
      return LastExpiredInfo(intent: last, canReport: false, reason: 'Ya reportaste este pago. Te avisaremos cuando lo verifiquemos.');
    }
    if (DateTime.now().difference(last.qrExpiresAt) > kLatePaymentClaim) {
      return LastExpiredInfo(intent: last, canReport: false, reason: 'Pasaron más de 7 días desde que venció el QR.');
    }
    return LastExpiredInfo(intent: last, canReport: true);
  }

  /// POST /payment-intents/:id/report-payment: abre un ticket PAYMENT y
  /// avisa a soporte. Devuelve el error o null.
  String? _mockReportPayment(String intentId, {String? reference, String? receiptUrl, String? note}) {
    final info = lastExpired();
    if (info == null || info.intent.id != intentId) return 'Solo puedes reportar el pago de tu último QR vencido';
    if (!info.canReport) return info.reason;
    final ticketId = _ref.read(supportTicketsProvider.notifier).openPaymentReport(
          intent: info.intent,
          userName: _buyerName(),
          reference: reference,
          receiptUrl: receiptUrl,
          note: note,
        );
    _putIntent(info.intent.copyWith(reportTicketId: ticketId));
    return null;
  }

  /// POST /admin/payment-intents/:id/verify. Si el monto escrito no coincide
  /// con el QR no se mueve dinero, salvo con [refundOnly].
  (VerifyResult?, String?) _mockVerifyPayment(String intentId, {required String reference, required double amount, bool refundOnly = false}) {
    final intent = _intent(intentId);
    if (intent == null) return (null, 'QR no encontrado');
    if (intent.status == IntentStatus.paid) return (null, 'Este QR ya figura como pagado');
    if (intent.status == IntentStatus.refunded) return (null, 'Este QR ya fue reembolsado');
    VerifyResult result;
    if (refundOnly) {
      _refundIntent(intent, 'Soporte verificó tu pago (ref. $reference).');
      result = VerifyResult.refunded;
    } else {
      if ((amount - intent.totalAmount).abs() > 0.009) {
        return (
          null,
          'El monto (${formatBs(amount)}) no coincide con el del QR (${formatBs(intent.totalAmount)}). Revisa el monto o marca «Solo reembolsar».'
        );
      }
      if (intent.status == IntentStatus.awaitingPayment) {
        _markPaid(intent);
        result = VerifyResult.confirmed;
      } else if (intent.status == IntentStatus.expired) {
        result = _latePayment(intent);
      } else {
        _refundIntent(intent, 'El QR estaba cancelado cuando llegó tu pago.');
        result = VerifyResult.refunded;
      }
    }
    final ticketId = intent.reportTicketId;
    if (ticketId != null) {
      _ref.read(supportTicketsProvider.notifier).closePaymentReport(
            ticketId,
            resolution: switch (result) {
              VerifyResult.recovered => 'Pago verificado (ref. $reference): recuperamos tu compra.',
              VerifyResult.confirmed => 'Pago verificado (ref. $reference): compra confirmada.',
              VerifyResult.refunded => 'Pago verificado (ref. $reference): te devolvimos el dinero.',
            },
            resolved: true,
          );
    }
    return (result, null);
  }

  /// POST /admin/payment-intents/:id/reject-report: el pago no está en la pasarela.
  String? _mockRejectPaymentReport(String intentId, String reason) {
    final intent = _intent(intentId);
    final ticketId = intent?.reportTicketId;
    if (intent == null || ticketId == null) return 'Este QR no tiene un reporte de pago';
    _ref.read(supportTicketsProvider.notifier).closePaymentReport(ticketId, resolution: reason, resolved: false);
    _notify('No encontramos tu pago', reason, type: NotificationType.finance, category: 'Pago QR');
    return null;
  }

  /// Registra un QR creado fuera del checkout (destacados, suscripciones).
  void registerIntent(PaymentIntent intent) => _putIntent(intent);

  // ── v4 (mock): custodia QR, depósito, rutas y suscripciones ─────────
  // `MockV4` mueve el estado con estos ganchos (mismas reglas que el
  // backend; ver `core/mock/v4/mock_v4.dart`).

  Order? orderById(String id) => _byId(id);
  Shipment? shipmentById(String id) => _shipment(id);
  List<Order> ordersOfShipment(String shipmentId) => _ordersOfShipment(shipmentId);
  PaymentIntent? intentById(String id) => _intent(id);
  void mockReplaceOrder(Order order) => _replace(order);
  void mockSetShipment(Shipment shipment, {Order Function(Order)? orderChange}) => _setShipment(shipment, orderChange: orderChange);
  void mockPutShipment(Shipment shipment) => _putShipment(shipment);
  String firstOrderLink(String shipmentId) => _firstOrderLink(shipmentId);
  void mockNotify(String title, String body,
          {NotificationType type = NotificationType.delivery, String category = 'Reparto', String? link}) =>
      _notify(title, body, type: type, category: category, link: link);

  /// Entrega confirmada (QR del comprador o PIN): DELIVERED + 24 h para reclamar.
  void mockDeliver(Shipment s, {String? proofPhotoUrl}) {
    final now = DateTime.now();
    final deadline = now.add(kConfirmationWindow);
    _setShipment(
      s.copyWith(status: DeliveryStatus.delivered, deliveredAt: now, proofPhotoUrl: proofPhotoUrl),
      orderChange: (o) => o.paymentStatus == PaymentStatus.heldInEscrow ? o.copyWith(confirmationDeadline: deadline) : o,
    );
    _notify('Pedido entregado', 'Tienes 24 horas para confirmar o reportar un problema; si no, pagamos a la tienda.',
        type: NotificationType.delivery, category: 'Reparto', link: _firstOrderLink(s.id));
  }

  // ── Tienda ──────────────────────────────────────────────────────────

  /// PATCH /orders/:id/ready: la tienda (dueño o encargado con permiso)
  /// marca su parte del envío. Cuando todas las tiendas del envío están
  /// listas, el envío pasa a READY_FOR_PICKUP y entra al pool.
  String? _mockMarkReady(String orderId, {required String by}) {
    final o = _byId(orderId);
    if (o == null) return 'Orden no encontrada';
    if (o.paymentStatus != PaymentStatus.heldInEscrow) return 'La orden no está pagada';
    final shipment = _shipment(o.shipmentId);
    if (shipment == null) return 'Envío no encontrado';
    if (shipment.status != DeliveryStatus.awaitingStore) return 'Este pedido ya fue marcado como listo';
    final now = DateTime.now();
    state = [
      for (final x in state)
        x.shipmentId == o.shipmentId && x.sellerId == o.sellerId && x.readyAt == null ? x.copyWith(readyAt: now, readyBy: by) : x,
    ];
    final all = _ordersOfShipment(o.shipmentId).where((x) => x.paymentStatus == PaymentStatus.heldInEscrow);
    if (shipment.viaWarehouse) {
      // v4 estándar: cada paquete queda listo por su cuenta y entra a la
      // ruta de recojo de la mañana; hay que pegarle la etiqueta QR.
      state = [
        for (final x in state)
          x.shipmentId == o.shipmentId && x.sellerId == o.sellerId && x.readyAt != null && x.deliveryStatus == DeliveryStatus.awaitingStore
              ? x.copyWith(deliveryStatus: DeliveryStatus.readyForPickup, labelVersion: x.labelVersion == 0 ? 1 : x.labelVersion)
              : x,
      ];
      if (all.every((x) => x.readyAt != null)) _setShipment(shipment.copyWith(status: DeliveryStatus.readyForPickup));
      _ref.read(mockV4Provider).onOrdersReady(o.shipmentId, o.sellerId);
      return null;
    }
    if (all.every((x) => x.readyAt != null)) {
      _setShipment(shipment.copyWith(status: DeliveryStatus.readyForPickup));
    }
    return null;
  }

  /// Pruebas: todas las tiendas del envío lo marcan como listo.
  void simulateStoresReady(String shipmentId) {
    for (final o in _ordersOfShipment(shipmentId)) {
      if (o.paymentStatus == PaymentStatus.heldInEscrow && o.readyAt == null) {
        _mockMarkReady(o.id, by: 'Tienda (simulado)');
      }
    }
    // 05-11-2026: el prioritario listo va solo a la moto libre en turno.
    final s = _shipment(shipmentId);
    if (s != null && s.isPriority && s.status == DeliveryStatus.readyForPickup) _ref.read(mockV4Provider).assignPriority(shipmentId);
  }

  // ── Repartidor ──────────────────────────────────────────────────────

  Rider? _rider(String riderId) => _ref.read(riderByIdProvider(riderId));

  /// POST /delivery/shipments/:id/claim. Toma atómica: si otro lo tomó
  /// primero, falla. Sirve para el recojo (READY_FOR_PICKUP en su zona) y
  /// para el tramo final de un interciudad (AT_DEST_CITY en su zona).
  String? _mockClaim(String shipmentId, String riderId) {
    final s = _shipment(shipmentId);
    final rider = _rider(riderId);
    if (s == null) return 'Envío no encontrado';
    if (rider == null || !rider.isActive) return 'Tu cuenta de repartidor no está activa';
    final now = DateTime.now();
    if (s.status == DeliveryStatus.readyForPickup) {
      if (rider.zone != s.originZone) return 'Este envío no es de tu zona de reparto';
      _setShipment(s.copyWith(status: DeliveryStatus.assigned, pickupRiderId: rider.id, pickupRiderName: rider.name, pickupRider: rider.contact, assignedAt: now));
      _notify('Repartidor asignado', '${rider.name} recogerá tu pedido en la tienda.', link: _firstOrderLink(s.id));
      // v4: el prioritario tiene una ruta PRIORITY para el rastreo.
      if (s.isPriority) _ref.read(mockV4Provider).onPriorityClaimed(s.id, rider.id);
      return null;
    }
    if (s.status == DeliveryStatus.atDestCity) {
      if (rider.zone != s.destZone) return 'Este envío no es de tu zona de reparto';
      _setShipment(s.copyWith(status: DeliveryStatus.inTransit, dropoffRiderId: rider.id, dropoffRiderName: rider.name, dropoffRider: rider.contact));
      _notify('Tu pedido va en camino', '${rider.name} lo lleva a tu dirección. Ten a mano tu PIN de entrega.', link: _firstOrderLink(s.id));
      return null;
    }
    return 'Otro repartidor ya tomó este envío';
  }

  /// 05-11-2026: el back asigna el prioritario a la moto libre más cercana
  /// (lo llama `MockV4.assignPriority`; ya no hay «Tomar envío»).
  String? mockAssignPriority(String shipmentId, String riderId) => _mockClaim(shipmentId, riderId);

  /// POST /delivery/orders/:orderId/pickup: una vez por tienda.
  String? _mockPickupOrder(String orderId, String riderId) {
    final o = _byId(orderId);
    if (o == null) return 'Orden no encontrada';
    final s = _shipment(o.shipmentId);
    if (s == null || s.pickupRiderId != riderId) return 'Este envío no está asignado a ti';
    if (s.status != DeliveryStatus.assigned) return 'El envío ya fue recogido';
    final now = DateTime.now();
    state = [
      for (final x in state)
        x.shipmentId == s.id && x.sellerId == o.sellerId && x.pickedUpAt == null ? x.copyWith(pickedUpAt: now) : x,
    ];
    final pending = _ordersOfShipment(s.id).where((x) => x.paymentStatus == PaymentStatus.heldInEscrow && x.pickedUpAt == null);
    if (pending.isEmpty) {
      _setShipment(s.copyWith(status: DeliveryStatus.pickedUp, pickedUpAt: now));
    }
    _ref.read(mockV4Provider).onManualPickup(orderId);
    return null;
  }

  /// POST /delivery/shipments/:id/start (envío local).
  String? _mockStart(String shipmentId, String riderId) {
    final s = _shipment(shipmentId);
    if (s == null || s.pickupRiderId != riderId) return 'Este envío no está asignado a ti';
    if (s.isIntercity) return 'Los envíos interciudad se despachan por encomienda';
    if (s.status != DeliveryStatus.pickedUp) return 'Primero recoge el pedido en todas las tiendas';
    _setShipment(s.copyWith(status: DeliveryStatus.inTransit));
    _notify('Tu pedido va en camino', '${s.pickupRiderName ?? 'El repartidor'} va a tu dirección. Muéstrale tu QR de entrega al recibir.',
        type: NotificationType.delivery, category: 'Reparto', link: _firstOrderLink(s.id));
    _ref.read(mockV4Provider).onPriorityStarted(s.id);
    return null;
  }

  /// POST /delivery/shipments/:id/dispatch (interciudad: bus o encomienda).
  String? _mockDispatch(String shipmentId, String riderId, {required String carrierName, String? trackingCode}) {
    final s = _shipment(shipmentId);
    if (s == null || s.pickupRiderId != riderId) return 'Este envío no está asignado a ti';
    if (!s.isIntercity) return 'Los envíos locales se entregan directo';
    if (s.status != DeliveryStatus.pickedUp) return 'Primero recoge el pedido en todas las tiendas';
    if (carrierName.trim().isEmpty) return 'Indica la empresa de transporte';
    final code = (trackingCode ?? '').trim();
    _setShipment(s.copyWith(
      status: DeliveryStatus.withCarrier,
      carrierName: carrierName.trim(),
      carrierTrackingCode: code.isEmpty ? null : code,
      dispatchedAt: DateTime.now(),
    ));
    _notify('Tu pedido viaja a ${s.destCity}', 'Lo enviamos por ${carrierName.trim()}. Te avisaremos cuando llegue a tu ciudad.',
        link: _firstOrderLink(s.id));
    return null;
  }

  /// POST /delivery/shipments/:id/deliver { code }: PIN de 6 dígitos que
  /// dicta el comprador. 5 intentos; después se bloquea.
  String? _mockDeliver(String shipmentId, String riderId, {required String code, String? proofPhotoUrl}) {
    final s = _shipment(shipmentId);
    if (s == null) return 'Envío no encontrado';
    if (s.currentRiderId != riderId) return 'Este envío no está asignado a ti';
    if (s.status != DeliveryStatus.inTransit) return 'El envío no está en camino';
    if (s.codeLocked) return 'Se superó el límite de intentos del PIN. Contacta a soporte.';
    if (code.trim() != s.deliveryCode) {
      final attempts = s.codeAttempts + 1;
      _putShipment(s.copyWith(codeAttempts: attempts));
      final left = Shipment.maxCodeAttempts - attempts;
      return left <= 0
          ? 'PIN incorrecto. Se bloqueó la entrega: contacta a soporte.'
          : 'PIN incorrecto. Te quedan $left ${left == 1 ? 'intento' : 'intentos'}.';
    }
    mockDeliver(s, proofPhotoUrl: proofPhotoUrl);
    // v4: si el envío iba en una ruta, la parada queda hecha.
    _ref.read(mockV4Provider).onShipmentDelivered(s.id, byPin: true);
    return null;
  }

  /// POST /delivery/shipments/:id/fail (repartidor) o
  /// /admin/delivery/shipments/:id/fail: FAILED_DELIVERY, órdenes en
  /// disputa y un ticket por orden.
  String? _mockFail(String shipmentId, {required String reason, String? riderId}) {
    final s = _shipment(shipmentId);
    if (s == null) return 'Envío no encontrado';
    if (riderId != null && s.currentRiderId != riderId) return 'Este envío no está asignado a ti';
    if (!s.status.isActive || s.status == DeliveryStatus.awaitingStore) return 'Este envío no se puede marcar como fallido';
    final why = reason.trim();
    if (why.length < 5) return 'Describe qué pasó';
    _setShipment(
      s.copyWith(status: DeliveryStatus.failedDelivery, failedReason: why),
      orderChange: (o) => o.paymentStatus == PaymentStatus.heldInEscrow
          ? o.copyWith(paymentStatus: PaymentStatus.disputed, disputeReason: 'Entrega fallida: $why')
          : o,
    );
    for (final o in _ordersOfShipment(s.id)) {
      if (o.paymentStatus == PaymentStatus.disputed) {
        _ref.read(supportTicketsProvider.notifier).openSystemDispute(order: o, reason: 'Entrega fallida: $why');
      }
    }
    _ref.read(mockV4Provider).onShipmentFailed(s.id, why);
    _notify('No pudimos entregar tu pedido', 'Motivo: $why. Soporte revisará el caso y te contactará.',
        type: NotificationType.security, category: 'Soporte', link: _firstOrderLink(s.id));
    return null;
  }

  // ── Admin de envíos ─────────────────────────────────────────────────

  /// PATCH /admin/delivery/shipments/:id/assign { deliveryProfileId, leg }.
  String? _mockAdminAssign(String shipmentId, String riderId, ShipmentLeg leg) {
    final s = _shipment(shipmentId);
    final rider = _rider(riderId);
    if (s == null || rider == null) return 'Envío o repartidor no encontrado';
    if (leg == ShipmentLeg.pickup) {
      if (s.status != DeliveryStatus.readyForPickup && s.status != DeliveryStatus.assigned) {
        return 'Solo se asigna el recojo con el envío listo o asignado';
      }
      _setShipment(s.copyWith(status: DeliveryStatus.assigned, pickupRiderId: rider.id, pickupRiderName: rider.name, pickupRider: rider.contact, assignedAt: DateTime.now()));
      return null;
    }
    if (!s.isIntercity) return 'El tramo de destino solo existe en envíos interciudad';
    if (s.status != DeliveryStatus.atDestCity && s.status != DeliveryStatus.inTransit) {
      return 'Solo se asigna el tramo final cuando el envío llegó a la ciudad de destino';
    }
    _setShipment(s.copyWith(status: DeliveryStatus.inTransit, dropoffRiderId: rider.id, dropoffRiderName: rider.name, dropoffRider: rider.contact));
    return null;
  }

  /// POST /admin/delivery/shipments/:id/arrived: la encomienda llegó.
  String? _mockAdminArrived(String shipmentId) {
    final s = _shipment(shipmentId);
    if (s == null) return 'Envío no encontrado';
    if (s.status != DeliveryStatus.withCarrier) return 'El envío no está en encomienda';
    _setShipment(s.copyWith(status: DeliveryStatus.atDestCity, arrivedAt: DateTime.now()));
    _notify('Tu pedido llegó a ${s.destCity}', 'Un repartidor de tu zona lo llevará a tu dirección.', link: _firstOrderLink(s.id));
    return null;
  }

  /// POST /admin/delivery/shipments/:id/retry: vuelve a salir.
  String? _mockAdminRetry(String shipmentId) {
    final s = _shipment(shipmentId);
    if (s == null) return 'Envío no encontrado';
    if (s.status != DeliveryStatus.failedDelivery) return 'Solo se reintenta una entrega fallida';
    _setShipment(
      s.copyWith(status: DeliveryStatus.inTransit, codeAttempts: 0),
      orderChange: (o) => o.paymentStatus == PaymentStatus.disputed ? o.copyWith(paymentStatus: PaymentStatus.heldInEscrow) : o,
    );
    return null;
  }

  /// POST /admin/delivery/shipments/:id/return: vuelve a la tienda. Las
  /// órdenes siguen en disputa hasta que el admin decida el reembolso.
  String? _mockAdminReturn(String shipmentId) {
    final s = _shipment(shipmentId);
    if (s == null) return 'Envío no encontrado';
    if (s.status != DeliveryStatus.failedDelivery) return 'Solo se devuelve una entrega fallida';
    _setShipment(s.copyWith(status: DeliveryStatus.returnedToStore));
    return null;
  }

  // ── Comprador después de la entrega ─────────────────────────────────

  /// GET /orders/:id/delivery-code: solo el comprador, con el pedido pagado.
  (String?, String?) deliveryCode(String orderId) {
    final o = _byId(orderId);
    if (o == null) return (null, 'Orden no encontrada');
    if (o.buyerId != currentBuyerKey) return (null, 'Solo el comprador puede ver el PIN');
    final s = _shipment(o.shipmentId);
    if (s == null || o.paymentStatus != PaymentStatus.heldInEscrow || !s.status.isActive) {
      return (null, 'El PIN solo está disponible mientras el pedido está en camino');
    }
    if (s.codeLocked) return (null, 'El PIN se bloqueó por demasiados intentos. Contacta a soporte.');
    return (s.deliveryCode, null);
  }

  /// POST /orders/:id/confirm-receipt: adelanta el pago al vendedor.
  String? _mockConfirmReceipt(String orderId) {
    final o = _byId(orderId);
    if (o == null) return 'Orden no encontrada';
    if (o.paymentStatus != PaymentStatus.heldInEscrow) return 'La orden no está en estado retenido (escrow)';
    if (o.deliveryStatus != DeliveryStatus.delivered) return 'No puedes confirmar recepción si la orden no ha sido entregada';
    _replace(o.copyWith(paymentStatus: PaymentStatus.processingPayout));
    return null;
  }

  /// POST /orders/:id/dispute: congela los fondos. El ticket lo crea
  /// [SupportTicketsNotifier.openOrderDispute].
  String? _mockOpenDispute(String orderId, String reason) {
    final o = _byId(orderId);
    if (o == null) return 'Orden no encontrada';
    if (o.paymentStatus == PaymentStatus.disputed) return 'Ya hay una disputa abierta para esta orden';
    if (o.paymentStatus != PaymentStatus.heldInEscrow) {
      return 'Solo puedes disputar una orden cuyo pago esté retenido';
    }
    _replace(o.copyWith(paymentStatus: PaymentStatus.disputed, disputeReason: reason));
    return null;
  }

  /// Pruebas: pasaron las 24 h tras la entrega sin reclamo (cron horario).
  void simulateEscrowRelease(String orderId) {
    final o = _byId(orderId);
    if (o == null) return;
    if (o.paymentStatus == PaymentStatus.heldInEscrow && o.deliveryStatus == DeliveryStatus.delivered) {
      _replace(o.copyWith(paymentStatus: PaymentStatus.processingPayout));
    }
  }

  /// Pruebas: la pasarela confirma el pago al vendedor.
  void simulatePayout(String orderId) {
    final o = _byId(orderId);
    if (o == null || o.paymentStatus != PaymentStatus.processingPayout) return;
    _replace(o.copyWith(paymentStatus: PaymentStatus.releasedToSeller));
    // v4: la venta cuenta para el premio de destacado cuando el pago se libera.
    _ref.read(mockV4Provider).onSaleReleased(o);
    if (o.buyerId == currentBuyerKey) {
      _notify('Compra completada', 'Ya puedes dejar tu reseña de "${o.title}".', link: '/reviews/leave/${o.id}');
    }
    if (o.sellerId == CatalogMockData.currentSellerId) {
      _notify('Cobraste ${formatBs(o.netForSeller)}', 'Transferimos el pago de "${o.title}" a tu cuenta (total menos comisión del plan).',
          type: NotificationType.finance, category: 'Cobros', link: '/store/payments');
    }
  }

  /// Admin: `POST /admin/orders/:id/payout/retry` (pago a la tienda
  /// fallido). Devuelve el error o null. En demo el pago sale y se libera.
  Future<String?> retryPayout(String orderId) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _ref.read(adminOrdersApiProvider).retryPayout(orderId));
      if (error == null) await loadAdminOrder(orderId).catchError((_) => (order: null, tickets: const <SupportTicketEntity>[]));
      return error;
    }
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final o = _byId(orderId);
    if (o == null) return 'Orden no encontrada';
    if (!o.payoutFailed || o.paymentStatus != PaymentStatus.heldInEscrow) return 'La orden no tiene un pago fallido para reintentar';
    _replace(o.copyWith(paymentStatus: PaymentStatus.processingPayout, clearPayoutFailure: true));
    simulatePayout(orderId);
    return null;
  }

  // ── Disputas (admin) ────────────────────────────────────────────────

  /// PATCH /admin/orders/:orderId/resolve-dispute o resolver el ticket:
  /// - REFUND_BUYER → REFUNDED y stock repuesto. Con [refundDeliveryFee]
  ///   devuelve también el envío (una vez por envío y solo si no se entregó).
  /// - PARTIAL_REFUND → devuelve [amountToRefund] y paga el resto.
  /// - RELEASE_TO_SELLER → paga al vendedor.
  String? _mockResolveDispute(String orderId, ResolutionAction action, {bool refundDeliveryFee = false, double? amountToRefund}) {
    final o = _byId(orderId);
    if (o == null) return 'Orden no encontrada';
    if (o.paymentStatus != PaymentStatus.disputed) return 'La orden no está en disputa';
    final intent = _intent(o.paymentIntentId);
    final shipment = _shipment(o.shipmentId);
    switch (action) {
      case ResolutionAction.refundBuyer:
        var refund = o.totalAmount;
        if (refundDeliveryFee && shipment != null) {
          if (shipment.status == DeliveryStatus.delivered) return 'El envío se entregó: no se devuelve el costo de envío';
          if (!shipment.deliveryFeeRefunded) {
            refund += shipment.totalFee;
            _putShipment(shipment.copyWith(deliveryFeeRefunded: true));
          }
        }
        _replace(o.copyWith(paymentStatus: PaymentStatus.refunded));
        for (final i in o.items) {
          _adjustStock(i.product.id, i.quantity, size: i.size);
        }
        if (intent != null) _addRefund(intent, refund);
      case ResolutionAction.partialRefund:
        final amount = amountToRefund ?? 0;
        if (amount <= 0 || amount >= o.totalAmount) return 'El monto a reembolsar debe ser mayor a 0 y menor al total';
        _replace(o.copyWith(paymentStatus: PaymentStatus.processingPayout));
        if (intent != null) _addRefund(intent, amount);
      case ResolutionAction.releaseToSeller:
        _replace(o.copyWith(paymentStatus: PaymentStatus.processingPayout));
      case ResolutionAction.removeReview:
      case ResolutionAction.dismiss:
        break;
    }
    return null;
  }

  /// Los reembolsos van contra el QR: la suma nunca supera lo cobrado.
  void _addRefund(PaymentIntent intent, double amount) {
    final total = (intent.refundedAmount + amount).clamp(0, intent.totalAmount).toDouble();
    _putIntent(intent.copyWith(
      refundedAmount: total,
      status: total >= intent.totalAmount ? IntentStatus.refunded : IntentStatus.partiallyRefunded,
    ));
  }

  // ══ Acciones públicas: demo (`_mock…`) o API ═══════════════════════

  /// POST /orders/:id/cancel: cancela **todo el checkout** (todas las
  /// órdenes de ese QR) mientras no se haya pagado.
  Future<String?> cancelCheckout(String orderId) async {
    if (AppEnv.useMock) return _mockCancelCheckout(orderId);
    final intentId = _byId(orderId)?.paymentIntentId;
    final error = await apiTry(() => _ordersApi.cancelOrder(orderId));
    if (error == null && intentId != null) await loadIntent(intentId);
    return error;
  }

  /// Cancela un QR por su id (desde la pantalla de pago). Con la API se
  /// cancela con cualquiera de sus órdenes.
  Future<String?> cancelIntent(String intentId) async {
    if (AppEnv.useMock) return _mockCancelIntent(intentId);
    var orders = _ordersOfIntent(intentId);
    if (orders.isEmpty) orders = (await loadIntent(intentId))?.orders ?? const [];
    if (orders.isEmpty) return 'Este QR ya no se puede cancelar';
    final error = await apiTry(() => _ordersApi.cancelOrder(orders.first.id));
    if (error == null) await loadIntent(intentId);
    return error;
  }

  /// POST /payment-intents/:id/report-payment: abre un ticket PAYMENT.
  Future<String?> reportPayment(String intentId, {String? reference, String? receiptUrl, String? note}) async {
    if (AppEnv.useMock) return _mockReportPayment(intentId, reference: reference, receiptUrl: receiptUrl, note: note);
    String? clean(String? v) => v == null || v.trim().isEmpty ? null : v.trim();
    final error = await apiTry(() => _intentsApi.report(
          intentId,
          ReportPaymentDto(reference: clean(reference), receiptUrl: clean(receiptUrl), note: clean(note)),
        ));
    _ref.invalidate(lastExpiredProvider);
    return error;
  }

  /// POST /admin/payment-intents/:id/verify (ADMIN).
  Future<(VerifyResult?, String?)> verifyPayment(String intentId, {required String reference, required double amount, bool refundOnly = false}) async {
    if (AppEnv.useMock) return _mockVerifyPayment(intentId, reference: reference, amount: amount, refundOnly: refundOnly);
    try {
      final r = await _adminIntentsApi.verify(intentId, VerifyPaymentDto(reference: reference.trim(), amount: amount, refundOnly: refundOnly ? true : null));
      _putIntentMerge(r.intent.toDomain());
      final result = switch (r.result.toUpperCase()) {
        'RECOVERED' => VerifyResult.recovered,
        'REFUNDED' => VerifyResult.refunded,
        _ => VerifyResult.confirmed,
      };
      return (result, null);
    } catch (e) {
      return (null, apiErrorText(e));
    }
  }

  /// POST /admin/payment-intents/:id/reject-report (ADMIN).
  Future<String?> rejectPaymentReport(String intentId, String reason) async {
    if (AppEnv.useMock) return _mockRejectPaymentReport(intentId, reason);
    return apiTry(() => _adminIntentsApi.reject(intentId, RejectPaymentReportDto(reason: reason)));
  }

  /// PATCH /orders/:id/ready: la tienda (dueño o encargado con permiso)
  /// marca su parte del envío. [message]: el del back (05-11-2026: «Se
  /// recogerá en el próximo turno de recojo de tu zona», «Una moto ya va en
  /// camino a recogerla» o «Se asignará a la primera moto libre en turno»).
  Future<({String? error, String? message})> markReady(String orderId, {required String by}) async {
    if (AppEnv.useMock) {
      final error = _mockMarkReady(orderId, by: by);
      if (error != null) return (error: error, message: null);
      final s = _shipment(_byId(orderId)?.shipmentId ?? '');
      String message;
      if (s == null) {
        message = 'Orden lista.';
      } else if (s.isPriority) {
        message = s.status == DeliveryStatus.readyForPickup ? _ref.read(mockV4Provider).assignPriority(s.id) : 'Orden lista.';
      } else {
        // Como el back (BT3): con la hora del próximo turno de recojo.
        final pickup = _ref.read(storePickupProvider(_byId(orderId)?.sellerId ?? ''));
        final when = _ref.read(mockV4Provider).nextPickupLabel(city: pickup?.city ?? s.originCity, zoneId: pickup?.pickupZone?.id);
        message = 'Orden lista. Se recogerá en el próximo turno de recojo de tu zona${when == null ? '' : ' ($when)'}. Pega la etiqueta QR al paquete.';
      }
      return (error: null, message: message);
    }
    String? message;
    final error = await apiTry(() async => message = (await _ordersApi.markReady(orderId)).message);
    if (error == null) {
      // Se marca al instante (el detalle no esperaba a GET /orders/:id y
      // seguía mostrando «Marcar como listo»); luego se trae lo del back.
      final now = DateTime.now();
      final o = _byId(orderId);
      state = [
        for (final x in state)
          x.id == orderId || (o != null && x.shipmentId == o.shipmentId && x.sellerId == o.sellerId && x.readyAt == null)
              ? x.copyWith(readyAt: x.readyAt ?? now, readyBy: x.readyBy ?? by)
              : x,
      ];
      await loadOrder(orderId);
      _bumpSales();
    }
    return (error: error, message: error == null && (message?.isNotEmpty ?? false) ? message : null);
  }

  /// Recojo en una tienda: marca todos sus pedidos del envío que faltan
  /// (`POST /delivery/orders/:orderId/pickup` por cada uno). El envío pasa a
  /// PICKED_UP cuando están todos. Si uno ya estaba recogido se sigue.
  Future<String?> pickupStore(List<Order> storeOrders, String riderId) async {
    if (storeOrders.isEmpty) return null;
    final pending = storeOrders.where((o) => o.pickedUpAt == null).toList();
    final targets = pending.isEmpty ? storeOrders : pending;
    String? lastError;
    var done = 0;
    for (final o in targets) {
      final error = AppEnv.useMock ? _mockPickupOrder(o.id, riderId) : await apiTry(() => _riderApi.pickup(o.id));
      if (error == null || error.toLowerCase().contains('ya fue recogid')) {
        done++;
      } else {
        lastError = error;
      }
    }
    if (AppEnv.useApi) await _afterRiderAction(storeOrders.first.shipmentId);
    if (lastError == null) return null;
    return done == 0 ? lastError : 'Se recogieron $done de ${targets.length} pedidos. $lastError';
  }

  /// POST /delivery/orders/:orderId/pickup: una vez por tienda.
  Future<String?> pickupOrder(String orderId, String riderId) async {
    if (AppEnv.useMock) return _mockPickupOrder(orderId, riderId);
    final shipmentId = _byId(orderId)?.shipmentId;
    final error = await apiTry(() => _riderApi.pickup(orderId));
    if (shipmentId != null) await _afterRiderAction(shipmentId);
    return error;
  }

  /// POST /delivery/shipments/:id/start (envío local).
  Future<String?> start(String shipmentId, String riderId) async {
    if (AppEnv.useMock) return _mockStart(shipmentId, riderId);
    final error = await apiTry(() => _riderApi.start(shipmentId));
    await _afterRiderAction(shipmentId);
    return error;
  }

  /// POST /delivery/shipments/:id/dispatch (interciudad: bus o encomienda).
  Future<String?> dispatch(String shipmentId, String riderId, {required String carrierName, String? trackingCode}) async {
    if (AppEnv.useMock) return _mockDispatch(shipmentId, riderId, carrierName: carrierName, trackingCode: trackingCode);
    if (carrierName.trim().isEmpty) return 'Indica la empresa de transporte';
    final code = (trackingCode ?? '').trim();
    final error = await apiTry(() => _riderApi.dispatch(
          shipmentId,
          DispatchShipmentDto(carrierName: carrierName.trim(), carrierTrackingCode: code.isEmpty ? null : code),
        ));
    await _afterRiderAction(shipmentId);
    return error;
  }

  /// POST /delivery/shipments/:id/deliver con el PIN del comprador.
  Future<String?> deliver(String shipmentId, String riderId, {required String code, String? proofPhotoUrl}) async {
    if (AppEnv.useMock) return _mockDeliver(shipmentId, riderId, code: code, proofPhotoUrl: proofPhotoUrl);
    final error = await apiTry(() => _riderApi.deliver(shipmentId, DeliverShipmentDto(code: code.trim(), proofPhotoUrl: proofPhotoUrl)));
    await _afterRiderAction(shipmentId);
    return error;
  }

  /// Entrega fallida: el repartidor (`POST /delivery/shipments/:id/fail`) o,
  /// sin [riderId], el admin (`POST /admin/delivery/shipments/:id/fail`).
  Future<String?> fail(String shipmentId, {required String reason, String? riderId}) async {
    if (AppEnv.useMock) return _mockFail(shipmentId, reason: reason, riderId: riderId);
    if (reason.trim().isEmpty) return 'Indica el motivo';
    if (riderId != null) {
      final error = await apiTry(() => _riderApi.fail(shipmentId, FailShipmentDto(reason: reason.trim())));
      await _afterRiderAction(shipmentId);
      return error;
    }
    final error = await apiTry(() => _deliveryAdminApi.fail(shipmentId, AdminFailShipmentDto(reason: reason.trim())));
    // La lista del admin tarda: el aviso sale ya y la lista se recarga detrás.
    unawaited(loadAdminShipments());
    return error;
  }

  /// PATCH /admin/delivery/shipments/:id/assign { deliveryProfileId, leg }.
  Future<String?> adminAssign(String shipmentId, String riderId, ShipmentLeg leg) async {
    if (AppEnv.useMock) return _mockAdminAssign(shipmentId, riderId, leg);
    final error = await apiTry(() => _deliveryAdminApi.assign(shipmentId, AssignShipmentDto(deliveryProfileId: riderId, leg: leg)));
    // La lista del admin tarda: el aviso sale ya y la lista se recarga detrás.
    unawaited(loadAdminShipments());
    return error;
  }

  /// POST /admin/delivery/shipments/:id/arrived.
  Future<String?> adminArrived(String shipmentId) async {
    if (AppEnv.useMock) return _mockAdminArrived(shipmentId);
    final error = await apiTry(() => _deliveryAdminApi.arrived(shipmentId));
    // La lista del admin tarda: el aviso sale ya y la lista se recarga detrás.
    unawaited(loadAdminShipments());
    return error;
  }

  /// POST /admin/delivery/shipments/:id/retry.
  Future<String?> adminRetry(String shipmentId) async {
    if (AppEnv.useMock) return _mockAdminRetry(shipmentId);
    final error = await apiTry(() => _deliveryAdminApi.retry(shipmentId));
    // La lista del admin tarda: el aviso sale ya y la lista se recarga detrás.
    unawaited(loadAdminShipments());
    return error;
  }

  /// POST /admin/delivery/shipments/:id/return.
  Future<String?> adminReturn(String shipmentId) async {
    if (AppEnv.useMock) return _mockAdminReturn(shipmentId);
    final error = await apiTry(() => _deliveryAdminApi.returnToStore(shipmentId));
    // La lista del admin tarda: el aviso sale ya y la lista se recarga detrás.
    unawaited(loadAdminShipments());
    return error;
  }

  /// POST /orders/:id/confirm-receipt: adelanta el pago al vendedor.
  void applyMockHandoff(String id, CoordinatedAction action) {
    final order = _byId(id);
    if (order == null || !order.isCoordinated ||
        order.paymentStatus != PaymentStatus.heldInEscrow) {
      return;
    }
    final now = DateTime.now();
    final result = handoffActionFixture(id, action.path, now);
    final delivered = asDate(result['sellerDeliveredAt']) ?? order.sellerDeliveredAt;
    final received = asDate(result['buyerConfirmedAt']) ?? order.buyerConfirmedAt;
    final complete = delivered != null && received != null;
    final refund = result['paymentStatus'] == 'REFUNDED';
    if (refund) {
      for (final item in order.items) {
        _adjustStock(item.product.id, item.quantity, size: item.size);
      }
    }
    final updated = order.copyWith(
      sellerDeliveredAt: delivered,
      buyerConfirmedAt: received,
      sellerNotDeliveredAt: refund ? now : null,
      reviewRequestedAt: asDate(result['reviewRequestedAt']),
      deliveryStatus: complete ? DeliveryStatus.delivered : DeliveryStatus.awaitingHandoff,
      paymentStatus: refund ? PaymentStatus.refunded
          : result['status'] == 'DISPUTED' ? PaymentStatus.disputed
          : complete ? PaymentStatus.processingPayout : PaymentStatus.heldInEscrow,
    );
    state = [for (final item in state) if (item.id == id) updated else item];
  }

  Future<String?> confirmReceipt(String orderId) async {
    if (AppEnv.useMock) return _mockConfirmReceipt(orderId);
    final error = await apiTry(() => _ordersApi.confirmReceipt(orderId));
    if (error == null) await loadOrder(orderId);
    return error;
  }

  /// POST /orders/:id/dispute: congela los fondos y el backend crea el
  /// ticket ORDER.
  Future<String?> openDispute(String orderId, String reason) async {
    if (AppEnv.useMock) return _mockOpenDispute(orderId, reason);
    final error = await apiTry(() => _ordersApi.disputeOrder(orderId, DisputeOrderDto(reason: reason)));
    if (error == null) await loadOrder(orderId);
    return error;
  }

  /// PATCH /admin/orders/:orderId/resolve-dispute { action } (ADMIN). El
  /// reembolso parcial y el del envío van por el ticket
  /// (`PATCH /support/ticket/:id/resolve`).
  Future<String?> resolveDispute(String orderId, ResolutionAction action, {bool refundDeliveryFee = false, double? amountToRefund}) async {
    if (AppEnv.useMock) {
      return _mockResolveDispute(orderId, action, refundDeliveryFee: refundDeliveryFee, amountToRefund: amountToRefund);
    }
    final error = await apiTry(() => _adminApi.resolveDispute(orderId, AdminResolveDisputeBody(action: action.api)));
    if (error == null) await loadOrder(orderId);
    return error;
  }

  // ══ Carga desde la API ═════════════════════════════════════════════

  OrdersApi get _ordersApi => _ref.read(ordersApiProvider);
  PaymentIntentsApi get _intentsApi => _ref.read(paymentIntentsApiProvider);
  AdminPaymentIntentsApi get _adminIntentsApi => _ref.read(adminPaymentIntentsApiProvider);
  DeliveryApi get _riderApi => _ref.read(deliveryApiProvider);
  DeliveryAdminApi get _deliveryAdminApi => _ref.read(deliveryAdminApiProvider);
  AdminApi get _adminApi => _ref.read(adminApiProvider);

  /// Página de «Mis compras» ya cargada (la siguiente es +1).
  int _purchasesPage = 0;
  bool _purchasesHasMore = true;
  bool get purchasesHasMore => AppEnv.useMock || _purchasesHasMore;

  void _putIntentMerge(PaymentIntent i) {
    final old = _intent(i.id);
    // Las listas no traen la imagen del QR: se conserva la del detalle.
    _putIntent(old != null && i.qrImage == null && old.qrImage != null ? i.copyWith(qrImage: old.qrImage) : i);
  }

  void _putShipmentMerge(Shipment s) {
    final old = _shipment(s.id);
    _putShipment(old != null && s.deliveryCode == null && old.deliveryCode != null ? s.copyWith(deliveryCode: old.deliveryCode) : s);
  }

  /// Inserta o reemplaza lo que llega de la API (sin tocar lo demás).
  void applyFromApi({List<Order> orders = const [], List<PaymentIntent> intents = const [], List<Shipment> shipments = const []}) {
    if (!mounted) return;
    for (final i in intents) {
      _putIntentMerge(i);
    }
    for (final sh in shipments) {
      _putShipmentMerge(sh);
    }
    if (orders.isEmpty) return;
    final byId = {for (final o in orders) o.id: o};
    final next = <Order>[];
    for (final o in state) {
      next.add(byId.remove(o.id) ?? o);
    }
    state = [...byId.values, ...next];
  }

  /// Detalle de un QR ya armado (respuesta del checkout).
  void applyDetail(PaymentIntentDetail d) => applyFromApi(orders: d.orders, intents: [d.intent], shipments: d.shipments);

  /// GET /orders/my-purchases (20 por página). [reset]: vuelve a la página 1.
  Future<void> loadPurchases({bool reset = true}) async {
    if (AppEnv.useMock || !Session.canBuy) return;
    final page = reset ? 1 : _purchasesPage + 1;
    try {
      final dto = await _ordersApi.getPurchases(page: page, limit: 20);
      final buyerId = currentBuyerKey;
      final result = dto.toDomain(buyerName: _buyerName(), productOf: _liveProduct);
      _purchasesPage = page;
      _purchasesHasMore = result.hasMore;
      _ref.read(productsProvider.notifier).putIfAbsent([for (final o in result.data) ...o.items.map((i) => i.product)]);
      applyFromApi(orders: result.data, intents: dto.intents(ownerId: buyerId));
    } catch (_) {}
  }

  /// GET /payment-intents/:id: QR (con imagen mientras se pueda pagar),
  /// órdenes y envíos.
  Future<PaymentIntentDetail?> loadIntent(String intentId) async {
    if (AppEnv.useMock) return _ref.read(paymentIntentDetailProvider(intentId));
    try {
      final detail = (await _intentsApi.detail(intentId)).toDomain(buyerName: _buyerName(), productOf: _liveProduct);
      applyDetail(detail);
      return detail;
    } catch (_) {
      return null;
    }
  }

  /// GET /orders/:id (+ el PIN si el que mira es el comprador).
  Future<Order?> loadOrder(String orderId) async {
    if (AppEnv.useMock) return _byId(orderId);
    try {
      return _applyOrderDetail(await _ordersApi.getOrderById(orderId));
    } catch (_) {
      return null;
    }
  }

  /// GET /admin/orders/:id (admin): misma forma que `GET /orders/:id` (sin
  /// el QR de pago ni el PIN) + `tickets`, las disputas de la orden (la más
  /// reciente primero).
  Future<({Order? order, List<SupportTicketEntity> tickets})> loadAdminOrder(String orderId) async {
    if (AppEnv.useMock) return (order: _byId(orderId), tickets: const <SupportTicketEntity>[]);
    final json = asJson(await _ref.read(apiClientProvider).send(ApiEndpoints.adminOrdersDetail(orderId)));
    final order = _applyOrderDetail(OrderDetailDto.fromJson(json));
    return (order: order, tickets: [for (final t in asJsonList(json['tickets'])) SupportTicketEntity.fromJson(t)]);
  }

  Order _applyOrderDetail(OrderDetailDto dto) {
    {
      final order = dto.toDomain(productOf: _liveProduct);
      final buyerName = dto.buyer.user.displayName;
      final storeName = dto.product.seller.storeName;
      if (storeName.isNotEmpty && CatalogMockData.sellerOf(order.sellerId) == null) {
        CatalogMockData.registerSeller(SellerData(sellerId: order.sellerId, storeName: storeName, storeIconUrl: '', rating: 0, reviewsCount: 0));
      }
      _ref.read(productsProvider.notifier).putIfAbsent([order.items.first.product]);
      applyFromApi(
        orders: [order],
        intents: [dto.paymentIntent.toDomain()],
        shipments: [if (dto.shipment case final shipment?) shipment.toDomain(buyerName: buyerName)],
      );
      return order;
    }
  }

  void _applyRiderShipments(List<RiderShipmentDto> list) {
    final pickups = _ref.read(storePickupsProvider.notifier);
    for (final s in list) {
      for (final o in s.orders) {
        final seller = o.product.seller;
        final pickup = seller.toPickup();
        if (pickup != null) pickups.set(seller.id, pickup);
        if (CatalogMockData.sellerOf(seller.id) == null) {
          CatalogMockData.registerSeller(SellerData(sellerId: seller.id, storeName: seller.storeName, storeIconUrl: '', rating: 0, reviewsCount: 0, city: seller.city ?? ''));
        }
      }
    }
    applyFromApi(
      shipments: [for (final s in list) s.toDomain()],
      orders: [for (final s in list) ...s.ordersToDomain()],
    );
  }

  /// GET /delivery/shipments: los envíos asignados al repartidor (05-11-2026:
  /// los prioritarios llegan asignados solos; ya no hay pool).
  Future<void> loadRiderShipments() async {
    if (AppEnv.useMock) return;
    try {
      _applyRiderShipments(await _riderApi.mine());
    } catch (_) {}
  }

  /// GET /delivery/shipments/:id.
  Future<void> loadRiderShipment(String shipmentId) async {
    if (AppEnv.useMock) return;
    try {
      _applyRiderShipments([await _riderApi.detail(shipmentId)]);
    } catch (e) {
      debugPrint('GET /delivery/shipments/$shipmentId falló: $e');
    }
  }

  /// Después de recoger, salir, entregar o fallar: el detalle y «Mis
  /// envíos». También se pide la lista porque, si el detalle
  /// fallaba, la pantalla seguía con el botón anterior (prueba 29-10).
  ///
  /// El detalle va al final: en paralelo, si la lista llegaba después con
  /// datos viejos pisaba el detalle y la pantalla seguía en «1 de 2 pedidos
  /// recogidos» hasta volver a entrar (prueba 30-10).
  Future<void> _afterRiderAction(String shipmentId) async {
    await loadRiderShipments();
    await loadRiderShipment(shipmentId);
  }

  int _adminShipmentsRequest = 0;
  int _adminShipmentsPage = 0;
  bool _adminShipmentsMore = false;

  /// Quedan envíos por pedir en el panel (API).
  bool get adminShipmentsHasMore => AppEnv.useApi && _adminShipmentsMore;

  /// Filtro vigente de Admin › Envíos (19-11): se pide al back, así un envío
  /// de un aviso aparece aunque no esté entre los 100 más recientes.
  DeliveryStatus? _adminShipmentsStatus;
  DeliveryType? _adminShipmentsType;

  /// Cambia el filtro y pide la primera página.
  Future<void> loadAdminShipmentsFor({DeliveryStatus? status, DeliveryType? deliveryType}) {
    _adminShipmentsStatus = status;
    _adminShipmentsType = deliveryType;
    return loadAdminShipments();
  }

  /// GET /admin/delivery/shipments (ADMIN) con el filtro vigente. [more]: la
  /// página siguiente.
  Future<void> loadAdminShipments({bool more = false}) async {
    if (AppEnv.useMock || (more && !_adminShipmentsMore)) return;
    final request = ++_adminShipmentsRequest;
    if (!more) {
      _adminShipmentsPage = 0;
      _adminShipmentsMore = false;
    }
    final next = more ? _adminShipmentsPage + 1 : 1;
    try {
      final page = await _deliveryAdminApi.listShipments(
        page: next,
        limit: 100,
        status: _adminShipmentsStatus,
        deliveryType: _adminShipmentsType,
      );
      if (!mounted || request != _adminShipmentsRequest) return;
      _adminShipmentsPage = page.page;
      _adminShipmentsMore = page.page * page.limit < page.total;
      _applyRiderShipments(page.data);
    } catch (_) {}
  }

  /// GET /admin/payment-intents/:id (ADMIN): el QR con sus órdenes, para
  /// verificar un reporte de pago.
  Future<void> loadAdminIntent(String intentId) async {
    if (AppEnv.useMock) return;
    try {
      final d = await _adminIntentsApi.detail(intentId);
      final intent = PaymentIntent(
        id: d.id,
        purpose: d.purpose,
        ownerId: d.buyerId ?? d.sellerId ?? '',
        itemsAmount: d.itemsAmount,
        deliveryAmount: d.deliveryAmount,
        status: d.status,
        createdAt: d.createdAt,
        qrExpiresAt: d.qrExpiresAt,
        paidAt: d.paidAt,
        refundedAmount: d.refundedAmount,
        reportTicketId: d.reports.isEmpty ? null : d.reports.first.id,
        featuredPlacementId: d.featuredPlacement?.id,
        serviceFeeAmount: d.serviceFeeAmount,
      );
      final buyerName = asString(d.buyer?.user['displayName'], 'Comprador');
      applyFromApi(intents: [intent], orders: [
        for (final o in d.orders)
          Order(
            id: o.id,
            buyerId: d.buyerId ?? '',
            buyerName: buyerName,
            sellerId: asString(o.product['sellerId'], d.seller?.id ?? ''),
            items: [
              OrderItem(
                product: productStub(
                  id: asString(o.product['id']),
                  title: asString(o.product['title'], 'Producto'),
                  imageUrls: asStringList(o.product['imageUrls']),
                  sellerId: asString(o.product['sellerId']),
                ),
                quantity: o.quantity,
                priceAtPurchase: o.quantity == 0 ? o.totalAmount : o.totalAmount / o.quantity,
              ),
            ],
            totalAmount: o.totalAmount,
            createdAt: d.createdAt,
            paymentIntentId: d.id,
            shipmentId: '',
            paymentStatus: o.paymentStatus,
            wasPaid: orderWasPaid(o.paymentStatus, d.status),
          ),
      ]);
    } catch (_) {}
  }

  void _bumpSales() {
    if (mounted) _ref.read(salesRefreshProvider.notifier).state++;
  }

  /// Avisos del socket que cambian Mis ventas (`newPaidOrder`).
  void salesChanged() => _bumpSales();

  /// Evento `shipmentUpdated` del socket: estado del envío y de sus órdenes.
  void applyShipmentUpdate(String shipmentId, DeliveryStatus status, List<({String id, DeliveryStatus deliveryStatus})> orders) {
    final s = _shipment(shipmentId);
    if (s != null && s.status != status) _putShipment(s.copyWith(status: status));
    final byId = {for (final o in orders) o.id: o.deliveryStatus};
    if (byId.isEmpty) return;
    state = [for (final o in state) byId[o.id] != null ? o.copyWith(deliveryStatus: byId[o.id]) : o];
    _bumpSales();
  }
}

final ordersProvider = StateNotifierProvider<OrdersNotifier, List<Order>>((ref) {
  final scope = ref.watch(sessionScopeProvider);
  return OrdersNotifier(ref, loggedIn: scope != null);
});

/// `GET /payment-intents/me/last-expired`: el último QR vencido del usuario
/// (compra o destacado) y si todavía se puede reportar el pago.
final lastExpiredProvider = FutureProvider<LastExpiredInfo?>((ref) async {
  if (AppEnv.useMock) {
    ref.watch(paymentIntentsProvider);
    return ref.read(ordersProvider.notifier).lastExpired();
  }
  ref.watch(sessionScopeProvider);
  final dto = await ref.read(paymentIntentsApiProvider).lastExpired();
  final i = dto.intent;
  if (i == null) return null;
  return LastExpiredInfo(
    intent: PaymentIntent(
      id: i.id,
      purpose: i.purpose,
      ownerId: currentBuyerKey,
      itemsAmount: i.totalAmount,
      deliveryAmount: 0,
      status: i.status,
      createdAt: i.createdAt,
      qrExpiresAt: i.qrExpiresAt,
    ),
    canReport: dto.canReport,
    reason: dto.reason,
  );
});

/// `GET /orders/:id/delivery-code` (solo el comprador): PIN de 6 dígitos.
final deliveryCodeProvider = FutureProvider.autoDispose.family<String, String>((ref, orderId) async {
  final dto = await ref.read(ordersApiProvider).getDeliveryCode(orderId);
  return dto.code;
});

/// Pantallas de detalle con la API: piden la entidad al abrirse (en demo no
/// hacen nada). `ref.invalidate` para volver a pedirla.
final orderLoaderProvider = FutureProvider.autoDispose.family<Order?, String>(
  (ref, id) => ref.read(ordersProvider.notifier).loadOrder(id),
);
final intentLoaderProvider = FutureProvider.autoDispose.family<PaymentIntentDetail?, String>(
  (ref, id) => ref.read(ordersProvider.notifier).loadIntent(id),
);
final adminIntentLoaderProvider = FutureProvider.autoDispose.family<void, String>(
  (ref, id) => ref.read(ordersProvider.notifier).loadAdminIntent(id),
);
final riderShipmentLoaderProvider = FutureProvider.autoDispose.family<void, String>(
  (ref, id) => ref.read(ordersProvider.notifier).loadRiderShipment(id),
);

/// Envíos del repartidor / envíos del admin al abrir su pantalla.
final riderDataLoaderProvider = FutureProvider.autoDispose<void>((ref) => ref.read(ordersProvider.notifier).loadRiderShipments());
final adminShipmentsLoaderProvider = FutureProvider.autoDispose<void>((ref) => ref.read(ordersProvider.notifier).loadAdminShipmentsFor());

/// Admin › Envíos con filtro (estado, solo prioritarios): pide al back esa
/// lista (19-11, links de los avisos «Envíos atrasados», «Prioritario vencido…»).
final adminShipmentsFilteredLoaderProvider = FutureProvider.autoDispose.family<void, (DeliveryStatus?, bool)>(
  (ref, f) => ref.read(ordersProvider.notifier).loadAdminShipmentsFor(
        status: f.$1,
        deliveryType: f.$2 ? DeliveryType.priority : null,
      ),
);

final orderByIdProvider = Provider.family<Order?, String>((ref, id) {
  for (final o in ref.watch(ordersProvider)) {
    if (o.id == id) return o;
  }
  return null;
});

/// Órdenes de un mismo checkout (mismo QR).
final ordersOfIntentProvider = Provider.family<List<Order>, String>((ref, intentId) {
  return ref.watch(ordersProvider).where((o) => o.paymentIntentId == intentId).toList();
});

/// Órdenes que viajan en un mismo envío.
final ordersOfShipmentProvider = Provider.family<List<Order>, String>((ref, shipmentId) {
  return ref.watch(ordersProvider).where((o) => o.shipmentId == shipmentId).toList();
});

final shipmentsOfIntentProvider = Provider.family<List<Shipment>, String>((ref, intentId) {
  return ref.watch(shipmentsProvider).where((s) => s.paymentIntentId == intentId).toList();
});

final paymentIntentDetailProvider = Provider.family<PaymentIntentDetail?, String>((ref, id) {
  final intent = ref.watch(intentByIdProvider(id));
  if (intent == null) return null;
  return PaymentIntentDetail(
    intent: intent,
    orders: ref.watch(ordersOfIntentProvider(id)),
    shipments: ref.watch(shipmentsOfIntentProvider(id)),
  );
});

/// Una compra = un QR (checkout) con sus N órdenes. «Mis compras» agrupa
/// por `paymentIntent` (v3 lo trae en cada ítem de `my-purchases`).
class PurchaseGroup {
  const PurchaseGroup({required this.intentId, required this.orders, this.intent});
  final String intentId;
  final PaymentIntent? intent;
  final List<Order> orders;

  DateTime get createdAt => intent?.createdAt ?? orders.first.createdAt;
  double get total => intent?.totalAmount ?? orders.fold(0, (s, o) => s + o.totalAmount);
  bool get canPay => intent != null && intent!.isAwaiting && !intent!.isClockExpired;
  Set<String> get sellerIds => {for (final o in orders) o.sellerId};
}

/// Agrupa órdenes ya cargadas (paginadas) por QR, en el orden recibido.
List<PurchaseGroup> groupPurchases(List<Order> orders, PaymentIntent? Function(String id) intentOf) {
  final byIntent = <String, List<Order>>{};
  for (final o in orders) {
    byIntent.putIfAbsent(o.paymentIntentId, () => []).add(o);
  }
  return [
    for (final e in byIntent.entries) PurchaseGroup(intentId: e.key, orders: e.value, intent: intentOf(e.key)),
  ];
}

/// Compras del usuario logueado (más recientes primero).
final myPurchasesProvider = Provider<List<Order>>((ref) {
  final orders = ref.watch(ordersProvider).where((o) => o.buyerId == currentBuyerKey).toList();
  orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return orders;
});

/// Ventas de la tienda del usuario logueado (o de la tienda donde es
/// encargado). Una orden sin pagar todavía no es venta.
final mySalesProvider = Provider<List<Order>>((ref) {
  final orders = ref
      .watch(ordersProvider)
      .where((o) => o.sellerId == CatalogMockData.currentSellerId && o.wasPaid)
      .toList();
  orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return orders;
});

/// `GET /orders/my-sales?deliveryType=PRIORITY`: filtro de «Pedidos por
/// preparar» (null = todas).
final mySalesByTypeProvider = Provider.family<List<Order>, DeliveryType?>((ref, type) {
  final all = ref.watch(mySalesProvider);
  return type == null ? all : all.where((o) => o.deliveryType == type).toList();
});

/// El usuario ve la ganancia de las ventas (`unitCost`, `costAmount`,
/// `profit`) y la sección de ingresos: solo el **dueño** (rol SELLER
/// activo). Para un encargado esos campos no vienen y `/stores/me/earnings`
/// responde 403.
final canSeeProfitProvider = Provider<bool>((ref) {
  final auth = ref.watch(authProvider);
  return auth is AuthAuthenticated && auth.activeRole == AppRole.seller;
});

/// Pedidos en disputa (panel de admin).
final disputedOrdersProvider = Provider<List<Order>>((ref) {
  return ref.watch(ordersProvider).where((o) => o.paymentStatus == PaymentStatus.disputed).toList();
});

/// GET /delivery/shipments: envíos asignados al repartidor (en curso e historial).
final riderShipmentsProvider = Provider<List<Shipment>>((ref) {
  final rider = ref.watch(currentRiderProvider);
  if (rider == null) return const [];
  return ref
      .watch(shipmentsProvider)
      .where((s) => s.pickupRiderId == rider.id || s.dropoffRiderId == rider.id)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
});

/// Liquidación de los últimos [days] días (`GET /admin/delivery/report`).
/// Mock: `MockBackend.deliveryReport` → `DeliveryReportDto` → mapper, el
/// mismo camino que la respuesta real (ver `DeliveryRepository.report`).
final deliveryReportProvider = Provider.family<DeliveryReport, int>((ref, days) {
  final q = DeliveryReportQuery.lastDays(days);
  if (AppEnv.useApi) {
    // GET /admin/delivery/report?from=&to= (vacío mientras carga).
    return ref.watch(deliveryReportByQueryProvider(q)).value ??
        DeliveryReport(from: q.from, to: q.to, items: const [], totalShipments: 0, totalFees: 0);
  }
  final json = MockBackend.deliveryReport(
    shipments: ref.watch(shipmentsProvider),
    riders: ref.watch(ridersProvider),
    from: q.from,
    to: q.to,
  );
  return DeliveryReportDto.fromJson(json).toDomain();
});

/// Nombres de las tiendas de un envío.
String shipmentStoresLabel(List<Order> orders) => {for (final o in orders) o.sellerName}.join(', ');

// ── Mock ──────────────────────────────────────────────────────────────

/// Stock de los productos demo que solo existen en los fixtures de lives.
final mockLiveStockProvider = StateProvider<Map<String, int>>((ref) => {
  for (final live in MockSeeds.lives)
    for (final item in live.products) item.productId: item.stockAvailable,
});

/// Semillas: fixtures con la forma del backend (`PaymentIntentEntity`,
/// `ShipmentEntity`, `OrderTicketEntity`) → DTOs → mappers.
List<PaymentIntent> _mockIntents() => MockSeeds.paymentIntents();

List<Shipment> _mockShipments() => MockSeeds.shipments();

List<Order> _mockOrders() => MockSeeds.orders();

/// El repartidor tiene algo que hacer con este envío: recoger, salir,
/// despachar o entregar.
///
/// En el prioritario local el mismo repartidor recoge y entrega
/// (`pickupDeliveryId == dropoffDeliveryId`): antes la regla del tramo de
/// entrega cortaba primero y el envío asignado o recogido caía en
/// «Historial».
bool riderHasTask(Shipment s, String riderId) {
  final pickup = s.pickupRiderId == riderId;
  final dropoff = s.dropoffRiderId == riderId;
  if (!pickup && !dropoff) return false;
  return switch (s.status) {
    DeliveryStatus.assigned || DeliveryStatus.pickedUp => pickup || (dropoff && !s.isIntercity),
    DeliveryStatus.inTransit => dropoff || !s.isIntercity,
    _ => false,
  };
}
