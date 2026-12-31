import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/mock/fixtures/live_programming_fixtures.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/core/providers/chat_provider.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_mock_data.dart';
import 'package:jota_store/features/catalog/presentation/screens/public_store_profile_screen.dart';
import 'package:jota_store/features/lives/application/feed_providers.dart';
import 'package:jota_store/features/lives/application/live_discovery.dart';
import 'package:jota_store/features/lives/application/live_room_controller.dart';
import 'package:jota_store/features/lives/application/lives_providers.dart';
import 'package:jota_store/features/lives/application/feed_pagination.dart';
import 'package:jota_store/features/lives/data/feed_models.dart';
import 'package:jota_store/features/lives/presentation/screens/live_buyer_room.dart';
import 'package:jota_store/features/lives/presentation/screens/live_feed_screen.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_chat.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_discovery_widgets.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_effects.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_like_icon.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_room_header.dart';
import 'package:jota_store/features/videos/presentation/video_player_screen.dart';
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

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // LiveImmersive espera tanto a SystemChrome como a las barras de Android
    // antes de ejecutar la navegación.
    const bars = MethodChannel('devdrez.jota_store/live_system_bars');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) => SynchronousFuture<Object?>(null),
    );
    messenger.setMockMethodCallHandler(
      bars,
      (_) => SynchronousFuture<Object?>(null),
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(bars, null);
    });
  });

  Future<void> pump(WidgetTester tester) async {
    for (var i = 0; i < 24; i++) {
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
    LiveDetailDto? detail,
    FetchFeedPage? fetchFeed,
  }) async {
    final router = GoRouter(
      initialLocation: path,
      routes: [
        ShellRoute(
          builder: (_, _, child) => Scaffold(body: child),
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, _) => TextButton(
                onPressed: () => context.push('/lives'),
                child: const Text('Lives'),
              ),
            ),
          ],
        ),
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
        GoRoute(
          path: '/chat/conversation/:id',
          builder: (_, state) =>
              Scaffold(body: Text('Chat ${state.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _Session(ref, signedIn: signedIn)),
          feedPageSourceProvider.overrideWithValue(
            fetchFeed ??
                (_, _) async {
                  throw ServerException('Feed no disponible', statusCode: 404);
                },
          ),
          if (detail != null)
            liveDetailProvider(detail.id).overrideWith((ref) async => detail),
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

  testWidgets('Más opciones abre el menú y la X sale del live a Inicio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 112);
    addTearDown(tester.view.reset);
    await openFeed(tester, path: '/home');
    await tester.tap(find.text('Lives'));
    await pump(tester);
    await tester.tap(find.byTooltip('Más opciones'));
    await pump(tester);
    expect(find.text('Reportar live'), findsOneWidget);
    await tester.tapAt(const Offset(20, 500));
    await pump(tester);
    expect(find.text('Reportar live'), findsNothing);
    await tester.tapAt(const Offset(984, 328) / 3);
    await pump(tester);
    expect(find.byType(LiveBuyerRoom, skipOffstage: false), findsNothing);
    expect(find.text('Lives'), findsOneWidget);
    await close(tester);
  });

  testWidgets('WhatsApp desde el catálogo del live mantiene abierta la sala', (tester) async {
    tester.view.physicalSize = const Size(420, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final launches = <Uri>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      launches.add(Uri.parse(call.arguments['url'] as String));
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    SharedPreferences.setMockInitialValues({'buyer_live_gestures_seen': true});

    final product = CatalogMockData.mockProducts.firstWhere((p) => p.sellerId == 'seller_2' && p.canBuy);
    final detail = LiveDetailDto.fromJson({
      ...live.toJson(),
      'store': {'id': 'seller_2', 'storeName': 'MacCenter BO'},
      'products': [LiveProductDto(
        productId: product.id,
        title: product.title,
        price: product.price,
        currentPrice: product.price,
        stockAvailable: 3,
        purchasable: true,
        sizes: const [],
        pinned: true,
        sortOrder: 0,
      ).toJson()],
    });
    await openFeed(tester, detail: detail, forYou: [detail]);
    await tester.tap(find.text('¡Mío!').hitTestable());
    await pump(tester);
    final chats = ProviderScope.containerOf(tester.element(find.byType(LiveBuyerRoom))).read(chatSessionsProvider).length;
    await tester.tap(find.text('Por WhatsApp'));
    await pump(tester);
    expect(launches.single.host, 'wa.me');
    expect(roomId(tester), detail.id);
    final container = ProviderScope.containerOf(tester.element(find.byType(LiveBuyerRoom)));
    expect(container.read(chatSessionsProvider), hasLength(chats));
    await close(tester);
  });

  for (final withSizes in [false, true]) {
    testWidgets(
      '¡Mío! envía el precio del live al chat (${withSizes ? 'con talla' : 'directo'})',
      (tester) async {
        if (AppFeatures.paymentsEnabled) return;
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        SharedPreferences.setMockInitialValues({
          'buyer_live_gestures_seen': true,
        });
        final product = LiveProductDto(
          productId: 'producto-del-live',
          title: 'Polera',
          price: 100,
          livePrice: 75.5,
          currentPrice: 75.5,
          stockAvailable: 4,
          purchasable: true,
          sizes: withSizes ? ['S', 'M'] : [],
          pinned: true,
          sortOrder: 0,
        );
        final detail = LiveDetailDto.fromJson({
          ...live.toJson(),
          'title': 'Especial de poleras',
          'products': [product.toJson()],
        });
        await openFeed(tester, detail: detail);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(LiveBuyerRoom)),
        );
        var announced = false;
        final room = liveRoomProvider(detail.id);
        // Observa el anuncio antes de que la navegación libere la sala.
        late final VoidCallback stopListening;
        stopListening = container.listen(room, (_, next) {
          announced = next.comments.any(
            (comment) => comment.text == '¡Mío! 🛍️ Polera',
          );
          if (announced) stopListening();
        }).close;
        addTearDown(() {
          if (!announced) stopListening();
        });
        final buy = find.text('¡Mío!').hitTestable();
        expect(buy, findsOneWidget);
        await tester.tap(buy);
        if (withSizes) {
          await pump(tester);
          await tester.tap(find.widgetWithText(ChoiceChip, 'M'));
          await tester.pump();
          await tester.tap(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.text('¡Mío!'),
            ),
          );
        }
        await pump(tester);

        final chat = container
            .read(chatSessionsProvider)
            .singleWhere((chat) => chat.productId == product.productId);
        expect(chat.counterpartId, detail.store.id);
        final messages = container.read(chatMessagesProvider)[chat.id]!;
        expect(
          messages.where((message) => message.isMine).single.text,
          '¡Mío! Quiero Polera${withSizes ? ', talla M' : ''} × 1 a Bs 75,50 '
          '(precio del live «Especial de poleras»; precio normal Bs 100)',
        );
        expect(announced, isTrue);
        final conversation = find.text('Chat ${chat.id}');
        // El live puede seguir animándose durante la transición de ruta.
        for (
          var frame = 0;
          frame < 10 && conversation.evaluate().isEmpty;
          frame++
        ) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(conversation, findsOneWidget);
        await close(tester);
      },
    );
  }

  testWidgets('El botón y cada toque en el video generan un corazón', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'buyer_live_gestures_seen': true});
    await openFeed(tester);
    final hearts = find.byType(LiveEffects);
    final button = find
        .descendant(
          of: find.byType(IconButton),
          matching: find.byType(LiveLikeIcon),
        )
        .hitTestable();
    for (var i = 0; i < 45; i++) {
      await tester.tap(button);
    }
    await tester.pump();
    expect(tester.widget<LiveEffects>(hearts).likes, 45);
    // Se cuentan los 45 likes, pero en pantalla hay un tope de flores
    // simultáneas (6 en gama baja, 10 en el resto) para no trabar el video.
    final flowers = find
        .descendant(of: hearts, matching: find.byType(LiveLikeFlower))
        .evaluate()
        .length;
    expect(flowers, inInclusiveRange(1, 10));
    expect(
      find.byTooltip('Me gusta · ${liveCount(live.likesCount + 45)}'),
      findsOneWidget,
    );

    const video = Offset(200, 250);
    await tester.tapAt(video);
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.widget<LiveEffects>(hearts).likes, 46);
    await tester.tapAt(video);
    await tester.pump();
    expect(tester.widget<LiveEffects>(hearts).likes, 47);
    await tester.pump(const Duration(milliseconds: 2200));
    await close(tester);
  });

  testWidgets('El comprador puede enfocar el comentario en vertical', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'buyer_live_gestures_seen': true});
    await openFeed(tester);
    final comment = find.byType(EditableText);
    await tester.tap(comment);
    await tester.pump();
    expect(
      tester.widget<EditableText>(comment).focusNode.hasPrimaryFocus,
      isTrue,
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pump();
    expect(
      tester.widget<EditableText>(comment).focusNode.hasPrimaryFocus,
      isTrue,
    );
    expect(tester.getBottomLeft(comment).dy, lessThanOrEqualTo(932 - 320));
    await close(tester);
  });

  Finder feedTab(String label) => find.descendant(
    of: find.byKey(const ValueKey('live-feed-tabs')),
    matching: find.text(label),
  );

  testWidgets(
    '/lives abre una sala y conserva las listas al cambiar de pestaña',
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
      await pump(tester);

      for (final label in ['Siguiendo', 'Para ti', 'Lives']) {
        final tab = feedTab(label).hitTestable();
        expect(tab, findsOneWidget);
        expect(
          tester.getCenter(tab).dy,
          lessThan(tester.getTopLeft(find.byType(LiveRoomHeader)).dy),
        );
      }
      await tester.tap(feedTab('Siguiendo'));
      await pump(tester);
      expect(roomId(tester), second.id);
      expect(find.byType(LiveComments), findsNothing);
      expect(find.byType(LiveRoomStoreCard), findsOneWidget);
      expect(find.byTooltip('Abrir catálogo'), findsOneWidget);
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
      expect(find.byTooltip('Abrir catálogo'), findsOneWidget);
      await tester.tap(feedTab('Siguiendo'));
      await pump(tester);
      expect(followingLoads, 2);
      await close(tester);
    },
  );

  testWidgets('Tocar una pestaña recarga desde el inicio y deslizar conserva el feed', (tester) async {
    final calls = <FeedTab, int>{};
    final refresh = Completer<FeedPage>();
    final initial = FeedPage(items: [FeedLive(live), FeedLive(second)]);
    await openFeed(tester, fetchFeed: (tab, cursor) async {
      expect(cursor, isNull);
      final count = calls.update(tab, (count) => count + 1, ifAbsent: () => 1);
      if (tab == FeedTab.foryou && count == 2) return refresh.future;
      return initial;
    });
    tester.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(1);
    await pump(tester);
    expect(roomId(tester), second.id);

    await tester.tap(feedTab('Para ti'));
    await tester.pump();
    await tester.tap(feedTab('Para ti'));
    await tester.pump();
    expect(calls[FeedTab.foryou], 2);
    refresh.complete(initial);
    await pump(tester);
    expect(roomId(tester), live.id);

    await tester.tap(feedTab('Lives'));
    await pump(tester);
    expect(calls[FeedTab.lives], 1);
    await tester.drag(feedTab('Lives'), const Offset(180, 0));
    await pump(tester);
    expect(calls[FeedTab.foryou], 2);
    await tester.tap(feedTab('Siguiendo'));
    await pump(tester);
    await tester.tap(feedTab('Siguiendo'));
    await pump(tester);
    expect(calls[FeedTab.following], 2);
    await close(tester);
  });

  testWidgets('Siguiendo sin sesión abre el login', (tester) async {
    await openFeed(
      tester,
      signedIn: false,
      loadFollowing: () => fail('Consulta privada sin sesión'),
    );
    await tester.tap(feedTab('Siguiendo'));
    await pump(tester);
    expect(
      find.text('Inicia sesión para ver los lives y videos de las tiendas que sigues'),
      findsOneWidget,
    );
    await tester.tap(find.text('Iniciar sesión'));
    await pump(tester);
    expect(find.text('Pantalla de login'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Para ti cambia entre una sala y una página de video', (
    tester,
  ) async {
    final video = FeedItem.fromJson({
      'type': 'VIDEO',
      'video': {
        'id': 'demo',
        'status': 'READY',
        'caption': 'Video del feed',
        'isOwner': true,
        'seller': {'id': 'tienda-1', 'storeName': 'Tienda 1'},
      },
    });
    await openFeed(
      tester,
      fetchFeed: (tab, cursor) async {
        expect(tab, FeedTab.foryou);
        expect(cursor, isNull);
        return FeedPage(items: [FeedLive(live), video, FeedLive(second)]);
      },
    );
    final pages = tester.widget<PageView>(find.byType(PageView)).controller!;
    expect(roomId(tester), live.id);
    pages.jumpToPage(1);
    await pump(tester);
    expect(find.byType(LiveBuyerRoom), findsNothing);
    expect(find.byType(VideoPlaybackPage), findsOneWidget);
    expect(find.text('Video del feed'), findsOneWidget);
    pages.jumpToPage(2);
    await pump(tester);
    expect(find.byType(VideoPlaybackPage), findsNothing);
    expect(roomId(tester), second.id);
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

  testWidgets('actualizar no cambia de sala y la baja conserva la página', (
    tester,
  ) async {
    final list = <LiveDto>[live, second];
    await openFeed(tester, forYou: list);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LiveFeedScreen)),
      listen: false,
    );
    final another = LiveDto.fromJson({...live.toJson(), 'id': 'tercero'});
    list
      ..clear()
      ..addAll([another, second, live]);
    container.invalidate(livesFeedProvider);
    await pump(tester);
    expect(roomId(tester), live.id);
    list.removeLast();
    container.invalidate(livesFeedProvider);
    await pump(tester);
    expect(find.text('Este live terminó'), findsOneWidget);
    expect(find.byType(LiveBuyerRoom), findsNothing);
    await close(tester);
  });

  testWidgets('El live del enlace va primero en Lives', (tester) async {
    await openFeed(tester, path: '/lives/${second.id}');
    expect(roomId(tester), second.id);
    expect(
      tester
          .widget<Semantics>(
            find.ancestor(
              of: feedTab('Lives'),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Semantics && widget.properties.selected == true,
              ),
            ),
          )
          .properties
          .selected,
      isTrue,
    );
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
    expect(find.text('En vivo ahora'), findsOneWidget);
    await close(tester);
  });

  testWidgets('El perfil sin live muestra el próximo programado', (
    tester,
  ) async {
    sizeStoreProfile(tester);
    tester.view.physicalSize = const Size(440, 1200);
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
    expect(find.text('Próximos lives'), findsNothing);
    await tester.tap(find.textContaining('Próximo live:'));
    await pump(tester);
    expect(find.text('Próximos lives'), findsOneWidget);
    expect(find.text('Recordarme'), findsOneWidget);
    expect(find.text('Horarios'), findsOneWidget);
    expect(find.text('EN VIVO'), findsNothing);
    await close(tester);
  });
}
