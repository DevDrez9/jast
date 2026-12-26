import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../config/app_env.dart';
import '../mock/admin_daily_users_mock.dart';
import '../network/api/admin_daily_users_api.dart';
import '../network/dto/admin_daily_users.dart';

final adminDailyUsersRepositoryProvider = Provider<AdminDailyUsersRepository>(
  (ref) => AppEnv.useMock
      ? AdminDailyUsersMock()
      : ref.watch(adminDailyUsersApiProvider),
);

final adminDailyUsersProvider = FutureProvider.autoDispose
    .family<AdminDailyUsers, int>(
      (ref, days) {
        ref.watch(sessionScopeProvider);
        return ref.watch(adminDailyUsersRepositoryProvider).getDailyUsers(days);
      },
      retry: (_, _) => null,
    );
