import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/constants/enum_codec.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api/stores_api.dart';
import '../../../core/network/json_utils.dart';
import '../presentation/models/catalog_models.dart';
import 'catalog_mappers.dart';

final storeRepositoryProvider = Provider<StoreRepository>((ref) => StoreRepository(ref.watch(apiClientProvider)));

/// Endpoints de `/stores/*`: perfil, página pública, ranking y
/// cuenta bancaria.
class StoreRepository {
  StoreRepository(this._api);
  final ApiClient _api;

  /// GET /stores/:sellerId (público): perfil con rating y productos activos.
  Future<SellerData> publicStore(String sellerId) async => sellerFromPublicStore(asJson(await _api.get('/stores/$sellerId')));

  Future<String?> whatsappPhone(String sellerId) async => asStringOrNull(
    asJson(await _api.get('/stores/$sellerId/whatsapp'))['phone'],
  );

  Future<({List<SellerData> data, String? nextCursor})> searchStores({
    required String q,
    String? categoryId,
    int limit = 20,
    String? cursor,
  }) async {
    final page = await StoresApi(_api).searchStores(q: q, categoryId: categoryId, limit: limit, cursor: cursor);
    return (
      data: [for (final store in page.data) sellerFromTopRated(store.toJson())],
      nextCursor: page.nextCursor,
    );
  }

  /// Sin ciudad, el ranking abarca toda Bolivia.
  Future<List<SellerData>> topRated({String? city, BolivianDepartment? department, int limit = 10}) async => [
        for (final s in asJsonList(await _api.get('/stores/top-rated', query: {if (city != null) 'city': city, 'department': department?.api, 'limit': limit})))
          sellerFromTopRated(s),
      ];

  /// GET /stores/bank-details (enmascarada). 404 si no hay cuenta.
  Future<BankDetail?> bankDetails() async {
    final j = asJson(await _api.get('/stores/bank-details'));
    if (j['accountNumber'] == null) return null;
    return BankDetail(
      bankName: asString(j['bankName']),
      bankCode: asString(j['bankCode']),
      accountNumber: asString(j['accountNumber']),
      bankAccount: asStringOrNull(j['bankAccount']),
    );
  }

  /// PATCH /stores/bank-details: crea o reemplaza la única cuenta.
  Future<void> updateBankDetails(BankDetail d) => _api.patch('/stores/bank-details', data: {
        'bankName': d.bankName,
        'bankAccount': d.bankAccount,
        'bankCode': d.bankCode,
        'accountNumber': d.accountNumber,
      });
}
