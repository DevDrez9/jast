import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/features/lives/application/feed_pagination.dart';
import 'package:jota_store/features/lives/data/feed_models.dart';
import 'package:jota_store/features/videos/data/videos_api.dart';

FeedLive live(String id) =>
    FeedItem.fromJson({
          'type': 'LIVE',
          'live': {
            'id': id,
            'title': 'En vivo',
            'status': 'LIVE',
            'viewerCount': 19,
            'store': {'id': 'tienda-1', 'storeName': 'Tienda demo'},
          },
        })
        as FeedLive;

void main() {
  test('parsea las variantes del feed y sus modelos de origen', () {
    final page = FeedPage.fromJson({
      'items': [
        {
          'type': 'VIDEO',
          'video': {
            'id': '1',
            'status': 'READY',
            'videoUrl': 'https://example.com/video.mp4',
            'liked': true,
            'seller': {'id': 'tienda-1'},
          },
        },
        {'type': 'LIVE', 'live': live('1').live.toJson()},
      ],
      'nextCursor': 'siguiente',
    });
    final video = (page.items.first as FeedVideo).video;
    final room = (page.items.last as FeedLive).live;
    expect(page.items.map((item) => item.key), ['VIDEO:1', 'LIVE:1']);
    expect(video.liked, isTrue);
    expect(video.videoUrl, 'https://example.com/video.mp4');
    expect(room.store.storeName, 'Tienda demo');
    expect(room.viewerCount, 19);
    expect(page.nextCursor, 'siguiente');
    expect(() => FeedItem.fromJson({'type': 'OTHER'}), throwsFormatException);
  });

  test('el detalle solicita todos los tipos de autor', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com'));
    addTearDown(dio.close);
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        expect(options.method, 'GET');
        expect(options.path, '/videos/clip');
        expect(options.uri.queryParameters, {'authors': 'all'});
        handler.resolve(Response(
          requestOptions: options,
          data: {
            'id': 'clip',
            'status': 'READY',
            'authorType': 'ADMIN',
            'author': {'name': 'Jast'},
          },
        ));
      },
    ));
    final video = await VideosApi(ApiClient(dio)).detail('clip');
    expect(video.author.name, 'Jast');
    expect(video.seller, isNull);
  });

  test('envía autores, pestaña, límite y cursor opaco a GET /feed', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.com'));
    addTearDown(dio.close);
    final requests = <RequestOptions>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(
            Response(
              requestOptions: options,
              data: {'items': [], 'nextCursor': null},
            ),
          );
        },
      ),
    );
    final api = VideosApi(ApiClient(dio));
    await api.feed(FeedTab.foryou);
    await api.feed(FeedTab.following, cursor: 'a+b/= &?');
    await api.feed(FeedTab.lives);
    expect(requests.map((request) => request.method), everyElement('GET'));
    expect(requests.map((request) => request.path), everyElement('/feed'));
    expect(requests.map((request) => request.uri.queryParameters), [
      {'tab': 'foryou', 'limit': '15', 'authors': 'all'},
      {'tab': 'following', 'limit': '15', 'authors': 'all', 'cursor': 'a+b/= &?'},
      {'tab': 'lives', 'limit': '15', 'authors': 'all'},
    ]);
  });

  test('al final de la lista añade los lives nuevos sin mover los vistos', () async {
    var items = [live('a')];
    var fails = false;
    final pagination = FeedPagination(FeedTab.lives, (_, _) async {
      if (fails) throw NetworkException('Sin conexión');
      return FeedPage(items: items);
    });
    addTearDown(pagination.dispose);
    await pagination.loadNext();
    items = [live('b'), live('a')];
    await pagination.pollLatest();
    expect(pagination.items.map((item) => item.key), ['LIVE:a', 'LIVE:b']);
    fails = true;
    await pagination.pollLatest();
    expect(pagination.error, isNull);
    expect(pagination.items, hasLength(2));
  });

  test(
    'cada pestaña usa su cursor, incluso tras páginas cortas o vacías',
    () async {
      final calls = <(FeedTab, String?)>[];
      Future<FeedPage> fetch(FeedTab tab, String? cursor) async {
        calls.add((tab, cursor));
        return switch (cursor) {
          null => FeedPage(
            items: [live(tab.name)],
            nextCursor: '${tab.name}-1',
          ),
          final value when value.endsWith('-1') => FeedPage(
            items: [],
            nextCursor: '${tab.name}-2',
          ),
          _ => FeedPage(items: [live(tab.name), live('${tab.name}-último')]),
        };
      }

      final tabs = [
        for (final tab in FeedTab.values) FeedPagination(tab, fetch),
      ];
      for (final pagination in tabs) {
        addTearDown(pagination.dispose);
        await pagination.loadNext();
      }
      for (final pagination in tabs.reversed) {
        await Future.wait([pagination.loadNext(), pagination.loadNext()]);
        await pagination.loadNext();
        expect(pagination.items.map((item) => item.key), [
          'LIVE:${pagination.tab.name}',
          'LIVE:${pagination.tab.name}-último',
        ]);
        expect(pagination.hasMore, isFalse);
      }
      expect(calls, [
        for (final tab in FeedTab.values) (tab, null),
        for (final tab in FeedTab.values.reversed) ...[
          (tab, '${tab.name}-1'),
          (tab, '${tab.name}-2'),
        ],
      ]);
    },
  );

  test(
    'un 400 reemplaza la lista con la primera página de la misma pestaña',
    () async {
      final cursors = <String?>[];
      final pagination = FeedPagination(FeedTab.following, (tab, cursor) async {
        expect(tab, FeedTab.following);
        cursors.add(cursor);
        if (cursors.length == 1) {
          return FeedPage(items: [live('anterior')], nextCursor: 'vencido');
        }
        if (cursor == 'vencido') throw ValidationException('Cursor vencido');
        return FeedPage(items: [live('nuevo')]);
      });
      addTearDown(pagination.dispose);
      await pagination.loadNext();
      await pagination.loadNext();
      expect(cursors, [null, 'vencido', null]);
      expect(pagination.items.single.key, 'LIVE:nuevo');
      expect(pagination.generation, 1);
      expect(pagination.hasMore, isFalse);
      expect(pagination.error, isNull);
    },
  );

  test(
    'un 400 inicial se puede reintentar y un 404 activa el respaldo',
    () async {
      var calls = 0;
      final pagination = FeedPagination(FeedTab.lives, (_, cursor) async {
        expect(cursor, isNull);
        if (++calls == 1) throw ValidationException('Solicitud inválida');
        throw ServerException('No existe', statusCode: 404);
      });
      addTearDown(pagination.dispose);
      await pagination.loadNext();
      expect(calls, 1);
      expect(pagination.error, isA<ValidationException>());
      await pagination.loadNext();
      await pagination.loadNext();
      expect(calls, 2);
      expect(pagination.legacy, isTrue);
      expect(pagination.error, isNull);
    },
  );
}
