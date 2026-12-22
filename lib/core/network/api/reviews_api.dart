// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
//
// Los notifiers llaman a estos métodos cuando `AppEnv.useApi` es true
// (modo demo apagado en el menú ☰). En modo demo no se usan.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/dto.dart';
import '../json_utils.dart';

final reviewsApiProvider = Provider<ReviewsApi>((ref) => ReviewsApi(ref.watch(apiClientProvider)));

/// Reviews — reviews.
class ReviewsApi {
  ReviewsApi(this._api);
  final ApiClient _api;

  Future<ReviewEntity> createChatReview(String sessionId, CreateReviewDto body) async =>
      ReviewEntity.fromJson(asJson(await _api.send(
        ApiEndpoints.reviewsCreateChatReview(sessionId),
        data: body.toJson(),
      )));

  /// Reseñar una compra
  ///
  /// `POST /reviews/order/{orderId}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `ReviewEntity`.
  Future<ReviewEntity> createReview(String orderId, CreateReviewDto body, {Options? options}) async => ReviewEntity.fromJson(asJson(await _api.send(ApiEndpoints.reviewsCreateReview(orderId), data: body.toJson(), options: options)));

  /// Reseñas de un producto + promedio
  ///
  /// `GET /reviews/product/{productId}` — acceso: público (sin token).
  /// Respuesta: `ReviewListResponseDto`.
  Future<ReviewListResponseDto> getProductReviews(String productId, {int? page, int? limit, Options? options}) async => ReviewListResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.reviewsGetProductReviews(productId), query: {'page': page, 'limit': limit}, options: options)));

  /// Reseñas de una tienda (vendedor) + promedio
  ///
  /// `GET /reviews/seller/{sellerId}` — acceso: público (sin token).
  /// Respuesta: `ReviewListResponseDto`.
  Future<ReviewListResponseDto> getSellerReviews(String sellerId, {int? page, int? limit, Options? options}) async => ReviewListResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.reviewsGetSellerReviews(sellerId), query: {'page': page, 'limit': limit}, options: options)));

  /// Mis reseñas
  ///
  /// `GET /reviews/mine` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `MyReviewDto[]`.
  Future<List<MyReviewDto>> getMyReviews({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.reviewsGetMyReviews, options: options))) MyReviewDto.fromJson(e)];

  /// Editar mi reseña
  ///
  /// `PATCH /reviews/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `ReviewEntity`.
  Future<ReviewEntity> updateReview(String id, UpdateReviewDto body, {Options? options}) async => ReviewEntity.fromJson(asJson(await _api.send(ApiEndpoints.reviewsUpdateReview(id), data: body.toJson(), options: options)));

  /// Ocultar una reseña (moderación)
  ///
  /// `DELETE /reviews/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `ReviewEntity`.
  Future<ReviewEntity> hideReview(String id, {Options? options}) async => ReviewEntity.fromJson(asJson(await _api.send(ApiEndpoints.reviewsHideReview(id), options: options)));

  /// Responder una reseña recibida (vendedor)
  ///
  /// `POST /reviews/{id}/reply` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `ReviewEntity`.
  Future<ReviewEntity> replyToReview(String id, SellerReplyDto body, {Options? options}) async => ReviewEntity.fromJson(asJson(await _api.send(ApiEndpoints.reviewsReplyToReview(id), data: body.toJson(), options: options)));

  /// Eliminar mi reseña (soft delete)
  ///
  /// `DELETE /reviews/mine/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `ReviewEntity`.
  Future<ReviewEntity> removeMyReview(String id, {Options? options}) async => ReviewEntity.fromJson(asJson(await _api.send(ApiEndpoints.reviewsRemoveMyReview(id), options: options)));
}
