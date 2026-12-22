import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/network/dto/lives.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../application/live_publisher_controller.dart';
import '../widgets/live_quality_selector.dart';
import '../../application/live_room_controller.dart';
import '../../application/lives_providers.dart';
import '../../application/seller_live_mock.dart';
import '../widgets/live_camera_filter_selector.dart';
import 'seller_live_widgets.dart';
import 'live_blocked_words.dart';
import 'live_schedule_screen.dart';

class LivePrepareScreen extends ConsumerWidget {
  const LivePrepareScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Preparar transmisión')),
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
              if (!owner || !['SCHEDULED', 'LIVE'].contains(live.status)) {
                return const EmptyState(
                  title: 'Live no disponible',
                  message:
                      'Solo puedes transmitir los lives de tu tienda que siguen abiertos.',
                );
              }
              final preview = _PreLive(key: ValueKey(live.id), live: live);
              return live.status == 'LIVE'
                  ? preview
                  : SellerLiveGate(child: preview);
            },
          ),
    ),
  );
}

class _PreLive extends ConsumerStatefulWidget {
  const _PreLive({super.key, required this.live});
  final LiveDetailDto live;

  @override
  ConsumerState<_PreLive> createState() => _PreLiveState();
}

class _PreLiveState extends ConsumerState<_PreLive> {
  final _preview = LivePublisherController(mock: AppEnv.useMock);
  bool _checking = !AppEnv.useMock;
  bool _ready = AppEnv.useMock;
  bool _starting = false;
  bool _light = false;

  @override
  void initState() {
    super.initState();
    if (AppEnv.useMock) {
      unawaited(_preview.prepare());
    } else {
      unawaited(_check());
    }
  }

  Future<void> _check() async {
    setState(() => _checking = true);
    final active = ref.read(liveRoomProvider(widget.live.id)).isOwner;
    final publisher = active
        ? ref.read(livePublisherProvider(widget.live.id))
        : null;
    final ready = publisher?.track != null || await _preview.prepare();
    if (mounted) {
      setState(() {
        _checking = false;
        _ready = ready;
      });
    }
  }

  Future<void> _start() async {
    if (_starting || !_ready) return;
    setState(() => _starting = true);
    final id = widget.live.id;
    final controller = ref.read(liveRoomProvider(id).notifier);
    await _preview.releasePreview();
    if (!mounted) return;
    final error = await controller.startPublishing();
    if (!mounted) return;
    if (error == null) {
      context.pushReplacement('/store/lives/$id/host');
      return;
    }
    showSellerLiveError(context, error);
    setState(() => _starting = false);
    if (AppEnv.useApi) await _check();
  }

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = widget.live;
    // Mantiene la sala durante la transición a la pantalla de transmisión.
    final active = ref.watch(
      liveRoomProvider(live.id).select((state) => state.isOwner),
    );
    final publisher = active ? ref.watch(livePublisherProvider(live.id)) : null;
    return PopScope(
      canPop: !_starting,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          Text(live.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: AspectRatio(
              aspectRatio: 9 / 16,
              child: ListenableBuilder(
                listenable: Listenable.merge([_preview, publisher]),
                builder: (_, _) => switch (publisher?.track ?? _preview.track) {
                  final track? => VideoTrackRenderer(
                    track,
                    key: ObjectKey(track),
                    fit: VideoViewFit.cover,
                  ),
                  _ when AppEnv.useMock => AppNetworkImage(url: live.coverUrl),
                  _ => const ColoredBox(
                    color: AppColors.liveBackdrop,
                    child: Center(
                      child: Icon(
                        Icons.videocam_off_outlined,
                        color: AppColors.textInverse,
                      ),
                    ),
                  ),
                },
              ),
            ),
          ),
          ListenableBuilder(
            listenable: Listenable.merge([_preview, publisher]),
            builder: (_, _) => LiveCameraFilterSelector(
              publisher: publisher?.track != null ? publisher! : _preview,
              enabled: !_starting,
            ),
          ),
          LiveQualitySelector(
            publisher ?? _preview,
            enabled: !_starting && !_checking,
          ),
          if (_checking)
            const ListTile(
              leading: Icon(Icons.videocam_outlined),
              title: Text('Comprobando cámara y micrófono…'),
            )
          else if (!_ready)
            ListTile(
              title: Text(
                _preview.error ??
                    'No se pudo acceder a la cámara o al micrófono.',
              ),
              subtitle: const Text(
                'Si bloqueaste el permiso, actívalo en los ajustes de Jast.',
              ),
              trailing: IconButton(
                tooltip: 'Reintentar permisos',
                onPressed: _check,
                icon: const Icon(Icons.refresh),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Antes de salir en vivo',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const ListTile(
            leading: Icon(Icons.wifi),
            title: Text('Conexión'),
            subtitle: Text(
              'El live está cargado. Usa una red estable para transmitir.',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.inventory_2_outlined),
            title: Text('Catálogo · ${live.products.length} productos'),
            trailing: IconButton(
              tooltip: 'Editar catálogo',
              onPressed: _starting
                  ? null
                  : () => context.push('/store/lives/${live.id}/catalog'),
              icon: const Icon(Icons.edit_outlined),
            ),
          ),
          if (AppEnv.useApi) const LiveBlockedWords(),
          CheckboxListTile(
            secondary: const Icon(Icons.light_mode_outlined),
            title: const Text('La luz se ve bien'),
            value: _light,
            onChanged: _starting
                ? null
                : (value) => setState(() => _light = value ?? false),
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            text: live.status == 'LIVE'
                ? 'Retomar transmisión'
                : 'Iniciar live',
            icon: Icons.videocam_outlined,
            isLoading: _starting,
            onPressed: !_ready || _checking || _starting ? null : _start,
          ),
        ],
      ),
    );
  }
}
