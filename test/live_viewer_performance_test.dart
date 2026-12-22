import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/features/lives/application/live_viewer_batch.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/presentation/screens/live_buyer_room.dart';
import 'package:jota_store/features/lives/presentation/screens/live_feed_screen.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_effects.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_glass.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_like_icon.dart';

void main() {
  testWidgets('el emisor limita las partículas incluso con ráfagas grandes', (
    tester,
  ) async {
    Widget app(int likes) => MaterialApp(
      home: LiveEffects(gift: null, consume: (_) {}, likes: likes),
    );
    await tester.pumpWidget(app(0));
    await tester.pumpWidget(app(1000));
    expect(find.byType(LiveLikeFlower), findsNWidgets(10));
    await tester.pumpAndSettle();
  });
  testWidgets('diez eventos en 100 ms producen una actualización', (
    tester,
  ) async {
    final updates = <int?>[];
    final batch = LiveViewerBatch((likes, _, _) => updates.add(likes));
    for (var i = 1; i <= 10; i++) {
      batch.add(LiveLikes(1, i), const []);
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(updates, isEmpty);
    await tester.pump(const Duration(milliseconds: 125));
    expect(updates, [10]);
    batch.add(const LiveViewers(5), const []);
    batch.clear();
    await tester.pump(const Duration(seconds: 1));
    expect(updates, [10]);
  });

  testWidgets('gama baja sin blur y con seis partículas', (tester) async {
    final likes = ValueNotifier(0);
    addTearDown(likes.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [buyerLowRamProvider.overrideWith((ref) async => true)],
        child: MaterialApp(
          home: BuyerLiveSurface(
            child: LiveGlass(
              child: ValueListenableBuilder(
                valueListenable: likes,
                builder: (_, count, _) =>
                    LiveEffects(gift: null, consume: (_) {}, likes: count),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    likes.value = 1000;
    await tester.pump();
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(LiveLikeFlower), findsNWidgets(6));
    await tester.pumpAndSettle();
  });

  test('el límite de comentarios iniciales solo se aplica al comprador', () {
    final data = {
      'lastComments': List.generate(500, (i) => {'id': '$i'}),
    };
    final viewer =
        LiveRoomEvent.decode('live.state', data, viewer: true) as LiveSnapshot;
    final owner = LiveRoomEvent.decode('live.state', data) as LiveSnapshot;
    expect(viewer.comments, hasLength(50));
    expect(viewer.comments.first.id, '450');
    expect(owner.comments, hasLength(500));
  });

  test('precarga solo las portadas siguiente y anterior', () {
    final rooms = List.generate(
      4,
      (i) => LiveDto.fromJson({
        ...MockSeeds.lives.first.toJson(),
        'coverUrl': 'https://example.org/$i.jpg',
      }),
    );
    final images = <ImageProvider>[];
    precacheLiveNeighbors(rooms, 1, 720, images.add);
    expect(images, hasLength(2));
    for (final (offset, i) in [2, 0].indexed) {
      final image = images[offset] as ResizeImage;
      expect(image.width, 720);
      expect(image.imageProvider, NetworkImage(rooms[i].coverUrl!));
    }
  });
}
