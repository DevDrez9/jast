import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/live_programming.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';
import '../../application/live_discovery.dart';

class FollowButton extends ConsumerWidget {
  const FollowButton({
    super.key,
    required this.sellerId,
    this.followersCount,
    this.onDark = false,
  });

  final String sellerId;
  final int? followersCount;
  final bool onDark;

  Future<void> _toggle(BuildContext context, WidgetRef ref, FollowStatusDto before) async {
    final updates = ref.read(followUpdatesProvider.notifier);
    if (updates.state[sellerId]?.pending == true) return;
    final next = before.toggled();
    updates.state = {...updates.state, sellerId: (status: next, pending: true)};
    try {
      final result = await ref.read(followMutationProvider)(sellerId, next);
      if (!updates.mounted) return;
      updates.state = {...updates.state, sellerId: (status: result, pending: false)};
      if (!context.mounted) return;
      ref.invalidate(followingStoresProvider);
      ref.invalidate(followingLivesProvider);
      ref.invalidate(recommendedLiveCardsProvider);
    } catch (error) {
      if (updates.mounted) {
        updates.state = {...updates.state, sellerId: (status: before, pending: false)};
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorText(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(authProvider) is AuthAuthenticated;
    final own = signedIn && sellerId == CatalogMockData.currentSellerId;
    final query = followStatusProvider(sellerId);
    final status = signedIn && !own ? ref.watch(query) : null;
    final update = signedIn ? ref.watch(followUpdatesProvider)[sellerId] : null;
    final current = update?.status ?? status?.asData?.value;
    final count = current?.followersCount ?? followersCount;
    if (own) return Text('${count ?? 0} seguidores');
    return OutlinedButton(
      style: onDark ? OutlinedButton.styleFrom(
        foregroundColor: AppColors.textInverse,
        disabledForegroundColor: AppColors.textInverseMuted,
      ) : null,
      onPressed: !signedIn
          ? () => context.push('/auth/login?from=${Uri.encodeComponent(GoRouterState.of(context).uri.toString())}')
          : update?.pending == true || (current == null && status!.isLoading)
              ? null
              : current == null
                  ? () => ref.invalidate(query)
                  : () => _toggle(context, ref, current),
      child: Text([
        if (status?.hasError == true && current == null) 'Reintentar'
        else if (current?.isFollowing == true) 'Siguiendo'
        else 'Seguir',
        if (count != null) '$count',
      ].join(' · ')),
    );
  }
}
