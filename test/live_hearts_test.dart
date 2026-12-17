import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/features/lives/data/live_likes_batcher.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_discovery_widgets.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_effects.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_glass.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_like_icon.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_room_header.dart';

void main() {
  testWidgets('La cabecera actualiza espectadores y cantutas a 360 px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<void> showHeader(int views, int likes) => tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: LiveRoomHeader(
              live: LiveDto.fromJson({
                ...MockSeeds.lives.first.toJson(),
                'store': {
                  ...MockSeeds.lives.first.store.toJson(),
                  'city': 'La Paz',
                },
                'startedAt': null,
              }),
              views: views,
              likesCount: likes,
              exit: () {},
              report: () {},
              reportLive: () {},
            ),
          ),
        ),
      ),
    );

    await showHeader(42, 1234);
    expect(find.text(MockSeeds.lives.first.store.storeName), findsOneWidget);
    expect(find.text('La Paz'), findsOneWidget);
    expect(find.text('EN VIVO'), findsOneWidget);
    expect(find.text('00:00:00'), findsOneWidget);
    expect(find.text('Seguir'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('1,234'), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    expect(find.byType(LiveLikeFlower), findsOneWidget);
    expect(tester.takeException(), isNull);

    await showHeader(12500, 98765);
    expect(find.text('42'), findsNothing);
    expect(find.text('1,234'), findsNothing);
    expect(find.text(liveCount(12500)), findsOneWidget);
    expect(find.text(liveCount(98765)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'la cola conserva todos los toques y envía hasta 30 por segundo',
    (tester) async {
      final sent = <int>[];
      final likes = LiveLikesBatcher(sent.add)..resume();
      for (var i = 0; i < 95; i++) {
        likes.add(1);
      }

      await tester.pump(const Duration(milliseconds: 999));
      expect(sent, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      expect(sent, [20, 10]);

      likes.pause();
      likes.add(1);
      await tester.pump(const Duration(seconds: 5));
      expect(sent, [20, 10]);
      likes.resume();
      await tester.pump(const Duration(seconds: 1));
      expect(sent, [20, 10, 20, 10]);
      await tester.pump(const Duration(seconds: 1));
      expect(sent, [20, 10, 20, 10, 20, 10]);
      await tester.pump(const Duration(seconds: 1));
      expect(sent, [20, 10, 20, 10, 20, 10, 6]);
      likes.pause();
    },
  );

  testWidgets('una ráfaga conserva como máximo diez corazones flotantes', (
    tester,
  ) async {
    final likes = ValueNotifier(0);
    addTearDown(likes.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              ValueListenableBuilder(
                valueListenable: likes,
                builder: (_, count, _) => BuyerLiveStyle(
                  lowRam: false,
                  child: LiveEffects(gift: null, consume: (_) {}, likes: count),
                ),
              ),
              Align(
                child: IconButton(
                  icon: const LiveLikeIcon(),
                  onPressed: () => likes.value++,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final button = find.byType(LiveLikeIcon);
    for (var i = 0; i < 80; i++) {
      await tester.tap(button);
    }
    await tester.pump();
    expect(find.byType(LiveLikeFlower), findsNWidgets(10));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LiveLikeFlower), findsNWidgets(10));
    await tester.pumpAndSettle();
    expect(find.byType(LiveLikeFlower), findsNothing);
  });

  testWidgets('las tarjetas muestran los espectadores y likesCount del DTO', (
    tester,
  ) async {
    final live = LiveDto.fromJson({
      ...MockSeeds.lives.first.toJson(),
      'status': 'LIVE',
      'viewerCount': 42,
      'likesCount': 1234,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: LiveListingTile(live: live, open: false)),
      ),
    );
    expect(find.text('42 espectadores'), findsOneWidget);
    expect(find.byType(LiveLikeIcon), findsOneWidget);
    expect(find.text('1,234'), findsOneWidget);
  });
}
