// GENERADO por tool/gen (openapi del back, 2026-10-22). No editar a mano:
// regenerar si cambia el backend.
//
// Los notifiers llaman a estos métodos cuando `AppEnv.useApi` es true
// (modo demo apagado en el menú ☰). En modo demo no se usan.

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../constants/app_enums.dart';
import '../../constants/enum_codec.dart';
import '../api_client.dart';
import '../api_endpoints.dart';
import '../dto/dto.dart';
import '../json_utils.dart';

final productsApiProvider = Provider<ProductsApi>((ref) => ProductsApi(ref.watch(apiClientProvider)));

/// Products — products.
class ProductsApi {
  ProductsApi(this._api);
  final ApiClient _api;

  /// Buscar / listar productos del catálogo
  ///
  /// `GET /products` — acceso: público (sin token).
  /// Respuesta: `ProductSearchResponseDto`.
  Future<ProductSearchResponseDto> searchProducts({String? audience, String? q, BolivianDepartment? department, String? city, String? categoryId, String? subcategoryId, String? sellerId, int? page, int? limit, String? cursor, String? sort, Options? options}) async => ProductSearchResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.productsSearchProducts, query: {if (audience != null) 'audience': audience, 'q': q, 'department': department?.api, 'city': city, 'categoryId': categoryId, 'subcategoryId': subcategoryId, 'sellerId': sellerId, 'page': page, 'limit': limit, 'cursor': cursor, 'sort': sort}, options: options)));

  /// Publicar un producto
  ///
  /// `POST /products` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `OwnerProductDto`.
  Future<OwnerProductDto> createProduct(CreateProductDto body, {Options? options}) async => OwnerProductDto.fromJson(asJson(await _api.send(ApiEndpoints.productsCreateProduct, data: body.toJson(), options: options)));

  /// Mis productos (todos los estados)
  ///
  /// `GET /products/mine` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `MyProductsResponseDto`.
  Future<MyProductsResponseDto> getMyProducts({ProductStatus? status, int? page, int? limit, Options? options}) async => MyProductsResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.productsGetMyProducts, query: {'status': status?.api, 'page': page, 'limit': limit}, options: options)));

  /// Detalle de un producto
  ///
  /// `GET /products/{id}` — acceso: público (sin token).
  /// Respuesta: `ProductDetailDto`.
  Future<ProductDetailDto> getProductById(String id, {Options? options}) async => ProductDetailDto.fromJson(asJson(await _api.send(ApiEndpoints.productsGetProductById(id), options: options)));

  /// Editar mi producto
  ///
  /// `PATCH /products/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `OwnerProductDto`.
  Future<OwnerProductDto> updateProduct(String id, UpdateProductDto body, {Options? options}) async => OwnerProductDto.fromJson(asJson(await _api.send(ApiEndpoints.productsUpdateProduct(id), data: body.toJson(), options: options)));

  /// Eliminar mi producto
  ///
  /// `DELETE /products/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `ProductWithSubcategoryDto`.
  Future<ProductWithSubcategoryDto> deleteProduct(String id, {Options? options}) async => ProductWithSubcategoryDto.fromJson(asJson(await _api.send(ApiEndpoints.productsDeleteProduct(id), options: options)));

  /// Reindexar el catálogo en MeiliSearch
  ///
  /// `POST /products/reindex` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `MessageResponseDto`.
  Future<MessageResponseDto> reindexAllProducts({Options? options}) async => MessageResponseDto.fromJson(asJson(await _api.send(ApiEndpoints.productsReindexAllProducts, options: options)));

  /// Pausar o reactivar mi producto
  ///
  /// `PATCH /products/{id}/status` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `SELLER`.
  /// Respuesta: `ProductWithSubcategoryDto`.
  Future<ProductWithSubcategoryDto> updateStatus(String id, UpdateProductStatusDto body, {Options? options}) async => ProductWithSubcategoryDto.fromJson(asJson(await _api.send(ApiEndpoints.productsUpdateStatus(id), data: body.toJson(), options: options)));
}
