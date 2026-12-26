import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/config/app_env.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/widgets/user_block_actions.dart';
import '../../catalog/presentation/models/catalog_mock_data.dart';
import '../../videos/application/videos_providers.dart';
import '../../videos/data/video_models.dart';
import '../../videos/data/videos_repository.dart';
import '../data/feed_models.dart';
import 'feed_pagination.dart';
import 'live_discovery.dart';
import 'lives_providers.dart';

final feedPageSourceProvider = Provider<FetchFeedPage>((ref) {
  if (AppEnv.useApi) {
    final api = ref.watch(videosApiProvider);
    return (tab, cursor) => api.feed(tab, cursor: cursor);
  }
  final videos = ref.watch(publicVideosRepositoryProvider);
  return (tab, cursor) async {
    final liveSource = tab == FeedTab.following
        ? followingLivesProvider
        : livesFeedProvider;
    // La escucha evita que el proveedor autoDispose se descarte mientras carga.
    final source = ref.listen(liveSource.future, (_, _) {});
    final List<FeedLive> lives;
    try {
      lives = (await source.read())
          .where((live) => live.status == 'LIVE')
          .map(FeedLive.new)
          .toList();
    } finally {
      source.close();
    }
    if (!ref.mounted) return const FeedPage(items: []);
    final clips = <FeedVideo>[];
    if (tab != FeedTab.lives) {
      final entries = videos is MockVideosRepository
          ? videos.publicFeed()
          : (await videos.store(CatalogMockData.currentSellerId)).items;
      if (!ref.mounted) return const FeedPage(items: []);
      final follows = tab == FeedTab.following
          ? ref.read(demoFollowProvider)
          : null;
      final people = follows == null ? null : ref.read(personFollowUpdatesProvider);
      final blocked = ref.read(localUserBlocksProvider);
      clips.addAll([
        for (final video in entries)
          if (!blocked.contains(video.author.userId) && (follows == null || switch (video.authorType) {
            VideoAuthorType.seller => follows[video.seller?.id]?.isFollowing == true,
            VideoAuthorType.buyer => switch (people?[video.author.userId]) {
              null => video.author.isFollowing,
              (status: final status, pending: final pending) => status.isFollowing != pending,
            },
            VideoAuthorType.admin => false,
          }))
            FeedVideo(video),
      ]);
    }
    final items = <FeedItem>[
      for (
        var index = 0;
        index < lives.length || index < clips.length;
        index++
      ) ...[
        if (index < lives.length) lives[index],
        if (index < clips.length) clips[index],
      ],
    ];
    final offset = cursor == null ? 0 : int.tryParse(cursor);
    if (offset == null || offset < 0 || offset > items.length) {
      throw ValidationException('El cursor del feed venció');
    }
    const limit = 15;
    return FeedPage(
      items: items.skip(offset).take(limit).toList(),
      nextCursor: offset + limit < items.length ? '${offset + limit}' : null,
    );
  };
});

final feedPaginationProvider = ChangeNotifierProvider.autoDispose
    .family<FeedPagination, FeedTab>((ref, tab) {
      ref.watch(sessionScopeProvider);
      // Seguir o bloquear no rehace la lista: se perdería el video que se está
      // viendo. Tocar la pestaña la pide de nuevo.
      if (AppEnv.useMock) {
        ref.watch(authProvider.select((auth) => auth is AuthAuthenticated));
        if (tab == FeedTab.following) ref.watch(demoFollowProvider);
      }
      return FeedPagination(tab, ref.watch(feedPageSourceProvider));
    });
