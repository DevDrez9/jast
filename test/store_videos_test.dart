import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/features/videos/application/video_feedback.dart';
import 'package:jota_store/features/videos/application/video_uploader.dart';
import 'package:jota_store/features/videos/data/video_models.dart';
import 'package:jota_store/features/videos/data/videos_repository.dart';

const _video = {
  'id': 'video-1',
  'caption': 'Nuevos bolsos',
  'videoUrl': 'https://example.test/media/v/video-1.mp4',
  'posterUrl': 'https://example.test/media/v/video-1.jpg',
  'width': 720,
  'height': 1280,
  'durationMs': 12450,
  'publishedAt': '2026-12-21T12:00:00Z',
  'expiresAt': '2026-12-28T12:00:00Z',
  'viewCount': 125,
  'likesCount': 17,
  'sharesCount': 3,
  'liked': true,
  'isOwner': false,
  'status': 'READY',
  'seller': {
    'id': 'seller-1',
    'userId': 'user-1',
    'storeName': 'Tejidos Illimani',
    'logoUrl': null,
    'isVerified': true,
    'isFollowing': true,
  },
  'business': {
    'id': 'business-1',
    'name': 'Accesorios',
    'color': 'teal',
    'icon': 'bag',
    'logoUrl': null,
  },
  'product': {
    'id': 'product-1',
    'title': 'Bolso de lona',
    'price': 87.50,
    'imageUrl': 'https://example.test/product.jpg',
  },
};

Map<String, dynamic> _pending(String id, String status) => {
  'id': id,
  'status': status,
  'seller': _video['seller'],
};

void main() {
  test('parsea la página pública con las referencias y métricas del video', () {
    final page = VideoPage.fromJson({
      'items': [_video],
      'nextCursor': 'video-1',
    }, StoreVideo.fromJson);
    expect(page.nextCursor, 'video-1');
    final video = page.items.single;
    expect(video.id, 'video-1');
    expect(video.caption, 'Nuevos bolsos');
    expect(video.videoUrl, _video['videoUrl']);
    expect(video.posterUrl, _video['posterUrl']);
    expect((video.width, video.height, video.durationMs), (720, 1280, 12450));
    expect(video.publishedAt?.toUtc(), DateTime.utc(2026, 12, 21, 12));
    expect(video.expiresAt?.toUtc(), DateTime.utc(2026, 12, 28, 12));
    expect(
      (video.viewCount, video.likesCount, video.sharesCount),
      (125, 17, 3),
    );
    expect(
      (video.liked, video.isOwner, video.status),
      (true, false, VideoStatus.ready),
    );
    expect(video.seller?.userId, 'user-1');
    expect(video.seller?.isFollowing, isTrue);
    expect(video.business?.color, 'teal');
    expect(video.business?.icon, 'bag');
    expect(video.product?.price, 87.50);
    expect(video.product?.imageUrl, 'https://example.test/product.jpg');
  });

  test('parsea los tres autores y admite videos sin tienda', () {
    for (final type in VideoAuthorType.values) {
      final official = type == VideoAuthorType.admin;
      final name = official ? 'Jast' : 'Nombre visible';
      final id = official ? null : 'author-id';
      final video = StoreVideo.fromJson({
        ..._video,
        'authorType': type.apiValue,
        'author': {'name': name, 'userId': id, 'avatarUrl': 'foto.png'},
        'seller': type == VideoAuthorType.seller ? _video['seller'] : null,
      });
      expect(video.authorType, type);
      expect(video.author.name, name);
      expect(video.author.userId, id);
      expect(video.author.avatarUrl, 'foto.png');
      expect(video.seller == null, type != VideoAuthorType.seller);
    }
  });

  test('lee los límites de publicación de tienda y comprador', () {
    for (final (type, count, seconds, mb) in [
      (VideoAuthorType.seller, 10, 180, 600),
      (VideoAuthorType.buyer, 3, 60, 300),
    ]) {
      final limits = VideoLimits.fromJson({
        'authorType': type.apiValue,
        'maxActive': count,
        'activeCount': 2,
        'maxDurationSec': seconds,
        'maxBytes': mb * 1024 * 1024,
        'days': 7,
      });
      expect(limits.authorType, type);
      expect(limits.maxActive, count);
      expect(limits.activeCount, 2);
      expect(limits.maxDuration, Duration(seconds: seconds));
      expect(limits.maxBytes, mb * 1024 * 1024);
      expect(limits.days, 7);
    }
    expect(videoTimeLabel(180000), '3:00');
  });

  test('rechaza un video de comprador que supera un minuto', () async {
    final repository = _Repository(maxBytes: 3, buyer: true);
    final dio = Dio();
    addTearDown(() => dio.close(force: true));
    final uploader = VideoUploader(repository, dio);
    final file = XFile.fromData(Uint8List.fromList([1, 2, 3]));
    await expectLater(
      uploader.send(
        (file: file, bytes: 3, duration: const Duration(milliseconds: 60501)),
        cancelToken: CancelToken(),
        onProgress: (_) => fail('No debe subir bytes'),
      ),
      throwsA(isA<ValidationException>().having(
        (error) => error.message,
        'mensaje',
        'El video debe durar 1 minuto o menos',
      )),
    );
    expect(repository.reservations, 0);
  });

  test('el mock separa el cupo del comprador y el oficial', () async {
    final repository = MockVideosRepository(buyer: true);
    for (var index = 0; index < 3; index++) {
      await repository.reserve();
    }
    expect((await repository.limits()).activeCount, 3);
    await expectLater(
      repository.reserve(),
      throwsA(isA<ServerException>().having(
        (error) => error.code, 'código', 'VIDEO_LIMIT',
      )),
    );
    final official = await repository.adminReserve(caption: 'Jast');
    expect(official.maxDurationSec, 180);
    final list = await repository.adminList(author: VideoAuthorType.admin);
    expect(list.items.single.id, official.videoId);
    expect((await repository.allMine()).length, 3);
    await repository.adminDelete(official.videoId);
    expect((await repository.adminList(author: VideoAuthorType.admin)).items, isEmpty);
  });

  test('parsea reservas y fallos de la página privada con campos nulos', () {
    final page = VideoPage.fromJson({
      'items': [
        _pending('uploading', 'UPLOADING'),
        {..._pending('failed', 'FAILED'), 'failReason': 'INVALID'},
      ],
      'nextCursor': null,
    }, PrivateVideo.fromJson);
    final video = page.items.first;
    expect(page.nextCursor, isNull);
    expect(video.status, VideoStatus.uploading);
    expect([
      video.videoUrl,
      video.posterUrl,
      video.expiresAt,
      video.product,
      video.business,
      video.width,
      video.height,
      video.durationMs,
      video.failReason,
    ], everyElement(isNull));
    expect(page.items.last.failReason, VideoFailReason.invalid);
  });

  test('traduce los cuatro motivos privados', () {
    const expected = {
      'TOO_LONG': 'Dura demasiado',
      'TOO_BIG': 'Pesa demasiado',
      'INVALID': 'Formato no válido',
      'PROCESSING_ERROR': 'No se pudo procesar',
    };
    for (final entry in expected.entries) {
      expect(VideoFailReason.fromJson(entry.key)?.label, entry.value);
    }
    expect(VideoFailReason.fromJson(null), isNull);
  });

  test('parsea un ticket de subida con sus límites y vencimiento', () {
    final ticket = VideoUploadTicket.fromJson({
      'videoId': 'video-1',
      'uploadUrl': 'https://example.test/videos-api/v1/uploads/video-1',
      'token': 'ticket-token',
      'maxBytes': 314572800,
      'maxDurationSec': 30,
      'expiresAt': '2026-12-21T04:00:00Z',
    });
    expect(ticket.videoId, 'video-1');
    expect(ticket.uploadUrl, endsWith('/videos-api/v1/uploads/video-1'));
    expect(ticket.token, 'ticket-token');
    expect(ticket.maxBytes, 314572800);
    expect(ticket.maxDurationSec, 30);
    expect(ticket.expiresAt, DateTime.utc(2026, 12, 21, 4));
  });

  test(
    'redondea los días restantes y limita el resultado a cero al vencer',
    () {
      final now = DateTime.utc(2026, 12, 21, 12);
      expect(videoDaysRemaining(null, now), isNull);
      expect(videoDaysRemaining(now.subtract(const Duration(days: 1)), now), 0);
      expect(videoDaysRemaining(now, now), 0);
      expect(videoDaysRemaining(now.add(const Duration(seconds: 1)), now), 1);
      expect(
        videoDaysRemaining(now.add(const Duration(days: 2, seconds: 1)), now),
        3,
      );
      expect(videoDaysRemaining(now.add(const Duration(days: 3)), now), 3);
    },
  );

  test('el cupo cuenta publicaciones vigentes y videos pendientes', () {
    final now = DateTime.utc(2026, 12, 21, 12);
    expect(PrivateVideo.fromJson(_video).countsTowardLimit(now), isTrue);
    expect(
      PrivateVideo.fromJson(
        _video,
      ).countsTowardLimit(DateTime.utc(2026, 12, 28, 12)),
      isFalse,
    );
    expect(
      PrivateVideo.fromJson(_pending('a', 'UPLOADING')).countsTowardLimit(now),
      isTrue,
    );
    expect(
      PrivateVideo.fromJson(_pending('b', 'PROCESSING')).countsTowardLimit(now),
      isTrue,
    );
    expect(
      PrivateVideo.fromJson(_pending('c', 'FAILED')).countsTowardLimit(now),
      isFalse,
    );
  });

  test('mapea VIDEO_LIMIT, 429 y 503 al texto mostrado en la app', () {
    expect(
      videoErrorMessage(
        ServerException(
          'Ya tienes 3 videos activos. Borra uno para subir otro.',
          statusCode: 409,
          errorDetails: {'code': 'VIDEO_LIMIT'},
        ),
      ),
      'Ya tienes 3 videos activos. Borra uno para subir otro.',
    );
    expect(
      videoErrorMessage(ServerException('Otro conflicto', statusCode: 409)),
      'Otro conflicto',
    );
    expect(
      videoErrorMessage(ThrottlingException('Error')),
      'Demasiados intentos. Espera un minuto e inténtalo de nuevo.',
    );
    expect(
      videoErrorMessage(ServerException('Error', statusCode: 503)),
      'Los videos no están disponibles ahora.',
    );
  });

  test(
    'rechaza videos largos antes de reservar y libera un ticket sin subir si excede el tamaño',
    () async {
      final repository = _Repository(maxBytes: 2);
      final dio = Dio();
      addTearDown(() => dio.close(force: true));
      final uploader = VideoUploader(repository, dio);
      final file = XFile.fromData(
        Uint8List.fromList([1, 2, 3]),
        mimeType: 'video/mp4',
      );
      await expectLater(
        uploader.send(
          (file: file, bytes: 3, duration: const Duration(milliseconds: 180501)),
          cancelToken: CancelToken(),
          onProgress: (_) => fail('No debe subir bytes'),
        ),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.message,
            'mensaje',
            'El video debe durar 3 minutos o menos',
          ),
        ),
      );
      expect(repository.reservations, 0);
      await expectLater(
        uploader.send(
          (file: file, bytes: 3, duration: const Duration(seconds: 180)),
          cancelToken: CancelToken(),
          onProgress: (_) => fail('No debe subir bytes'),
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(repository.reservations, 1);
      expect(repository.deleted, ['upload-1']);
    },
  );

  test(
    'envía un PUT crudo con el token y MIME del archivo e informa progreso',
    () async {
      final adapter = _UploadAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));
      final repository = _Repository(maxBytes: 3);
      final uploader = VideoUploader(repository, dio);
      final file = XFile.fromData(
        Uint8List.fromList([1, 2, 3]),
        mimeType: 'video/quicktime',
      );
      final progress = <double>[];
      await uploader.send(
        (file: file, bytes: 3, duration: const Duration(seconds: 180)),
        caption: '  Nuevo  ',
        productId: 'product-1',
        businessId: 'business-1',
        cancelToken: CancelToken(),
        onProgress: progress.add,
      );
      expect(repository.metadata, ('Nuevo', 'product-1', 'business-1'));
      expect(adapter.options.method, 'PUT');
      expect(adapter.options.uri.path, '/videos-api/v1/uploads/upload-1');
      expect(adapter.options.headers['Authorization'], 'Bearer upload-token');
      expect(adapter.options.contentType, 'video/quicktime');
      expect(adapter.body, [1, 2, 3]);
      expect(progress.last, 1);
    },
  );

  testWidgets(
    'sondea todas las páginas hasta encontrar el resultado final del ticket',
    (tester) async {
      final repository = _Repository(maxBytes: 3);
      final dio = Dio();
      addTearDown(() => dio.close(force: true));
      final result = VideoUploader(
        repository,
        dio,
      ).waitForResult('upload-1', CancelToken());
      await tester.pump(const Duration(seconds: 4));
      expect(repository.cursors, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      expect(repository.cursors, [null, 'first']);
      expect((await result)?.status, VideoStatus.failed);
    },
  );
}

class _Repository extends VideosRepository {
  _Repository({required this.maxBytes, this.buyer = false});

  final bool buyer;

  final int maxBytes;
  final deleted = <String>[];
  final cursors = <String?>[];
  int reservations = 0;
  (String?, String?, String?)? metadata;

  @override
  Future<VideoLimits> limits() async => VideoLimits(
    authorType: buyer ? VideoAuthorType.buyer : VideoAuthorType.seller,
    maxActive: buyer ? 3 : 10,
    activeCount: 0,
    maxDurationSec: buyer ? 60 : 180,
    maxBytes: 3,
    days: 7,
  );

  @override
  Future<VideoPage<PrivateVideo>> adminList({
    VideoAuthorType? author,
    String? cursor,
  }) => throw UnimplementedError();

  @override
  Future<VideoUploadTicket> adminReserve({String? caption}) =>
      throw UnimplementedError();

  @override
  Future<void> adminDelete(String id) => throw UnimplementedError();

  @override
  Future<void> delete(String id) async => deleted.add(id);

  @override
  Future<VideoPage<PrivateVideo>> mine({String? cursor}) async {
    cursors.add(cursor);
    return cursor == null
        ? VideoPage(
            items: [PrivateVideo.fromJson(_pending('first', 'UPLOADING'))],
            nextCursor: 'first',
          )
        : VideoPage(
            items: [PrivateVideo.fromJson(_pending('upload-1', 'FAILED'))],
          );
  }

  @override
  Future<VideoUploadTicket> reserve({
    String? caption,
    String? productId,
    String? businessId,
  }) async {
    reservations++;
    metadata = (caption, productId, businessId);
    return VideoUploadTicket(
      videoId: 'upload-1',
      uploadUrl: 'https://example.test/videos-api/v1/uploads/upload-1',
      token: 'upload-token',
      maxBytes: maxBytes,
      maxDurationSec: 180,
      expiresAt: DateTime.utc(2026, 12, 21),
    );
  }
}

class _UploadAdapter implements HttpClientAdapter {
  late RequestOptions options;
  late List<int> body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    this.options = options;
    body = await requestStream!.expand((bytes) => bytes).toList();
    return ResponseBody.fromString('{"status":"PROCESSING"}', 202);
  }

  @override
  void close({bool force = false}) {}
}
