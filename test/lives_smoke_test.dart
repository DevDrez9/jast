import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/presentation/screens/live_buyer_room.dart';
import 'package:jota_store/features/lives/presentation/screens/live_feed_screen.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_catalog_panel.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_chat.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_gifts_panel.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_immersive.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_room_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    for (var i = 0; i < 35; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> finishMotion(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
  }

  String currentLive(WidgetTester tester) =>
      tester.widget<LiveBuyerRoom>(find.byType(LiveBuyerRoom)).id;

  testWidgets('LiveImmersive mantiene portraitUp al entrar y salir', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    const bars = MethodChannel('devdrez.jota_store/live_system_bars');
    messenger.setMockMethodCallHandler(bars, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(bars, null));
    final display = LiveImmersive();
    await tester.runAsync(() async {
      await display.set(true);
      await display.set(false);
    });
    expect(
      calls
          .where((c) => c.method == 'SystemChrome.setPreferredOrientations')
          .map((c) => c.arguments),
      [
        ['DeviceOrientation.portraitUp'],
        ['DeviceOrientation.portraitUp'],
      ],
    );
    expect(
      calls
          .where((c) => c.method == 'SystemChrome.setEnabledSystemUIMode')
          .map((c) => c.arguments),
      ['SystemUiMode.immersiveSticky', 'SystemUiMode.edgeToEdge'],
    );
  });

  for (final size in [
    const Size(360, 640),
    const Size(360, 780),
    const Size(430, 932),
  ]) {
    testWidgets('Cabecera, acciones y catálogo lateral en vertical a $size', (
      tester,
    ) async {
      await openLive(tester, size);
      final header = find.byType(LiveRoomHeader);
      expect(header, findsOneWidget);
      final tabs = find.byKey(const ValueKey('live-feed-tabs'));
      expect(tester.getCenter(tabs).dx, closeTo(size.width / 2, 1));
      expect(
        tester.getBottomLeft(tabs).dy,
        lessThanOrEqualTo(tester.getTopLeft(header).dy),
      );
      expect(
        tester.getTopLeft(find.byType(LiveComments)).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(header).dy),
      );
      expect(find.byType(LiveRoomStoreCard), findsOneWidget);
      expect(find.byTooltip('Cerrar live').hitTestable(), findsOneWidget);
      expect(find.byKey(const ValueKey('live-view-count')), findsOneWidget);
      expect(find.byTooltip('Compartir live').hitTestable(), findsOneWidget);
      expect(
        tester.getSize(find.byType(LiveComments)).height,
        lessThanOrEqualTo(size.height * .35),
      );
      await tester.tap(find.byTooltip('Abrir catálogo'));
      await finishMotion(tester);
      expect(find.byType(LiveCatalogPanel), findsOneWidget);
      final panel = find.byKey(const ValueKey('live-side-panel'));
      expect(
        tester.getTopLeft(panel).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(header).dy),
      );
      expect(
        tester.getSize(panel).width,
        inInclusiveRange(size.width * .5, size.width * .55),
      );
      expect(
        tester.getBottomLeft(panel).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(LiveChatInput)).dy),
      );
      expect(find.byTooltip('Abrir catálogo'), findsNothing);
      expect(find.byType(DraggableScrollableSheet), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('live_viewer_panel_open'), isTrue);
      await tester.drag(panel, const Offset(160, 0));
      await finishMotion(tester);
      expect(find.byType(LiveCatalogPanel), findsNothing);
      expect(prefs.getBool('live_viewer_panel_open'), isFalse);
      final edge = find.byKey(const ValueKey('live-reopen-panel'));
      expect(tester.getTopRight(edge).dx, size.width - 32);
      final drag = await tester.startGesture(tester.getCenter(edge));
      await drag.moveBy(const Offset(-60, 0));
      await tester.pump();
      expect(
        tester.getTopLeft(find.byType(LiveCatalogPanel)).dx,
        closeTo(size.width - 60, 1),
      );
      await drag.moveBy(const Offset(-100, 0));
      await drag.up();
      await finishMotion(tester);
      expect(find.byType(LiveCatalogPanel), findsOneWidget);
      await tester.tap(find.byTooltip('Ocultar panel'));
      await finishMotion(tester);
      if (AppFeatures.liveGiftsEnabled) {
        await tester.tap(find.byTooltip('Regalos'));
        await finishMotion(tester);
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(LiveGiftsPanel), findsOneWidget);
        expect(find.text('Enviar').hitTestable(), findsOneWidget);
        expect(find.text('Doble corazón'), findsOneWidget);
        expect(find.text('🪙 Saldo: 1,250'), findsOneWidget);
      } else {
        expect(find.byTooltip('Regalos'), findsNothing);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('Deslizar el chat conserva la preferencia al paginar y volver', (
    tester,
  ) async {
    const size = Size(360, 780);
    await openLive(tester, size);
    await tester.pump(const Duration(seconds: 5));
    final first = currentLive(tester);
    await tester.drag(find.byType(LiveComments), const Offset(-140, 0));
    await finishMotion(tester);
    expect(find.byType(LiveComments), findsNothing);
    expect(find.byType(LiveRoomStoreCard), findsOneWidget);
    await tester.dragFrom(const Offset(90, 585), const Offset(0, -480));
    await finishMotion(tester);
    await tester.pump(const Duration(milliseconds: 3000));
    expect(currentLive(tester), isNot(first));
    expect(find.byType(LiveComments), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('live_viewer_comments_open'), isFalse);
    await tester.pumpWidget(const SizedBox());
    await openLive(tester, size);
    expect(find.byType(LiveComments), findsNothing);
    final edge = find.byKey(const ValueKey('live-reopen-comments'));
    expect(tester.getTopLeft(edge).dx, 32);
    await tester.drag(edge, const Offset(150, 0));
    await finishMotion(tester);
    expect(find.byType(LiveComments), findsOneWidget);
    await tester.tap(find.byTooltip('Ocultar comentarios'));
    await finishMotion(tester);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(
      find.descendant(of: edge, matching: find.byIcon(Icons.chevron_right)),
    );
    await finishMotion(tester);
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets(
    'el historial conserva su posición y avisa de nuevos comentarios',
    (tester) async {
      LiveComment comment(int number) => (
        id: '$number',
        userId: 'viewer',
        name: 'Rosario Mamani',
        avatarUrl: null,
        isSeller: false,
        sellerId: null,
        replyTo: null,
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
}
