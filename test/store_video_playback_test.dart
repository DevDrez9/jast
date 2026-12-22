import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/router/video_links.dart';
import 'package:jota_store/features/videos/application/store_video_pagination.dart';
import 'package:jota_store/features/videos/application/video_controller_window.dart';
import 'package:jota_store/features/videos/data/video_models.dart';

StoreVideo _video(String id, {String? businessId}) => StoreVideo.fromJson({
  'id': id,
  'status': 'READY',
  'seller': {'id': 'store'},
  if (businessId != null) 'business': {'id': businessId},
});

void main() {
  test(
    'solicita cada cursor una vez y conserva el orden sin duplicados',
    () async {
      final cursors = <String?>[];
      final firstPage = Completer<VideoPage<StoreVideo>>();
      final pagination = StoreVideoPagination((cursor) async {
        cursors.add(cursor);
        if (cursor == null) return firstPage.future;
        return VideoPage(items: [_video('a'), _video('b')]);
      });
      addTearDown(pagination.dispose);

      final loading = pagination.loadNext();
      await pagination.loadNext();
      expect(cursors, [null]);
      expect(pagination.loading, isTrue);
      firstPage.complete(VideoPage(items: [_video('a')], nextCursor: 'page-2'));
      await loading;
      expect(pagination.items.map((video) => video.id), ['a']);
      expect(pagination.hasMore, isTrue);

      await pagination.loadNext();
      await pagination.loadNext();
      expect(cursors, [null, 'page-2']);
      expect(pagination.items.map((video) => video.id), ['a', 'b']);
      expect(pagination.hasMore, isFalse);
    },
  );

  test('filtra el negocio y continúa tras páginas sin coincidencias', () async {
    final cursors = <String?>[];
    final pagination = StoreVideoPagination((cursor) async {
      cursors.add(cursor);
      return switch (cursor) {
        null => VideoPage(
          items: [
            _video('sin-negocio'),
            _video('otro', businessId: 'otro'),
          ],
          nextCursor: 'page-2',
        ),
        'page-2' => const VideoPage(items: [], nextCursor: 'page-3'),
        _ => VideoPage(items: [_video('buscado', businessId: 'seleccionado')]),
      };
    }, businessId: 'seleccionado');
    addTearDown(pagination.dispose);

    await pagination.loadNext();
    expect(cursors, [null, 'page-2', 'page-3']);
    expect(pagination.items.single.id, 'buscado');
    expect(pagination.hasMore, isFalse);
  });

  test(
    'reintenta el cursor que falló y corta los cursores repetidos',
    () async {
      final cursors = <String?>[];
      final pagination = StoreVideoPagination((cursor) async {
        cursors.add(cursor);
        if (cursor == null) {
          return VideoPage(items: [_video('a')], nextCursor: 'page-2');
        }
        if (cursors.length == 2) throw StateError('conexión interrumpida');
        return VideoPage(items: [_video('b')], nextCursor: 'page-2');
      });
      addTearDown(pagination.dispose);

      await pagination.loadNext();
      await pagination.loadNext();
      expect(pagination.error, isA<StateError>());
      expect(pagination.items.single.id, 'a');
      await pagination.loadNext();
      expect(cursors, [null, 'page-2', 'page-2']);
      expect(pagination.error, isNull);
      expect(pagination.items.map((video) => video.id), ['a', 'b']);
      expect(pagination.hasMore, isFalse);
    },
  );

  test(
    'precarga solo el siguiente y nunca mantiene más de tres controladores',
    () async {
      final alive = <int>{};
      final created = <int>[];
      final window = VideoControllerWindow<int>(
        length: 10,
        create: (index) {
          created.add(index);
          expect(alive.add(index), isTrue);
          expect(alive.length, lessThanOrEqualTo(3));
          return index;
        },
        dispose: (index) async {
          await Future<void>.value();
          expect(alive.remove(index), isTrue);
        },
      );
      addTearDown(window.close);

      await window.select(3);
      expect(created, [3, 4]);
      await window.select(4);
      expect(alive, {3, 4, 5});
      expect(window[4], 4);
      await Future.wait([window.select(5), window.select(2), window.select(8)]);
      expect(alive, {8, 9});
      expect(window[3], isNull);
      await window.select(9);
      expect(alive, {8, 9});
      await window.select(9, reload: true);
      expect(created.where((index) => index == 9).length, 2);
      await window.close();
      expect(alive, isEmpty);
    },
  );

  test('no asigna controladores nuevos si falla una liberación', () async {
    final alive = <int>{};
    var failToDispose = true;
    final window = VideoControllerWindow<int>(
      length: 10,
      create: (index) {
        alive.add(index);
        return index;
      },
      dispose: (index) async {
        if (index == 0 && failToDispose) throw StateError('liberación fallida');
        alive.remove(index);
      },
    );
    addTearDown(window.close);

    await window.select(0);
    await expectLater(window.select(5), throwsStateError);
    expect(alive, {0});
    failToDispose = false;
    await window.select(5);
    expect(alive, {5, 6});
  });

  test('precarga el siguiente video cuando se amplía la ventana', () async {
    final created = <int>[];
    final window = VideoControllerWindow<int>(
      length: 1,
      create: (index) {
        created.add(index);
        return index;
      },
      dispose: (_) async {},
    );
    addTearDown(window.close);
    await window.select(0);
    await window.resize(2);
    await window.select(0);
    expect(created, [0, 1]);
    expect(window[0], 0);
    expect(window[1], 1);
  });

  test('mapea enlaces de video externos y rutas recibidas por Flutter', () {
    for (final url in [
      'jast://open/v/video-1',
      'https://api.buyjastsell.app/v/video-1',
      '/v/video-1',
    ]) {
      expect(videoDeepLinkLocation(Uri.parse(url)), '/videos/video-1');
    }
    expect(
      videoDeepLinkLocation(
        Uri.parse('jast://open/v/con%20espacio?origen=share'),
      ),
      '/videos/con%20espacio',
    );
    for (final url in [
      'jast://other/v/video-1',
      '/l/live-1',
      '/v/',
      '/v/id/extra',
    ]) {
      expect(videoDeepLinkLocation(Uri.parse(url)), isNull);
    }
  });
}
