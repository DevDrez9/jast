import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../../../core/auth/auth_state.dart';
import '../../../../core/config/app_env.dart';
import '../../../../core/constants/app_enums.dart';
import '../../../../core/network/api_call.dart';
import '../../../../core/providers/orders_provider.dart';
import '../../../../core/providers/reviews_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/review_model.dart';

/// Dejar o editar la reseña de un pedido entregado.
class LeaveReviewScreen extends ConsumerStatefulWidget {
  const LeaveReviewScreen({super.key, required String orderId})
      : orderId = orderId, chatId = null, storeName = null, productTitle = null;

  const LeaveReviewScreen.chat({
    super.key,
    required String chatId,
    required this.storeName,
    this.productTitle,
  }) : orderId = null, chatId = chatId;

  final String? orderId;
  final String? chatId;
  final String? storeName;
  final String? productTitle;

  @override
  ConsumerState<LeaveReviewScreen> createState() => _LeaveReviewScreenState();
}

class _LeaveReviewScreenState extends ConsumerState<LeaveReviewScreen> {
  int _stars = 0;
  final _commentController = TextEditingController();
  bool _saving = false;
  bool _prefilled = false;

  static const _hints = ['', 'Muy malo', 'Malo', 'Regular', 'Bueno', 'Excelente'];

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitChat(String chatId) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final reviewId = await ref.read(reviewsProvider.notifier).createChatReview(
        chatId, _stars, _commentController.text,
      );
      if (mounted) Navigator.of(context).pop(reviewId);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(apiErrorText(error))),
      );
    }
  }

  Future<void> _submit(Order order, Review? existing) async {
    setState(() => _saving = true);
    if (AppEnv.useMock) await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    final auth = ref.read(authProvider);
    final item = order.items.first;
    final error = await ref.read(reviewsProvider.notifier).upsert(
          Review(
            id: existing?.id ?? 'r${DateTime.now().millisecondsSinceEpoch}',
            orderId: order.id,
            productId: item.product.id,
            productTitle: item.product.title,
            sellerId: order.sellerId,
            authorId: currentBuyerKey,
            authorName: auth is AuthAuthenticated ? auth.name : 'Comprador',
            rating: _stars,
            comment: _commentController.text.trim(),
            createdAt: existing?.createdAt ?? DateTime.now(),
            sellerReply: existing?.sellerReply,
          ),
        );
    if (!mounted) return;
    if (error != null) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    context.pop();
    messenger.showSnackBar(
      SnackBar(content: Text(existing == null ? '¡Gracias! Tu reseña fue publicada' : 'Reseña actualizada')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatId = widget.chatId;
    if (chatId != null) {
      return PopScope<String>(
        canPop: !_saving,
        child: _form(
          title: 'Calificar a la tienda',
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.storeName ?? '', style: Theme.of(context).textTheme.titleMedium),
              if (widget.productTitle case final title? when title.isNotEmpty)
                Text(title, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          maxCommentLength: 500,
          submitText: 'Publicar reseña',
          onSubmit: () => _submitChat(chatId),
        ),
      );
    }

    final orderId = widget.orderId!;
    ref.watch(orderLoaderProvider(orderId)); // API: GET /orders/:id
    final order = ref.watch(orderByIdProvider(orderId));
    final existing = ref.watch(reviewForOrderProvider(orderId));

    if (!_prefilled && existing != null) {
      _prefilled = true;
      _stars = existing.rating;
      _commentController.text = existing.comment;
    }

    if (order == null || order.items.isEmpty || (existing == null && order.paymentStatus != PaymentStatus.releasedToSeller)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dejar reseña')),
        body: EmptyState(
          icon: Icons.rate_review_outlined,
          title: order == null ? 'Pedido no encontrado' : 'Todavía no puedes reseñar',
          message: 'No puedes reseñar una orden antes de que el pago haya sido liberado al vendedor.',
          actionText: 'Ver mis compras',
          onAction: () => context.push('/purchases'),
        ),
      );
    }

    final product = order.items.first.product;
    final textTheme = Theme.of(context).textTheme;

    return _form(
      title: existing == null ? 'Dejar reseña' : 'Editar reseña',
      maxCommentLength: 400,
      submitText: existing == null ? 'Publicar reseña' : 'Guardar cambios',
      onSubmit: () => _submit(order, existing),
      header: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: AppNetworkImage(url: product.coverImage, width: 56, height: 56, iconSize: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.labelLarge),
                Text(order.sellerName, style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _form({
    required String title,
    required Widget header,
    required int maxCommentLength,
    required String submitText,
    required VoidCallback onSubmit,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.margin),
        children: [
          header,
          const SizedBox(height: AppSpacing.xl),
          Text('¿Qué te pareció?', style: textTheme.headlineMedium, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i ${i == 1 ? 'estrella' : 'estrellas'}',
                  iconSize: 40,
                  onPressed: _saving ? null : () {
                    HapticFeedback.selectionClick();
                    setState(() => _stars = i);
                  },
                  icon: AnimatedScale(
                    scale: i <= _stars ? 1.0 : 0.9,
                    duration: AppMotion.fast,
                    curve: AppMotion.easeOut,
                    child: Icon(
                      i <= _stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: i <= _stars ? AppColors.star : AppColors.border,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(
            height: 20,
            child: Text(
              _hints[_stars],
              textAlign: TextAlign.center,
              style: textTheme.labelMedium?.copyWith(color: AppColors.textTertiary),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Cuéntale a otros compradores (opcional)', style: textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          TextField(
            controller: _commentController,
            maxLines: 4,
            maxLength: maxCommentLength,
            enabled: !_saving,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: '¿Llegó como esperabas? ¿Cómo fue la atención del vendedor?',
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(AppSpacing.margin, AppSpacing.md, AppSpacing.margin, AppSpacing.md),
        child: SafeArea(
          top: false,
          child: PrimaryButton(
            text: submitText,
            isLoading: _saving,
            onPressed: _stars > 0 ? onSubmit : null,
          ),
        ),
      ),
    );
  }
}
