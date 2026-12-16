import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../lives/application/live_discovery.dart';
import '../models/catalog_mock_data.dart';
import '../../../../core/mock/fixtures/live_programming_fixtures.dart';
import '../../../../core/network/api/store_followers_api.dart';
import '../../../../core/network/dto/store_followers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../lives/presentation/widgets/follow_button.dart';

final storeFollowersProvider = FutureProvider.autoDispose.family<StoreFollowersPageDto, String?>((
  ref,
  cursor,
) {
  ref.watch(sessionScopeProvider);
  if (AppEnv.useMock) return StoreFollowersPageDto.fromJson(LiveProgrammingFixtures.followers);
  return ref.watch(storeFollowersApiProvider).list(cursor: cursor);
});

class StoreFollowersTile extends ConsumerWidget {
  const StoreFollowersTile({super.key, this.contentPadding});

  final EdgeInsets? contentPadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final id = CatalogMockData.currentSellerId;
    if (id.isEmpty || auth is! AuthAuthenticated || !auth.isSeller || auth.activeRole != AppRole.seller) {
      return const SizedBox.shrink();
    }
    final query = followStatusProvider(id);
    final count = ref.watch(query).asData?.value.followersCount;
    return ListTile(
      contentPadding: contentPadding,
      leading: const Icon(Icons.people_outline),
      title: Text(count == null ? 'Seguidores' : followerLabel(count)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        await context.push('/store/followers');
        if (context.mounted) ref.invalidate(query);
      },
    );
  }
}

class StoreFollowersScreen extends ConsumerStatefulWidget {
  const StoreFollowersScreen({super.key});

  @override
  ConsumerState<StoreFollowersScreen> createState() => _StoreFollowersScreenState();
}

class _StoreFollowersScreenState extends ConsumerState<StoreFollowersScreen> {
  final _cursors = <String?>[null];

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionScopeProvider, (_, _) => setState(() => _cursors.length = 1));
    final items = <StoreFollowerDto>[];
    String? next;
    Widget? footer;
    for (final cursor in _cursors) {
      final provider = storeFollowersProvider(cursor);
      final page = ref.watch(provider);
      if (page.hasError) {
        footer = ErrorState.fromError(page.error!, onRetry: () => ref.invalidate(provider));
        break;
      }
      if (!page.hasValue) {
        footer = SkeletonPulse(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                const ListTile(
                  leading: SkeletonBox(width: 40, height: 40),
                  title: SkeletonBox(width: 160, height: 16),
                  subtitle: SkeletonBox(width: 96, height: 12),
                ),
            ],
          ),
        );
        break;
      }
      items.addAll(page.requireValue.items);
      next = page.requireValue.nextCursor;
    }
    if (footer == null && next != null && next.isNotEmpty && !_cursors.contains(next)) {
      footer = TextButton(
        onPressed: () => setState(() {
          if (!_cursors.contains(next)) _cursors.add(next);
        }),
        child: const Text('Ver más seguidores'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Seguidores')),
      body: items.isEmpty
          ? footer ??
                EmptyState(
                  icon: Icons.people_outline,
                  title: 'Aún no tienes seguidores',
                  message: 'Aquí aparecerán las personas que sigan tu tienda.',
                  actionText: 'Actualizar',
                  onAction: () => ref.invalidate(storeFollowersProvider(null)),
                )
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              itemCount: items.length + (footer == null ? 0 : 1),
              separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.border),
              itemBuilder: (_, index) => index == items.length ? footer! : _FollowerRow(items[index]),
            ),
    );
  }
}

class _FollowerRow extends StatelessWidget {
  const _FollowerRow(this.item);
  final StoreFollowerDto item;

  @override
  Widget build(BuildContext context) {
    final store = item.store;
    final date = item.followedAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: item.avatarUrl == null
              ? const CircleAvatar(child: Icon(Icons.person_outline))
              : ClipOval(child: AppNetworkImage(url: item.avatarUrl, width: 40, height: 40)),
          title: Text(item.displayName),
          subtitle: date == null ? null : Text('Te sigue desde el ${formatDate(date, withYear: true)}'),
        ),
        if (store != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                TextButton.icon(
                  onPressed: () => context.push('/store-profile/${store.id}'),
                  icon: ClipOval(
                    child: AppNetworkImage(url: store.logoUrl, width: 28, height: 28, iconSize: 20),
                  ),
                  label: Text(store.storeName, overflow: TextOverflow.ellipsis),
                ),
                FollowButton(sellerId: store.id, followBackStatus: item.status),
              ],
            ),
          ),
      ],
    );
  }
}
