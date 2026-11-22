import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/catalog/presentation/models/catalog_models.dart';
import '../auth/auth_provider.dart';
import '../config/app_env.dart';
import '../network/api/favorites_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import '../network/api_client.dart';
import '../network/json_utils.dart';
import '../../features/catalog/data/catalog_mappers.dart';
import 'catalog_provider.dart';

// Favoritos guardados **en el servidor** (backend v3, cualquier rol):
// - `GET /users/me/favorites/ids` → pintar los corazones.
// - `GET /users/me/favorites` → lista con producto, tienda y oferta.
// - `POST /users/me/favorites { productId }` / `DELETE /users/me/favorites/:productId`.
// - `POST /users/me/favorites/sync { productIds }` al iniciar sesión, para
//   subir los que el teléfono tenía guardados.
// Los cambios se aplican al instante (optimista) y se revierten si fallan.
// En modo demo el «servidor» es una lista en memoria; con la API, FavoritesApi.

/// `FavoriteDto`: el producto y cuándo se guardó.
class Favorite {
  const Favorite({required this.productId, required this.createdAt});
  final String productId;
  final DateTime createdAt;
}

class FavoritesNotifier extends StateNotifier<List<String>> {
  FavoritesNotifier(this._ref, {bool loggedIn = true}) : super(const []) {
    if (AppEnv.useApi) {
      _server = [];
      _loggedIn = loggedIn;
      if (loggedIn) load();
      return;
    }
    _server = [
      Favorite(productId: 'p3', createdAt: DateTime.now().subtract(const Duration(days: 6))),
      Favorite(productId: 'p6', createdAt: DateTime.now().subtract(const Duration(days: 2))),
    ];
    state = _ids();
  }

  final Ref _ref;

  FavoritesApi get _api => _ref.read(favoritesApiProvider);

  /// GET /users/me/favorites: ids + productos (para «Mis guardados» aunque
  /// el producto no esté en el catálogo cargado).
  Future<void> load() async {
    if (AppEnv.useMock) return;
    try {
      // JSON directo: desde el 26-10 `product` es la tarjeta del catálogo
      // (+ `status`); `productFromJson` lee ese formato y el anterior, así que
      // no depende de cómo se llame el DTO al regenerar la capa de red.
      final list = asJsonList(await _ref.read(apiClientProvider).get('/users/me/favorites'));
      if (!mounted) return;
      _ref.read(productsProvider.notifier).upsertAll([
        for (final f in list)
          if (asJsonOrNull(f['product']) case final p?) productFromJson(p),
      ]);
      _server = [
        for (final f in list)
          Favorite(productId: asString(f['productId']), createdAt: asDate(f['createdAt']) ?? DateTime.now()),
      ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      state = _ids();
    } catch (_) {}
  }

  /// Llamada optimista: si falla, vuelve a cargar del servidor.
  void _remote(Future<void> Function() call) {
    if (AppEnv.useMock) return;
    apiTry(call).then((error) {
      if (error != null && mounted) load();
    });
  }

  /// Lo que guarda el backend (mock).
  late List<Favorite> _server;

  /// Guardados en el teléfono sin sesión (se suben con `sync`).
  /// Estático: al iniciar sesión el provider se reconstruye (observa la
  /// sesión) y los guardados sin sesión deben sobrevivir para subirlos.
  static final List<String> _device = [];

  bool _loggedIn = true;

  List<String> _ids() => [for (final f in _server) f.productId];

  bool _exists(String productId) => _ref.read(productsProvider).any((p) => p.id == productId);

  /// Corazón: POST o DELETE según el estado actual. Devuelve el error o null.
  String? toggleFavorite(String productId) =>
      state.contains(productId) ? remove(productId) : add(productId);

  /// POST /users/me/favorites { productId }.
  String? add(String productId) {
    if (!_loggedIn) {
      if (!_device.contains(productId)) _device.add(productId);
      state = [...state, productId];
      return null;
    }
    if (AppEnv.useMock && !_exists(productId)) return 'Producto no encontrado';
    if (_server.any((f) => f.productId == productId)) return null; // idempotente
    _server = [..._server, Favorite(productId: productId, createdAt: DateTime.now())];
    state = _ids();
    _remote(() => _api.add(AddFavoriteDto(productId: productId)));
    return null;
  }

  /// DELETE /users/me/favorites/:productId.
  String? remove(String productId) {
    if (!_loggedIn) {
      _device.remove(productId);
      state = state.where((id) => id != productId).toList();
      return null;
    }
    _server = _server.where((f) => f.productId != productId).toList();
    state = _ids();
    _remote(() => _api.remove(productId));
    return null;
  }

  /// POST /users/me/favorites/sync { productIds }: une los del teléfono con
  /// los del servidor (ignora productos que ya no existen) y limpia lo local.
  void syncFromDevice() {
    _loggedIn = true;
    if (AppEnv.useApi) {
      final ids = List.of(_device);
      _device.clear();
      if (ids.isEmpty) return;
      apiTry(() => _api.sync(SyncFavoritesDto(productIds: ids))).then((_) {
        if (mounted) load();
      });
      return;
    }
    final now = DateTime.now();
    for (final id in _device) {
      if (_exists(id) && !_server.any((f) => f.productId == id)) {
        _server = [..._server, Favorite(productId: id, createdAt: now)];
      }
    }
    _device.clear();
    state = _ids();
  }

  /// Al cerrar sesión los favoritos quedan en el servidor; en pantalla se
  /// vacían hasta el próximo inicio de sesión.
  void clearSession() {
    _loggedIn = false;
    state = const [];
  }

  bool isFavorite(String productId) => state.contains(productId);

  /// Fecha en que se guardó (para ordenar «Guardados»).
  DateTime? savedAt(String productId) {
    for (final f in _server) {
      if (f.productId == productId) return f.createdAt;
    }
    return null;
  }
}

final favoritesProvider = StateNotifierProvider<FavoritesNotifier, List<String>>((ref) {
  final scope = ref.watch(sessionScopeProvider);
  return FavoritesNotifier(ref, loggedIn: scope != null);
});

/// `GET /users/me/favorites`: productos guardados, el más reciente primero.
final favoriteProductsProvider = Provider<List<Product>>((ref) {
  final ids = ref.watch(favoritesProvider);
  final products = ref.watch(productsProvider);
  return [
    for (final id in ids.reversed) ...products.where((p) => p.id == id),
  ];
});
