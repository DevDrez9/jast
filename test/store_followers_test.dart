import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/network/dto/live_programming.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/dto/store_followers.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_mock_data.dart';
import 'package:jota_store/features/catalog/presentation/screens/store_followers_screen.dart';
import 'package:jota_store/features/lives/application/live_discovery.dart';
import 'package:jota_store/features/lives/presentation/widgets/follow_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Seller extends AuthNotifier {
  _Seller(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: ['SELLER'], activeRole: AppRole.seller);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final first = StoreFollowersPageDto.fromJson({
    'items': [
      {
        'userId': '1',
        'displayName': 'Ana',
        'followedAt': '2026-11-05T18:00:00Z',
        'avatarUrl': null,
        'store': {'id': 'andes', 'storeName': 'Tejidos', 'followersCount': 12, 'isFollowing': false},
      },
      {'userId': '2', 'displayName': 'Luis', 'store': null},
    ],
    'nextCursor': 'c2',
    'total': 3,
  });

  test('Mapea seguidores con y sin tienda y distingue un cero confirmado', () {
    expect(first.total, 3);
    expect(first.nextCursor, 'c2');
    expect(first.items.first.followedAt!.toUtc(), DateTime.utc(2026, 11, 5, 18));
    expect(first.items.first.store!.id, 'andes');
    expect(first.items.first.status!.followersCount, 12);
    expect(first.items.last.store, isNull);
    expect(PublicStoreDto.fromJson({}).followersCount, isNull);
    expect(LiveStoreDto.fromJson({}).followersCount, isNull);
    expect(FollowStatusDto.fromJson({}).toggled().followersCount, isNull);
    expect(FollowStatusDto.fromJson({'followersCount': 0}).followersCount, 0);
  });

  testWidgets('Mi tienda no inventa un cero', (tester) async {
    final id = CatalogMockData.currentSellerId;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_Seller.new),
          followStatusProvider(id).overrideWith((ref) => FollowStatusDto.fromJson({})),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Column(children: [const StoreFollowersTile(), FollowButton(sellerId: id)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Seguidores'), findsOneWidget);
    expect(find.text('0 seguidores'), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
  });

  testWidgets('Solo las tiendas permiten seguir de vuelta y se conservan las páginas', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_Seller.new),
          storeFollowersProvider(null).overrideWith((ref) => first),
          storeFollowersProvider('c2').overrideWith(
            (ref) => StoreFollowersPageDto.fromJson({
              'items': [
                {'userId': '3', 'displayName': 'Sofía'},
              ],
              'total': 3,
            }),
          ),
          followMutationProvider.overrideWithValue((id, next) async {
            expect(id, 'andes');
            return next;
          }),
        ],
        child: const MaterialApp(home: StoreFollowersScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tejidos'), findsOneWidget);
    expect(find.text('Luis'), findsOneWidget);
    expect(find.byType(FollowButton), findsOneWidget);
    await tester.tap(find.text('Seguir de vuelta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Siguiendo'));
    await tester.pumpAndSettle();
    expect(find.text('Seguir de vuelta'), findsOneWidget);
    await tester.tap(find.text('Ver más seguidores'));
    await tester.pumpAndSettle();
    expect(find.text('Sofía'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Ver más seguidores'), findsNothing);
  });
}
