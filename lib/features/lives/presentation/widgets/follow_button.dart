import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/live_programming.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';
import '../../application/live_discovery.dart';

class FollowButton extends ConsumerWidget {
  const FollowButton({
    super.key,
    required this.sellerId,
    this.followersCount,
    this.filled = false,
    this.onDark = false,
    this.compact = false,
    this.followLabel = 'Seguir',
    this.followBackStatus,
    this.initialStatus,
  });

  final String sellerId;
  final int? followersCount;
  final bool filled;
  final bool onDark;
  final bool compact;
  final String followLabel;
  final FollowStatusDto? followBackStatus;
  final FollowStatusDto? initialStatus;

  Future<void> _toggle(BuildContext context, WidgetRef ref, FollowStatusDto before) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final updates = ref.read(followUpdatesProvider.notifier);
    if (updates.state[sellerId]?.pending == true) return;
    final next = before.toggled();
    updates.state = {...updates.state, sellerId: (status: next, pending: true)};
    try {
      final result = await ref.read(followMutationProvider)(sellerId, next);
      if (!updates.mounted) return;
      updates.state = {...updates.state, sellerId: (status: result, pending: false)};
      container.invalidate(followStatusProvider(sellerId));
      container.invalidate(followingStoresProvider);
      container.invalidate(followingLivesProvider);
      container.invalidate(recommendedLiveCardsProvider);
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
    final status = signedIn && followBackStatus == null ? ref.watch(query) : null;
    final update = signedIn ? ref.watch(followUpdatesProvider)[sellerId] : null;
    final current = update?.status ?? status?.asData?.value ?? followBackStatus ?? initialStatus;
    final count = current?.followersCount ?? followersCount;
    if (own) {
      return count == null ? const SizedBox.shrink() : Text(followerLabel(count),
          style: onDark ? Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.textInverse) : null);
    }
    return OutlinedButton(
      style: filled ? OutlinedButton.styleFrom(
        backgroundColor: AppColors.primary, foregroundColor: AppColors.textInverse,
        side: BorderSide.none, minimumSize: const Size(0,52),
      ) : onDark ? OutlinedButton.styleFrom(
        side: compact ? const BorderSide(color: AppColors.primary) : null,
        shape: compact ? const StadiumBorder() : null,
        minimumSize: compact ? const Size(0, 32) : null,
        padding: compact ? const EdgeInsets.symmetric(horizontal: AppSpacing.sm) : null,
        foregroundColor: AppColors.textInverse,
        disabledForegroundColor: AppColors.textInverseMuted,
      ) : null,
      onPressed: !signedIn
          ? () => context.push('/auth/login?from=${Uri.encodeComponent(GoRouterState.of(context).uri.toString())}')
          : update?.pending == true || (current == null && status!.isLoading)
              ? null
              : current == null
                  ? () => ref.invalidate(query)
                  : () => _toggle(context, ref, FollowStatusDto(current.isFollowing, count)),
      child: Text([
        if (status?.hasError == true && current == null) 'Reintentar'
        else if (current?.isFollowing == true) 'Siguiendo'
        else if (followBackStatus != null) 'Seguir de vuelta'
        else followLabel,
        if (!filled && !compact && followBackStatus == null && count != null) '$count',
      ].join(' · ')),
    );
  }
}
