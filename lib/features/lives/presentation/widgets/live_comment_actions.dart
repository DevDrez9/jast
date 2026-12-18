import 'package:flutter/material.dart';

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

Future<void> showLiveProfile(
  BuildContext context,
  LiveComment comment,
  String? hostStore,
  ValueChanged<String> openStore,
) async {
  if (ownLiveComment(comment)) return;
  final id = comment.sellerId ?? hostStore;
  final open = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: LiveAvatar(
                name: comment.name,
                url: comment.avatarUrl,
                size: 72,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              comment.name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (comment.isSeller && id != null && id.isNotEmpty) ...[
              FollowButton(
                sellerId: id,
                followLabel: 'Seguir tienda',
                compact: true,
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Ver tienda'),
              ),
            ],
          ],
        ),
      ),
    ),
  );
  if (open == true && context.mounted && id != null) openStore(id);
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
