import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/mock/fixtures/live_programming_fixtures.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/features/catalog/presentation/screens/public_store_profile_screen.dart';
import 'package:jota_store/features/lives/application/live_discovery.dart';
import 'package:jota_store/features/lives/application/lives_providers.dart';
import 'package:jota_store/features/lives/presentation/screens/live_buyer_room.dart';
import 'package:jota_store/features/lives/presentation/screens/live_feed_screen.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_chat.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_discovery_widgets.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_room_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Session extends AuthNotifier {
  _Session(super.ref, {required this.signedIn});

  final bool signedIn;

  @override
  Future<void> checkAuthStatus() async {
    state = signedIn
        ? AuthAuthenticated(roles: ['BUYER'])
        : AuthUnauthenticated();
  }
}

void main() {
  final live = MockSeeds.lives.first;
  final second = MockSeeds.lives[1];
  final scheduled = LiveDto.fromJson(
    LiveProgrammingFixtures.scheduled('seller_1'),
  );

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pump(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  String roomId(WidgetTester tester) =>
      tester.widget<LiveBuyerRoom>(find.byType(LiveBuyerRoom)).id;

  Future<void> openFeed(
    WidgetTester tester, {
    String path = '/lives',
    bool signedIn = true,
    List<LiveDto>? forYou,
    List<LiveDto> followed = const [],
    VoidCallback? loadFollowing,
  }) async {
    final router = GoRouter(
      initialLocation: path,
      routes: [
        GoRoute(path: '/lives', builder: (_, _) => const LiveFeedScreen()),
        GoRoute(
          path: '/lives/:id',
          builder: (_, state) =>
              LiveFeedScreen(initialId: state.pathParameters['id']),
        ),
        GoRoute(
          path: '/auth/login',
          builder: (_, _) => const Scaffold(body: Text('Pantalla de login')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _Session(ref, signedIn: signedIn)),
          livesFeedProvider.overrideWith(
            (ref) async => forYou ?? [live, second, scheduled],
          ),
          followingLivesProvider.overrideWith((ref) async {
            loadFollowing?.call();
            return followed;
          }),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await pump(tester);
  }

  Finder feedTab(String label) => find.descendant(
    of: find.byKey(const ValueKey('live-feed-tabs')),
    matching: find.text(label),
  );

  testWidgets(
    '/lives abre una sala y conserva ambas listas al cambiar de pestaña',
    (tester) async {
      var followingLoads = 0;
      await openFeed(
        tester,
        followed: [second],
        loadFollowing: () => followingLoads++,
      );
      expect(roomId(tester), live.id);
      expect(find.text('Próximos'), findsNothing);
      expect(find.text(scheduled.title), findsNothing);
      final pages = tester.widget<PageView>(find.byType(PageView));
      expect(pages.scrollDirection, Axis.vertical);
      expect(pages.childrenDelegate.estimatedChildCount, 2);
      pages.controller!.jumpToPage(1);
      await pump(tester);
      expect(roomId(tester), second.id);
      await tester.tap(find.byTooltip('Ocultar comentarios'));
      await tester.tap(find.byTooltip('Ocultar panel'));
      await pump(tester);

      expect(
        find.descendant(
          of: find.byType(LiveRoomHeader),
          matching: feedTab('Siguiendo'),
        ).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(feedTab('Siguiendo'));
      await pump(tester);
      expect(roomId(tester), second.id);
      expect(find.byType(LiveComments), findsNothing);
      expect(find.byType(LiveRoomStoreCard), findsNothing);
      expect(find.byTooltip('Abrir panel de catálogo y regalos'), findsOneWidget);
      expect(
        tester
            .widget<PageView>(find.byType(PageView))
            .childrenDelegate
            .estimatedChildCount,
        1,
      );

      await tester.drag(feedTab('Siguiendo'), const Offset(-180, 0));
      await pump(tester);
      expect(roomId(tester), live.id);
      expect(find.byType(LiveComments), findsNothing);
      expect(find.byTooltip('Abrir panel de catálogo y regalos'), findsOneWidget);
      await tester.tap(feedTab('Siguiendo'));
      await pump(tester);
      expect(followingLoads, 1);
      await close(tester);
    },
  );

  testWidgets('Siguiendo sin sesión abre el login', (tester) async {
    await openFeed(
      tester,
      signedIn: false,
      loadFollowing: () => fail('Consulta privada sin sesión'),
    );
    await tester.tap(feedTab('Siguiendo'));
    await pump(tester);
    expect(
      find.text('Inicia sesión para ver los lives de las tiendas que sigues'),
      findsOneWidget,
    );
    await tester.tap(find.text('Iniciar sesión'));
    await pump(tester);
    expect(find.text('Pantalla de login'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Siguiendo vacío lleva de vuelta a Para ti', (tester) async {
    await openFeed(tester);
    await tester.tap(feedTab('Siguiendo'));
    await pump(tester);
    expect(
      find.text('Ninguna tienda que sigues está en vivo ahora'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ver Para ti'));
    await pump(tester);
    expect(roomId(tester), live.id);
    await close(tester);
  });

  test(
    'El mock de Siguiendo se vacía al dejar de seguir la tienda en vivo',
    () async {
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith((ref) => _Session(ref, signedIn: true)),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(followingLivesProvider, (_, _) {});
      addTearDown(subscription.close);
      final initiallyFollowing = await container.read(
        followingLivesProvider.future,
      );
      expect(
        initiallyFollowing.single.store.id,
        LiveProgrammingFixtures.followedStoreId,
      );
      container.read(demoFollowProvider.notifier).state = {};
      expect(await container.read(followingLivesProvider.future), isEmpty);
    },
  );

  testWidgets('Ambas listas vacías muestran la salida', (tester) async {
    await openFeed(tester, forYou: const []);
    expect(find.text('No hay lives en vivo ahora'), findsOneWidget);
    expect(find.text('Salir'), findsOneWidget);
    await close(tester);
  });

  testWidgets('El live del enlace va primero en Para ti', (tester) async {
    await openFeed(tester, path: '/lives/${second.id}');
    expect(roomId(tester), second.id);
    await close(tester);
  });

  testWidgets('Un enlace programado conserva el detalle y Recordarme', (
    tester,
  ) async {
    await openFeed(tester, path: '/lives/${scheduled.id}');
    expect(find.text(scheduled.title), findsOneWidget);
    expect(find.text('Recordarme'), findsOneWidget);
    expect(find.byType(LiveBuyerRoom), findsNothing);
    await close(tester);
  });

  testWidgets(
    'El carrusel del home filtra programados y se oculta cuando no hay en vivo',
    (tester) async {
      Future<void> showCarousel(List<LiveDto> items) async {
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [livesFeedProvider.overrideWith((ref) async => items)],
            child: const MaterialApp(
              home: Scaffold(
                body: RecommendedLiveCarousel(title: 'Lives para ti'),
              ),
            ),
          ),
        );
        await pump(tester);
      }

      await showCarousel([scheduled, live]);
      expect(find.text('Lives para ti'), findsOneWidget);
      expect(find.text(live.title), findsOneWidget);
      expect(find.text(scheduled.title), findsNothing);
      await showCarousel([scheduled]);
      expect(find.text('Lives para ti'), findsNothing);
      await close(tester);
    },
  );

  void sizeStoreProfile(WidgetTester tester) {
    tester.view.physicalSize = const Size(440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('El perfil en vivo muestra el badge y la acción de entrar', (
    tester,
  ) async {
    sizeStoreProfile(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: PublicStoreProfileScreen(sellerId: 'seller_4'),
        ),
      ),
    );
    await pump(tester);
    expect(find.text('EN VIVO'), findsOneWidget);
    expect(find.text('Entrar al live'), findsOneWidget);
    await close(tester);
  });

  testWidgets('El perfil sin live muestra el próximo programado', (
    tester,
  ) async {
    sizeStoreProfile(tester);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: PublicStoreProfileScreen(sellerId: 'seller_2'),
        ),
      ),
    );
    await pump(tester);
    expect(find.text('No está en vivo ahora'), findsOneWidget);
    expect(find.textContaining('Próximo live:'), findsOneWidget);
    expect(find.text('Próximos lives'), findsOneWidget);
    expect(find.text('Recordarme'), findsOneWidget);
    expect(find.text('Horarios'), findsOneWidget);
    expect(find.text('EN VIVO'), findsNothing);
    await close(tester);
  });
}
