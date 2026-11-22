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

final categoriesApiProvider = Provider<CategoriesApi>((ref) => CategoriesApi(ref.watch(apiClientProvider)));

/// Categories — categories.
class CategoriesApi {
  CategoriesApi(this._api);
  final ApiClient _api;

  /// Listar categorías con sus subcategorías
  ///
  /// `GET /categories` — acceso: público (sin token).
  /// Respuesta: `CategoryWithSubcategoriesDto[]`.
  Future<List<CategoryWithSubcategoriesDto>> findAll({Options? options}) async => [for (final e in asJsonList(await _api.send(ApiEndpoints.categoriesFindAll, options: options))) CategoryWithSubcategoriesDto.fromJson(e)];

  /// Crear categoría
  ///
  /// `POST /categories` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `CategoryEntity`.
  Future<CategoryEntity> createCategory(CreateCategoryDto body, {Options? options}) async => CategoryEntity.fromJson(asJson(await _api.send(ApiEndpoints.categoriesCreateCategory, data: body.toJson(), options: options)));

  /// Crear subcategoría dentro de una categoría
  ///
  /// `POST /categories/{id}/subcategories` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `SubcategoryEntity`.
  Future<SubcategoryEntity> createSubcategory(String id, CreateSubcategoryDto body, {Options? options}) async => SubcategoryEntity.fromJson(asJson(await _api.send(ApiEndpoints.categoriesCreateSubcategory(id), data: body.toJson(), options: options)));

  /// Editar categoría (nombre y/o imagen)
  ///
  /// `PATCH /categories/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `CategoryEntity`.
  Future<CategoryEntity> updateCategory(String id, UpdateCategoryDto body, {Options? options}) async => CategoryEntity.fromJson(asJson(await _api.send(ApiEndpoints.categoriesUpdateCategory(id), data: body.toJson(), options: options)));

  /// Eliminar categoría (soft delete)
  ///
  /// `DELETE /categories/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `CategoryEntity`.
  Future<CategoryEntity> deleteCategory(String id, {Options? options}) async => CategoryEntity.fromJson(asJson(await _api.send(ApiEndpoints.categoriesDeleteCategory(id), options: options)));

  /// Medidas de ropa que pide una subcategoría
  ///
  /// `GET /categories/subcategories/{id}/measurement-fields` — acceso: público (sin token).
  /// Respuesta: `MeasurementFieldsDto`.
  Future<MeasurementFieldsDto> getMeasurementFields(String id, {Options? options}) async => MeasurementFieldsDto.fromJson(asJson(await _api.send(ApiEndpoints.categoriesGetMeasurementFields(id), options: options)));

  /// Editar subcategoría (nombre, imagen y/o medidas requeridas)
  ///
  /// `PATCH /categories/subcategories/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `SubcategoryEntity`.
  Future<SubcategoryEntity> updateSubcategory(String id, UpdateSubcategoryDto body, {Options? options}) async => SubcategoryEntity.fromJson(asJson(await _api.send(ApiEndpoints.categoriesUpdateSubcategory(id), data: body.toJson(), options: options)));

  /// Eliminar subcategoría (soft delete)
  ///
  /// `DELETE /categories/subcategories/{id}` — acceso: requiere `Authorization: Bearer <accessToken>` y rol `ADMIN`.
  /// Respuesta: `SubcategoryEntity`.
  Future<SubcategoryEntity> deleteSubcategory(String id, {Options? options}) async => SubcategoryEntity.fromJson(asJson(await _api.send(ApiEndpoints.categoriesDeleteSubcategory(id), options: options)));
}
