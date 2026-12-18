import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/network/api/sanctions_api.dart';
import 'package:jota_store/core/network/api_client.dart';

class FakeClient extends ApiClient {
  FakeClient() : super(Dio());
  final queries = <Map<String, dynamic>?>[];
  final changes = <Object?>[];
  bool legacy = false;

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query, Options? options}) async {
    queries.add(query);
    if (legacy && query!.containsKey('status')) throw ValidationException('Unsupported');
    return [
      {'id': 'u', 'email': 'u@test.com', 'status': 'SUSPENDED', 'strikes': 2, 'suspendedUntil': '2030-01-01T00:00:00Z'},
    ];
  }

  @override
  Future<dynamic> patch(String path, {Object? data, Map<String, dynamic>? query, Options? options}) async {
    changes.add([path, data]);
  }
}

void main() {
  test('filters by status and sanctions and reads the expiry', () async {
    final client = FakeClient();
    final api = SanctionsApi(client);
    final result = await api.page(UserFilter.suspended, 'ana', 100);
    expect(client.queries.single, {'limit': 100, 'offset': 100, 'q': 'ana', 'status': 'SUSPENDED'});
    expect(result.users.single.suspendedUntil!.toUtc(), DateTime.utc(2030));
    expect(UserFilter.suspended.matches(result.users.single), isTrue);
    expect(UserFilter.banned.matches(result.users.single), isFalse);
    await api.page(UserFilter.sanctioned, '', 0);
    expect(client.queries.last!['sanctioned'], true);
  });

  test('retries without the filter on a legacy server', () async {
    final client = FakeClient()..legacy = true;
    final result = await SanctionsApi(client).page(UserFilter.banned, 'ana', 0);
    expect(result.fallback, true);
    expect(client.queries.last, {'limit': 100, 'offset': 0, 'q': 'ana'});
  });

  test('suspends, bans and optionally clears strikes on activation', () async {
    final client = FakeClient();
    final api = SanctionsApi(client);
    await api.suspend('u', 7);
    await api.suspend('u', null);
    await api.status('u', true, false);
    await api.status('u', false, true);
    await api.status('u', false, false);
    expect(client.changes, [
      [
        '/admin/users/u/suspend',
        {'days': 7},
      ],
      [
        '/admin/users/u/suspend',
        {'days': null},
      ],
      [
        '/admin/users/u/status',
        {'status': 'BANNED'},
      ],
      [
        '/admin/users/u/status',
        {'status': 'ACTIVE', 'resetStrikes': true},
      ],
      [
        '/admin/users/u/status',
        {'status': 'ACTIVE'},
      ],
    ]);
  });
}
