/// DTOs del backend (`network/dto`) → modelos de la app, y modelos de la app
/// → DTOs de request. Hoy alimentan el mock desde `core/mock/fixtures`; al
/// integrar la API se usan igual con las respuestas reales.
library;

export 'catalog_dto_mappers.dart';
export 'commerce_dto_mappers.dart';
export 'people.dart';
export 'social_dto_mappers.dart';
export 'store_dto_mappers.dart';
