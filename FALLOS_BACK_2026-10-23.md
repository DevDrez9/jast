# Jast: fallos y faltantes del BACK para la beta

**Fecha:** 23-10-2026 · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` con `npm run db:seed:large` · **Probado desde:** la app (build de depuración en un Galaxy S10, logs de Dio en VS Code) y llamadas directas a los endpoints públicos

**Alcance:** endpoints públicos y lo que usa la app sin iniciar sesión. Los endpoints con JWT quedan pendientes (ver la sección 4).

---

## 1. Fallos

| # | Prioridad | Fallo | Endpoint |
|---|---|---|---|
| B1 | **Alta** | La búsqueda por texto **siempre devuelve 0** | `GET /products?q=` |
| B2 | **Alta** | Las categorías quedaron **desactualizadas** después del seed (se corrigió al reindexar o reiniciar, pero puede volver a pasar) | `GET /categories` |
| B3 | Media | El listado de productos es **muy pesado** para el celular | `GET /products` |
| B4 | Media | El listado no trae la **calificación de la tienda** | `GET /products` → `seller` |
| B5 | Baja | Datos del seed con productos que no son del rubro de la tienda | `seed-large.ts` |

### B1 · `q` siempre devuelve 0 (Alta)

| Llamada | Resultado |
|---|---|
| `GET /products?limit=3` | `total: 1169` ✅ |
| `GET /products?q=falda&limit=3` | `total: 0`, sin error ❌ (hay decenas de faldas) |
| `GET /products?q=colonia` | `total: 0` ❌ (existe «Colonia fresca 50ml beige») |
| `GET /products?q=Mochila` | `total: 0` ❌ (existe «Mochila urbana rojo importado») |

Sin `q` el listado sale de Postgres y funciona. Con `q` pasa por la búsqueda de texto y no encuentra nada: el índice de MeiliSearch está vacío o desincronizado, o el filtro está mal armado. En la app, buscar cualquier palabra muestra «Sin resultados».

**Pedido:**
1. Que `seed-large` (y `seed`) indexen al terminar, o que registren un error si Meili no responde.
2. Si Meili no está disponible o el índice está vacío, que `q` busque en Postgres (`title`/`description` con `ILIKE` o `tsvector`) en lugar de devolver 0.
3. Incluir MeiliSearch en `/health` (hoy solo informa la base de datos y Redis), para detectarlo antes de una prueba.
4. Confirmar que funciona `POST /products/reindex` (el admin tiene el botón en la app).

### B2 · Caché de categorías (Alta)

Recién cargado el seed, `GET /categories` devolvía solo **Ropa** y **Calzado**, aunque había productos activos en otras (por ejemplo «Fuente de agua café» en *Mascotas › Gatos*, `ca84ad13-…`). Después ya salían las demás (Electrónica, etc.). Los filtros de la app se arman con esa lista, así que mientras estuvo desactualizada no se podía filtrar casi nada.

**Pedido:** invalidar la caché de categorías (Redis) al terminar el seed y en cada `POST/PATCH/DELETE` de categorías y subcategorías.

### B3 · El listado manda el producto completo (Media)

Cada ítem de `GET /products` trae 21 campos: `description` entera, `measurements` con todas las tallas, las 4 `imageUrls`, `seller`, `subcategory.category`, `offers`, `stockReserved`, `createdAt`, `updatedAt` y **`deletedAt`**. Son unos 1,3–1,7 KB por producto y unos 60–70 KB por página de 50. Por el túnel, en el celular, una página tardó **20–60 s**.

**Pedido:** un DTO resumido para listados (`/products`, `/stores/:id/catalog`, favoritos):

```json
{ "id", "title", "price", "imageUrl": "<primera>", "city", "department",
  "publishedAt", "viewCount", "stockAvailable", "hasSizes": true,
  "offer": { "discountPrice", "endsAt" } | null,
  "seller": { "id", "storeName", "logoUrl", "averageRating", "totalReviews", "isVerified" },
  "categoryId", "subcategoryId" }
```

Las medidas, la descripción y todas las fotos, solo en `GET /products/:id`. Además, **no exponer `deletedAt`** en respuestas públicas.

### B4 · Falta la calificación de la tienda en el listado (Media)

En los ítems, `seller` trae `storeName`, `logoUrl` y `city`, pero no `averageRating`, `totalReviews` ni `isVerified`. La app muestra «★ 0,0» en tarjetas de tiendas que sí tienen reseñas (Pet Andina tiene 10, con promedio 4,6, según `/reviews/seller/:id`). Va incluido en el DTO de B3.

### B5 · Datos del seed (Baja)

Hay productos que no corresponden a la tienda, por ejemplo «Celular gama media 5G rosado» en **Pet Illimani**. No rompe nada, pero en una demo a testers se ve raro. Las imágenes son de `picsum.photos`, fotos genéricas de paisajes. Sirven para probar, pero conviene usar fotos de producto antes de mostrar la beta.

---

## 2. Configuración que falta para la beta

| Qué | Estado al 23-10 | Qué hace falta |
|---|---|---|
| Compartir producto y tienda | `GET /config/share` → `enabled: false`, URLs y `androidPackage` en `null` | Dominio, plantillas `/p/:id` y `/t/:id`, `assetlinks.json` con el SHA-256 de la firma de release (el front lo pasa al crear el keystore) |
| Mapas | `GET /config/maps` → `provider: LOCAL`, `mapboxPublicToken: null` | Token público de Mapbox (si no, la app usa OpenStreetMap) |
| Push | Sin credenciales de Firebase | Cuenta de servicio de Firebase del mismo proyecto que el `google-services.json` de la app |
| Servidor de pruebas | Devtunnel: cada pedido suma unos **1,4–1,5 s** (`/health` en 1377–1541 ms) | Para testers, un servidor estable con dominio y HTTPS (la build de release solo acepta https) |
| Correo y SMS | No verificado | Confirmar que salen los códigos de 6 dígitos (cambio de correo o celular, recuperar contraseña) con un proveedor real |
| Pasarela de pagos | No verificado | Confirmar el webhook en el ambiente de pruebas; las tiendas del seed no tienen cuenta bancaria (a propósito) |

---

## 3. Lo que respondió bien

| Endpoint | Resultado |
|---|---|
| `GET /health` | `ok`, base de datos y Redis arriba |
| `GET /products` (sin `q`), con `categoryId`, `sort=recent` y ciudad | ✅ 1169 productos; `sort=recent` ordenado por `publishedAt` descendente |
| `GET /products/:id` | ✅ con medidas por talla, tienda y subcategoría |
| `GET /home/featured` | ✅ 7 productos y 7 tiendas destacadas |
| `GET /stores/top-rated`, `/stores/:id`, `/stores/:id/catalog` | ✅ |
| `GET /reviews/seller/:id` | ✅ (Pet Andina: 10 reseñas, promedio 4,6) |
| `GET /delivery-zones` | ✅ 27 zonas en 7 ciudades |
| `GET /plans` | ✅ Particular (gratis, 5 %), Segunda mano (49/490, 4 %), Tienda oficial (199/1990, 3 %) |
| `GET /featured/rates` | ✅ producto 10/día (12 cupos), tienda 20/día (8 cupos) |

## 4. Pendiente de probar (necesita sesión)

Carrito, cotización y checkout (QR), órdenes y estados, PIN y QR de entrega, disputas y reembolsos, QR vencidos y reporte de pago tardío, chat (REST y socket), reseñas y respuestas, notificaciones, soporte (`GENERAL`), cambio de contacto, recuperar contraseña con código, tienda (productos con medidas, ofertas, ventas, etiqueta, ganancias, payouts y reintento, plan, destacados, encargados), repartidor (pool, rutas, GPS, custodia, ganancias), depósito y todo el panel admin.
