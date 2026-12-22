import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_state.dart';
import '../../core/constants/app_enums.dart';
import '../../core/providers/chat_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/skeleton.dart';
import 'chat_avatar.dart';
import 'domain/models/chat_session_model.dart';
import '../../core/widgets/app_drawer.dart';

class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final isSeller = authState is AuthAuthenticated &&
        (authState.activeRole == AppRole.seller || authState.activeRole == AppRole.storeManager);
    final buyer = authState is AuthAuthenticated && authState.activeRole == AppRole.buyer
        ? authState : null;
    final title = Text(
      'Mensajes',
      style: AppTypography.textTheme.headlineMedium?.copyWith(color: AppColors.textPrimary),
    );

    return Scaffold(
      drawer: const AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const _ArchivedChats(),
            )),
            icon: const Icon(Icons.archive_outlined),
            label: const Text('Archivados'),
          ),
        ],
        title: buyer == null ? title : Row(
          children: [
            ChatAvatar(name: buyer.name, url: buyer.profilePictureUrl, radius: 16),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title,
                  Text(
                    buyer.name,
                    style: AppTypography.textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.surface,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: AppColors.border,
            height: 1.0,
          ),
        ),
      ),
      body: Column(
        children: [
          const _StoreChatsNotice(),
          Expanded(child: _ChatStageView(asStore: isSeller)),
        ],
      ),
    );
  }
}

/// En modo «Comprar» los chats de la tienda no se listan: aviso para ir a ellos.
class _StoreChatsNotice extends ConsumerWidget {
  const _StoreChatsNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(hiddenStoreChatsProvider);
    if (store == null) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.primaryLight,
      child: ListTile(
        leading: const Icon(Icons.storefront_outlined, color: AppColors.primaryDark),
        title: Text(
          'Mensajes de tu tienda',
          style: textTheme.titleMedium?.copyWith(color: AppColors.primaryDark),
        ),
        subtitle: Text(
          switch (store.unread) {
            0 => 'Cambia a modo tienda para verlos',
            1 => 'Tienes 1 chat sin leer',
            final n => 'Tienes $n chats sin leer',
          },
          style: textTheme.bodyMedium?.copyWith(color: AppColors.primaryDark),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.primaryDark),
        onTap: () => ref.read(authProvider.notifier).setRole(store.role),
      ),
    );
  }
}

class _ChatStageView extends ConsumerWidget {
  const _ChatStageView({required this.asStore});
  final bool asStore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      animationDuration: Duration.zero,
      child: Column(
        children: [
          Container(
            color: AppColors.surface,
            child: const TabBar(
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              // Con «En negociación» las tres pestañas no entran en 360 dp.
              labelPadding: EdgeInsets.symmetric(horizontal: 8),
              tabs: [
                Tab(text: 'Nuevo'),
                Tab(text: 'Negociando'),
                Tab(text: 'Concretado'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _SellerChatList(tab: SellerChatTab.nuevos, asStore: asStore),
                _SellerChatList(tab: SellerChatTab.negociacion, asStore: asStore),
                _SellerChatList(tab: SellerChatTab.concretadas, asStore: asStore),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SellerChatList extends ConsumerWidget {
  final SellerChatTab tab;

  const _SellerChatList({required this.tab, required this.asStore});
  final bool asStore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chats = ref.watch(sellerChatsByTabProvider(tab));
    final loader = ref.watch(chatSessionsLoaderProvider); // API: GET /chat/sessions al abrir

    if (chats.isEmpty && loader.isLoading) {
      return ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: const [ListRowSkeleton(), ListRowSkeleton(), ListRowSkeleton()],
      );
    }
    if (chats.isEmpty && loader.hasError) {
      return ErrorState.fromError(
        loader.error!,
        onRetry: () => ref.invalidate(chatSessionsLoaderProvider),
      );
    }

    if (chats.isEmpty && !asStore && tab == SellerChatTab.nuevos) {
      return EmptyState(
        icon: Icons.chat_bubble_outline,
        title: 'Sin conversaciones nuevas',
        message: 'Abre la ficha de un producto para escribirle a la tienda.',
        actionText: 'Explorar productos',
        onAction: () => context.go('/home'),
      );
    }
    if (chats.isEmpty) {
      return Center(
        child: Text(
          tab.emptyText,
          style: AppTypography.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: chats.length,
      separatorBuilder: (context, index) => const Divider(
        color: AppColors.border,
        height: 1,
        thickness: 1,
        indent: 80,
      ),
      itemBuilder: (context, index) {
        return ChatTile(chat: chats[index]);
      },
    );
  }
}

class _ArchivedChats extends ConsumerWidget {
  const _ArchivedChats();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chats = ref.watch(modeChatsProvider).where((c) => c.archived).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Archivados')),
      body: ref.watch(archivedLoaderProvider).when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: TextButton(
          onPressed: () => ref.invalidate(archivedLoaderProvider),
          child: const Text('No se pudieron cargar. Reintentar'),
        )),
        data: (_) => chats.isEmpty
            ? const Center(child: Text('No tienes chats archivados'))
            : ListView.builder(itemCount: chats.length, itemBuilder: (_, i) => ChatTile(chat: chats[i])),
      ),
    );
  }
}

class ChatTile extends ConsumerWidget {
  final ChatSessionModel chat;

  const ChatTile({super.key, required this.chat});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> change(bool archive) async {
      final messenger = ScaffoldMessenger.of(context);
      final notifier = ref.read(chatSessionsProvider.notifier);
      final ok = await notifier.setArchived(chat.id, archive);
      if (!messenger.mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(
        content: Text(ok ? (archive ? 'Chat archivado' : 'Chat desarchivado') : 'No se pudo actualizar el chat'),
        action: !ok ? null : SnackBarAction(label: 'Deshacer', onPressed: () async {
          final restored = await notifier.setArchived(chat.id, !archive);
          if (!restored && messenger.mounted) {
            messenger.showSnackBar(const SnackBar(content: Text('No se pudo deshacer el cambio')));
          }
        }),
      ));
    }
    final bool hasUnread = chat.unread > 0;
    final bool isDisputa = chat.stage == ChatStage.cerradoDisputa;

    return Container(
      color: AppColors.surface,
      child: ListTile(
        onLongPress: () async {
          final confirmed = await showModalBottomSheet<bool>(
            context: context,
            builder: (sheet) => SafeArea(child: ListTile(
              leading: Icon(chat.archived ? Icons.unarchive_outlined : Icons.archive_outlined),
              title: Text(chat.archived ? 'Desarchivar' : 'Archivar'),
              onTap: () => Navigator.pop(sheet, true),
            )),
          );
          if (confirmed == true && context.mounted) await change(!chat.archived);
        },
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        leading: ChatAvatar(name: chat.counterpartName, url: chat.counterpartAvatarUrl, radius: 28),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                chat.counterpartName,
                style: AppTypography.textTheme.headlineMedium?.copyWith(
                  fontWeight: hasUnread ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              formatRelative(chat.lastMessageAt),
              style: AppTypography.textTheme.bodySmall?.copyWith(
                color: hasUnread ? AppColors.primary : AppColors.textSecondary,
                fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  chat.activeOffer != null
                      ? 'Tarjeta de venta activa'
                      : chat.isNew && chat.lastMessage.isEmpty
                          ? 'Consulta nueva' : ChatFilter.preview(chat.preview),
                  style: AppTypography.textTheme.bodyMedium?.copyWith(
                    color: hasUnread ? AppColors.textPrimary : AppColors.textSecondary,
                    fontWeight: hasUnread ? FontWeight.w600 : FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isDisputa)
                Container(
                  margin: const EdgeInsets.only(left: AppSpacing.sm),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Text(
                    'Disputa',
                    style: TextStyle(
                      color: AppColors.surface,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              if (hasUnread)
                Container(
                  margin: const EdgeInsets.only(left: AppSpacing.sm),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(AppRadius.full), // pill shape
                  ),
                  child: Text(
                    chat.unread.toString(),
                    style: const TextStyle(
                      color: AppColors.surface,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
        onTap: () {
          // Navigate to conversation
          context.push('/chat/conversation/${chat.id}', extra: chat.counterpartName);
        },
      ),
    );
  }
}
