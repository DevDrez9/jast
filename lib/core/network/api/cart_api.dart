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

final cartApiProvider = Provider<CartApi>((ref) => CartApi(ref.watch(apiClientProvider)));

/// Cart — cart.
class CartApi {
  CartApi(this._api);
  final ApiClient _api;

  /// Ver mi carrito
  ///
  /// `GET /cart` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `CartDetailDto`.
  Future<CartDetailDto> getCart({Options? options}) async => CartDetailDto.fromJson(asJson(await _api.send(ApiEndpoints.cartGetCart, options: options)));

  /// Agregar producto al carrito
  ///
  /// `POST /cart/items` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `CartItemEntity`.
  Future<CartItemEntity> addItem(AddCartItemDto body, {Options? options}) async => CartItemEntity.fromJson(asJson(await _api.send(ApiEndpoints.cartAddItem, data: body.toJson(), options: options)));

  /// Cambiar la cantidad de un ítem del carrito
  ///
  /// `PATCH /cart/items/{itemId}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `CartItemEntity`.
  Future<CartItemEntity> updateItem(String itemId, UpdateCartItemDto body, {Options? options}) async => CartItemEntity.fromJson(asJson(await _api.send(ApiEndpoints.cartUpdateItem(itemId), data: body.toJson(), options: options)));

  /// Quitar un ítem del carrito
  ///
  /// `DELETE /cart/items/{itemId}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `CartItemEntity`.
  Future<CartItemEntity> removeItem(String itemId, {Options? options}) async => CartItemEntity.fromJson(asJson(await _api.send(ApiEndpoints.cartRemoveItem(itemId), options: options)));

  /// Cotizar el carrito (productos + envío) antes de generar el QR
  ///
  /// `POST /cart/quote` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `CheckoutQuoteResponseDto`.
  Future<CheckoutQuoteResponseDto> quote(CheckoutCartDto body, {Options? options}) async => CheckoutQuoteResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.cartQuote, data: body.toJson(), options: options)));

  /// Checkout del carrito: un solo QR con todo (productos + envío)
  ///
  /// `POST /cart/checkout` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `BUYER`.
  /// Respuesta: `CheckoutResponseDto`.
  Future<CheckoutResponseDto> checkout(CheckoutCartDto body, {Options? options}) async => CheckoutResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.cartCheckout, data: body.toJson(), options: options)));
}
