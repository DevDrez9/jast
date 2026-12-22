import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/mock/fixtures/social_fixtures.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/mappers/social_dto_mappers.dart';
import 'package:jota_store/features/chat/chat_video_uploads.dart';
import 'package:jota_store/features/videos/application/video_uploader.dart';
import 'package:jota_store/features/videos/data/video_models.dart';
import 'package:jota_store/features/videos/data/videos_repository.dart';
import 'package:jota_store/features/videos/data/videos_api.dart';

void main() {
  test('interpreta meta.type video y conserva el remitente STAFF', () {
    final meta = chatVideoFixture('video-1');
    final json = {
      'id': 'message-1',
      'chatSessionId': 'chat-1',
      'senderId': 'staff-1',
      'kind': 'STAFF',
      'content': 'Video: ${meta['url']}',
      'createdAt': '2026-12-22T12:00:00Z',
      'meta': meta,
    };
    final message = MessageEntity.fromJson(json).toDomain(myUserId: 'staff-1');
    final video = message.video!;
    expect(message.kind, MessageKind.staff);
    expect(message.isMine, isTrue);
    expect(video.id, 'video-1');
    expect(video.url.toString(), meta['url']);
    expect(video.posterUrl.toString(), meta['posterUrl']);
    expect(
      (video.width, video.height, video.duration.inMilliseconds),
      (1280, 720, 15000),
    );

    final plain = MessageEntity.fromJson({...json, 'meta': null})
        .toDomain(myUserId: 'buyer-1');
    expect(plain.video, isNull);
    expect(plain.text, message.text);
  });

  test('acepta 15 s más 500 ms y rechaza 15.501 s antes de reservar', () async {
    final dio = Dio();
    addTearDown(() => dio.close(force: true));
    final uploader = VideoUploader(MockVideosRepository(), dio);
    final file = XFile.fromData(Uint8List.fromList([1, 2, 3]));
    var reservations = 0;
    var uploads = 0;
    final progress = <double>[];
    Future<VideoUploadTicket> send(int durationMs, {int limitBytes = 3}) =>
        uploader.sendChat(
          (file: file, duration: Duration(milliseconds: durationMs), bytes: 3),
          reserve: () async {
            reservations++;
            return VideoUploadTicket(
              videoId: 'upload-1',
              uploadUrl: 'https://example.test/videos-api/v1/uploads/upload-1',
              token: 'ticket-token',
              maxBytes: limitBytes,
              maxDurationSec: 15,
              expiresAt: DateTime.utc(2026, 12, 22),
            );
          },
          onReserved: (_) {},
          cancelToken: CancelToken(),
          onProgress: progress.add,
          mockAccept: (_) => uploads++,
        );

    await expectLater(send(15501), throwsA(isA<ValidationException>()));
    expect(reservations, 0);
    await expectLater(
      send(15000, limitBytes: 2),
      throwsA(isA<ValidationException>()),
    );
    expect(reservations, 1);
    expect(uploads, 0);
    expect((await send(15500)).videoId, 'upload-1');
    expect(reservations, 2);
    expect(uploads, 1);
    expect(progress, [1.0]);
  });

  test('reserva el ticket con un POST sin cuerpo en la conversación', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    addTearDown(() => dio.close(force: true));
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        expect(options.method, 'POST');
        expect(options.path, '/chat/sessions/chat-1/videos/uploads');
        expect(options.data, isNull);
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 201,
          data: {
            'videoId': 'upload-1',
            'uploadUrl': 'https://media.example.test/videos-api/v1/uploads/upload-1',
            'token': 'ticket-token',
            'maxBytes': 83886080,
            'maxDurationSec': 15,
            'expiresAt': '2026-12-22T12:30:00Z',
          },
        ));
      },
    ));
    final ticket = await VideosApi(ApiClient(dio)).reserveChat('chat-1');
    expect((ticket.videoId, ticket.maxBytes, ticket.maxDurationSec),
        ('upload-1', 83886080, 15));
  });

  test('muestra el mensaje de cuota de videos en chat', () {
    expect(
      chatVideoErrorMessage(ThrottlingException('Error')),
      'Enviaste muchos videos. Espera un rato.',
    );
  });
}
