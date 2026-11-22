import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dto/pending_handoff.dart';
import '../../../../core/providers/pending_handoff_provider.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../chat/open_chat.dart';

class PendingHandoffShortcut extends ConsumerWidget {
  const PendingHandoffShortcut({super.key, this.role});

  final HandoffRole? role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(handoffRolesProvider).isEmpty) return const SizedBox.shrink();
    final total = ref.watch(pendingHandoffTotalProvider);
    void open() => context.push('/pending-handoff${role == null ? '' : '?role=${role!.name}'}');
    final icon = Badge(
      isLabelVisible: total > 0,
      label: Text('$total'),
      child: const Icon(Icons.handshake_outlined),
    );
    return role == null
        ? ListTile(leading: icon, title: const Text('Entregas pendientes'), onTap: open)
        : IconButton(tooltip: 'Entregas pendientes ($total)', icon: icon, onPressed: open);
  }
}

class PendingHandoffScreen extends ConsumerWidget {
  const PendingHandoffScreen({super.key, this.initialRole});
  final String? initialRole;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roles = ref.watch(handoffRolesProvider);
    if (roles.isEmpty) return Scaffold(appBar: AppBar(title: const Text('Entregas pendientes')));
    final index = roles.indexWhere((role) => role.name == initialRole);
    return DefaultTabController(
      length: roles.length,
      initialIndex: index < 0 ? 0 : index,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Entregas pendientes'),
          bottom: TabBar(
            tabs: [
              for (final role in roles) Tab(text: role == HandoffRole.buyer ? 'Compras' : 'Ventas'),
            ],
          ),
        ),
        body: TabBarView(
          children: [for (final role in roles) _PendingList(key: ValueKey(role), role: role)],
        ),
      ),
    );
  }
}

class _PendingList extends ConsumerStatefulWidget {
  const _PendingList({super.key, required this.role});
  final HandoffRole role;
  @override
  ConsumerState<_PendingList> createState() => _PendingListState();
}

class _PendingListState extends ConsumerState<_PendingList> {
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final provider = pendingHandoffProvider((widget.role, _page));
    return ref
        .watch(provider)
        .when(
          loading: () => ListView(children: List.generate(4, (_) => const ListRowSkeleton())),
          error: (error, _) => EmptyState(
            icon: Icons.sync_problem_outlined,
            title: 'No se pudieron cargar las entregas',
            message: error.toString(),
            actionText: 'Reintentar',
            onAction: () => ref.invalidate(provider),
          ),
          data: (page) => RefreshIndicator(
            onRefresh: () => ref.refresh(provider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.margin),
              children: [
                if (page.data.isEmpty) const ListTile(title: Text('No tienes entregas pendientes')),
                for (final item in page.data)
                  Card(
                    child: ListTile(
                      title: Text(item.title),
                      subtitle: Text(
                        [
                          if (item.counterpartName.isNotEmpty) item.counterpartName,
                          switch (item.missing) {
                            'SELLER' => 'Falta confirmar la entrega',
                            'BUYER' => 'Falta confirmar la recepción',
                            _ => 'Faltan ambas confirmaciones',
                          },
                        ].join('\n'),
                      ),
                      onTap: () => context.push(
                        '/orders/${item.id}${widget.role == HandoffRole.seller ? '?as=seller' : ''}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Abrir chat',
                        icon: const Icon(Icons.chat_bubble_outline),
                        onPressed: item.chatId == null
                            ? null
                            : () => openChat(
                                context,
                                ref,
                                chatId: item.chatId,
                                counterpartId: '',
                                counterpartName: item.counterpartName,
                                orderId: item.id,
                                asSeller: widget.role == HandoffRole.seller,
                              ),
                      ),
                    ),
                  ),
                if (_page > 1 || _page * page.limit < page.total)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: _page > 1 ? () => setState(() => _page--) : null,
                        child: const Text('Anterior'),
                      ),
                      TextButton(
                        onPressed: _page * page.limit < page.total
                            ? () => setState(() => _page++)
                            : null,
                        child: const Text('Siguiente'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
  }
}
