import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/error/error_handler.dart';
import '../../../core/network/api_endpoints.dart';
import '../data/video_models.dart';
import '../data/videos_repository.dart';

typedef SelectedVideo = ({XFile file, Duration duration, int bytes});

class VideoUploader {
  VideoUploader(this._repository, this._uploadDio);

  final VideosRepository _repository;
  final Dio _uploadDio;

  static const maxDuration = Duration(seconds: 30);
  static const chatMaxDuration = Duration(seconds: 15);
  static const _maxSharedBytes = 300 * 1024 * 1024;

  /// Margen que también acepta el servidor para la duración de la grabación.
  static const _tolerance = Duration(milliseconds: 500);
  static const _pollInterval = Duration(seconds: 5);
  static const _pollLimit = Duration(minutes: 10);

  Future<SelectedVideo?> pick(
    ImageSource source, {
    Duration limit = maxDuration,
  }) async {
    final file = await ImagePicker().pickVideo(
      source: source,
      maxDuration: limit,
    );
    if (file == null) return null;
    return _inspect(file, limit);
  }

  Future<SelectedVideo> inspectSharedFile(String path) async {
    final file = XFile(path);
    final bytes = await file.length();
    if (bytes > _maxSharedBytes) {
      throw ValidationException('El video pesa demasiado.');
    }
    return _inspect(file, maxDuration, bytes: bytes);
  }

  Future<SelectedVideo> _inspect(
    XFile file,
    Duration limit, {
    int? bytes,
  }) async {
    final player = kIsWeb
        ? VideoPlayerController.networkUrl(Uri.parse(file.path))
        : VideoPlayerController.file(File(file.path));
    late final Duration duration;
    try {
      await player.initialize().timeout(const Duration(seconds: 20));
      duration = player.value.duration;
    } catch (_) {
      throw ValidationException(
        'No pudimos leer el video. Elige otro archivo.',
      );
    } finally {
      player.dispose().ignore();
    }
    final video = (
      file: file,
      duration: duration,
      bytes: bytes ?? await file.length(),
    );
    _validate(video, limit);
    return video;
  }

  Future<VideoUploadTicket> send(
    SelectedVideo video, {
    String? caption,
    String? productId,
    String? businessId,
    required CancelToken cancelToken,
    required void Function(double) onProgress,
  }) async {
    _validate(video, maxDuration);
    final text = caption?.trim();
    if (text != null && text.runes.length > 150) {
      throw ValidationException('El texto debe tener 150 caracteres o menos.');
    }
    final repository = _repository;
    return _send(
      video,
      reserve: () => repository.reserve(
        caption: text == null || text.isEmpty ? null : text,
        productId: productId,
        businessId: businessId,
      ),
      release: _releaseReservation,
      mockAccept: repository is MockVideosRepository
          ? (ticket) => repository.accept(ticket.videoId, video.duration)
          : null,
      cancelToken: cancelToken,
      onProgress: onProgress,
    );
  }

  Future<VideoUploadTicket> sendChat(
    SelectedVideo video, {
    required Future<VideoUploadTicket> Function() reserve,
    required void Function(VideoUploadTicket) onReserved,
    required CancelToken cancelToken,
    required void Function(double) onProgress,
    void Function(VideoUploadTicket)? mockAccept,
  }) async {
    _validate(video, chatMaxDuration);
    return _send(
      video,
      reserve: reserve,
      onReserved: onReserved,
      cancelToken: cancelToken,
      onProgress: onProgress,
      mockAccept: mockAccept,
    );
  }

  static void _validate(SelectedVideo video, Duration limit) {
    if (video.duration > limit + _tolerance) {
      throw ValidationException(
        'El video debe durar ${limit.inSeconds} segundos o menos',
      );
    }
    if (video.duration <= Duration.zero || video.bytes <= 0) {
      throw ValidationException('Formato no válido');
    }
  }

  Future<VideoUploadTicket> _send(
    SelectedVideo video, {
    required Future<VideoUploadTicket> Function() reserve,
    required CancelToken cancelToken,
    required void Function(double) onProgress,
    Future<void> Function(String)? release,
    void Function(VideoUploadTicket)? onReserved,
    void Function(VideoUploadTicket)? mockAccept,
  }) async {
    if (cancelToken.isCancelled) throw cancelToken.cancelError!;
    final ticket = await reserve();
    if (cancelToken.isCancelled) throw cancelToken.cancelError!;
    try {
      _validate(video, Duration(seconds: ticket.maxDurationSec));
      if (video.bytes > ticket.maxBytes) {
        throw ValidationException('El video pesa demasiado.');
      }
    } on ValidationException {
      if (release != null) await release(ticket.videoId);
      rethrow;
    }

    onReserved?.call(ticket);
    if (mockAccept != null) {
      mockAccept(ticket);
      onProgress(1);
      return ticket;
    }

    try {
      await _uploadDio.put<void>(
        ApiEndpoints.videoUploadContent(ticket.uploadUrl).path,
        data: video.file.openRead(),
        options: Options(
          contentType: _mimeType(video.file),
          headers: {
            'Authorization': 'Bearer ${ticket.token}',
            Headers.contentLengthHeader: video.bytes,
          },
          followRedirects: false,
          validateStatus: (status) => status == 202,
        ),
        cancelToken: cancelToken,
        onSendProgress: (sent, _) =>
            onProgress((sent / video.bytes).clamp(0.0, 1.0)),
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (release != null &&
          !cancelToken.isCancelled &&
          const {413, 415, 429, 503}.contains(status)) {
        await release(ticket.videoId);
      }
      throw ErrorHandler.handle(error);
    }
    return ticket;
  }

  Future<void> _releaseReservation(String id) async {
    try {
      await _repository.delete(id);
    } catch (_) {
      // El backend también limpia las reservas que quedan pendientes.
    }
  }

  Future<PrivateVideo?> waitForResult(
    String id,
    CancelToken cancelToken,
  ) async {
    final elapsed = Stopwatch()..start();
    while (!cancelToken.isCancelled && elapsed.elapsed < _pollLimit) {
      final untilDeadline = _pollLimit - elapsed.elapsed;
      await Future<void>.delayed(
        untilDeadline < _pollInterval ? untilDeadline : _pollInterval,
      );
      if (cancelToken.isCancelled || elapsed.elapsed >= _pollLimit) break;
      try {
        final videos = await _repository
            .allMine(
              shouldContinue: () =>
                  !cancelToken.isCancelled && elapsed.elapsed < _pollLimit,
            )
            .timeout(_pollLimit - elapsed.elapsed);
        for (final video in videos) {
          if (video.id == id &&
              (video.status == VideoStatus.ready ||
                  video.status == VideoStatus.failed)) {
            return video;
          }
        }
      } on NetworkException {
        // Las desconexiones transitorias se reintentan dentro del mismo plazo.
      } on TimeoutException {
        break;
      } on AppException catch (error) {
        if (error.statusCode != 503 && error.statusCode != 429) rethrow;
      }
    }
    return null;
  }

  String _mimeType(XFile file) {
    final mime = file.mimeType;
    if (mime != null && mime.startsWith('video/')) return mime;
    return switch (file.name.split('.').last.toLowerCase()) {
      'mov' || 'qt' => 'video/quicktime',
      'webm' => 'video/webm',
      'mkv' => 'video/x-matroska',
      'avi' => 'video/x-msvideo',
      '3gp' => 'video/3gpp',
      'm4v' => 'video/x-m4v',
      _ => 'video/mp4',
    };
  }
}
