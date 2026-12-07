import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/providers/reviews_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../support/presentation/screens/report_issue_screen.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/review_model.dart';
import '../widgets/reviews_list_widget.dart';

/// Reseñas del usuario: por escribir, publicadas y (si vende) recibidas.
class MyReviewsScreen extends ConsumerWidget {
  const MyReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(myReviewsLoaderProvider); // API: GET /reviews/mine
    final pending = ref.watch(pendingReviewOrdersProvider);
    final mine = ref.watch(myReviewsProvider);
    final received = ref.watch(receivedReviewsProvider);
    final auth = ref.watch(authProvider);
    final isSeller = auth is AuthAuthenticated && auth.isSeller;

    final tabs = <Tab>[
      Tab(text: 'Por escribir (${pending.length})'),
      Tab(text: 'Publicadas (${mine.length})'),
      if (isSeller) Tab(text: 'Recibidas (${received.length})'),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis reseñas'),
          bottom: TabBar(isScrollable: isSeller, tabAlignment: isSeller ? TabAlignment.start : null, tabs: tabs),
        ),
        body: TabBarView(
          children: [
            _PendingTab(orders: pending),
            _PublishedTab(reviews: mine),
            if (isSeller) _ReceivedTab(reviews: received),
          ],
        ),
      ),
    );
  }
}

class _PendingTab extends StatelessWidget {
  const _PendingTab({required this.orders});
  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return EmptyState(
        icon: Icons.rate_review_outlined,
        title: 'Nada por reseñar',
        message: 'Cuando recibas un pedido podrás contar cómo te fue.',
        actionText: 'Ver mis compras',
        onAction: () => context.push('/purchases'),
      );
    }
    final textTheme = Theme.of(context).textTheme;
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.margin),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, i) {
        final o = orders[i];
        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: AppNetworkImage(url: o.coverImage, width: 56, height: 56, iconSize: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(o.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.labelLarge),
                    Text(
                      '${o.sellerName} · ${formatDate(o.createdAt)}',
                      style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context.push('/reviews/leave/${o.id}'),
                child: const Text('Reseñar'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PublishedTab extends ConsumerWidget {
  const _PublishedTab({required this.reviews});
  final List<Review> reviews;

  Future<void> _delete(BuildContext context, WidgetRef ref, Review r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar reseña?'),
        content: const Text('Solo se permite una reseña por pedido: no podrás volver a escribirla.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorDark),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      HapticFeedback.mediumImpact();
      final error = await ref.read(reviewsProvider.notifier).remove(r.id);
      if (error != null) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
        return;
      }
      // Una reseña por orden para siempre, aunque se elimine.
      ref.read(deletedReviewOrderIdsProvider.notifier).state = {
        ...ref.read(deletedReviewOrderIdsProvider),
        r.orderId,
      };
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (reviews.isEmpty) {
      return const EmptyState(
        icon: Icons.star_outline_rounded,
        title: 'Aún no publicaste reseñas',
        message: 'Tus reseñas ayudan a otros compradores a elegir mejor.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.margin),
      itemCount: reviews.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, i) {
        final r = reviews[i];
        return ReviewTile(
          review: r,
          showProduct: true,
          trailing: PopupMenuButton<String>(
            tooltip: 'Opciones',
            onSelected: (v) {
              if (v == 'edit') context.push('/reviews/leave/${r.orderId}');
              if (v == 'delete') _delete(context, ref, r);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Editar')),
              PopupMenuItem(value: 'delete', child: Text('Eliminar')),
            ],
          ),
        );
      },
    );
  }
}

class _ReceivedTab extends ConsumerWidget {
  const _ReceivedTab({required this.reviews});
  final List<Review> reviews;

  Future<void> _reply(BuildContext context, WidgetRef ref, Review r) async {
    final controller = TextEditingController(text: r.sellerReply ?? '');
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.margin,
          0,
          AppSpacing.margin,
          MediaQuery.viewInsetsOf(ctx).bottom + AppSpacing.margin,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Responder a ${r.authorName}', style: Theme.of(ctx).textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Tu respuesta es pública'),
            ),
            const SizedBox(height: AppSpacing.md),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
              child: const Text('Publicar respuesta'),
            ),
          ],
        ),
      ),
    );
    if (text != null && text.isNotEmpty) {
      final error = await ref.read(reviewsProvider.notifier).reply(r.id, text);
      if (error != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (reviews.isEmpty) {
      return const EmptyState(
        icon: Icons.storefront_outlined,
        title: 'Tu tienda aún no tiene reseñas',
        message: 'Aparecerán aquí cuando tus compradores reciban sus pedidos.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.margin),
      itemCount: reviews.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, i) {
        final r = reviews[i];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReviewTile(review: r, showProduct: true),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // POST /support con entityType REVIEW (vendedor de la reseña).
                TextButton.icon(
                  onPressed: () => context.push('/support/report', extra: ReportTarget.review(r.id)),
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  style: TextButton.styleFrom(foregroundColor: AppColors.textTertiary),
                  label: const Text('Reportar'),
                ),
                // El vendedor responde una sola vez (POST /reviews/:id/reply).
                if (r.sellerReply == null)
                  TextButton.icon(
                    onPressed: () => _reply(context, ref, r),
                    icon: const Icon(Icons.reply, size: 18),
                    label: const Text('Responder'),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
