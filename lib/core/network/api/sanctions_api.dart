import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_enums.dart';
import '../../error/app_exception.dart';
import '../../providers/admin_provider.dart';
import '../api_client.dart';
import '../dto/dto.dart';
import '../json_utils.dart';
import '../mappers/social_dto_mappers.dart';

enum UserFilter {
  all('Todos'),
  banned('Baneados'),
  suspended('Suspendidos'),
  sanctioned('Con sanciones');

  const UserFilter(this.label);
  final String label;

  bool matches(AdminUser u) => switch (this) {
    UserFilter.all => true,
    UserFilter.banned => u.isBanned,
    UserFilter.suspended => u.status == AccountStatus.suspended,
    UserFilter.sanctioned =>
      u.status != AccountStatus.active || u.strikes > 0 || (u.suspendedUntil?.isAfter(DateTime.now()) ?? false),
  };
}

final sanctionsApiProvider = Provider((ref) => SanctionsApi(ref.watch(apiClientProvider)));

class SanctionsApi {
  SanctionsApi(this.client);
  final ApiClient client;

  Future<({List<AdminUser> users, bool fallback})> page(UserFilter filter, String q, int offset) async {
    final query = <String, dynamic>{'limit': 100, 'offset': offset, if (q.isNotEmpty) 'q': q};
    Future<List<AdminUser>> fetch(Map<String, dynamic> params) async {
      final rows = asJsonList(await client.get('/admin/users', query: params));
      return [
        for (final row in rows)
          AdminUserListItemDto.fromJson(row).toDomain().copyWith(suspendedUntil: asDate(row['suspendedUntil'])),
      ];
    }

    try {
      final users = await fetch({
        ...query,
        if (filter == UserFilter.banned) 'status': 'BANNED',
        if (filter == UserFilter.suspended) 'status': 'SUSPENDED',
        if (filter == UserFilter.sanctioned) 'sanctioned': true,
      });
      return (users: users, fallback: false);
    } on AppException catch (e) {
      if (filter == UserFilter.all || e.statusCode != 400) rethrow;
      return (users: await fetch({...query, 'offset': 0}), fallback: true);
    }
  }

  Future<void> suspend(String id, int? days) async {
    await client.patch('/admin/users/$id/suspend', data: {'days': days});
  }

  Future<void> status(String id, bool banned, bool reset) async {
    await client.patch(
      '/admin/users/$id/status',
      data: {'status': banned ? 'BANNED' : 'ACTIVE', if (!banned && reset) 'resetStrikes': true},
    );
  }
}
