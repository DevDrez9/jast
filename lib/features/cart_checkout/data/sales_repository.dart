import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/config/app_env.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/mock/mock_backend.dart';
import '../../../core/models/delivery_profit_requests.dart';
import '../../../core/models/paged.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dto/dto.dart';
import '../../../core/network/json_utils.dart';
import '../../../core/network/mappers/commerce_dto_mappers.dart';
import '../../../core/providers/catalog_provider.dart';
import '../../../core/providers/orders_provider.dart';
import '../../catalog/presentation/models/catalog_mock_data.dart';

/// Ventas de la tienda: `GET /orders/my-sales?page=&limit=&deliveryType=`.
///
/// Trae `shipment.deliveryType` y, **solo para el dueño**, `unitCost`,
/// `costAmount` y `profit`. Como el DTO no distingue «clave ausente» de
/// `null`, se lee el JSON crudo para saber si vino `profit` (`saleHasProfit`)
/// y eso queda en `Order.showProfit`.
final salesRepositoryProvider = Provider<SalesRepository>(
  (ref) => AppEnv.useApi ? ApiSalesRepository(ref.watch(apiClientProvider), ref) : MockSalesRepository(ref),
);

/// Totales netos del servidor sobre todas las ventas cobradas de la tienda.
final mySalesSummaryProvider =
    FutureProvider.autoDispose<({double held, double released})?>((ref) async {
  if (AppEnv.useMock || ref.watch(sessionScopeProvider) == null) return null;
  ref.watch(salesRefreshProvider);
  final json = asJson(await ref
      .watch(apiClientProvider)
      .get('/orders/my-sales/summary'));
  return (
    held: asDouble(json['inEscrow']) +
        asDouble(json['processingPayout']) +
        asDouble(json['disputed']),
    released: asDouble(json['released']),
  );
});

abstract interface class SalesRepository {
  Future<Paged<Order>> mySales(SalesQuery query);
}

/// Producto completo del catálogo cargado (para la foto y el vendedor).
ProductOf _productOf(Ref ref) => (id) => ref.read(productByIdProvider(id));

Paged<Order> _parseSales(Json json, ProductOf productOf) {
  final data = asJsonList(json['data']);
  return SalesListResponseDto.fromJson(json).toDomain(
    productOf: productOf,
    showProfit: data.isNotEmpty && saleHasProfit(data.first),
    // Las ventas son de la tienda propia (o donde es encargado).
    sellerId: CatalogMockData.currentSellerId,
  );
}

class ApiSalesRepository implements SalesRepository {
  ApiSalesRepository(this._api, this._ref);
  final ApiClient _api;
  final Ref _ref;

  @override
  Future<Paged<Order>> mySales(SalesQuery query) async {
    final page = _parseSales(asJson(await _api.send(ApiEndpoints.ordersGetSales, query: query.toQuery())), _productOf(_ref));
    // También al almacén: el detalle del pedido y los contadores las leen de ahí.
    _ref.read(ordersProvider.notifier).applyFromApi(orders: page.data);
    return page;
  }
}

class MockSalesRepository implements SalesRepository {
  MockSalesRepository(this._ref);
  final Ref _ref;

  @override
  Future<Paged<Order>> mySales(SalesQuery query) async {
    final json = MockBackend.salesPage(
      sales: _ref.read(mySalesProvider),
      shipmentOf: (id) => _ref.read(shipmentByIdProvider(id)),
      query: query,
      isOwner: _ref.read(canSeeProfitProvider),
    );
    return _parseSales(json, _productOf(_ref));
  }
}

/// Páginas 1..[pages] de Mis ventas, unidas (scroll infinito). En mock se
/// recalcula cuando cambian las ventas.
final mySalesPagesProvider = FutureProvider.family<Paged<Order>, ({DeliveryType? deliveryType, int pages})>((ref, key) async {
  if (AppEnv.useMock) {
    ref.watch(ordersProvider);
    ref.watch(shipmentsProvider);
  } else {
    ref.watch(salesRefreshProvider);
  }
  ref.watch(canSeeProfitProvider);
  final repo = ref.watch(salesRepositoryProvider);
  var query = SalesQuery(deliveryType: key.deliveryType);
  var result = await repo.mySales(query);
  while (result.page < key.pages && result.hasMore) {
    query = query.nextPage();
    result = result.append(await repo.mySales(query));
  }
  return result;
});
