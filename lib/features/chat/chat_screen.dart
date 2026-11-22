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
import 'domain/models/chat_session_model.dart';
import '../../core/widgets/app_drawer.dart';

class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(chatSessionsLoaderProvider); // API: GET /chat/sessions al abrir
    final authState = ref.watch(authProvider);
    final isSeller = authState is AuthAuthenticated &&
        (authState.activeRole == AppRole.seller || authState.activeRole == AppRole.storeManager);

    return Scaffold(
      drawer: const AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Mensajes',
          style: AppTypography.textTheme.headlineMedium?.copyWith(color: AppColors.textPrimary),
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
      body: isSeller ? const _SellerChatView() : const _BuyerChatView(),
    );
  }
}

class _BuyerChatView extends ConsumerWidget {
  const _BuyerChatView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chats = ref.watch(modeChatsProvider);

    if (chats.isEmpty) {
      return EmptyState(
        icon: Icons.chat_bubble_outline,
        title: 'Sin conversaciones',
        message: 'Cuando escribas a una tienda desde un producto, la conversación aparecerá aquí.',
        actionText: 'Explorar productos',
        onAction: () => context.go('/home'),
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
        return _ChatTile(chat: chats[index]);
      },
    );
  }
}

class _SellerChatView extends ConsumerWidget {
  const _SellerChatView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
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
                Tab(text: 'Nuevos'),
                Tab(text: 'Negociando'),
                Tab(text: 'Concretadas'),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [
                _SellerChatList(tab: SellerChatTab.nuevos),
                _SellerChatList(tab: SellerChatTab.negociacion),
                _SellerChatList(tab: SellerChatTab.concretadas),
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

  const _SellerChatList({required this.tab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chats = ref.watch(sellerChatsByTabProvider(tab));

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
        return _ChatTile(chat: chats[index]);
      },
    );
  }
}

class _ChatTile extends StatelessWidget {
  final ChatSessionModel chat;

  const _ChatTile({required this.chat});

  @override
  Widget build(BuildContext context) {
    final bool hasUnread = chat.unread > 0;
    final bool isDisputa = chat.stage == ChatStage.cerradoDisputa;

    return Container(
      color: AppColors.surface,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        leading: CircleAvatar(
          radius: 28,
          backgroundColor: AppColors.primary, // Mock color
          child: Text(
            chat.counterpartName.isNotEmpty ? chat.counterpartName.substring(0, 1).toUpperCase() : '?',
            style: const TextStyle(
              color: AppColors.surface,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
        ),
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
                  ChatFilter.preview(chat.preview),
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
