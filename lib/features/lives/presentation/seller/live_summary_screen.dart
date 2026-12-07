import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_features.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../application/seller_live_mock.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../application/lives_providers.dart';
import '../widgets/live_top_likers.dart';
import 'seller_live_widgets.dart';

class LiveSummaryScreen extends ConsumerWidget {
  const LiveSummaryScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: const Text('Resumen del live'),
      actions: [
        IconButton(
          tooltip: 'Actualizar resumen',
          onPressed: () {
            ref.invalidate(liveDetailProvider(id));
            if (AppFeatures.liveGiftsEnabled) ref.invalidate(giftSummaryProvider(id));
          },
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: SafeArea(
      child: ref
          .watch(liveDetailProvider(id))
          .when(
            loading: () => const SellerLiveSkeleton(),
            error: (error, _) => ErrorState.fromError(
              error,
              onRetry: () => ref.invalidate(liveDetailProvider(id)),
            ),
            data: (live) {
              final owner = AppEnv.useMock
                  ? ref.read(sellerLiveMockProvider).owns(live)
                  : live.isOwner;
              if (!owner) {
                return const EmptyState(
                  title: 'Resumen no disponible',
                  message: 'Puedes consultar los resúmenes de tu tienda.',
                );
              }
              final start = live.startedAt;
              final end = live.endedAt;
              final replay = Uri.tryParse(live.replayUrl ?? '');
              return ListView(
                padding: const EdgeInsets.all(AppSpacing.margin),
                children: [
                  Text(
                    live.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  if (start != null && end != null)
                    _Metric('Duración', liveClock(end.difference(start))),
                  _Metric('Espectadores pico', '${live.peakViewers}'),
                  _Metric('Espectadores totales', '${live.totalViewers}'),
                  _Metric('Me gusta', '${live.likesCount}'),
                  _Metric('Comentarios', '${live.commentsCount}'),
                  if (live.topLikers.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Top corazones',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    LiveTopLikersList(live.topLikers),
                  ],
                  if (AppFeatures.liveGiftsEnabled)
                    ref
                        .watch(giftSummaryProvider(id))
                        .when(
                          loading: () => const ListRowSkeleton(),
                          error: (error, _) => ListTile(
                            title: const Text(
                              'No se pudieron cargar los regalos',
                            ),
                            trailing: IconButton(
                              tooltip: 'Reintentar regalos',
                              icon: const Icon(Icons.refresh),
                              onPressed: () =>
                                  ref.invalidate(giftSummaryProvider(id)),
                            ),
                          ),
                          data: (gifts) => _Metric(
                            'Regalos',
                            '${gifts.coins} monedas · ${formatBs(gifts.sellerAmount)}',
                          ),
                        ),
                  if (replay != null &&
                      (replay.scheme == 'https' || replay.scheme == 'http'))
                    OutlinedButton.icon(
                      icon: const Icon(Icons.play_circle_outline),
                      label: const Text('Ver repetición'),
                      onPressed: () async {
                        var opened = false;
                        try {
                          opened = await launchUrl(
                            replay,
                            mode: LaunchMode.externalApplication,
                          );
                        } catch (_) {}
                        if (!opened && context.mounted) {
                          showSellerLiveError(
                            context,
                            'No se pudo abrir la repetición',
                          );
                        }
                      },
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    text: 'Volver a mis lives',
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/store/lives');
                      }
                    },
                  ),
                ],
              );
            },
          ),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    trailing: Text(value, style: sellerLiveNumberStyle(context)),
  );
}
