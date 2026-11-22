# Jast: prueba del back (endpoints públicos)

**Fecha:** 29-10-2026 · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` (el que usa la app) · **Alcance:** solo pedidos GET sin sesión. Lo que necesita JWT (carrito, órdenes, pagos, chat, socket, subida de archivos, panel admin) no se pudo probar desde aquí.

## Funciona

| Prueba | Resultado |
|---|---|
| `GET /health` | `ok`; base de datos, Redis y **MeiliSearch** arriba, 1169 documentos, `inSync: true` |
| Tarjeta en `GET /products` | `imageUrl`, `offer` con `discountPrice` (40 % de 235 = 141; 325 − 49 = 276, correcto), `seller.averageRating/totalReviews/isVerified`, `hasSizes`, `publishedAt`, `viewCount`, `categoryId` |
| Orden `sort=popular` | Por `viewCount` descendente, también en `page=2` |
| Filtro por departamento y ciudad | Santa Cruz → 381 productos, todos de Santa Cruz |
| Búsqueda | `q=falda`, `faldas` (plural), `mascotas` (categoría) y `electronica` (sin tilde) → Meili. Paginación `m:20` → página siguiente, 27 en total y `nextCursor: null` al final. Sin resultados → cae a Postgres y responde 0, sin error |
| `GET /products/:id` | `sizes` [S, XS], `measurements`, `seller` con calificación, sin `costPrice` |
| `GET /stores/:id`, `/stores/:id/catalog`, `/stores/top-rated` | ✅. El catálogo de la tienda viene en tarjetas; no se exponen datos sensibles |
| Reseñas de producto y de tienda | ✅ con respuesta del vendedor; solo nombre y foto del comprador |
| `GET /offers/product/:id` | ✅ |
| Destacados: `/home/featured`, `/featured/rates`, `/featured/availability?target=PRODUCT&days=7` | ✅ (70 Bs, quedan 9 de 12 cupos) |
| Planes (`/plans` y `/stores/subscription/plans`), zonas (27), medidas por subcategoría | ✅ |
| Páginas `/p/:id` y `/t/:id` | Responden con título, imagen y Open Graph |
| Protegidos sin token (`/users/me`) e id inexistente | Responden con error del cliente, como corresponde |

## Falta o conviene corregir

| # | Prioridad | Qué | Detalle |
|---|---|---|---|
| 1 | Alta | **Marca vieja en las páginas para compartir** | `/p/:id` y `/t/:id` dicen «JOTA» en `<title>`, `og:site_name` y «si tienes la app JOTA instalada». Las descripciones del seed dicen «Envíos a todo el país con JOTA». Debe decir **Jast** |
| 2 | Alta | **Compartir sin configurar** | `/config/share` → `enabled: false`, todo en `null`. `/.well-known/assetlinks.json` → `[]`. `/t/:id` sin enlaces a Play o App Store. Faltan `PUBLIC_WEB_URL`, `ANDROID_APP_PACKAGE`, `ANDROID_SHA256_CERT_FINGERPRINTS`, `ANDROID_STORE_URL` y los de iOS |
| 3 | Alta | **Seed sin regenerar** | Siguen las fotos de picsum y los textos «Producto de carga para pruebas». Correr `npm run db:seed:large -- --reset` |
| 4 | Media | **Zonas** | No hay zonas en **Potosí, Beni ni Pando**, pero la app permite elegir Potosí (y el back acepta esos departamentos). Una dirección o tienda allí no tendría reparto. Agregar zonas o definir qué pasa en esos departamentos |
| 5 | Media | **Mapas** | `/config/maps` → `provider: LOCAL` y sin `mapboxPublicToken` (la app usa OpenStreetMap) |
| 6 | Media | **Portada** | `/home/featured` sigue con el formato anterior (`imageUrls`, `offers`, `seller` sin calificación). Los destacados de **tiendas** no traen calificación. Decidir si pasa a la tarjeta |
| 7 | Baja | Detalle con `deletedAt` | Sigue dentro de `subcategory` y `subcategory.category` |
| 8 | Baja | Calificación con distinto redondeo | `/stores/:id` → `4.125`; tarjeta y detalle → `4.13` |
| 9 | Baja | Precio con oferta en el detalle | La tarjeta trae `offer.discountPrice`, pero el detalle solo `offers[]` (el front lo calcula). Mandar también `discountPrice` en el detalle evita diferencias de redondeo |
| 10 | Baja | `?view=full` | Sigue activo; el front no lo usa, se puede quitar |

## No probado (necesita sesión o el servidor del back)

Login y registro, cambio de contacto y recuperar contraseña (correo), carrito y cotización, checkout con QR y **webhook de la pasarela sandbox**, órdenes y custodia, chat y **socket**, notificaciones y push, subida de archivos, tienda, repartidor, depósito y admin, rate limit. Se prueban con la app y el `PLAN_PRUEBAS_REALES_2026-10-29.md`.
