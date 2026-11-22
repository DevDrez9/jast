import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json_utils.dart';

final cartRepositoryProvider = Provider<CartRepository>((ref) => CartRepository(ref.watch(apiClientProvider)));

/// Carrito del comprador (`/cart`).
class CartRepository {
  CartRepository(this._api);
  final ApiClient _api;

  /// GET /cart → ítems con producto y vendedor.
  Future<List<Json>> items() async => asJsonList(asJson(await _api.get('/cart'))['items']);

  /// POST /cart/items { productId, quantity, size? }: si el producto ya está
  /// en esa talla, SUMA la cantidad.
  Future<void> add(String productId, int quantity, {String? size}) =>
      _api.post('/cart/items', data: {'productId': productId, 'quantity': quantity, if (size != null) 'size': size});

  /// PATCH /cart/items/:itemId { quantity }: fija la cantidad.
  Future<void> update(String itemId, int quantity) => _api.patch('/cart/items/$itemId', data: {'quantity': quantity});

  /// DELETE /cart/items/:itemId (id del ítem, no del producto).
  Future<void> remove(String itemId) => _api.delete('/cart/items/$itemId');
}
