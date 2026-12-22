import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../features/catalog/presentation/models/catalog_mock_data.dart';
import '../../features/chat/domain/models/chat_session_model.dart';
import '../../features/reviews/domain/review_model.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../config/app_env.dart';
import '../constants/app_enums.dart';
import '../error/app_exception.dart';
import '../mock/mock_seeds.dart';
import '../network/api/reviews_api.dart';
import '../network/api_call.dart';
import '../network/dto/dto.dart';
import '../network/mappers/social_dto_mappers.dart';
import 'catalog_provider.dart';
import 'chat_provider.dart';
import 'orders_provider.dart';

/// Reseñas. Demo: semillas en memoria. API:
/// - `GET /reviews/product/:id`, `GET /reviews/seller/:id` (públicas).
/// - `GET /reviews/mine`, `POST /reviews/order/:orderId`, `PATCH /reviews/:id`,
///   `DELETE /reviews/mine/:id` (comprador).
/// - `POST /reviews/:id/reply` (tienda).
/// Las listas públicas no traen la orden: esas reseñas quedan con un
/// `orderId` de relleno (`pub:<id>`) hasta que llegue la versión completa.
class ReviewsNotifier extends StateNotifier<List<Review>> {
  ReviewsNotifier(this._ref, {bool loggedIn = false}) : super(AppEnv.useMock ? MockSeeds.reviews() : const []) {
    if (AppEnv.useApi && loggedIn) loadMine();
  }

  final Ref _ref;

  ReviewsApi get _api => _ref.read(reviewsApiProvider);

  static bool _placeholder(String orderId) => orderId.startsWith('pub:');

  /// Inserta o combina por id sin perder los datos que una lista sí trae.
  void _merge(List<Review> incoming) {
    if (incoming.isEmpty || !mounted) return;
    final byId = {for (final r in state) r.id: r};
    for (final r in incoming) {
      final old = byId[r.id];
      final isPublic = _placeholder(r.orderId);
      byId[r.id] = old == null
          ? r
          : Review(
              id: r.id,
              orderId: isPublic ? old.orderId : r.orderId,
              productId: r.productId.isNotEmpty ? r.productId : old.productId,
              productTitle: r.productTitle.isNotEmpty ? r.productTitle : old.productTitle,
              sellerId: r.sellerId.isNotEmpty ? r.sellerId : old.sellerId,
              authorId: r.authorId.isNotEmpty ? r.authorId : old.authorId,
              authorName: r.authorName.isNotEmpty ? r.authorName : old.authorName,
              authorAvatarUrl: isPublic ? r.authorAvatarUrl : old.authorAvatarUrl,
              rating: r.rating,
              comment: r.comment,
              createdAt: r.createdAt,
              sellerReply: r.sellerReply ?? old.sellerReply,
            );
    }
    state = byId.values.toList();
  }

  Review _public(PublicReviewDto r, {String productId = '', String productTitle = '', String sellerId = ''}) => Review(
        id: r.id,
        orderId: 'pub:${r.id}',
        productId: productId,
        productTitle: productTitle,
        sellerId: sellerId,
        authorId: '',
        authorName: r.buyer.user.displayName,
        authorAvatarUrl: r.buyer.user.profilePictureUrl,
        rating: r.rating,
        comment: r.comment ?? '',
        createdAt: r.createdAt,
        sellerReply: r.sellerReply,
      );

  /// GET /reviews/product/:productId.
  Future<void> loadProduct(String productId) async {
    if (AppEnv.useMock) return;
    try {
      final page = await _api.getProductReviews(productId, page: 1, limit: 50);
      final product = _ref.read(productByIdProvider(productId));
      _merge([
        for (final r in page.items)
          _public(r, productId: productId, productTitle: product?.title ?? '', sellerId: product?.sellerId ?? ''),
      ]);
    } catch (_) {}
  }

  /// GET /reviews/seller/:sellerId.
  Future<void> loadSeller(String sellerId) async {
    if (AppEnv.useMock) return;
    try {
      final page = await _api.getSellerReviews(sellerId, page: 1, limit: 50);
      _merge([for (final r in page.items) _public(r, sellerId: sellerId)]);
    } catch (_) {}
  }

  /// GET /reviews/mine.
  Future<void> loadMine() async {
    if (AppEnv.useMock) return;
    try {
      final auth = _ref.read(authProvider);
      final name = auth is AuthAuthenticated ? auth.name : 'Yo';
      final list = await _api.getMyReviews();
      _merge([for (final r in list) r.toDomain(authorId: currentBuyerKey, authorName: name)]);
    } catch (_) {}
  }

  /// POST /reviews/order/:orderId (una por pedido) o PATCH /reviews/:id si
  /// ya existe. Devuelve el error o null.
  Future<String?> upsert(Review review) async {
    if (AppEnv.useApi) {
      final exists = state.any((r) => r.id == review.id && r.orderId == review.orderId);
      final error = await apiTry(() async {
        if (exists) {
          await _api.updateReview(review.id, UpdateReviewDto(rating: review.rating, comment: review.comment.trim().isEmpty ? null : review.comment.trim()));
        } else {
          await _api.createReview(review.orderId, createReviewDtoFrom(review));
        }
      });
      if (error == null) {
        await loadMine();
        if (review.productId.isNotEmpty) await loadProduct(review.productId);
      }
      return error;
    }
    final exists = state.any((r) => r.orderId == review.orderId);
    state = exists
        ? [for (final r in state) r.orderId == review.orderId ? review : r]
        : [review, ...state];
    return null;
  }

  Future<String> createChatReview(String chatId, int rating, String comment) async {
    final text = comment.trim();
    if (AppEnv.useApi) {
      try {
        final review = await _api.createChatReview(
          chatId,
          CreateReviewDto(rating: rating, comment: text.isEmpty ? null : text),
        );
        if (mounted) {
          _ref.invalidate(chatSessionDetailProvider(chatId));
          _ref.invalidate(storeReviewPageProvider);
          _ref.invalidate(myReviewsLoaderProvider);
        }
        return review.id;
      } on AppException catch (error) {
        if (mounted && (error.statusCode == 400 || error.statusCode == 409)) {
          _ref.invalidate(chatSessionDetailProvider(chatId));
        }
        rethrow;
      }
    }

    final chats = _ref.read(chatSessionsProvider.notifier);
    final chat = chats.byId(chatId);
    if (chat == null || chat.myRole != ChatRole.buyer) {
      throw ValidationException('Solo el comprador puede calificar esta compra');
    }
    if (chat.reviewId != null) {
      throw ServerException('Ya calificaste esta compra', statusCode: 409);
    }
    if (!chat.canReview) {
      throw ValidationException('Todavía no puedes calificar esta compra');
    }
    if (rating < 1 || rating > 5 || text.runes.length > 500) {
      throw ValidationException('Elige de 1 a 5 estrellas y escribe hasta 500 caracteres');
    }
    final auth = _ref.read(authProvider);
    final review = Review(
      id: 'review-$chatId',
      orderId: '',
      productId: chat.productId ?? '',
      productTitle: chat.productTitle,
      sellerId: chat.counterpartId,
      authorId: currentBuyerKey,
      authorName: auth is AuthAuthenticated ? auth.name : 'Comprador',
      rating: rating,
      comment: text,
      createdAt: DateTime.now(),
    );
    chats.recordMockReview(chatId, review.id);
    _ref.invalidate(chatSessionDetailProvider(chatId));
    _merge([review]);
    return review.id;
  }

  /// DELETE /reviews/mine/:id (el comprador ya no podrá volver a reseñar
  /// esa orden).
  Future<String?> remove(String id) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.removeMyReview(id));
      if (error == null) state = state.where((r) => r.id != id).toList();
      return error;
    }
    state = state.where((r) => r.id != id).toList();
    return null;
  }

  /// POST /reviews/:id/reply: respuesta pública de la tienda.
  Future<String?> reply(String id, String text) async {
    if (AppEnv.useApi) {
      final error = await apiTry(() => _api.replyToReview(id, SellerReplyDto(reply: text)));
      if (error != null) return error;
    }
    state = [for (final r in state) r.id == id ? r.copyWith(sellerReply: text) : r];
    return null;
  }
}

final reviewsProvider = StateNotifierProvider<ReviewsNotifier, List<Review>>((ref) {
  final scope = ref.watch(sessionScopeProvider);
  return ReviewsNotifier(ref, loggedIn: scope != null);
});

/// API: piden las reseñas al abrir el producto o la tienda (en demo nada).
final _productReviewsLoader = FutureProvider.autoDispose.family<void, String>(
  (ref, productId) => ref.read(reviewsProvider.notifier).loadProduct(productId),
);
final _sellerReviewsLoader = FutureProvider.autoDispose.family<void, String>(
  (ref, sellerId) => ref.read(reviewsProvider.notifier).loadSeller(sellerId),
);

/// «Mis reseñas» al abrir la pantalla.
final myReviewsLoaderProvider = FutureProvider.autoDispose<void>((ref) => ref.read(reviewsProvider.notifier).loadMine());

final productReviewsProvider = Provider.family<List<Review>, String>((ref, productId) {
  if (AppEnv.useApi) ref.watch(_productReviewsLoader(productId));
  final list = ref.watch(reviewsProvider).where((r) => r.productId == productId).toList();
  list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
});

final sellerReviewsProvider = Provider.family<List<Review>, String>((ref, sellerId) {
  if (AppEnv.useApi) ref.watch(_sellerReviewsLoader(sellerId));
  final list = ref.watch(reviewsProvider).where((r) => r.sellerId == sellerId).toList();
  list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
});

/// Reseñas que escribió el usuario logueado.
final myReviewsProvider = Provider<List<Review>>((ref) {
  final me = currentBuyerKey;
  final list = ref.watch(reviewsProvider).where((r) => r.authorId == me).toList();
  list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return list;
});

/// Reseñas que recibió la tienda del usuario logueado.
final receivedReviewsProvider = Provider<List<Review>>((ref) {
  return ref.watch(sellerReviewsProvider(CatalogMockData.currentSellerId));
});

final reviewForOrderProvider = Provider.family<Review?, String>((ref, orderId) {
  for (final r in ref.watch(reviewsProvider)) {
    if (r.orderId == orderId) return r;
  }
  return null;
});

/// Órdenes cuya reseña el comprador eliminó: el backend no deja volver a
/// reseñarlas.
final deletedReviewOrderIdsProvider = StateProvider<Set<String>>((ref) => const {});

/// Pedidos del usuario que ya se pueden reseñar (pago RELEASED_TO_SELLER)
/// y todavía no tienen reseña. Una reseña por orden, para siempre.
final pendingReviewOrdersProvider = Provider<List<Order>>((ref) {
  final reviewed = {
    ...ref.watch(reviewsProvider).map((r) => r.orderId),
    ...ref.watch(deletedReviewOrderIdsProvider),
  };
  return ref
      .watch(myPurchasesProvider)
      .where((o) => o.paymentStatus == PaymentStatus.releasedToSeller && !reviewed.contains(o.id))
      .toList();
});

/// Promedio y cantidad de reseñas de un producto.
final productRatingProvider = Provider.family<(double, int), String>((ref, productId) {
  final list = ref.watch(productReviewsProvider(productId));
  if (list.isEmpty) return (0, 0);
  final avg = list.fold<int>(0, (s, r) => s + r.rating) / list.length;
  return (avg, list.length);
});

final storeReviewPageProvider=FutureProvider.autoDispose.family<({List<Review> items,bool more}),({String id,int page})>((ref,key)async{
 final notifier=ref.watch(reviewsProvider.notifier);
 final result=await notifier._api.getSellerReviews(key.id,page:key.page,limit:20);
 return (items:[for(final r in result.items)notifier._public(r,sellerId:key.id)],more:result.items.isNotEmpty && key.page*20<result.totalReviews);
});
