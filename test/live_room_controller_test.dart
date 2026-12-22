import 'dart:async';

import 'package:dio/dio.dart' show Options;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart'
    show sessionScopeProvider;
import 'package:jota_store/core/config/app_env.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/api/live_media_api.dart';
import 'package:jota_store/core/network/api/lives_api.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/core/storage/storage_provider.dart';
import 'package:jota_store/features/lives/application/feed_providers.dart';
import 'package:jota_store/features/lives/application/live_discovery.dart';
import 'package:jota_store/features/lives/application/live_room_controller.dart';
import 'package:jota_store/features/lives/application/lives_providers.dart';
import 'package:jota_store/features/lives/data/feed_models.dart';
import 'package:jota_store/features/lives/domain/live_room_client.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/domain/live_room_state.dart';
import 'package:jota_store/features/lives/presentation/screens/live_feed_screen.dart';
import 'package:jota_store/features/lives/application/viewer_rooms.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_chat.dart';
import 'package:livekit_client/livekit_client.dart' show VideoTrack;
import 'package:jota_store/features/lives/presentation/widgets/live_video_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Api extends Fake implements LivesApi {
  _Api(this.log);
  bool expired = false;
  final List<String> log;
  late Future<LiveDetailDto> pendingDetail;

  @override
  Future<LiveDetailDto> detail(String id, {Options? options}) {
    log.add('detail $id');
    return pendingDetail;
  }

  @override
  Future<LiveStartDto> start(String id, {Options? options}) async {
    log.add('start $id');
    // Detenemos la prueba antes de conectar el socket de publicación.
    throw StateError('Inicio simulado');
  }

  @override
  Future<LiveJoinDto> join(String id, {Options? options}) async {
    log.add('join $id');
    return LiveJoinDto(
      liveId: id,
      roomId: id,
      tokenExpiresAt: expired ? DateTime.utc(2000) : DateTime.utc(2100),
      token: id,
      wsUrl: 'wss://example.invalid',
      canInteract: true,
    );
  }
}

class _Media extends Fake implements LiveMediaApi {
  _Media(this.log);
  final List<String> log;
  bool immediate = false;
  late final pending = Completer<MediaTokenDto>();

  @override
  Future<MediaTokenDto> token({required String wsUrl, required String token}) {
    log.add('video $token');
    if (immediate) {
      return Future.value(
        MediaTokenDto(url: 'wss://video.invalid', token: token),
      );
    }
    return pending.future;
  }
}

class _Socket extends Fake implements LiveRoomClient {
  _Socket(this.id, this.log);
  final String id;
  final List<String> log;
  final stream = StreamController<LiveRoomEvent>();

  @override
  Stream<LiveRoomEvent> get events => stream.stream;

  @override
  void share() => log.add('share $id');

  @override
  Future<LiveCommentResult> sendComment(String text, {String? replyTo}) async {
    log.add('comment $text $replyTo');
    return (ok: true, id: 'new', error: null);
  }

  @override
  Future<LiveCommentResult> report(String commentId, String reason) async {
    log.add('report $commentId $reason');
    return (ok: true, id: commentId, error: null);
  }

  @override
  void connect() {
    log.add('socket $id');
    stream.add(const LiveConnectionChanged(LiveConnection.connected));
    stream.add(
      LiveRoomEvent.decode('live.state', {
        'liveId': id,
        'topLikersVisible': true,
        'topLikers': [
          {'userId': 'u', 'name': 'Ana', 'count': 1},
        ],
        'lastComments': [
          for (var i = 0; i < 200; i++) {'id': '$i', 'text': 'hola'},
        ],
      })!,
    );
  }

  @override
  void dispose() {
    log.add('dispose $id');
    unawaited(stream.close());
  }
}

class _Transport implements ViewerTransport {
  _Transport(this.log);
  final List<String> log;
  late String id;

  @override
  Future<void> connect(
    MediaTokenDto media,
    ValueChanged<VideoTrack?> onTrack,
  ) async {
    id = media.token;
    log.add('room $id');
  }

  @override
  void subscribe() => log.add('subscribe $id');

  @override
  Future<void> close() async {
    log.add('close $id');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    log.add('closed $id');
  }
}

class _FailOnce extends _Transport {
  _FailOnce(super.log);
  @override
  Future<void> connect(
    MediaTokenDto media,
    ValueChanged<VideoTrack?> onTrack,
  ) async {
    await super.connect(media, onTrack);
    throw StateError('Fallo de conexión');
  }
}

class _Hung extends Fake implements ViewerTransport {
  @override
  Future<void> connect(
    MediaTokenDto media,
    ValueChanged<VideoTrack?> onTrack,
  ) => Completer<void>().future;
  @override
  Future<void> close() => Completer<void>().future;
}

void main() {
  final rooms = [
    for (final id in ['a', 'b', 'c'])
      LiveDetailDto.fromJson({
        ...MockSeeds.lives.first.toJson(),
        'id': id,
        'status': 'LIVE',
        'products': [
          {'productId': 'p', 'title': 'Polera', 'currentPrice': 1},
        ],
      }),
  ];
  late List<String> log;
  late _Media media;
  late List<String> rtc;
  late _Api api;
  late ProviderContainer container;
  var failNext = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    log = [];
    rtc = [];
    media = _Media(log);
    container = ProviderContainer.test(
      overrides: [
        sessionScopeProvider.overrideWithValue('vendedor'),
        viewerRoomsProvider.overrideWithValue(
          ViewerRooms(() {
            if (!failNext) return _Transport(rtc);
            failNext = false;
            return _FailOnce(rtc);
          }),
        ),
        sharedPreferencesProvider.overrideWithValue(prefs),
        livesApiProvider.overrideWithValue(api = _Api(log)),
        liveMediaApiProvider.overrideWithValue(media),
        feedPageSourceProvider.overrideWithValue(
          (_, _) async => FeedPage(items: rooms.map(FeedLive.new).toList()),
        ),
        livesFeedProvider.overrideWith((ref) async => rooms),
        followingLivesProvider.overrideWith((ref) async => []),
        for (final room in rooms)
          liveRoomProvider(room.id).overrideWith((ref) {
            return LiveRoomController(
              ref,
              room.id,
              Future.value(room),
              (_) {},
              viewerClient: (_) => _Socket(room.id, log),
            );
          }),
      ],
    );
  });

  testWidgets('el espectador responde, reporta y comparte sin poder anclar', (
    tester,
  ) async {
    final provider = liveRoomProvider('a');
    final sub = container.listen(provider, (_, _) {});
    final room = container.read(provider.notifier);
    room.share();
    await tester.pump();
    media.pending.complete(
      const MediaTokenDto(url: 'wss://video.invalid', token: 'video'),
    );
    await tester.pump(const Duration(milliseconds: 100));
    room.videoStarted();
    await tester.pump();
    await room.comment('Sí', replyTo: '150');
    await room.report('150', 'Spam');
    room.share();
    expect(log, containsAll(['comment Sí 150', 'report 150 Spam', 'share a']));
    expect(log.where((line) => line == 'share a'), hasLength(1));
    expect((await room.pinComment('150')).ok, isFalse);
    expect((await room.pinComment(null)).ok, isFalse);
    sub.close();
    await tester.pump(const Duration(seconds: 5));
  });

  group('Inicio de una transmisión programada', () {
    final provider = liveRoomProvider('venta');

    LiveDetailDto scheduled(bool owner) => LiveDetailDto.fromJson({
      ...MockSeeds.lives.first.toJson(),
      'id': 'venta',
      'status': 'SCHEDULED',
      'isOwner': owner,
    });

    setUp(() async {
      final prefs = await SharedPreferences.getInstance();
      final demo = AppEnv.useMock;
      addTearDown(() => AppEnv.save(prefs, demo: demo));
      await AppEnv.save(prefs, demo: false);
      AppEnv.load(prefs);
    });

    test('conserva el detalle del dueño tras la cancelación inicial', () async {
      final pending = Completer<LiveDetailDto>();
      api.pendingDetail = pending.future;
      container.read(provider);
      final controller = container.read(provider.notifier);
      // Forzamos onCancel antes de recibir el detalle y volvemos a escuchar.
      container.listen(provider, (_, _) {}).close();
      final sub = container.listen(provider, (_, _) {});
      pending.complete(scheduled(true));
      await controller.ready;

      expect(sub.read().detail?.isOwner, isTrue);
      final error = await controller.startPublishing();
      expect(error, isNot('No puedes iniciar este live'));
      expect(log, ['detail venta', 'start venta']);
    });

    for (final owner in [true, false]) {
      test('recarga y verifica la propiedad (dueño: $owner)', () async {
        final pending = Completer<LiveDetailDto>();
        api.pendingDetail = pending.future;
        container.listen(provider, (_, _) {});
        final controller = container.read(provider.notifier);
        pending.completeError(StateError('Fallo inicial'));
        await controller.ready;
        api.pendingDetail = Future.value(scheduled(owner));

        final error = await controller.startPublishing();
        expect(container.read(provider).error, isNull);
        expect(log, ['detail venta', 'detail venta', if (owner) 'start venta']);
        if (!owner) expect(error, 'No puedes iniciar este live');
      });
    }
  });

  testWidgets(
    'join y video preceden al socket y al catálogo y ranking visibles',
    (tester) async {
      final provider = liveRoomProvider('a');
      final sub = container.listen(provider, (_, _) {});
      await tester.pump();
      expect(log, ['join a', 'video a']);
      media.pending.complete(
        const MediaTokenDto(url: 'wss://video.invalid', token: 'video'),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(sub.read().media?.token, 'video');
      container.read(provider.notifier).videoStarted();
      await tester.pump();
      expect(log.last, 'socket a');
      expect(sub.read().comments, hasLength(50));
      expect(sub.read().comments.first.id, '150');
      await tester.pump(const Duration(milliseconds: 899));
      expect(sub.read().buyerView.catalog, isEmpty);
      expect(sub.read().buyerView.topLikers, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      expect(sub.read().buyerView.catalog.single.productId, 'p');
      expect(sub.read().buyerView.topLikers.single.name, 'Ana');
      expect(log.where((line) => line.startsWith('socket')), hasLength(1));
      sub.close();
      await tester.pump(const Duration(seconds: 5));
    },
  );

  testWidgets(
    'al abandonar durante el arranque descarta el token y los timers',
    (tester) async {
      final provider = liveRoomProvider('a');
      final sub = container.listen(provider, (_, _) {});
      await tester.pump();
      sub.close();
      media.pending.complete(
        const MediaTokenDto(url: 'wss://video.invalid', token: 'late'),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(log, ['join a', 'video a']);
    },
  );

  testWidgets('sin frame conecta a los 2500 ms y al salir cierra el cliente', (
    tester,
  ) async {
    final sub = container.listen(liveRoomProvider('a'), (_, _) {});
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2499));
    expect(sub.read().chatReady, isFalse);
    expect(log, ['join a', 'video a']);
    await tester.pump(const Duration(milliseconds: 1));
    expect(log.last, 'socket a');
    expect(sub.read().chatReady, isTrue);
    expect(sub.read().videoReady, isFalse);
    sub.close();
    expect(log.last, 'dispose a');
    media.pending.complete(
      const MediaTokenDto(url: 'wss://video.invalid', token: 'late'),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(log, ['join a', 'video a', 'socket a', 'dispose a']);
  });

  testWidgets('renueva el acceso vencido antes de suscribir B', (tester) async {
    media.immediate = true;
    api.expired = true;
    final provider = liveRoomProvider('b');
    final sub = container.listen(provider, (_, _) {});
    final controller = container.read(provider.notifier)..preload();
    await tester.pump();
    expect(rtc, ['room b']);
    api.expired = false;
    controller.activate();
    await tester.pump();
    expect(log, ['join b', 'video b', 'join b', 'video b']);
    expect(rtc, ['room b', 'close b', 'room b', 'subscribe b']);
    sub.close();
    await tester.pump(const Duration(milliseconds: 100));
  });

  test('mantiene orden e identidad con inserción, reordenación y baja', () {
    final order = LiveFeedOrder();
    order.update([rooms[0], rooms[1]]);
    final next = order.update([rooms[2], rooms[1], rooms[0]]);
    expect(next.map((r) => r.id), ['a', 'b', 'c']);
    expect(order.update(null)[1].id, 'b');
    expect(order.ended, isEmpty);
    expect(order.update([rooms[2], rooms[0]])[1].id, 'b');
    expect(order.ended, {'b'});
  });

  testWidgets('libera las dos plazas aunque conectar y cerrar se cuelguen', (
    tester,
  ) async {
    var created = 0;
    final pool = ViewerRooms(
      () => ++created <= 2 ? _Hung() : _Transport(rtc),
      connectTimeout: const Duration(seconds: 1),
      closeTimeout: const Duration(seconds: 1),
    );
    const token = MediaTokenDto(url: 'wss://video.invalid', token: 'a');
    final sessions = [
      for (var i = 0; i < 3; i++) pool.open(token, visible: true),
    ];
    await tester.pump(const Duration(seconds: 3));
    expect(sessions.first.failed, isTrue);
    expect(rtc, contains('subscribe a'));
    for (final session in sessions) {
      session.close();
    }
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('un fallo de conexión visible vuelve a pedir vídeo', (
    tester,
  ) async {
    media.immediate = true;
    failNext = true;
    final sub = container.listen(liveRoomProvider('a'), (_, _) {});
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(log.where((line) => line == 'video a'), hasLength(2));
    expect(rtc, contains('subscribe a'));
    sub.close();
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('volver antes del autoDispose reabre vídeo y chat cada vez', (
    tester,
  ) async {
    media.immediate = true;
    final provider = liveRoomProvider('a');
    final controller = container.read(provider.notifier);
    for (var i = 0; i < 4; i++) {
      final sub = container.listen(provider, (_, _) {});
      await tester.pump(const Duration(milliseconds: 100));
      expect(container.read(provider.notifier), same(controller));
      controller.videoStarted();
      await tester.pump();
      expect(sub.read().chatReady, isTrue);
      sub.close();
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(rtc.where((e) => e == 'subscribe a'), hasLength(4));
    expect(log.where((e) => e == 'socket a'), hasLength(4));
  });

  for (final target in [1, 2]) {
    testWidgets('primer frame precarga solo B y salto a $target', (
      tester,
    ) async {
      media.immediate = true;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: LiveFeedScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(rtc, ['room a', 'subscribe a']);
      expect(find.byType(LiveComments), findsNothing);
      expect(find.byType(LiveChatInput), findsNothing);
      container.read(liveRoomProvider('a').notifier).videoStarted();
      await tester.pump();
      await tester.pump();
      expect(find.byType(LiveComments), findsOneWidget);
      final video = tester.widget<LiveVideoView>(find.byType(LiveVideoView));
      final chat = tester.widget<LiveComments>(find.byType(LiveComments));
      var builds = 0;
      final previous = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        previous?.call(element, builtOnce);
        if (element.widget is LiveVideoView || element.widget is LiveComments)
          builds++;
      };
      try {
        for (var i = 0; i < 10; i++) {
          container
              .read(liveRoomProvider('a').notifier)
              .handleRoomEvent(LiveLikes(1, 77 + i));
          await tester.pump();
        }
      } finally {
        debugOnRebuildDirtyWidget = previous;
      }
      expect(builds, 0);
      expect(
        tester.widget<LiveVideoView>(find.byType(LiveVideoView)),
        same(video),
      );
      expect(
        tester.widget<LiveComments>(find.byType(LiveComments)),
        same(chat),
      );
      expect(log, ['join a', 'video a', 'socket a', 'join b', 'video b']);
      expect(rtc, ['room a', 'subscribe a', 'room b']);
      await tester.pump(const Duration(seconds: 3));
      expect(log, isNot(contains('socket b')));
      final pages = tester.widget<PageView>(find.byType(PageView)).controller!;
      pages.jumpToPage(target);
      await tester.pump();
      await tester.pump();
      expect(rtc, contains('close a'));
      if (target == 1) {
        expect(rtc, contains('subscribe b'));
        expect(log.where((e) => e == 'join b'), hasLength(1));
        expect(log.where((e) => e == 'video b'), hasLength(1));
        container.read(liveRoomProvider('b').notifier).videoStarted();
        await tester.pump();
        expect(rtc, isNot(contains('room c')));
        await tester.pump(const Duration(milliseconds: 50));
        expect(rtc.last, 'room c');
      } else {
        expect(rtc, contains('close b'));
        expect(rtc, isNot(contains('subscribe b')));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        expect(rtc.last, 'subscribe c');
        pages.jumpToPage(1);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        container.read(liveRoomProvider('b').notifier).videoStarted();
        await tester.pump();
        await tester.pump();
        expect(rtc.last, 'room a');
        expect(log.where((e) => e == 'join c'), hasLength(1));
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      var live = 0;
      for (final event in rtc) {
        if (event.startsWith('room ')) live++;
        if (event.startsWith('closed ')) live--;
        expect(live, inInclusiveRange(0, 2));
      }
      expect(live, 0);
    });
  }

  testWidgets('al pasar rápidamente por tres lives solo se conecta el último', (
    tester,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LiveFeedScreen()),
      ),
    );
    await tester.pump();
    final pages = tester.widget<PageView>(find.byType(PageView)).controller!;
    for (final page in [1, 2]) {
      await tester.pump(const Duration(milliseconds: 100));
      pages.jumpToPage(page);
      await tester.pump();
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 399));
    expect(log, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2500));
    expect(log, ['join c', 'video c', 'socket c']);
    pages.jumpToPage(1);
    await tester.pump();
    await tester.pump();
    expect(log.last, 'dispose c');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
    'pasar a segundo plano libera la sala antes del siguiente frame',
    (tester) async {
      media.immediate = true;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: LiveFeedScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(rtc, contains('subscribe a'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      expect(rtc, contains('close a'));
      await tester.pumpWidget(const SizedBox.shrink());
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 100));
    },
  );
}
