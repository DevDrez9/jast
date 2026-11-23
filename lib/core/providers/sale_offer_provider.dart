import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../features/catalog/presentation/models/catalog_models.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../config/app_env.dart';
import '../config/app_features.dart';
import '../constants/app_enums.dart';
import '../error/app_exception.dart';
import '../mock/fixtures/sale_offer_fixtures.dart';
import '../network/api/chat_api.dart';
import '../network/dto/app_config.dart';
import '../network/dto/sale_offer.dart';
import '../network/mappers/commerce_dto_mappers.dart';
import 'catalog_provider.dart';
import 'chat_provider.dart';
import 'orders_provider.dart';

final _mockOffersProvider = StateProvider<Map<String, SaleOfferDto>>((ref) {
  ref.watch(sessionScopeProvider);
  return {
    for (final json in saleOfferFixtures) (json['id'] as String): SaleOfferDto.fromJson(json),
  };
});

final chatOffersProvider = FutureProvider.autoDispose.family<List<SaleOfferDto>, String>(
  (ref, chatId) async => AppEnv.useApi
      ? ref.watch(chatApiProvider).offers(chatId)
      : ref.watch(_mockOffersProvider).values.where((offer) => offer.chatSessionId == chatId).toList(),
);

final saleOfferActionsProvider = Provider<SaleOfferActions>(SaleOfferActions.new);

class SaleOfferActions {
  SaleOfferActions(this._ref);
  final Ref _ref;

  Future<void> create(String chatId, Product product, int quantity, ProductVariant? variant, {String? size}) async {
    if (AppEnv.useApi) {
      await _ref.read(chatApiProvider).createOffer(chatId, quantity, variantId: variant?.id, size: size);
      await _refresh(chatId);
      return;
    }
    final stock = variant == null ? product.stockAvailable : math.min(variant.stockAvailable, product.stockAvailable);
    final unitPrice = variant?.price ?? product.price;
    final config = _ref.read(appConfigProvider).value ?? AppConfigDto.defaults;
    if (product.status != ProductStatus.active || quantity < 1 || quantity > stock ||
        unitPrice > config.maxProductPrice) {
      throw ValidationException('Revisa el precio y el stock disponible.');
    }
    final chat = _ref.read(chatByIdProvider(chatId));
    final active = chat?.activeOffer;
    if (chat?.orderId != null) throw ValidationException('Este chat ya tiene una orden vinculada.');
    if (active?.status == SaleOfferStatus.paying && active?.orderId != null) {
      throw ValidationException('La tarjeta tiene un pago en curso.');
    }
    if (active?.status == SaleOfferStatus.pending) await cancel(active!);
    final now = DateTime.now();
    final subtotal = unitPrice * quantity;
    final fee = saleOfferFee(config, subtotal);
    _save(SaleOfferDto(
      id: 'offer-${now.microsecondsSinceEpoch}', chatSessionId: chatId,
      productId: product.id, productTitle: product.title, imageUrl: product.imageUrls.firstOrNull,
      variantId: variant?.id, variantLabel: variant?.size, size: size, quantity: quantity,
      unitPrice: unitPrice, subtotal: subtotal, serviceFeeAmount: fee,
      totalAmount: subtotal + fee, status: SaleOfferStatus.pending,
      expiresAt: now.add(const Duration(hours: 24)), createdAt: now,
    ), created: true);
  }

  Future<void> cancel(SaleOfferDto offer) async {
    if (AppEnv.useApi) {
      await _ref.read(chatApiProvider).cancelOffer(offer.id);
      await _refresh(offer.chatSessionId);
      return;
    }
    final current = _ref.read(_mockOffersProvider)[offer.id] ?? offer;
    if (current.status != SaleOfferStatus.pending) {
      throw ValidationException('Esta tarjeta ya no se puede cancelar.');
    }
    _save(_withStatus(current, SaleOfferStatus.cancelled));
    _ref.read(chatMessagesProvider.notifier).add(
      offer.chatSessionId, 'La tienda canceló la tarjeta de venta',
      isMine: false, kind: MessageKind.system,
    );
  }

  Future<String> pay(SaleOfferDto offer) async {
    final orders = _ref.read(ordersProvider.notifier);
    if (AppEnv.useApi) {
      final auth = _ref.read(authProvider);
      final dto = await _ref.read(chatApiProvider).payOffer(offer.id);
      final detail = dto.toDomain(
        buyerName: auth is AuthAuthenticated ? auth.name : '',
        productOf: (id) => _ref.read(productByIdProvider(id)),
      );
      orders.applyDetail(detail);
      await _refresh(offer.chatSessionId);
      return detail.intent.id;
    }
    final current = _ref.read(_mockOffersProvider)[offer.id] ?? offer;
    final orderId = current.orderId;
    final order = orderId == null ? null : _ref.read(orderByIdProvider(orderId));
    if (current.status == SaleOfferStatus.paying && order != null) {
      final intent = _ref.read(intentByIdProvider(order.paymentIntentId));
      if (intent != null && intent.isAwaiting && !intent.isClockExpired) return intent.id;
    }
    final product = _ref.read(productByIdProvider(current.productId));
    final variant = product?.productVariants.where((v) => v.id == current.variantId).firstOrNull;
    if (product == null || !current.expiresAt.isAfter(DateTime.now()) ||
        current.status != SaleOfferStatus.pending ||
        (current.variantId != null && (variant == null || variant.stockAvailable < current.quantity))) {
      throw ValidationException('Esta tarjeta ya no está disponible para pagar.');
    }
    final result = orders.checkout(
      lines: [PurchaseLine(product: product.copyWith(price: current.unitPrice, clearOffer: true),
          quantity: current.quantity, size: current.size ?? variant?.size)],
      address: null,
      saleOfferServiceFee: current.serviceFeeAmount,
    );
    if (!result.ok) throw ValidationException(result.error ?? 'No se pudo generar el QR');
    _save(_withStatus(current, SaleOfferStatus.paying, orderId: result.orders.first.id));
    return result.intent!.id;
  }

  void syncMock(String chatId) {
    for (final offer in _ref.read(_mockOffersProvider).values.where((o) => o.chatSessionId == chatId).toList()) {
      final orderId = offer.orderId;
      final order = orderId == null ? null : _ref.read(orderByIdProvider(orderId));
      final intent = order == null ? null : _ref.read(intentByIdProvider(order.paymentIntentId));
      final expired = !offer.expiresAt.isAfter(DateTime.now());
      if (offer.status == SaleOfferStatus.paying && intent != null) {
        if (intent.status == IntentStatus.paid) {
          _save(_withStatus(offer, SaleOfferStatus.paid, orderId: orderId));
        } else if (!intent.isAwaiting) {
          _save(_withStatus(offer, expired ? SaleOfferStatus.expired : SaleOfferStatus.pending), clearOrder: true);
        }
      } else if (offer.status == SaleOfferStatus.pending && expired) {
        _save(_withStatus(offer, SaleOfferStatus.expired));
      }
    }
  }

  SaleOfferDto _withStatus(SaleOfferDto offer, SaleOfferStatus status, {String? orderId}) =>
      SaleOfferDto.fromJson({...offer.toJson(), 'status': status.name.toUpperCase(), 'orderId': orderId});

  void _save(SaleOfferDto offer, {bool created = false, bool clearOrder = false}) {
    final notifier = _ref.read(_mockOffersProvider.notifier);
    notifier.state = {...notifier.state, offer.id: offer};
    _ref.read(chatSessionsProvider.notifier).applyMockOffer(offer, created: created, clearOrder: clearOrder);
  }

  Future<void> _refresh(String chatId) async {
    _ref.invalidate(chatOffersProvider(chatId));
    await Future.wait([
      _ref.read(chatSessionsProvider.notifier).load(),
      _ref.read(chatMessagesProvider.notifier).load(chatId),
    ]);
  }
}

double saleOfferFee(AppConfigDto config, double subtotal) => config.serviceFeeTiers.firstWhere(
  (tier) => tier.upTo == null || subtotal <= tier.upTo!,
).fee.toDouble();
