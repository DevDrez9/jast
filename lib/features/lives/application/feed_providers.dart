import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/auth/auth_provider.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/config/app_env.dart';
import '../../../core/error/app_exception.dart';
import '../../catalog/presentation/models/catalog_mock_data.dart';
import '../../videos/application/videos_providers.dart';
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
      final page = await videos.store(CatalogMockData.currentSellerId);
      if (!ref.mounted) return const FeedPage(items: []);
      final follows = tab == FeedTab.following
          ? ref.read(demoFollowProvider)
          : null;
      clips.addAll([
        for (final video in page.items)
          if (follows == null || follows[video.seller.id]?.isFollowing == true)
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
      if (AppEnv.useMock) {
        ref.watch(authProvider.select((auth) => auth is AuthAuthenticated));
        if (tab == FeedTab.following) ref.watch(demoFollowProvider);
      }
      return FeedPagination(tab, ref.watch(feedPageSourceProvider));
    });
