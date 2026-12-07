import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/lives/application/live_room_controller.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/domain/live_room_state.dart';
import 'package:jota_store/features/lives/presentation/screens/live_buyer_room.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_chat.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_effects.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_keep_awake.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_like_icon.dart';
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
      canInteract: true,
      connection: LiveConnection.connected,
    );
  }

  int sent = 0;

  @override
  void like([int count = 1]) => sent += count;

  void markEnded() => state = state.copyWith(ended: true);
}

void main() {
  for (final size in [const Size(390, 780), const Size(932, 430)]) {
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

      final tap = Offset(size.width * .46, size.height > 500 ? 240 : 130);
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

      if (size.width > size.height) {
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
