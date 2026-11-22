import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../mock/fixtures/handoff_fixtures.dart';
import '../network/api/orders_api.dart';
import '../network/dto/pending_handoff.dart';
import 'chat_provider.dart';
import 'orders_provider.dart';

final handoffRolesProvider = Provider<List<HandoffRole>>((ref) {
  final user = ref.watch(authProvider);
  return [
    if (user is AuthAuthenticated && user.isBuyer) HandoffRole.buyer,
    if (user is AuthAuthenticated && (user.isSeller || user.isStoreManager)) HandoffRole.seller,
  ];
});

final pendingHandoffProvider = FutureProvider.autoDispose
    .family<PendingHandoffPageDto, (HandoffRole, int)>((ref, query) async {
      final (role, page) = query;
      if (AppEnv.useApi) return ref.watch(ordersApiProvider).pendingHandoff(role, page: page);
      final chats = ref.watch(chatSessionsProvider);
      final orders = ref
          .watch(ordersProvider)
          .where(
            (order) =>
                order.isCoordinated &&
                order.paymentStatus == PaymentStatus.heldInEscrow &&
                (role == HandoffRole.buyer ? order.buyerId == currentBuyerKey : order.showProfit),
          );
      return PendingHandoffPageDto.fromJson(
        pendingHandoffFixture(
          [
            for (final order in orders)
              {
                'id': order.id,
                'sellerDeliveredAt': order.sellerDeliveredAt?.toIso8601String(),
                'buyerConfirmedAt': order.buyerConfirmedAt?.toIso8601String(),
                'reviewRequestedAt': order.reviewRequestedAt?.toIso8601String(),
                'missing': order.sellerDeliveredAt == null
                    ? (order.buyerConfirmedAt == null ? 'BOTH' : 'SELLER')
                    : 'BUYER',
                'canRequestReview':
                    order.reviewRequestedAt == null &&
                    order.buyerConfirmedAt == null &&
                    (order.sellerDeliveredAt
                            ?.add(const Duration(days: 7))
                            .isBefore(DateTime.now()) ??
                        false),
                'chatId': chats
                    .where(
                      (chat) =>
                          chat.orderId == order.id ||
                          (chat.productId == order.items.first.product.id &&
                              chat.counterpartId == order.sellerId),
                    )
                    .firstOrNull
                    ?.id,
                'product': {'id': order.items.first.product.id, 'title': order.title},
                'counterpart': {
                  'displayName': role == HandoffRole.seller ? order.buyerName : order.sellerName,
                },
              },
          ],
          page,
          20,
        ),
      );
    });

final pendingHandoffTotalProvider = Provider<int>(
  (ref) => ref
      .watch(handoffRolesProvider)
      .fold(
        0,
        (total, role) => total + (ref.watch(pendingHandoffProvider((role, 1))).value?.total ?? 0),
      ),
);
