import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api/lives_api.dart';
import '../../../../core/network/dto/live_programming.dart';
import '../../../../core/network/json_utils.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/mock/mock_seeds.dart';
import '../../domain/live_room_event.dart';
import 'follow_button.dart';
import 'live_chat.dart';

bool ownLiveComment(LiveComment comment) =>
    comment.userId ==
    (AppEnv.useMock ? MockSeeds.currentUserId : Session.userId);

List<(String, String, IconData)> liveCommentActions(
  LiveComment comment, {
  bool owner = false,
  bool pinned = false,
}) => [
  ('reply', 'Responder', Icons.reply),
  if (!ownLiveComment(comment)) ('report', 'Reportar', Icons.flag_outlined),
  if (owner)
    (
      pinned ? 'unpin' : 'pin',
      pinned ? 'Desanclar' : 'Anclar',
      Icons.push_pin_outlined,
    ),
];

final liveParticipantProvider = FutureProvider.autoDispose
    .family<Json, (String, String)>(
      (ref, key) {
        ref.watch(sessionScopeProvider);
        return ref.watch(livesApiProvider).participant(key.$1, key.$2);
      },
      retry: (_, _) => null,
    );

Future<void> showLiveProfile(
  BuildContext context,
  LiveComment comment,
  String? hostStore,
  ValueChanged<String> openStore, {
  String? liveId,
  ValueChanged<String>? openPerson,
}) async {
  if (ownLiveComment(comment)) return;
  final provider = liveId == null || AppEnv.useMock
      ? null
      : liveParticipantProvider((liveId, comment.userId));
  Widget content(BuildContext context, WidgetRef? ref) {
    final result = provider == null ? null : ref?.watch(provider);
    final data = result?.value;
    final store = data?['store'] is Map ? asJson(data?['store']) : null;
    final id =
        asStringOrNull(store?['sellerId']) ??
        (data == null && comment.isSeller
            ? comment.sellerId ?? hostStore
            : null);
    final name = comment.isSeller
        ? comment.name
        : asStringOrNull(data?['name']) ?? comment.name;
    final avatarUrl = comment.isSeller
        ? comment.avatarUrl
        : asStringOrNull(data?['avatarUrl']) ?? comment.avatarUrl;
    final since = asDate(data?['memberSince']);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: LiveAvatar(
                name: name,
                url: avatarUrl,
                size: 72,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (result?.isLoading == true)
              const SkeletonPulse(child: SkeletonBox(width: 200, height: 72))
            else if (result?.hasError == true && provider != null) ...[
              const Text(
                'No se pudo cargar el perfil.',
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: () => ref?.invalidate(provider),
                child: const Text('Reintentar'),
              ),
            ] else ...[
              if (since != null)
                Text(
                  'Miembro desde ${formatDate(since, withYear: true)}',
                  textAlign: TextAlign.center,
                ),
              Text(
                [
                  if (store?['followersCount'] != null)
                    '${store?['followersCount']} seguidores',
                  if (data?['followingCount'] != null)
                    '${data?['followingCount']} seguidos',
                ].join(' · '),
                textAlign: TextAlign.center,
              ),
              if (store != null)
                ListTile(
                  leading: LiveAvatar(
                    name: asString(store['storeName']),
                    url: asStringOrNull(store['logoUrl']),
                    size: 48,
                  ),
                  title: Text(asString(store['storeName'])),
                  trailing: store['isVerified'] == true
                      ? const Icon(
                          Icons.verified_outlined,
                          semanticLabel: 'Tienda verificada',
                        )
                      : null,
                  subtitle: Text(
                    [
                      if (store['city'] != null) asString(store['city']),
                      if (store['productsCount'] != null)
                        '${store['productsCount']} productos',
                      if (store['rating'] != null)
                        formatRating(asDouble(store['rating'])),
                      if (store['reviewsCount'] != null)
                        '${store['reviewsCount']} reseñas',
                    ].join(' · '),
                  ),
                ),
            ],
            if (id != null && id.isNotEmpty) ...[
              FollowButton(
                sellerId: id,
                followLabel: 'Seguir tienda',
                compact: true,
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, (id: id, store: true)),
                child: const Text('Ver tienda'),
              ),
            ] else if (store == null && comment.userId.isNotEmpty &&
                (provider == null || result?.hasValue == true)) ...[
              PersonFollowButton(
                userId: comment.userId,
                initialStatus: FollowStatusDto.fromJson(data ?? {}),
                compact: true,
                showCount: true,
              ),
              if (openPerson != null)
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => Navigator.pop(context, (id: comment.userId, store: false)),
                  child: const Text('Ver perfil'),
                ),
            ],
          ],
        ),
      ),
    );
  }

  final open = await showModalBottomSheet<({String id, bool store})>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => provider == null
        ? content(context, null)
        : Consumer(builder: (context, ref, _) => content(context, ref)),
  );
  if (open == null || !context.mounted) return;
  if (open.store) {
    openStore(open.id);
  } else {
    openPerson?.call(open.id);
  }
}

Future<void> reportLiveComment(
  BuildContext context,
  LiveComment comment,
  Future<LiveCommentResult> Function(String, String) report,
) async {
  if (ownLiveComment(comment)) return;
  final reason = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Motivo del reporte'),
      children: [
        for (final reason in ['Contenido ofensivo', 'Spam', 'Fraude'])
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, reason),
            child: Text(reason),
          ),
      ],
    ),
  );
  if (!context.mounted || reason == null) return;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('¿Reportar comentario?'),
      content: Text('${comment.name}: ${comment.text}\n\nMotivo: $reason'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Reportar'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final result = await report(comment.id, reason);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        result.ok ? 'Reporte enviado.' : 'No se pudo enviar el reporte.',
      ),
    ),
  );
}
