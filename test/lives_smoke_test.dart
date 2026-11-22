import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/presentation/screens/live_buyer_room.dart';
import 'package:jota_store/features/lives/presentation/screens/live_feed_screen.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_chat.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> openLive(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.systemGestureInsets = const FakeViewPadding(
      left: 32,
      right: 32,
    );
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: LiveFeedScreen(initialId: MockSeeds.lives.first.id),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> finishMotion(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
  }

  String currentLive(WidgetTester tester) =>
      tester.widget<LiveBuyerRoom>(find.byType(LiveBuyerRoom)).id;

  Finder selectedTab(String label) => find.ancestor(
    of: find.text(label).hitTestable(),
    matching: find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.selected == true,
    ),
  );

  testWidgets(
    'el feed de lives abre en mock sin colgarse',
    (tester) async {
      await openLive(tester, const Size(932, 430));
      expect(selectedTab('Catálogo'), findsOneWidget);
      expect(find.text('Regalos').hitTestable(), findsOneWidget);
      expect(find.textContaining('Desliza ↑ otro live'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(find.textContaining('Desliza ↑ otro live'), findsNothing);

      final first = currentLive(tester);
      final store = find.text(MockSeeds.lives.first.store.storeName);
      expect(store.hitTestable(), findsOneWidget);
      expect(find.byType(LiveComments), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      await tester.tap(find.byTooltip('Ocultar comentarios'));
      await finishMotion(tester);
      expect(find.byType(LiveComments), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(store.hitTestable(), findsOneWidget);
      expect(find.text('En vivo'), findsOneWidget);
      expect(find.byTooltip('Carrito').hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('Mostrar comentarios'));
      await finishMotion(tester);
      expect(find.byType(LiveComments), findsOneWidget);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);

      await tester.timedDragFrom(
        tester.getCenter(find.byType(LiveComments)),
        const Offset(-205, 0),
        const Duration(milliseconds: 450),
      );
      await finishMotion(tester);
      expect(find.byType(LiveComments), findsNothing);
      await tester.timedDragFrom(
        const Offset(64, 220),
        const Offset(360, 0),
        const Duration(milliseconds: 450),
      );
      await finishMotion(tester);
      expect(find.byType(LiveComments), findsOneWidget);

      await tester.tap(find.byTooltip('Ocultar panel'));
      await finishMotion(tester);
      await tester.tap(find.byTooltip('Abrir catálogo'));
      await finishMotion(tester);
      expect(selectedTab('Catálogo'), findsOneWidget);

      await tester.tap(find.text('Regalos'));
      await tester.pump();
      await tester.timedDragFrom(
        const Offset(760, 305),
        const Offset(0, -225),
        const Duration(milliseconds: 450),
      );
      await finishMotion(tester);
      expect(currentLive(tester), first);
      await tester.tap(find.byTooltip('Ocultar panel'));
      await finishMotion(tester);
      expect(find.text('Catálogo'), findsNothing);
      await tester.timedDragFrom(
        const Offset(860, 210),
        const Offset(-205, 0),
        const Duration(milliseconds: 450),
      );
      await finishMotion(tester);
      expect(selectedTab('Regalos'), findsOneWidget);

      await tester.timedDragFrom(
        const Offset(490, 300),
        const Offset(0, -280),
        const Duration(milliseconds: 450),
      );
      await finishMotion(tester);
      expect(currentLive(tester), isNot(first));
      expect(selectedTab('Catálogo'), findsOneWidget);
      expect(find.textContaining('Desliza ↑ otro live'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    },
    timeout: const Timeout(Duration(seconds: 90)),
  );

  testWidgets(
    'el historial conserva su posición y avisa de nuevos comentarios',
    (tester) async {
      LiveComment comment(int number) => (
        id: '$number',
        userId: 'viewer',
        name: 'Rosario Mamani',
        avatarUrl: null,
        isSeller: false,
        text: 'Mensaje $number',
        at: null,
      );

      final initial = List.generate(30, (i) => comment(i + 1));
      final pages = PageController(initialPage: 1);
      addTearDown(pages.dispose);
      Future<void> showRoom(List<LiveComment> comments) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PageView(
              controller: pages,
              scrollDirection: Axis.vertical,
              children: [
                const Center(child: Text('Otro live')),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: SizedBox(
                    width: 300,
                    height: 170,
                    child: LiveComments(comments, pinned: comment(0)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      Finder message(int number) => find.textContaining(
        RegExp(
          'Mensaje $number'
          r'$',
        ),
        findRichText: true,
      );

      await showRoom(initial);
      await tester.pumpAndSettle();
      expect(message(30).hitTestable(), findsOneWidget);
      final pinnedPosition = tester.getTopLeft(message(0));
      final list = find.byType(ListView);
      await tester.scrollUntilVisible(
        message(5),
        100,
        scrollable: find.descendant(
          of: list,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(message(5).hitTestable(), findsOneWidget);
      expect(tester.getTopLeft(message(0)), pinnedPosition);
      expect(pages.page, 1);
      final oldPosition = tester.getTopLeft(message(5));

      await showRoom([...initial, comment(31)]);
      expect(find.text('↓ 1 nuevos').hitTestable(), findsOneWidget);
      expect(tester.getTopLeft(message(5)), oldPosition);

      await tester.tap(find.text('↓ 1 nuevos'));
      await tester.pumpAndSettle();
      expect(message(31).hitTestable(), findsOneWidget);
      expect(find.textContaining('nuevos'), findsNothing);

      await showRoom([...initial, comment(31), comment(32)]);
      expect(message(32).hitTestable(), findsOneWidget);
      expect(find.textContaining('nuevos'), findsNothing);
    },
  );

  testWidgets(
    'Regalos cabe a 640 × 360 al abrir el panel',
    (tester) async {
      await openLive(tester, const Size(640, 360));
      expect(selectedTab('Catálogo'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Ocultar panel'));
      await finishMotion(tester);
      await tester.tap(find.byTooltip('Abrir regalos y catálogo'));
      await finishMotion(tester);
      await tester.tap(find.text('Regalos'));
      await tester.pump();
      expect(find.text('Enviar').hitTestable(), findsOneWidget);
      expect(find.text('🪙 Saldo: 1,250'), findsOneWidget);
      expect(find.text('Doble corazón'), findsOneWidget);
      expect(find.text('🎆'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    },
    timeout: const Timeout(Duration(seconds: 90)),
  );
}
