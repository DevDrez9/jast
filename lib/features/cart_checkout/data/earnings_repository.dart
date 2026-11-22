import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/mock/mock_backend.dart';
import '../../../core/mock/v4/mock_v4.dart';
import '../../../core/models/earnings_models.dart';
import '../../../core/network/api/stores_api.dart';
import '../../../core/network/dto/dto.dart';
import '../../../core/network/mappers/store_dto_mappers.dart';
import '../../../core/providers/orders_provider.dart';
import '../../catalog/presentation/models/catalog_mock_data.dart';

/// Ingresos de la tienda: `GET /stores/me/earnings`.
///
/// Con la API llama a `StoresApi.getEarnings`; en mock arma el mismo JSON
/// con `MockBackend.earnings`. Las dos pasan por `EarningsResponseDto` →
/// `toDomain()`. v4: es un beneficio del plan (`EARNINGS_REPORT`): sin él
/// responde 403 con [EarningsErrors.planRequired].
final earningsRepositoryProvider = Provider<EarningsRepository>(
  (ref) => AppEnv.useApi ? ApiEarningsRepository(ref.watch(storesApiProvider)) : MockEarningsRepository(ref),
);

abstract interface class EarningsRepository {
  /// 403 si no es el dueño; 400 si el rango es inválido o pasa de 366 días.
  Future<StoreEarnings> myEarnings(EarningsQuery query);
}

class ApiEarningsRepository implements EarningsRepository {
  ApiEarningsRepository(this._api);
  final StoresApi _api;

  @override
  Future<StoreEarnings> myEarnings(EarningsQuery query) async =>
      (await _api.getEarnings(from: query.fromParam, to: query.toParam, groupBy: query.groupBy.name)).toDomain();
}

class MockEarningsRepository implements EarningsRepository {
  MockEarningsRepository(this._ref);
  final Ref _ref;

  @override
  Future<StoreEarnings> myEarnings(EarningsQuery query) async {
    // Mismas respuestas de error que el backend.
    if (!_ref.read(canSeeProfitProvider)) throw ServerException(EarningsErrors.ownerOnly, statusCode: 403);
    // v4: el reporte es un beneficio del plan.
    if (!_ref.read(mockV4Provider).hasBenefit(CatalogMockData.currentSellerId, PlanBenefitCode.earningsReport)) {
      throw ServerException(EarningsErrors.planRequired, statusCode: 403);
    }
    final invalid = query.validate();
    if (invalid != null) throw ValidationException(invalid);

    final paidAt = {for (final i in _ref.read(paymentIntentsProvider)) i.id: i.paidAt};
    final sales = [
      for (final o in _ref.read(ordersProvider))
        if (o.sellerId == CatalogMockData.currentSellerId) (order: o, paidAt: paidAt[o.paymentIntentId] ?? o.createdAt),
    ];
    final json = MockBackend.earnings(sales: sales, query: query);
    return EarningsResponseDto.fromJson(json).toDomain();
  }
}
