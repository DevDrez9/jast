import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/network/api/admin_orders_api.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/features/catalog/presentation/screens/product_detail_screen.dart';
import 'package:jota_store/features/lives/application/feed_providers.dart';
import 'package:jota_store/features/lives/data/feed_models.dart';
import 'package:jota_store/features/lives/presentation/screens/live_feed_screen.dart';
import 'package:jota_store/features/videos/application/videos_providers.dart';
import 'package:jota_store/features/videos/data/video_models.dart';
import 'package:jota_store/features/videos/data/videos_repository.dart';
import 'package:jota_store/features/videos/presentation/video_player_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

class _Session extends AuthNotifier {
  _Session(super.ref, this.admin);
  final bool admin;

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: [admin ? 'ADMIN' : 'BUYER']);
  }
}

StoreVideo _video(String id) => StoreVideo.fromJson({
  'id': id,
  'status': 'READY',
  'caption': 'Video $id',
  'videoUrl': 'https://videos.example/$id.mp4',
  'seller': {'id': 'seller_4', 'storeName': 'Tienda Illimani', 'userId': 'autor'},
});

class _Videos extends MockVideosRepository {
  final deleted = <String>[];

  @override
  Future<void> adminDelete(String id) async {
    deleted.add(id);
  }

  @override
  Future<StoreVideo> detail(String id) async => _video(id);
}

class _PlaybackPlatform extends VideoPlayerPlatform {
  int _nextId = 0;
  final sourceIds = <String, int>{};
  final playing = <int>{};
  final disposed = <int>{};

  @override
  Future<int?> create(DataSource dataSource) async {
    final id = _nextId++;
    sourceIds[Uri.parse(dataSource.uri!).pathSegments.last] = id;
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => Stream.value(
    VideoEvent(
      eventType: VideoEventType.initialized,
      duration: const Duration(seconds: 20),
      size: const Size(360, 640),
    ),
  );

  @override
  Widget buildView(int playerId) => const SizedBox.expand();
  @override
  Future<void> init() async {}
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<void> seekTo(int playerId, Duration position) async {}
  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;
  @override
  Future<void> play(int playerId) async { playing.add(playerId); }
  @override
  Future<void> pause(int playerId) async { playing.remove(playerId); }
  @override
  Future<void> dispose(int playerId) async {
    disposed.add(playerId);
    playing.remove(playerId);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  void tall(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(650, 1400);
    addTearDown(tester.view.reset);
  }

  _PlaybackPlatform fakePlayback() {
    final original = VideoPlayerPlatform.instance;
    final fake = _PlaybackPlatform();
    VideoPlayerPlatform.instance = fake;
    addTearDown(() => VideoPlayerPlatform.instance = original);
    return fake;
  }

  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  test('el DELETE de admin incluye el motivo en el cuerpo', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://jast.test'));
    addTearDown(() => dio.close());
    late RequestOptions request;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      request = options;
      handler.resolve(Response<void>(requestOptions: options, statusCode: 200));
    }));
    await AdminOrdersApi(ApiClient(dio)).deleteProduct('p6', 'Fotos sin permiso');
    expect(request.method, 'DELETE');
    expect(request.path, '/admin/products/p6');
    expect(request.data, {'reason': 'Fotos sin permiso'});
  });

  for (final admin in [false, true]) {
    testWidgets('moderación de producto y borrado según el rol admin=$admin', (tester) async {
      tall(tester);
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('Inicio'))),
        GoRoute(path: '/producto', builder: (_, _) => const ProductDetailScreen(productId: 'p6')),
      ]);
      addTearDown(router.dispose);
      final container = ProviderContainer(overrides: [
        authProvider.overrideWith((ref) => _Session(ref, admin)),
      ]);
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ));
      unawaited(router.push<void>('/producto'));
      await tester.pumpAndSettle();
      final action = find.text('Eliminar publicación');
      expect(action, admin ? findsOneWidget : findsNothing);
      expect(find.text('Bajar publicación'), admin ? findsOneWidget : findsNothing);
      if (!admin) return;
      final original = container.read(productByIdProvider('p6'))!;
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.textContaining('se eliminará definitivamente'), findsOneWidget);
      final confirm = find.widgetWithText(FilledButton, 'Eliminar');
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '  Fotos sin permiso  ');
      await tester.pump();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.text('Inicio'), findsOneWidget);
      container.read(productsProvider.notifier).upsertAll([original]);
      expect(container.read(productByIdProvider('p6')), isNull);
      expect(container.read(catalogProvider).any((p) => p.id == 'p6'), isFalse);
      expect(container.read(storeProductsProvider('seller_4')).any((p) => p.id == 'p6'), isFalse);
    });

    testWidgets('el menú de un video abierto respeta el rol admin=$admin', (tester) async {
      tall(tester);
      fakePlayback();
      final repository = _Videos();
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('Inicio'))),
        GoRoute(path: '/video', builder: (_, _) => const VideoPlayerScreen(id: 'uno')),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _Session(ref, admin)),
          publicVideosRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ));
      unawaited(router.push<void>('/video'));
      await frames(tester);
      await tester.tap(find.byTooltip('Más opciones'));
      await frames(tester);
      final action = find.text('Eliminar video');
      expect(action, admin ? findsOneWidget : findsNothing);
      if (admin) {
        await tester.tap(action);
        await frames(tester);
        await tester.tap(find.text('Eliminar'));
        await frames(tester);
        expect(repository.deleted, ['uno']);
        expect(find.text('Inicio'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  for (final tab in ['Para ti', 'Siguiendo']) {
    testWidgets('el borrado en $tab detiene el reproductor y muestra el siguiente', (tester) async {
      tall(tester);
      final playback = fakePlayback();
      final repository = _Videos();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _Session(ref, true)),
          publicVideosRepositoryProvider.overrideWithValue(repository),
          feedPageSourceProvider.overrideWithValue((tab, _) async => FeedPage(
            items: tab == FeedTab.lives ? const [] : [FeedVideo(_video('uno')), FeedVideo(_video('dos'))],
          )),
        ],
        child: const MaterialApp(home: LiveFeedScreen()),
      ));
      await frames(tester);
      if (tab == 'Siguiendo') {
        await tester.tap(find.text(tab).first);
        await frames(tester);
      }
      expect(find.text('Video uno'), findsOneWidget);
      final first = playback.sourceIds['uno.mp4'];
      expect(playback.playing, contains(first));
      await tester.tap(find.byTooltip('Más opciones'));
      await frames(tester);
      await tester.tap(find.text('Eliminar video'));
      await frames(tester);
      await tester.tap(find.text('Eliminar'));
      await frames(tester);
      // Liberar el reproductor espera futuros reales, ajenos al reloj de prueba.
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await frames(tester);
      }
      expect(repository.deleted, ['uno']);
      expect(find.text('Video uno'), findsNothing);
      expect(find.text('Video dos'), findsOneWidget);
      expect(playback.playing, isNot(contains(first)));
      expect(playback.disposed, contains(first));
      expect(playback.playing, contains(playback.sourceIds['dos.mp4']));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
}
