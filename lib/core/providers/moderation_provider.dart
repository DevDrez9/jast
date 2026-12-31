import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../../features/catalog/presentation/models/catalog_models.dart';
import '../../features/notifications/domain/models/notification_model.dart';
import '../config/app_env.dart';
import '../config/app_features.dart';
import '../constants/app_enums.dart';
import '../network/api/admin_orders_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import 'catalog_provider.dart';
import 'notifications_provider.dart';
import 'store_provider.dart';

/// Resultado de bajar o restituir una publicación.
typedef ModerationResult = ({String? error, ProductStatus? status});

/// Moderación de publicaciones del admin:
/// `PATCH /admin/products/:id/status { status: BANNED | ACTIVE, reason }`.
/// - BANNED: sale del catálogo, y del buscador; la tienda no
///   lo puede reactivar. Las órdenes ya pagadas siguen normal.
/// - ACTIVE (solo desde BANNED): vuelve a publicarse si la tienda cumple
///   (KYC, cuenta bancaria, cupo); si no, queda PAUSED.
/// La tienda recibe «Publicación dada de baja» con el motivo.
final moderationProvider = Provider<ProductModeration>((ref) => ProductModeration(ref));

class ProductModeration {
  ProductModeration(this._ref);
  final Ref _ref;

  static const minReason = 5;
  static const maxReason = 500;

  Future<String?> delete(Product product, {required String reason}) async {
    final text = reason.trim();
    if (text.length < minReason || text.length > maxReason) {
      return 'El motivo debe tener entre $minReason y $maxReason caracteres';
    }
    if (AppEnv.useApi) {
      final error = await apiTry(
        () => _ref.read(adminOrdersApiProvider).deleteProduct(product.id, text),
      );
      if (error != null) return error;
    }
    if (_ref.mounted) _ref.read(productsProvider.notifier).markDeleted(product.id);
    return null;
  }

  Future<ModerationResult> setStatus(Product product, {required bool ban, required String reason}) async {
    final text = reason.trim();
    if (text.length < minReason || text.length > maxReason) {
      return (error: 'El motivo debe tener entre $minReason y $maxReason caracteres', status: null);
    }
    final products = _ref.read(productsProvider.notifier);
    if (AppEnv.useApi) {
      try {
        final dto = await _ref.read(adminOrdersApiProvider).moderateProduct(
              product.id,
              AdminProductStatusDto(status: ban ? ProductStatus.banned : ProductStatus.active, reason: text),
            );
        products.update(product.copyWith(status: dto.status));
        return (error: null, status: dto.status);
      } catch (e) {
        return (error: apiErrorText(e), status: null);
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (ban && product.status == ProductStatus.banned) return (error: 'El producto ya está bajado', status: null);
    if (!ban && product.status != ProductStatus.banned) {
      return (error: 'Solo se puede restituir un producto bajado por la plataforma', status: null);
    }
    final mine = product.sellerId == CatalogMockData.currentSellerId;
    // Demo: la tienda propia sin cuenta bancaria no puede publicar → PAUSED.
    final next = ban
        ? ProductStatus.banned
        : (AppFeatures.paymentsEnabled && mine && !_ref.read(hasBankAccountProvider)
            ? ProductStatus.paused
            : ProductStatus.active);
    products.update(product.copyWith(status: next));
    if (mine) {
      _ref.read(notificationsProvider.notifier).notify(
            ban ? 'Publicación dada de baja' : 'Publicación restituida',
            ban
                ? '«${product.title}» salió del catálogo. Motivo: $text'
                : '«${product.title}» ${next == ProductStatus.active ? 'volvió a publicarse' : 'quedó pausada: actívala cuando cumplas los requisitos'}. Motivo: $text',
            type: NotificationType.security,
            category: 'Mis productos',
            link: '/products/${product.id}',
          );
    }
    return (error: null, status: next);
  }
}
