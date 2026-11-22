import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../features/cart_checkout/data/earnings_repository.dart';
import '../../features/catalog/presentation/models/catalog_models.dart';
import '../config/app_env.dart';
import '../models/earnings_models.dart';
import 'orders_provider.dart';
import 'store_provider.dart';

export '../models/earnings_models.dart';

// Sección «Ingresos» de la tienda: `GET /stores/me/earnings`.
// Los datos salen de `EarningsRepository` (API o `MockBackend`), siempre por
// `StoreEarningsDto` → mapper.

/// Rango elegido en la pantalla de ingresos.
final earningsQueryProvider = StateProvider<EarningsQuery>((ref) => EarningsQuery.lastDays(30));

/// `GET /stores/me/earnings` vía [EarningsRepository]. Errores: 403 si no es
/// el dueño, 400 si el rango es inválido o pasa de 366 días (mismos
/// mensajes que el backend).
final storeEarningsProvider = FutureProvider.family<StoreEarnings, EarningsQuery>((ref, q) async {
  if (AppEnv.useMock) {
    // El mock recalcula cuando cambian las ventas, los pagos o el rol.
    ref.watch(ordersProvider);
    ref.watch(paymentIntentsProvider);
  }
  ref.watch(canSeeProfitProvider);
  return ref.watch(earningsRepositoryProvider).myEarnings(q);
});

/// Comisión (%) del plan actual de la tienda propia. `/products/mine` la
/// manda en cada producto (`commissionPercentage`); en mock sale del plan.
final ownCommissionProvider = Provider<double>((ref) => ref.watch(storePlanProvider).commission);

/// Ganancia por unidad de un producto propio (al precio de lista).
ProductProfit productProfitOf(Product p, double ownCommission) => p.profitWith(p.commissionPercentage ?? ownCommission);
