// API manual de microlive. Lives no está en el OpenAPI.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dto/lives.dart';
import '../json_utils.dart';

final liveMediaApiProvider = Provider<LiveMediaApi>((ref) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  ref.onDispose(() => dio.close(force: true));
  return LiveMediaApi(dio);
});

class LiveMediaApi {
  LiveMediaApi(this._dio);

  final Dio _dio;

  /// `POST /v1/media/token` — requiere el token VIEWER o PUBLISHER del live.
  Future<MediaTokenDto> token({
    required String wsUrl,
    required String token,
  }) async {
    final ws = Uri.parse(wsUrl);
    final scheme = switch (ws.scheme) {
      'ws' => 'http',
      'wss' => 'https',
      _ => throw FormatException('Esquema WebSocket inválido'),
    };
    if (ws.host.isEmpty || ws.userInfo.isNotEmpty) {
      throw FormatException('URL WebSocket inválida');
    }
    final endpoint = Uri(
      scheme: scheme,
      host: ws.host,
      port: ws.hasPort ? ws.port : null,
      path: '/v1/media/token',
    );
    final response = await _dio.postUri<dynamic>(
      endpoint,
      options: Options(
        headers: {'Authorization': 'Bearer $token'},
        followRedirects: false,
      ),
    );
    return MediaTokenDto.fromJson(asJson(response.data));
  }
}
