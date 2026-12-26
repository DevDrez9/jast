import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api_client.dart';
import '../dto/admin_daily_users.dart';
import '../json_utils.dart';

final adminDailyUsersApiProvider = Provider<AdminDailyUsersApi>(
  (ref) => AdminDailyUsersApi(ref.watch(apiClientProvider)),
);

abstract interface class AdminDailyUsersRepository {
  Future<AdminDailyUsers> getDailyUsers(int days);
}

class AdminDailyUsersApi implements AdminDailyUsersRepository {
  AdminDailyUsersApi(this._api);

  final ApiClient _api;

  @override
  Future<AdminDailyUsers> getDailyUsers(int days) async {
    final response = await _api.get('/admin/stats/daily-users', query: {
      'days': days,
    });
    return AdminDailyUsers.fromJson(asJson(response));
  }
}
