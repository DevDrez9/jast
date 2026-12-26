import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/auth/require_login.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/mock/mock_seeds.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/network/dto/live_programming.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/user_block_actions.dart';
import '../../../catalog/presentation/models/catalog_mock_data.dart';
import '../../../videos/data/videos_repository.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(authProvider) is AuthAuthenticated;
    final own = signedIn && sellerId == CatalogMockData.currentSellerId;
    final query = followStatusProvider(sellerId);
    final status = signedIn && followBackStatus == null ? ref.watch(query) : null;
    final update = signedIn ? ref.watch(followUpdatesProvider.select((all) => all[sellerId])) : null;
    final current = update?.status ?? status?.asData?.value ?? followBackStatus ?? initialStatus;
    final count = current?.followersCount ?? followersCount;
    if (own) {
      return count == null ? const SizedBox.shrink() : Text(followerLabel(count),
          style: onDark ? Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.textInverse) : null);
    }
    return _FollowControl(
      filled: filled,
      onDark: onDark,
      compact: compact,
      label: [
        if (status?.hasError == true && current == null) 'Reintentar'
        else if (current?.isFollowing == true) 'Siguiendo'
        else if (followBackStatus != null) 'Seguir de vuelta'
        else followLabel,
        if (!filled && !compact && followBackStatus == null && count != null) '$count',
      ].join(' · '),
      onPressed: !signedIn
          ? () => _login(context, ref)
          : update?.pending == true || (current == null && status?.isLoading == true)
              ? null
              : current == null
                  ? () => ref.invalidate(query)
                  : () {
                      final container = ProviderScope.containerOf(context, listen: false);
                      _toggleFollow(
                        context,
                        sellerId,
                        current,
                        ref.read(followUpdatesProvider.notifier),
                        ref.read(followMutationProvider),
                        () {
                          container.invalidate(query);
                          container.invalidate(followingStoresProvider);
                          container.invalidate(followingLivesProvider);
                          container.invalidate(recommendedLiveCardsProvider);
                        },
                        fallbackCount: count,
                      );
                    },
    );
  }
}

class PersonFollowButton extends ConsumerWidget {
  const PersonFollowButton({
    super.key,
    required this.userId,
    required this.initialStatus,
    this.compact = false,
    this.onDark = false,
    this.showCount = false,
  });

  final String userId;
  final FollowStatusDto initialStatus;
  final bool compact;
  final bool onDark;
  final bool showCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(authProvider) is AuthAuthenticated;
    final session = ref.watch(sessionScopeProvider);
    final own = signedIn && (AppEnv.useMock
        ? userId == MockSeeds.currentUserId || userId == MockVideosRepository.demoUserId
        : userId == session);
    final blocked = ref.watch(localUserBlocksProvider.select((ids) => ids.contains(userId)));
    if (blocked) return const SizedBox.shrink();
    final update = signedIn
        ? ref.watch(personFollowUpdatesProvider.select((all) => all[userId]))
        : null;
    final current = update?.status ?? initialStatus;
    final count = current.followersCount ?? initialStatus.followersCount;
    final button = _FollowControl(
      compact: compact,
      onDark: onDark,
      label: current.isFollowing ? 'Siguiendo' : 'Seguir',
      onPressed: !signedIn
          ? () => _login(context, ref)
          : update?.pending == true ? null : () {
              _toggleFollow(
                context,
                userId,
                current,
                ref.read(personFollowUpdatesProvider.notifier),
                ref.read(personFollowMutationProvider),
                () {},
                fallbackCount: count,
              );
            },
    );
    if (!showCount || count == null) return own ? const SizedBox.shrink() : button;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(followerLabel(count), style: Theme.of(context).textTheme.bodyMedium),
        if (!own) button,
      ],
    );
  }
}

Future<bool> _login(BuildContext context, WidgetRef ref) => requireLogin(
  context,
  ref,
  reason: 'Inicia sesión para seguir esta cuenta.',
);

Future<void> _toggleFollow(
  BuildContext context,
  String id,
  FollowStatusDto initial,
  StateController<Map<String, FollowUpdate>> updates,
  Future<FollowStatusDto> Function(String, FollowStatusDto) mutate,
  VoidCallback onSuccess, {
  int? fallbackCount,
}) async {
  final cached = updates.state[id];
  if (cached?.pending == true) return;
  final current = cached?.status ?? initial;
  final before = FollowStatusDto(current.isFollowing, current.followersCount ?? fallbackCount);
  final next = before.toggled();
  final pending = (status: next, pending: true);
  updates.state = {...updates.state, id: pending};
  try {
    final result = await mutate(id, next);
    if (!updates.mounted || updates.state[id] != pending) return;
    updates.state = {...updates.state, id: (status: result, pending: false)};
    onSuccess();
  } catch (error) {
    if (!updates.mounted || updates.state[id] != pending) return;
    updates.state = {...updates.state, id: (status: before, pending: false)};
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorText(error))));
    }
  }
}

class _FollowControl extends StatelessWidget {
  const _FollowControl({
    required this.label,
    required this.onPressed,
    required this.onDark,
    required this.compact,
    this.filled = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final bool onDark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    // El estilo compacto trae su propio color y taparía el del botón.
    final color = onDark
        ? (enabled ? AppColors.textInverse : AppColors.textInverseMuted)
        : (enabled ? AppColors.primary : AppColors.textDisabled);
    final text = Text(label, style: compact ? Theme.of(context).textTheme.labelMedium?.copyWith(color: color) : null);
    return OutlinedButton(
      style: filled ? OutlinedButton.styleFrom(
        backgroundColor: AppColors.primary, foregroundColor: AppColors.textInverse,
        side: BorderSide.none, minimumSize: const Size(0,52),
      ) : OutlinedButton.styleFrom(
        side: compact ? const BorderSide(color: AppColors.primary) : null,
        shape: compact ? const StadiumBorder() : null,
        // Compacto se ve de 32, pero se toca en 48.
        minimumSize: Size(48, compact ? 32 : 48),
        tapTargetSize: MaterialTapTargetSize.padded,
        padding: compact ? const EdgeInsets.symmetric(horizontal: AppSpacing.sm) : null,
        foregroundColor: onDark ? AppColors.textInverse : null,
        disabledForegroundColor: onDark ? AppColors.textInverseMuted : null,
      ),
      onPressed: onPressed,
      child: compact ? FittedBox(fit: BoxFit.scaleDown, child: text) : text,
    );
  }
}
