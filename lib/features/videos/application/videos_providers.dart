import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/config/app_env.dart';
import '../../../core/network/api_client.dart';
import '../data/video_models.dart';
import '../data/videos_api.dart';
import '../data/videos_repository.dart';
import 'store_video_pagination.dart';
import 'video_feedback.dart';
import 'video_uploader.dart';

final videosApiProvider = Provider(
  (ref) => VideosApi(ref.watch(apiClientProvider)),
);

final publicVideosRepositoryProvider = Provider<PublicVideosRepository>((ref) {
  ref.watch(sessionScopeProvider);
  if (!AppEnv.useMock) {
    return ApiVideosRepository(ref.watch(videosApiProvider));
  }
  final auth = ref.watch(authProvider);
  return MockVideosRepository(
    authenticated: auth is AuthAuthenticated,
    buyer: auth is AuthAuthenticated && !auth.isSeller,
    buyerName: auth is AuthAuthenticated && auth.name.isNotEmpty ? auth.name : 'Comprador',
    buyerAvatarUrl: auth is AuthAuthenticated ? auth.profilePictureUrl : null,
  );
});

final videosRepositoryProvider = Provider<VideosRepository>(
  (ref) => ref.watch(publicVideosRepositoryProvider),
);

final videoLimitsProvider = FutureProvider.autoDispose<VideoLimits>(
  (ref) => ref.watch(videosRepositoryProvider).limits(),
);

final adminVideoPageProvider = FutureProvider.autoDispose.family<
    VideoPage<PrivateVideo>, ({VideoAuthorType? author, String? cursor})>(
  (ref, page) => ref.watch(videosRepositoryProvider).adminList(
    author: page.author,
    cursor: page.cursor,
  ),
);

final videoDetailProvider = FutureProvider.autoDispose
    .family<StoreVideo, String>(
      (ref, id) => ref.watch(publicVideosRepositoryProvider).detail(id),
    );

final deletedVideoIdsProvider = StateProvider<Set<String>>((ref) => const {});

final deleteVideoAsAdminProvider = Provider((ref) {
  return (StoreVideo video, Future<void> Function() stopPlayback) async {
    final auth = ref.read(authProvider);
    if (auth is! AuthAuthenticated || !auth.isAdmin) return false;
    await ref.read(videosRepositoryProvider).adminDelete(video.id);
    await stopPlayback();
    if (!ref.mounted) return false;
    final deleted = ref.read(deletedVideoIdsProvider.notifier);
    deleted.state = {...deleted.state, video.id};
    ref.invalidate(adminVideoPageProvider);
    ref.invalidate(storeVideoPaginationProvider);
    ref.invalidate(myVideosProvider);
    if (video.author.userId case final authorId?) {
      ref.invalidate(videoAuthorPaginationProvider(authorId));
      ref.invalidate(videoAuthorProfileProvider(authorId));
    }
    return true;
  };
});

final videoMutedProvider = StateProvider<bool>((ref) {
  ref.watch(sessionScopeProvider);
  return false;
});

final videoAuthorProfileProvider = FutureProvider.autoDispose
    .family<VideoAuthorProfile, String>(
      (ref, id) => ref.watch(publicVideosRepositoryProvider).authorProfile(id),
    );

final videoAuthorPaginationProvider = Provider.autoDispose
    .family<StoreVideoPagination, String>((ref, id) {
      final repository = ref.watch(publicVideosRepositoryProvider);
      final pagination = StoreVideoPagination(
        (cursor) => repository.authorVideos(id, cursor: cursor),
      );
      ref.onDispose(pagination.dispose);
      pagination.loadNext();
      return pagination;
    });

typedef VideoLike = ({bool liked, int likesCount});
typedef VideoLikeUpdate = ({VideoLike value, bool pending});

final videoLikesProvider = StateProvider<Map<String, VideoLikeUpdate>>((ref) {
  ref.watch(sessionScopeProvider);
  return {};
});

final videoCommentCountsProvider = StateProvider<Map<String, int>>((ref) {
  ref.watch(sessionScopeProvider);
  if (AppEnv.useMock) {
    ref.watch(authProvider.select((auth) => auth is AuthAuthenticated));
  }
  return {};
});

final storeVideoPaginationProvider = Provider.autoDispose
    .family<StoreVideoPagination, ({String sellerId, String? businessId})>((
      ref,
      target,
    ) {
      final repository = ref.watch(publicVideosRepositoryProvider);
      final pagination = StoreVideoPagination(
        (cursor) => repository.store(target.sellerId, cursor: cursor),
        businessId: target.businessId,
      );
      ref.onDispose(pagination.dispose);
      pagination.loadNext();
      return pagination;
    });

final myVideosProvider = FutureProvider.autoDispose<List<PrivateVideo>>(
  (ref) => ref
      .watch(videosRepositoryProvider)
      .allMine(shouldContinue: () => ref.mounted),
);

final videoUploaderProvider = Provider((ref) {
  final transport = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(minutes: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  ref.onDispose(() => transport.close(force: true));
  return VideoUploader(ref.watch(videosRepositoryProvider), transport);
});

enum VideoUploadPhase { idle, sending, processing, finished, error }

typedef VideoUploadState = ({
  VideoUploadPhase phase,
  double? progress,
  String? message,
});

// Persiste al cerrar la hoja o salir de Mis videos. Cambiar de sesión lo reinicia.
final videoUploadProvider =
    StateNotifierProvider<VideoUploadController, VideoUploadState>(
      (ref) => VideoUploadController(
        ref.watch(videoUploaderProvider),
        () {
          ref.invalidate(myVideosProvider);
          ref.invalidate(videoLimitsProvider);
        },
      ),
    );

final officialVideoUploadProvider =
    StateNotifierProvider<VideoUploadController, VideoUploadState>(
      (ref) => VideoUploadController(
        ref.watch(videoUploaderProvider),
        () => ref.invalidate(adminVideoPageProvider),
        official: true,
      ),
    );

class VideoUploadController extends StateNotifier<VideoUploadState> {
  VideoUploadController(this._uploader, this._refresh, {this.official = false})
    : super((phase: VideoUploadPhase.idle, progress: null, message: null));

  final bool official;
  final VideoUploader _uploader;
  final void Function() _refresh;
  final _cancelToken = CancelToken();

  Future<void> upload(
    SelectedVideo video, {
    String? caption,
    String? productId,
    String? businessId,
  }) async {
    if (state.phase == VideoUploadPhase.sending ||
        state.phase == VideoUploadPhase.processing) {
      return;
    }
    var accepted = false;
    state = (phase: VideoUploadPhase.sending, progress: 0.0, message: null);
    try {
      final ticket = await _uploader.send(
        video,
        caption: caption,
        productId: productId,
        businessId: businessId,
        official: official,
        cancelToken: _cancelToken,
        onProgress: (progress) {
          if (mounted) {
            state = (
              phase: VideoUploadPhase.sending,
              progress: progress,
              message: null,
            );
          }
        },
      );
      if (!mounted) return;
      accepted = true;
      state = (
        phase: VideoUploadPhase.processing,
        progress: null,
        message: null,
      );
      _refresh();
      final result = await _uploader.waitForResult(
        ticket.videoId,
        _cancelToken,
        official: official,
      );
      if (!mounted) return;
      final message = switch (result?.status) {
        VideoStatus.ready => 'Tu video ya está publicado.',
        VideoStatus.failed =>
          result?.failReason?.label ?? 'No se pudo procesar',
        _ => official
            ? 'El video sigue procesándose. Puedes revisar su estado en Jast oficial.'
            : 'Tu video sigue procesándose. Puedes revisar su estado en Mis videos.',
      };
      state = (
        phase: VideoUploadPhase.finished,
        progress: null,
        message: message,
      );
    } catch (error) {
      if (!mounted) return;
      state = (
        phase: accepted ? VideoUploadPhase.finished : VideoUploadPhase.error,
        progress: null,
        message: videoErrorMessage(error),
      );
    }
    if (mounted) _refresh();
  }

  @override
  void dispose() {
    _cancelToken.cancel();
    super.dispose();
  }
}
