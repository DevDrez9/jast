import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_call.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/user_block_actions.dart';

class BlockedUsersScreen extends ConsumerStatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  ConsumerState<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends ConsumerState<BlockedUsersScreen> {
  final _pending = <String>{};

  Future<void> _unblock(String id) async {
    setState(() => _pending.add(id));
    try {
      final changed = await changeUserBlock(
        context,
        ref,
        userId: id,
        block: false,
      );
      if (changed && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Usuario desbloqueado.')));
      }
    } finally {
      if (mounted) setState(() => _pending.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(blockedUsersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios bloqueados')),
      body: users.when(
        skipLoadingOnRefresh: false,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(apiErrorText(error), textAlign: TextAlign.center),
              TextButton(
                onPressed: () => ref.invalidate(blockedUsersProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
        data: (users) {
          if (users.isEmpty) {
            return const Center(child: Text('No tienes usuarios bloqueados.'));
          }
          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final handle = user.username.isEmpty ? null : '@${user.username}';
              final name = user.name.isEmpty ? handle ?? 'Usuario' : user.name;
              final avatar = user.avatarUrl;
              return ListTile(
                leading: CircleAvatar(
                  child: avatar == null || avatar.isEmpty
                      ? const Icon(Icons.person_outline)
                      : ClipOval(
                          child: AppNetworkImage(
                            url: avatar,
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
                title: Text(name),
                subtitle: handle == null || handle == name
                    ? null
                    : Text(handle),
                trailing: TextButton(
                  onPressed: _pending.contains(user.id)
                      ? null
                      : () => _unblock(user.id),
                  child: const Text('Desbloquear'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
