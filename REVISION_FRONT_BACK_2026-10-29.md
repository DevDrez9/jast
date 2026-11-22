# Jast: revisión del front contra los arreglos del back (solo código)

**Fecha:** 29-10-2026 · **Base:** «Fallos de la beta… corrección» del back (26-10) y el código de `jota_store`, revisado sin ejecutar la app. Respaldo de `lib/` antes de los cambios: `_tmp_claude/backup_lib_antes_fix_front_2026-10-27.tgz`.

## 1. Contrato nuevo del back ↔ front

| Cambio del back | Qué lee el front ahora | Estado |
|---|---|---|
| Tarjeta en `GET /products`: `imageUrl`, `offer.discountPrice`, `seller{averageRating,totalReviews,isVerified}`, `categoryId`, `hasSizes`, `publishedAt`, `viewCount`, sin `sellerId` arriba | `productFromJson` (`features/catalog/data/catalog_mappers.dart`) lee los dos formatos: `imageUrl` o `imageUrls`, `offer` u `offers[]`, `sellerId` o `seller.id`, `categoryId` o `subcategory.category.id`. Registra la calificación de la tienda | ✅ |
| `GET /products/:id` con `sizes`, `measurements` y calificación de la tienda, sin `deletedAt` | El mismo mapper lee `sizes` y `measurements` → selector de talla y tabla de medidas | ✅ |
| `nextCursor` (`m:<offset>` en búsquedas de Meili) y `searchEngine` | Páginas de 20. En búsquedas de Meili se pide la siguiente con `cursor`; sin búsqueda, con `page`. `searchEngine` no se usa | ✅ |
| Favoritos devuelven tarjeta + `status` | `FavoriteProductDto.fromJson` acepta `imageUrl`, `offer.discountPrice` y `seller.id` (también el formato anterior) | ✅ (edición a mano en un archivo generado, ver 3.1) |
| `GET /stores/:id/catalog` con tarjetas | El front no lo usa: la tienda pública pide `GET /products?sellerId=` (ya es tarjeta) | ✅ |
| `GET /home/featured` **sin cambios** | Sigue con su mapper (`imageUrls`, `offers`) | ✅ |
| `POST /products/reindex` con `message` y estado | El botón del admin muestra `message` | ✅ |
| `?view=full` (temporal) | El front no lo usa | ✅ El back ya lo puede quitar |
| Medidas al publicar o editar | `productToJson` manda `measurements { unit, sizes, notes }` | ✅ |

## 2. Fallos del informe del 23-10: cómo quedaron

| # | Fallo | Arreglo |
|---|---|---|
| F1 | Se perdían tallas, `publishedAt` y `viewCount` | Mapper nuevo (sección 1). Si la tarjeta dice `hasSizes` pero las tallas todavía no llegaron, el producto exige talla igual (`requiresSize`). Al volver a cargar el listado no se pisa el detalle ya traído (`_keepDetail`) |
| F1b | «Recientes» y «Más vistos» salían desordenados | Con servidor, la portada muestra los ids **en el orden del back** (`catalogIdsProvider`) sin reordenar en el teléfono. Tampoco se mezclan productos de favoritos, tiendas o portada |
| F2 | No se enviaban las medidas | `productToJson` incluye `measurements` |
| F3 | Catálogo lento, sin error | Páginas de 20 con scroll infinito (`CatalogPager`), tope de 30 s con «Reintentar», y log de Dio recortado a 1500 caracteres en depuración |
| F4 | «★ 0,0» | La calificación sale de `seller.averageRating`; sin reseñas no se muestra la estrella |
| F5 | «Antes · 30 productos» | Se arregla solo: ahora llega `publishedAt` y se agrupa por día |
| F6 | «Acerca de» solo con la ciudad | Muestra la descripción de la tienda (`description` de `GET /stores/:id`) |

Archivos tocados: `catalog_mappers.dart`, `catalog_repository.dart`, `catalog_models.dart` (`hasSizes`, `isSummary`), `catalog_provider.dart`, `home_catalog_screen.dart`, `product_card.dart`, `catalog_dto_mappers.dart`, `dto/account.dart`, `dio_provider.dart`.

El analizador de VS Code dio **0 errores** después del cambio principal (27-10). La app compiló e hizo los pedidos nuevos (`/products?page=1&limit=20&sort=recent`), pero no se pudo ver la pantalla porque scrcpy estaba cerrado. Los ajustes del 29-10 (cursor de Meili y `isSummary` en los resúmenes) son chicos y **falta pasarlos por el analizador** (`flutter analyze`).

## 3. Lo que falta del FRONT

1. **Regenerar la capa de red con el `openapi.json` nuevo del back.** La de hoy es del 22-10. Bajar `<servidor>/api/docs-json` a `tool/gen/openapi.json` y correr `python generate.py`. Con eso:
   - `FavoriteProductDto` pasa a ser la tarjeta y se puede quitar la edición a mano de `dto/account.dart` (si no, se pierde al regenerar).
   - Aparecen `ProductCardDto`, `ReindexResponseDto` y `meilisearch` en `/health`.
2. **`flutter analyze`** y una pasada en el celular: catálogo, búsqueda, scroll infinito, tallas, tienda pública y favoritos.
3. **Todo lo que necesita sesión sigue sin probar en pantalla:** carrito, checkout, órdenes, chat, reseñas, soporte, tienda, repartidor, depósito y admin.
4. Detalles menores:
   - La estimación de envío del detalle cotiza con la primera talla. Si el producto vino como tarjeta, cotiza sin talla hasta que llega el detalle.
   - Si «cargar más» falla, se vuelve a intentar al seguir bajando, sin aviso.
5. **Para publicar:** `google-services.json`, keystore de release (`crear_keystore.bat`), `applicationId` definitivo, App Bundle o APK por arquitectura (hoy 81,6 MB), logo, política de privacidad y enlace de borrado de cuenta. iOS sin probar.

## 4. Lo que falta del BACK

1. **Desplegar todo el cambio.** El 27-10 el servidor ya daba la tarjeta, la búsqueda con Meili (`q=falda` → 27) y las categorías completas, pero `/health` todavía **no** traía `meilisearch`.
2. **`npm run db:seed:large -- --reset`** para que se vean las fotos por rubro y las tiendas coherentes. El 27-10 seguían las fotos de picsum.
3. **`GET /home/featured`**: decidir si pasa a la tarjeta. Hoy los destacados de tiendas no traen calificación.
4. **Detalle de producto:** todavía sale `deletedAt` dentro de `subcategory` y `subcategory.category`.
5. **Búsqueda sin tildes en el respaldo de Postgres** (`unaccent`), por si Meili se cae.
6. **Quitar `?view=full`**: el front no lo usa.
7. **Configuración para la beta:** dominio con HTTPS en lugar del devtunnel, Firebase (FCM), Mapbox, Resend con dominio verificado, decisión sobre SMS (hoy el código de cambio de celular va al correo), pasarela sandbox con webhook, y las variables para compartir (`PUBLIC_WEB_URL`, `ANDROID_SHA256_CERT_FINGERPRINTS`…).
