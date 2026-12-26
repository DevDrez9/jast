import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../auth/auth_provider.dart';
import '../auth/require_login.dart';
import '../config/app_env.dart';
import '../network/api/users_api.dart';
import '../network/api_call.dart';

final localUserBlocksProvider = StateProvider<Set<String>>((ref) {
  ref.watch(sessionScopeProvider);
  return {};
});

final blockedUsersProvider = FutureProvider.autoDispose<List<BlockedUserDto>>((
  ref,
) async {
  if (AppEnv.useMock || ref.watch(sessionScopeProvider) == null) return [];
  return ref.watch(usersApiProvider).getBlocks();
});

void showMissingModerationUser(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('No pudimos identificar la cuenta de este usuario.'),
    ),
  );
}

Future<bool> changeUserBlock(
  BuildContext context,
  WidgetRef ref, {
  required String userId,
  required bool block,
}) async {
  if (!await requireLogin(
    context,
    ref,
    reason: 'Inicia sesión para gestionar tus bloqueos.',
  )) {
    return false;
  }
  if (!context.mounted) return false;
  final session = ref.read(sessionScopeProvider);
  if (block) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('¿Bloquear usuario?'),
        content: const Text(
          'No podrán enviarse mensajes mientras el usuario esté bloqueado.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('Bloquear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return false;
  }
  if (ref.read(sessionScopeProvider) != session) return false;
  final api = AppEnv.useMock ? null : ref.read(usersApiProvider);
  final error = api == null ? null : await apiTry(
    () => block ? api.block(userId) : api.unblock(userId),
  );
  if (!context.mounted || ref.read(sessionScopeProvider) != session) {
    return false;
  }
  if (error != null) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    return false;
  }
  final blocks = ref.read(localUserBlocksProvider.notifier);
  final next = {...blocks.state};
  if (block) {
    next.add(userId);
  } else {
    next.remove(userId);
  }
  blocks.state = next;
  ref.invalidate(blockedUsersProvider);
  return true;
}
