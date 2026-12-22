import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/api/lives_api.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/features/catalog/presentation/models/catalog_models.dart';
import 'package:jota_store/features/lives/application/live_publisher_controller.dart';
import 'package:jota_store/features/lives/application/live_room_controller.dart';
import 'package:jota_store/features/lives/application/seller_live_mock.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/domain/live_room_state.dart';
import 'package:jota_store/features/lives/presentation/seller/live_catalog_screen.dart';
import 'package:jota_store/features/lives/presentation/seller/live_form_screen.dart';
import 'package:jota_store/features/lives/presentation/seller/live_host_hud.dart';
import 'package:jota_store/features/lives/presentation/seller/live_host_screen.dart';
import 'package:jota_store/features/lives/presentation/seller/live_prepare_screen.dart';
import 'package:jota_store/features/lives/presentation/seller/my_lives_screen.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_keep_awake.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_like_icon.dart';

void main() {
  for (final size in [const Size(360, 780), const Size(430, 932)]) {
    testWidgets('El host guarda el catálogo completo durante el live a $size', (
      tester,
    ) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const id = 'host-catalog';
      Product product(
        String id, {
        ProductStatus status = ProductStatus.active,
      }) => Product(
        id: id,
        title: 'Producto $id',
        price: 100,
        imageUrls: const [],
        sellerId: 'seller',
        subcategoryId: '',
        department: '',
        city: '',
        stockAvailable: 3,
        status: status,
      );
      Map<String, dynamic> liveProduct(String id, {bool pinned = false}) => {
        'productId': id,
        'title': 'Producto $id',
        'price': 100,
        'livePrice': pinned ? 80 : null,
        'currentPrice': pinned ? 80 : 100,
        'stockAvailable': 3,
        'pinned': pinned,
        'sortOrder': pinned ? 0 : 1,
      };

      final pinned = liveProduct('fijado', pinned: true);
      final seed = MockSeeds.lives.firstWhere(MockSeeds.ownsLive);
      final live = LiveDetailDto.fromJson({
        ...seed.toJson(),
        'id': id,
        'status': 'LIVE',
        'endedAt': null,
        'isOwner': true,
        'productsCount': 2,
        'products': [pinned, liveProduct('quitar')],
      });
      final requests = <RequestOptions>[];
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              requests.add(options);
              handler.resolve(
                Response(
                  requestOptions: options,
                  data: {
                    ...live.toJson(),
                    'products': [pinned, liveProduct('agregar')],
                  },
                ),
              );
            },
          ),
        );
      addTearDown(dio.close);
      final publisher = _TestPublisher()..setPublished(true);
      final provider = liveRoomProvider(id);
      final wakeChanges = <bool>[];
      final container = ProviderContainer(
        overrides: [
          liveWakelockToggleProvider.overrideWithValue(
            (enabled) async => wakeChanges.add(enabled),
          ),
          provider.overrideWith(
            (ref) =>
                _TestHostRoom(ref, id, live: live)
                  ..setConnection(LiveConnection.connected),
          ),
          livePublisherProvider(id).overrideWith((ref) {
            ref.onDispose(publisher.dispose);
            return publisher;
          }),
          liveCatalogApiProvider.overrideWithValue(LivesApi(ApiClient(dio))),
          loadLiveSellerProducts.overrideWith((ref) async {}),
          myProductsProvider.overrideWithValue([
            product('fijado'),
            product('quitar'),
            product('agregar'),
            product('inactivo', status: ProductStatus.paused),
          ]),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: LiveHostScreen(id: id)),
        ),
      );
      expect(wakeChanges, [true]);
      expect(find.text('Producto fijado'), findsOneWidget);
      await tester.tap(find.byTooltip('Productos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('live-side-panel')), findsOneWidget);
      expect(find.text('Gestionar live'), findsOneWidget);
      final add = find.text('Agregar productos');
      expect(add.hitTestable(), findsOneWidget);
      await tester.tap(add);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      Finder row(String id) =>
          find.widgetWithText(SwitchListTile, 'Producto $id');
      final pinnedTile = tester.widget<SwitchListTile>(row('fijado'));
      expect(pinnedTile.value, isTrue);
      expect(pinnedTile.onChanged, isNull);
      expect(find.text('Producto inactivo'), findsNothing);
      expect(tester.widget<SwitchListTile>(row('quitar')).value, isTrue);
      await tester.tap(row('quitar'));
      await tester.pump();
      await tester.ensureVisible(row('agregar'));
      await tester.tap(row('agregar'));
      await tester.pump();
      await tester.tap(find.text('Guardar catálogo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      final request = requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/lives/$id/products');
      final items = (request.data as Map)['items'] as List;
      expect(items.map((item) => item['productId']), ['fijado', 'agregar']);
      expect(items.first['livePrice'], 80);
      expect(container.read(provider).catalog.map((item) => item.productId), [
        'fijado',
        'agregar',
      ]);
      expect(find.text('Catálogo del live actualizado.'), findsOneWidget);
      expect(find.byType(LiveHostScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(wakeChanges.last, isFalse);
    });
  }
  testWidgets(
    'El HUD distingue el arranque de una caída tras cinco segundos estables',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const id = 'host-connection';
      final publisher = _TestPublisher();
      late _TestHostRoom room;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            liveRoomProvider(
              id,
            ).overrideWith((ref) => room = _TestHostRoom(ref, id)),
            livePublisherProvider(id).overrideWith((ref) {
              ref.onDispose(publisher.dispose);
              return publisher;
            }),
          ],
          child: const MaterialApp(home: LiveHostScreen(id: id)),
        ),
      );

      void expectConnecting() {
        expect(find.text('Conectando…'), findsOneWidget);
        expect(find.text('Reconectando…'), findsNothing);
      }

      expectConnecting();
      room.setConnection(LiveConnection.connected);
      await tester.pump();
      expectConnecting();
      room.setConnection(LiveConnection.reconnecting);
      await tester.pump();
      expectConnecting();

      publisher.setPublished(true);
      await tester.pump();
      expectConnecting();
      room.setConnection(LiveConnection.connected);
      await tester.pump();
      expect(find.text('Conectando…'), findsNothing);
      expect(find.text('Reconectando…'), findsNothing);

      await tester.pump(const Duration(seconds: 4));
      publisher.setPublished(false);
      await tester.pump();
      expectConnecting();

      publisher.setPublished(true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      room.setConnection(LiveConnection.reconnecting);
      await tester.pump();
      expectConnecting();

      room.setConnection(LiveConnection.connected);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      publisher.setPublished(false);
      await tester.pump();
      expect(find.text('Reconectando…'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('El HUD actualiza espectadores y cantutas a 360 px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const id = 'host-likes';
    final live = LiveDetailDto.fromJson({
      ...MockSeeds.lives.firstWhere(MockSeeds.ownsLive).toJson(),
      'id': id,
      'status': 'LIVE',
      'endedAt': null,
    });
    late _TestHostRoom room;
    final publisher = _TestPublisher()..setPublished(true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          liveRoomProvider(id).overrideWith((ref) {
            room = _TestHostRoom(ref, id, live: live)
              ..setConnection(LiveConnection.connected)
              ..setCounts(42, 1233);
            return room;
          }),
          livePublisherProvider(id).overrideWith((ref) {
            ref.onDispose(publisher.dispose);
            return publisher;
          }),
        ],
        child: const MaterialApp(home: LiveHostScreen(id: id)),
      ),
    );

    final likes = find.byType(LiveHostLikes);
    expect(find.text('● EN VIVO'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(tester.getCenter(find.text('42')).dx,
        greaterThan(tester.getCenter(find.text('● EN VIVO')).dx));
    expect(tester.getCenter(likes).dx, greaterThan(tester.getCenter(find.text('42')).dx));
    final flower = find.descendant(
      of: likes,
      matching: find.byType(LiveLikeFlower),
    );
    expect(tester.widget<LiveLikeFlower>(flower).size, 18);
    final initial = find.descendant(of: likes, matching: find.text('1.233'));
    expect(initial, findsOneWidget);

    room.setCounts(43, 1234);
    await tester.pump();
    expect(find.text('42'), findsNothing);
    expect(find.text('43'), findsOneWidget);
    expect(initial, findsNothing);
    final count = find.descendant(of: likes, matching: find.text('1.234'));
    expect(tester.widget<Text>(count).semanticsLabel, '1234 me gusta');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final size in [
    const Size(360, 640),
    const Size(360, 780),
    const Size(430, 932),
  ]) {
    testWidgets('El host en demo cabe a ${size.width} × ${size.height}', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer();
      final seed = MockSeeds.lives.firstWhere(MockSeeds.ownsLive);
      final live = LiveDetailDto.fromJson({
        ...seed.toJson(),
        'status': 'SCHEDULED',
        'endedAt': null,
      });
      container.read(sellerLiveMockProvider).save(live);
      final provider = liveRoomProvider(live.id);
      final subscription = container.listen(provider, (_, _) {});
      var closed = false;
      void closeRoom() {
        if (closed) return;
        closed = true;
        subscription.close();
        container.dispose();
      }

      addTearDown(closeRoom);
      final controller = container.read(provider.notifier);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(home: LiveHostScreen(id: live.id)),
        ),
      );
      expect(await controller.startPublishing(), isNull);
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byTooltip('Productos'), findsOneWidget);
      expect(find.byTooltip('Compartir tienda'), findsOneWidget);
      expect(find.byTooltip('Calidad de transmisión'), findsOneWidget);
      Future<void> swipe(String key, double dx) async {
        await tester.drag(find.byKey(ValueKey(key)), Offset(dx, 0));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      final comment = find.byType(EditableText);
      await swipe('host-chat', -160);
      expect(comment, findsNothing);
      await swipe('live-reopen-comments', 160);
      expect(comment, findsOneWidget);
      await swipe('live-reopen-panel', -160);
      expect(find.text('Gestionar live'), findsOneWidget);
      await swipe('live-side-panel', 160);
      expect(find.text('Gestionar live'), findsNothing);
      await tester.tap(comment);
      await tester.pump();
      expect(
        tester.widget<EditableText>(comment).focusNode.hasPrimaryFocus,
        isTrue,
      );
      expect(tester.testTextInput.isVisible, isTrue);

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      expect(
        tester.widget<EditableText>(comment).focusNode.hasPrimaryFocus,
        isTrue,
      );
      expect(
        tester.getBottomLeft(comment).dy,
        lessThanOrEqualTo(size.height - 300),
      );
      await tester.enterText(comment, 'Hola desde la tienda');
      await tester.tap(find.byTooltip('Enviar comentario'));
      await tester.pump();
      expect(
        container.read(provider).comments.map((item) => item.text),
        contains('Hola desde la tienda'),
      );
      tester.view.resetViewInsets();
      await tester.pump();
      expect(find.text('Finalizar live').hitTestable(), findsOneWidget);
      expect(find.byTooltip('Micrófono'), findsOneWidget);
      await tester.tap(find.byTooltip('Micrófono'));
      await tester.pump();
      expect(find.byTooltip('Mic. apagado'), findsOneWidget);
      await tester.tap(find.byTooltip('Productos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Gestionar live'), findsOneWidget);
      if (AppFeatures.liveGiftsEnabled) {
        await tester.tap(find.text('Regalos'));
        await tester.pump();
        expect(find.text('Últimos regalos'), findsOneWidget);
      } else {
        expect(find.text('Regalos'), findsNothing);
        expect(find.text('Productos'), findsOneWidget);
      }
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      closeRoom();
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('Mis lives muestra En vivo, Próximos y Terminados', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: MyLivesScreen())),
    );
    await tester.pump();
    expect(find.widgetWithText(Tab, 'En vivo'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Próximos'), findsOneWidget);
    expect(find.text('Programar live'), findsNothing);
    expect(find.widgetWithText(Tab, 'Terminados'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Iniciar live en demo guarda el catálogo y abre preparación', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    String? preparedId;
    final router = GoRouter(
      initialLocation: '/store/lives/new',
      routes: [
        GoRoute(
          path: '/store/lives/new',
          builder: (_, _) => const LiveFormScreen(),
        ),
        GoRoute(
          path: '/store/lives/:id/prepare',
          builder: (_, state) {
            preparedId = state.pathParameters['id'];
            return LivePrepareScreen(id: preparedId!);
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Iniciar live'), findsOneWidget);
    expect(find.text('Live de TechZone Bolivia'), findsOneWidget);
    expect(find.text('Portada (opcional)'), findsOneWidget);
    expect(find.text('Elegir fecha y hora'), findsNothing);

    final firstProduct = find.byType(CheckboxListTile).first;
    await tester.ensureVisible(firstProduct);
    await tester.tap(firstProduct);
    await tester.pumpAndSettle();
    expect(find.text('Precio final en el live (opcional)'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.text('Preparar transmisión'), findsOneWidget);
    final live = container.read(sellerLiveMockProvider).detail(preparedId!);
    expect(live.scheduledAt, isNull);
    expect(live.products.single.livePrice, isNull);
    expect(tester.takeException(), isNull);
  });
}

class _TestHostRoom extends LiveRoomController {
  _TestHostRoom(Ref ref, String id, {LiveDetailDto? live})
    : super(ref, id, Completer<LiveDetailDto>().future, (_) {}) {
    state = initialLiveRoomState.copyWith(
      isOwner: true,
      connection: LiveConnection.reconnecting,
      detail: live,
      catalog: live?.products,
    );
  }

  void setConnection(LiveConnection connection) {
    state = state.copyWith(connection: connection);
  }

  void setCounts(int viewers, int likes) {
    state = state.copyWith(viewerCount: viewers, likesCount: likes);
  }
}

class _TestPublisher extends LivePublisherController {
  bool _published = false;

  @override
  bool get isPublishingVideo => _published;

  void setPublished(bool published) {
    _published = published;
    notifyListeners();
  }
}
