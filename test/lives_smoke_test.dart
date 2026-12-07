import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/presentation/screens/live_buyer_room.dart';
import 'package:jota_store/features/lives/presentation/screens/live_feed_screen.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_buyer_overlay.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_chat.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_gifts_panel.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_glass.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_room_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sidePanelTooltip = AppFeatures.liveGiftsEnabled
    ? 'Abrir panel de catálogo y regalos'
    : 'Abrir panel de catálogo';
const _headerCatalogTooltip = AppFeatures.liveGiftsEnabled
    ? 'Abrir regalos y catálogo'
    : 'Catálogo del live';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> openLive(WidgetTester tester, Size size) async {
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.systemGestureInsets = const FakeViewPadding(
      left: 32,
      right: 32,
    );
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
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

  void expectRoomSurfaces(WidgetTester tester, {required bool open}) {
    final comments = tester
        .widget<LiveRoomComposer>(find.byType(LiveRoomComposer))
        .commentsProgress! as AnimationController;
    final panel = tester.widget<AnimatedBuilder>(
      find.descendant(
        of: find.byKey(const ValueKey('live-side-panel')),
        matching: find.byType(AnimatedBuilder),
      ).first,
    ).animation as AnimationController;
    for (final controller in [comments, panel]) {
      expect(controller.value, open ? 1.0 : 0.0);
      expect(controller.isAnimating, isFalse);
    }
    final count = open ? findsOneWidget : findsNothing;
    expect(find.byType(LiveComments), count);
    expect(find.byType(LiveRoomStoreCard), count);
    expect(find.text('Regalos').hitTestable(), AppFeatures.liveGiftsEnabled ? count : findsNothing);
  }

  testWidgets('las salas y una nueva entrada restauran las superficies', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'buyer_live_gestures_seen': true});
    const size = Size(932, 430);
    await openLive(tester, size);
    final first = currentLive(tester);

    if (AppFeatures.liveGiftsEnabled) await tester.tap(find.text('Regalos'));
    await tester.pump();
    await tester.tap(find.byTooltip('Ocultar panel'));
    await tester.tap(find.byTooltip('Ocultar comentarios'));
    final pages = tester.widget<PageView>(find.byType(PageView)).controller!;
    pages.jumpToPage(1);
    await tester.pump();
    expect(currentLive(tester), isNot(first));
    expectRoomSurfaces(tester, open: false);

    // La sala montó cerrada y su zona de reapertura cede el arrastre vertical.
    await tester.timedDragFrom(
      const Offset(64, 150),
      const Offset(0, 260),
      const Duration(milliseconds: 450),
    );
    await finishMotion(tester);
    expect(currentLive(tester), first);
    expectRoomSurfaces(tester, open: false);

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    expect(prefs.getBool('live_viewer_comments_open'), isFalse);
    expect(prefs.getBool('live_viewer_panel_open'), isFalse);
    expect(prefs.getString('live_viewer_panel_tab'), AppFeatures.liveGiftsEnabled ? 'gifts' : null);
    await tester.pumpWidget(const SizedBox.shrink());
    await openLive(tester, size);
    expectRoomSurfaces(tester, open: false);

    tester.view.physicalSize = const Size(430, 780);
    await tester.pump();
    expect(find.byKey(const ValueKey('live-side-panel')), findsNothing);
    tester.view.physicalSize = size;
    tester.view.viewInsets = const FakeViewPadding(bottom: 150);
    await tester.pump();
    expect(find.byKey(const ValueKey('live-side-panel')), findsNothing);
    tester.view.resetViewInsets();
    await tester.pump();
    expectRoomSurfaces(tester, open: false);

    await tester.tap(find.byTooltip(_sidePanelTooltip));
    await tester.tap(find.byTooltip('Mostrar comentarios'));
    tester.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(1);
    await tester.pump();
    expect(currentLive(tester), isNot(first));
    expectRoomSurfaces(tester, open: true);
    expect(selectedTab(AppFeatures.liveGiftsEnabled ? 'Regalos' : 'Catálogo'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final size in [
    const Size(360, 780),
    const Size(640, 360),
    const Size(900, 430),
  ]) {
    testWidgets('las pestañas comparten fila con el live a $size', (
      tester,
    ) async {
      await openLive(tester, size);
      final header = find.byType(LiveRoomHeader);
      final badge = find.byType(LiveBadge);
      final views = find.byKey(const ValueKey('live-view-count'));
      Finder tab(String label) => find.descendant(
        of: header,
        matching: find.text(label),
      );
      final following = tab('Siguiendo');
      final forYou = tab('Para ti');
      final catalog = find.descendant(
        of: header,
        matching: find.byIcon(Icons.grid_view_outlined),
      );
      final share = find.descendant(
        of: header,
        matching: find.byIcon(Icons.share_outlined),
      );
      final more = find.descendant(
        of: header,
        matching: find.byTooltip('Más opciones'),
      );
      final widgets = [badge, views, following, forYou, catalog, share, more];
      final center = tester.getCenter(header).dy;
      var right = tester.getRect(header).left;
      for (final widget in widgets) {
        expect(widget, findsOneWidget);
        final rect = tester.getRect(widget);
        expect(rect.center.dy, closeTo(center, .5));
        expect(rect.width, greaterThan(0));
        expect(rect.left, greaterThanOrEqualTo(right - .5));
        right = rect.right;
      }
      expect(right, lessThanOrEqualTo(tester.getRect(header).right + .5));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('se puede paginar desde ambos bordes tras varios cierres', (
    tester,
  ) async {
    await openLive(tester, const Size(932, 430));
    await tester.pump(const Duration(seconds: 5));
    final first = currentLive(tester);

    for (var cycle = 0; cycle < 2; cycle++) {
      final store = find.byType(LiveRoomStoreCard);
      await tester.tap(find.byTooltip('Ocultar comentarios'));
      await tester.pump();
      expect(store.hitTestable(), findsNothing);
      expect(find.byType(LiveRoomHeader), findsOneWidget);
      await finishMotion(tester);
      expect(store, findsNothing);
      await tester.tap(find.byTooltip('Mostrar comentarios'));
      await finishMotion(tester);
      expect(store.hitTestable(), findsOneWidget);

      await tester.tap(find.byTooltip('Ocultar comentarios'));
      await tester.pump();
      if (cycle == 0) await finishMotion(tester);
      // Empieza en la zona izquierda de reapertura.
      await tester.timedDragFrom(
        const Offset(64, 315),
        const Offset(5, -285),
        const Duration(milliseconds: 450),
      );
      await finishMotion(tester);
      expect(currentLive(tester), isNot(first));

      await tester.tap(find.byTooltip('Ocultar panel'));
      await finishMotion(tester);
      expect(find.text('Catálogo'), findsNothing);
      await tester.tap(find.byTooltip(_headerCatalogTooltip));
      await finishMotion(tester);
      expect(selectedTab('Catálogo'), findsOneWidget);

      await tester.tap(find.byTooltip('Ocultar panel'));
      await tester.pump();
      if (cycle == 0) await finishMotion(tester);
      // Empieza dentro de la zona derecha que permite reabrir el panel.
      await tester.timedDragFrom(
        const Offset(860, 150),
        const Offset(-5, 260),
        const Duration(milliseconds: 450),
      );
      await finishMotion(tester);
      expect(currentLive(tester), first);
      expectRoomSurfaces(tester, open: false);
      await tester.tap(find.byTooltip(_sidePanelTooltip));
      await tester.tap(find.byTooltip('Mostrar comentarios'));
      await finishMotion(tester);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets(
    'el feed de lives abre en mock sin colgarse',
    (tester) async {
      if (!AppFeatures.liveGiftsEnabled) {
        SharedPreferences.setMockInitialValues({
          'live_viewer_panel_tab': 'gifts',
        });
      }
      await openLive(tester, const Size(932, 430));
      expect(selectedTab('Catálogo'), findsOneWidget);
      expect(
        find.text('Regalos').hitTestable(),
        AppFeatures.liveGiftsEnabled ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(LiveGiftsPanel, skipOffstage: false),
        AppFeatures.liveGiftsEnabled ? findsOneWidget : findsNothing,
      );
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
      expect(store, findsNothing);
      expect(find.text('En vivo'), findsOneWidget);
      expect(find.byTooltip('Carrito'), findsNothing);
      await tester.tap(find.byTooltip('Mostrar comentarios'));
      await finishMotion(tester);
      expect(find.byType(LiveComments), findsOneWidget);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      expect(store.hitTestable(), findsOneWidget);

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

      if (AppFeatures.liveGiftsEnabled) await tester.tap(find.text('Regalos'));
      await tester.pump();
      await tester.tap(find.byTooltip('Ocultar panel'));
      await finishMotion(tester);
      expect(find.text('Catálogo'), findsNothing);
      await tester.timedDragFrom(
        const Offset(860, 210),
        const Offset(-205, 0),
        const Duration(milliseconds: 450),
      );
      await finishMotion(tester);
      expect(selectedTab(AppFeatures.liveGiftsEnabled ? 'Regalos' : 'Catálogo'), findsOneWidget);

      await tester.timedDragFrom(
        const Offset(490, 300),
        const Offset(0, -280),
        const Duration(milliseconds: 450),
      );
      await finishMotion(tester);
      expect(currentLive(tester), isNot(first));
      expect(selectedTab(AppFeatures.liveGiftsEnabled ? 'Regalos' : 'Catálogo'), findsOneWidget);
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
      await tester.tap(find.byTooltip(_headerCatalogTooltip));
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
    skip: !AppFeatures.liveGiftsEnabled,
    timeout: const Timeout(Duration(seconds: 90)),
  );
}
