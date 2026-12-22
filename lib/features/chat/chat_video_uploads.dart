import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/config/app_env.dart';
import '../../core/error/app_exception.dart';
import '../../core/providers/chat_provider.dart';
import '../../core/realtime/realtime_events.dart';
import '../videos/application/video_feedback.dart';
import '../videos/application/video_uploader.dart';
import '../videos/application/videos_providers.dart';
import '../videos/data/video_models.dart';
import 'domain/models/chat_session_model.dart';

enum ChatVideoPhase { sending, processing, failed }

typedef PendingChatVideo = ({
  int id,
  String chatId,
  SelectedVideo video,
  String? videoId,
  ChatVideoPhase phase,
  double progress,
  String? error,
});

final chatVideoUploadsProvider =
    StateNotifierProvider<ChatVideoUploads, List<PendingChatVideo>>((ref) {
      ref.watch(sessionScopeProvider);
      final controller = ChatVideoUploads(ref, ref.watch(videoUploaderProvider));
      final events = ref.watch(realtimeBusProvider).stream.listen((event) {
        if (event is ChatVideoFailedEvent) controller.fail(event);
      });
      ref.onDispose(() => events.cancel());
      ref.listen(chatMessagesProvider, (_, messages) {
        controller.reconcile(messages);
      });
      return controller;
    });

class ChatVideoUploads extends StateNotifier<List<PendingChatVideo>> {
  ChatVideoUploads(this._ref, this._uploader) : super(const []);

  final Ref _ref;
  final VideoUploader _uploader;
  final _cancelToken = CancelToken();
  final _syncing = <String>{};
  int _nextId = 0;

  Future<void> send(String chatId, SelectedVideo video) async {
    final upload = (
      id: _nextId++,
      chatId: chatId,
      video: video,
      videoId: null,
      phase: ChatVideoPhase.sending,
      progress: 0.0,
      error: null,
    );
    state = [...state, upload];
    await _send(upload);
  }

  Future<void> retry(int id) async {
    final upload = _find(id);
    if (upload == null || upload.phase != ChatVideoPhase.failed) return;
    final retry = (
      id: _nextId++,
      chatId: upload.chatId,
      video: upload.video,
      videoId: null,
      phase: ChatVideoPhase.sending,
      progress: 0.0,
      error: null,
    );
    state = [for (final upload in state) if (upload.id == id) retry else upload];
    await _send(retry);
  }

  void dismiss(int id) {
    if (_find(id)?.phase != ChatVideoPhase.failed) return;
    state = state.where((upload) => upload.id != id).toList();
  }

  Future<void> _send(PendingChatVideo upload) async {
    final id = upload.id;
    final chatId = upload.chatId;
    final mock = AppEnv.useMock;
    try {
      final ticket = await _uploader.sendChat(
        upload.video,
        reserve: mock
            ? () async => VideoUploadTicket(
                videoId: 'demo-chat-video-${DateTime.now().microsecondsSinceEpoch}',
                uploadUrl: '',
                token: '',
                maxBytes: 80 * 1024 * 1024,
                maxDurationSec: VideoUploader.chatMaxDuration.inSeconds,
                expiresAt: DateTime.now().add(const Duration(minutes: 30)),
              )
            : () => _ref.read(videosApiProvider).reserveChat(chatId),
        onReserved: (ticket) =>
            _update(id, phase: ChatVideoPhase.sending, videoId: ticket.videoId),
        cancelToken: _cancelToken,
        onProgress: (progress) {
          final current = _find(id);
          if (current == null || current.phase != ChatVideoPhase.sending) return;
          _update(
            id,
            phase: ChatVideoPhase.sending,
            videoId: current.videoId,
            progress: progress,
          );
        },
        mockAccept: mock ? (_) {} : null,
      );
      if (_find(id)?.phase != ChatVideoPhase.sending) return;
      _update(id, phase: ChatVideoPhase.processing, videoId: ticket.videoId);
      if (mock) {
        await Future<void>.delayed(const Duration(milliseconds: 800));
        if (_find(id)?.phase != ChatVideoPhase.processing) return;
        _ref.read(chatSessionsProvider.notifier).addMockVideo(
          chatId,
          ticket.videoId,
        );
      }
    } catch (error) {
      final current = _find(id);
      if (current == null || current.phase != ChatVideoPhase.sending) return;
      _update(
        id,
        phase: ChatVideoPhase.failed,
        videoId: current.videoId,
        error: chatVideoErrorMessage(error),
      );
    }
  }

  PendingChatVideo? _find(int id) =>
      mounted ? state.where((upload) => upload.id == id).firstOrNull : null;

  void _update(
    int id, {
    required ChatVideoPhase phase,
    String? videoId,
    double progress = 0,
    String? error,
  }) {
    state = [
      for (final upload in state)
        if (upload.id == id)
          (
            id: id,
            chatId: upload.chatId,
            video: upload.video,
            videoId: videoId,
            phase: phase,
            progress: progress,
            error: error,
          )
        else
          upload,
    ];
  }

  void fail(ChatVideoFailedEvent event) {
    if (!mounted) return;
    final upload = state.where((upload) =>
        upload.chatId == event.sessionId && upload.videoId == event.videoId,
    ).firstOrNull;
    if (upload == null) return;
    final reason = VideoFailReason.fromJson(event.reason);
    final message = reason == VideoFailReason.tooLong
        ? 'Dura más de 15 s'
        : reason?.label ?? VideoFailReason.processingError.label;
    _update(upload.id, phase: ChatVideoPhase.failed, error: message);
  }

  void reconcile(Map<String, List<ChatMessage>> messages) {
    if (!mounted || state.isEmpty) return;
    final remaining = state.where((upload) => upload.videoId == null ||
        !(messages[upload.chatId]?.any((message) =>
            message.meta?['type'] == 'video' &&
            message.meta?['videoId'] == upload.videoId) ?? false)).toList();
    if (remaining.length != state.length) state = remaining;
  }

  Future<void> refresh(String chatId) async {
    if (AppEnv.useMock) return;
    final ids = {
      for (final upload in state)
        if (upload.chatId == chatId &&
            upload.phase == ChatVideoPhase.processing &&
            upload.videoId != null)
          upload.videoId!,
    };
    if (ids.isEmpty || !_syncing.add(chatId)) return;
    try {
      await _ref.read(chatMessagesProvider.notifier).syncPendingVideos(chatId, ids);
    } catch (_) {
      // La próxima consulta o el socket pueden traer el mensaje definitivo.
    } finally {
      _syncing.remove(chatId);
    }
  }

  @override
  void dispose() {
    _cancelToken.cancel();
    super.dispose();
  }
}

String chatVideoErrorMessage(Object error) =>
    error is AppException && error.statusCode == 429
        ? 'Enviaste muchos videos. Espera un rato.'
        : videoErrorMessage(error);
