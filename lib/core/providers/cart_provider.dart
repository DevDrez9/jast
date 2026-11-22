import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/cart_checkout/data/orders_repository.dart';
import '../../features/catalog/data/catalog_mappers.dart';
import '../../features/catalog/presentation/models/catalog_models.dart';
import '../auth/auth_provider.dart';
import '../config/app_env.dart';
import '../network/json_utils.dart';
import 'catalog_provider.dart';

/// Ítem del carrito (`CartItemEntity`). v3: el mismo producto en otra talla
/// es **otro ítem** (y luego otra orden). El stock es uno solo por producto:
/// todas las tallas del carrito suman contra el mismo `stockAvailable`.
class CartItem {
  /// `CartItem.id` del backend (para `PATCH`/`DELETE /cart/items/:itemId`).
  /// En mock se genera localmente (`ci_N`).
  final String? id;
  final Product product;
  final int quantity;

  /// Talla elegida (clave de `measurements.sizes`). Obligatoria si el
  /// producto tiene tallas; null si no tiene.
  final String? size;

  CartItem({this.id, required this.product, this.quantity = 1, this.size});

  CartItem copyWith({String? id, Product? product, int? quantity, String? size}) {
    return CartItem(
      id: id ?? this.id,
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      size: size ?? this.size,
    );
  }

  /// Identidad del ítem: producto + talla.
  String get key => cartKey(product.id, size);

  double get unitPrice => product.finalPrice;

  double get totalPrice => unitPrice * quantity;
}

String cartKey(String productId, String? size) => '$productId|${size ?? ''}';

/// Valida la talla contra el producto (mismas reglas que el backend en
/// `POST /cart/items`, `POST /orders` y `/quote`). Devuelve el error o null.
String? validateSize(Product product, String? size) {
  final sizes = product.sizes;
  if (sizes.isEmpty) {
    return size == null ? null : '"${product.title}" no tiene tallas';
  }
  if (size == null || size.trim().isEmpty) return 'Elige una talla de "${product.title}"';
  if (!sizes.contains(size)) return 'La talla $size no existe para "${product.title}"';
  return null;
}

/// Unidades de ese producto en el carrito, sumando todas las tallas.
int cartUnitsOf(List<CartItem> cart, String productId, {String? exceptKey}) => cart
    .where((i) => i.product.id == productId && i.key != exceptKey)
    .fold(0, (s, i) => s + i.quantity);

/// Máximo que se puede pedir de este ítem: el stock del producto menos lo
/// que ya ocupan sus otras tallas en el carrito.
int cartMaxFor(List<CartItem> cart, CartItem item) {
  final left = item.product.stockAvailable - cartUnitsOf(cart, item.product.id, exceptKey: item.key);
  return left < 1 ? 1 : left;
}

/// Carrito. Mock: local con las reglas del backend v3. API (`/cart`): los
/// cambios se aplican al instante y se sincronizan; si algo falla se
/// recarga `GET /cart` (fuente de verdad).
class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier(this._ref, {bool loggedIn = false}) : super([]) {
    if (AppEnv.useApi && loggedIn) reload();
  }

  final Ref _ref;
  CartRepository get _repo => _ref.read(cartRepositoryProvider);
  int _seq = 1;

  /// Último error de sincronización (para mostrarlo si hace falta).
  String? lastError;

  /// GET /cart.
  Future<void> reload() async {
    if (AppEnv.useMock || !Session.canBuy) return;
    try {
      final items = await _repo.items();
      if (!mounted) return;
      state = [
        for (final j in items)
          CartItem(
            id: asString(j['id']),
            product: productFromJson(asJson(j['product'])),
            quantity: asInt(j['quantity'], 1),
            size: j['size'] as String?,
          ),
      ];
      lastError = null;
    } catch (e) {
      lastError = errorMessage(e);
    }
  }

  Future<void> _sync(Future<void> Function() call) async {
    if (AppEnv.useMock) return;
    try {
      await call();
      await reload(); // trae los ids de ítem y los datos del vendedor
    } catch (e) {
      lastError = errorMessage(e);
      await reload();
    }
  }

  CartItem? _find(String key) {
    for (final i in state) {
      if (i.key == key) return i;
    }
    return null;
  }

  /// POST /cart/items { productId, quantity, size? }. Si ya está el mismo
  /// producto **en la misma talla**, suma la cantidad. Devuelve el error del
  /// backend o null.
  String? addItem(Product product, {int quantity = 1, String? size}) {
    if (product.isOutOfStock) return 'Stock insuficiente para "${product.title}"';
    final sizeError = validateSize(product, size);
    if (sizeError != null) return sizeError;
    final key = cartKey(product.id, size);
    final current = _find(key);
    final others = cartUnitsOf(state, product.id, exceptKey: key);
    final wanted = (current?.quantity ?? 0) + quantity;
    if (others + wanted > product.stockAvailable) {
      final left = product.stockAvailable - others;
      if (left <= (current?.quantity ?? 0)) return 'Stock insuficiente para "${product.title}"';
    }
    final next = wanted.clamp(1, product.stockAvailable - others);
    if (current != null) {
      state = [for (final i in state) i.key == key ? i.copyWith(quantity: next) : i];
    } else {
      state = [...state, CartItem(id: AppEnv.useMock ? 'ci_${_seq++}' : null, product: product, quantity: next, size: size)];
    }
    _sync(() => _repo.add(product.id, quantity, size: size));
    return null;
  }

  /// Reinserta un ítem eliminado (para "Deshacer").
  void restoreItem(CartItem item, int index) {
    if (_find(item.key) != null) return;
    final updated = List<CartItem>.from(state);
    updated.insert(index.clamp(0, updated.length), item.copyWith());
    state = updated;
    _sync(() => _repo.add(item.product.id, item.quantity, size: item.size));
  }

  /// DELETE /cart/items/:itemId.
  void removeItem(CartItem item) {
    final removed = _find(item.key);
    state = state.where((i) => i.key != item.key).toList();
    final itemId = removed?.id;
    if (itemId != null) _sync(() => _repo.remove(itemId));
  }

  /// Quita lo que se acaba de comprar (checkout desde el carrito).
  void removeLine(String productId, String? size) {
    final item = _find(cartKey(productId, size));
    if (item != null) removeItem(item);
  }

  /// PATCH /cart/items/:itemId { quantity }. El tope es el stock del
  /// producto menos lo que ocupan sus otras tallas.
  void updateQuantity(CartItem item, int quantity) {
    if (quantity <= 0) {
      removeItem(item);
      return;
    }
    final current = _find(item.key);
    if (current == null) return;
    final next = quantity.clamp(1, cartMaxFor(state, current));
    state = [for (final i in state) i.key == item.key ? i.copyWith(quantity: next) : i];
    final itemId = current.id;
    if (itemId != null && AppEnv.useApi) _sync(() => _repo.update(itemId, next));
  }

  void clearCart() => state = [];

  /// Publicación bajada por la plataforma: el back ya la sacó de los
  /// carritos; aquí solo se quita de la vista.
  void dropProduct(String productId) {
    if (!state.any((i) => i.product.id == productId)) return;
    state = state.where((i) => i.product.id != productId).toList();
  }

  /// Mantiene el carrito al día con el catálogo (precio, oferta, stock).
  void syncProducts(List<Product> products) {
    if (state.isEmpty) return;
    final byId = {for (final p in products) p.id: p};
    state = [
      for (final item in state)
        if (byId[item.product.id] case final fresh?)
          item.copyWith(
            product: fresh,
            quantity: fresh.stockAvailable > 0 ? item.quantity.clamp(1, fresh.stockAvailable) : item.quantity,
          )
        else
          item,
    ];
  }

  double get totalAmount => state.fold(0.0, (sum, item) => sum + item.totalPrice);
}

final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>((ref) {
  // API: GET /cart al iniciar sesión (y vacío al salir).
  final scope = ref.watch(sessionScopeProvider);
  final notifier = CartNotifier(ref, loggedIn: scope != null);
  ref.listen<List<Product>>(productsProvider, (_, next) => notifier.syncProducts(next));
  return notifier;
});

/// Total del carrito en Bs (reactivo).
final cartTotalProvider = Provider<double>((ref) {
  return ref.watch(cartProvider).fold(0.0, (sum, item) => sum + item.totalPrice);
});

/// Cantidad total de unidades (para el badge del carrito).
final cartCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider).fold(0, (sum, item) => sum + item.quantity);
});
