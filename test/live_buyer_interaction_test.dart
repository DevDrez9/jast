import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/core/theme/app_spacing.dart';
import 'package:jota_store/features/lives/application/live_room_controller.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/domain/live_room_state.dart';
import 'package:jota_store/features/lives/presentation/screens/live_buyer_room.dart';
import 'package:jota_store/features/lives/presentation/widgets/follow_button.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_chat.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_effects.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_keep_awake.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_like_icon.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_room_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _BuyerAuth extends AuthNotifier {
  _BuyerAuth(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: ['BUYER']);
  }
}

class _BuyerRoom extends LiveRoomController {
  _BuyerRoom(Ref ref, String id)
    : super(ref, id, Completer<LiveDetailDto>().future, (_) {}) {
    state = initialLiveRoomState.copyWith(
      chatReady: true,
      extrasReady: false,
      catalog: [
        LiveProductDto(
          productId: 'p',
          sizes: const [],
          title: 'Polera fijada',
          price: 100,
          currentPrice: 75,
          stockAvailable: 3,
          purchasable: true,
          pinned: true,
          sortOrder: 0,
        ),
      ],
      canInteract: true,
      connection: LiveConnection.connected,
    );
  }

  void revealCatalog() => state = state.copyWith(extrasReady: true);

  int sent = 0;

  @override
  void like([int count = 1]) => sent += count;

  void markEnded() => state = state.copyWith(ended: true);
}

void main() {
  testWidgets('stable name colors by user', (tester) async {
    LiveComment comment(String id, String userId) => (
      id: id,
      userId: userId,
      name: id,
      avatarUrl: null,
      isSeller: false,
      sellerId: null,
      replyTo: null,
      text: 'hola',
      at: null,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiveComments([
            comment('uno', 'a'),
            comment('dos', 'b'),
            comment('tres', 'a'),
          ]),
        ),
      ),
    );
    Color? color(String name) {
      final text = tester.widget<Text>(find.text('$name  hola'));
      final span = text.textSpan! as TextSpan;
      return span.children!.first.style!.color;
    }

    expect(color('uno'), liveCommentNameColor('a'));
    expect(color('dos'), liveCommentNameColor('b'));
    expect(color('dos'), isNot(color('uno')));
    expect(color('tres'), color('uno'));
  });

  testWidgets('store header pushes public profile and returns to live', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'buyer_live_gestures_seen': true});
    final prefs = await SharedPreferences.getInstance();
    final live = MockSeeds.lives.firstWhere((live) => live.status == 'LIVE');
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: LiveBuyerRoom(
              id: live.id,
              preview: live,
              showHint: false,
              exit: () {},
              checkout: (_) async {},
              inPortrait: <T>(Future<T> Function() action) => action(),
            ),
          ),
        ),
        GoRoute(
          path: '/store-profile/:id',
          builder: (_, state) =>
              Scaffold(body: Text(state.pathParameters['id']!)),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_BuyerAuth.new),
          sharedPreferencesProvider.overrideWithValue(prefs),
          liveRoomProvider(
            live.id,
          ).overrideWith((ref) => _BuyerRoom(ref, live.id)),
          liveWakelockToggleProvider.overrideWithValue((_) async {}),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    expect(find.byType(FollowButton), findsOneWidget);
    final card = find.byType(LiveRoomStoreCard);
    for (final target in [
      find.descendant(of: card, matching: find.text(live.store.storeName)),
      find.descendant(of: card, matching: find.byType(LiveAvatar)),
    ]) {
      await tester.tap(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(live.store.id), findsOneWidget);
      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LiveBuyerRoom), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final size in [
    const Size(360, 640),
    const Size(360, 780),
    const Size(430, 932),
  ]) {
    testWidgets('empty video taps send individual likes at $size', (
      tester,
    ) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'buyer_live_gestures_seen': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final wakeChanges = <bool>[];
      final live = MockSeeds.lives.firstWhere((live) => live.status == 'LIVE');
      late _BuyerRoom room;
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(_BuyerAuth.new),
            sharedPreferencesProvider.overrideWithValue(prefs),
            liveRoomProvider(
              live.id,
            ).overrideWith((ref) => room = _BuyerRoom(ref, live.id)),
            liveWakelockToggleProvider.overrideWithValue(
              (enabled) async => wakeChanges.add(enabled),
            ),
          ],
          child: MaterialApp(home: const Scaffold(), navigatorKey: navigator),
        ),
      );
      expect(wakeChanges, isEmpty);
      unawaited(
        navigator.currentState!.push<void>(
          MaterialPageRoute(
            builder: (_) => Scaffold(
              resizeToAvoidBottomInset: false,
              body: LiveBuyerRoom(
                id: live.id,
                preview: live,
                showHint: false,
                exit: () => navigator.currentState!.pop(),
                checkout: (_) async {},
                inPortrait: <T>(Future<T> Function() action) => action(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(wakeChanges, [true]);
      expect(find.text('Polera fijada'), findsNothing);
      room.revealCatalog();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Polera fijada'), findsOneWidget);
      expect(
        tester.getBottomLeft(find.text('Polera fijada')).dy,
        lessThan(tester.getTopLeft(find.byType(LiveComments)).dy),
      );
      expect(tester.takeException(), isNull);
      final header = find.byType(LiveRoomHeader);
      expect(tester.getTopLeft(header).dy, AppSpacing.sm);
      expect(
        find.descendant(of: header, matching: find.text('EN VIVO')),
        findsOneWidget,
      );
      final tap = Offset(
        size.width * .46,
        tester.getBottomLeft(header).dy + 24,
      );
      await tester.tapAt(tap);
      await tester.tapAt(tap + const Offset(24, 0));
      await tester.pump();
      expect(room.sent, 2);
      final hearts = find.descendant(
        of: find.byType(LiveEffects),
        matching: find.byType(LiveLikeFlower),
      );
      expect(hearts, findsNWidgets(2));
      expect(tester.getSize(hearts.first), const Size.square(40));
      expect((tester.getCenter(hearts.first) - tap).distance, lessThan(1));

      await tester.tapAt(tester.getCenter(find.byType(LiveComments)));
      expect(room.sent, 2);
      await tester.tap(
        find.descendant(
          of: find.byType(IconButton),
          matching: find.byType(LiveLikeIcon),
        ),
      );
      expect(room.sent, 3);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(wakeChanges, [true, false]);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(wakeChanges, [true, false, true]);

      if (size.width == 430) {
        room.markEnded();
        await tester.pump();
        expect(wakeChanges, [true, false, true, false]);
      }
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(wakeChanges, [true, false, true, false]);
    });
  }
}
