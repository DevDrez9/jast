import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../application/live_room_controller.dart';
import '../../application/lives_providers.dart';
import '../../application/live_programming.dart';

String sellerLiveResumePath(WidgetRef ref, LiveDto live) {
  final ownsRoom = ref.read(liveRoomProvider(live.id)).isOwner;
  return '/store/lives/${live.id}/${ownsRoom ? 'host' : 'prepare'}';
}

class SellerLiveAccess extends ConsumerWidget {
  const SellerLiveAccess({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeSellerLiveProvider).value;
    final requirement = ref.watch(sellerLiveEligibilityProvider).asData?.value;
    final blocked = requirement != null && requirement.followersCount < requirement.required;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        AppSpacing.md,
        AppSpacing.margin,
        0,
      ),
      child: Column(
        children: [
          PrimaryButton(
            text: active != null ? 'Volver a la transmisión' : blocked ? 'Ver requisitos para hacer lives' : 'Crear live',
            icon: Icons.videocam_outlined,
            onPressed: () => context.push(
              active == null
                  ? '/store/lives/new'
                  : sellerLiveResumePath(ref, active),
            ),
          ),
          TextButton(
            onPressed: () => context.push('/store/lives'),
            child: const Text('Mis lives'),
          ),
        ],
      ),
    );
  }
}
