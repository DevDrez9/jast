# Jast: fallos y faltantes del FRONT para la beta

**Fecha:** 23-10-2026 · **App:** `jota_store` 0.3.0+3, build de depuración en el Galaxy S10 (SM-G973F) por scrcpy, logs en la consola de VS Code · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` con `seed-large` (1169 productos activos, 45 tiendas)

**Alcance:** se probó todo lo que se puede usar **sin iniciar sesión** (portada, catálogo, filtros, búsqueda, ciudad, detalle de producto, tienda pública, avisos de «inicia sesión»). Lo que necesita cuenta todavía no se probó en pantalla (ver la sección 4). Varios fallos se confirmaron también leyendo el código.

---

## 1. Fallos

| # | Prioridad | Fallo | Dónde |
|---|---|---|---|
| F1 | **Alta** | El catálogo del servidor pierde **tallas/medidas**, `publishedAt` y `viewCount` | `lib/features/catalog/data/catalog_mappers.dart` → `productFromJson` |
| F2 | **Alta** | Al publicar o editar un producto **no se envían las medidas** (`measurements`) | mismo archivo → `productToJson` |
| F3 | **Alta** | La lista del catálogo tarda **20 s a varios minutos** y no avisa si falla | `catalog_repository.dart` (`limit = 50`), `catalog_provider.dart`, `dio_provider.dart` |
| F4 | Media | Las tarjetas muestran **★ 0,0** en tiendas que sí tienen calificación | `productFromJson` (rating del directorio local) |
| F5 | Baja | Tienda pública: el título «Antes · 30 productos» confunde | `public_store_profile_screen.dart` |
| F6 | Baja | Tienda pública, pestaña «Acerca de»: solo muestra la ciudad | `public_store_profile_screen.dart` |

### F1 · Tallas, fecha de publicación y vistas se pierden (Alta)

`CatalogRepository` (catálogo, detalle, «mis productos», crear y editar) usa el mapper viejo `productFromJson`, que **no lee** `measurements`, `publishedAt` ni `viewCount`. El mapper nuevo `core/network/mappers/catalog_dto_mappers.dart` sí los lee, pero el repositorio no lo usa.

Qué se ve en la app:

- **No hay selector de talla.** «Falda plisada verde» (`40d3a335-2c17-4f2d-bd62-a2c2ae9e3c99`) tiene tallas S y XS en el back, pero el detalle no muestra «Elige tu talla» ni la tabla de medidas. Como `product.sizes` sale vacío, «Al carrito» y «Comprar ahora» no exigen talla y `POST /cart/items` va **sin `size`**. Una tienda de ropa recibiría pedidos sin talla.
- **El orden «Recientes» y «Más vistos» sale mezclado.** El back ya ordena bien. En Ropa, `sort=recent` pone primero «Pantalón de vestir rosado» (22-10), pero la app pone primero «Falda plisada verde» (11-10). El front vuelve a ordenar en el teléfono por `publishedAt` (todo `null`) y por `viewCount` (todo 0), y como `List.sort` no conserva el orden, la lista queda en cualquier orden.

**Arreglo:** que `CatalogRepository` arme el `Product` con el mapper de `catalog_dto_mappers.dart`, o agregar en `productFromJson`:
`measurements: measurementsFromJson(asJsonOrNull(j['measurements']))`, `publishedAt: asDate(j['publishedAt'])`, `viewCount: asInt(j['viewCount'])` y `variants`. También conviene no reordenar en el teléfono lo que viene del servidor, o hacerlo con un orden estable.

### F2 · Publicar o editar un producto no guarda las tallas (Alta)

`productToJson` manda `title, description, price, stockAvailable, department, city, subcategoryId, imageUrls, costPrice`, pero **no `measurements`**. El formulario tiene el editor de medidas (`measurements_editor.dart`), pero el dato no llega al back. Encontrado en el código; falta confirmarlo en pantalla con una cuenta de tienda.

**Arreglo:** incluir `measurements` (`{ unit, sizes, notes }`) en `POST /products` y `PATCH /products/:id`, y probar que una subcategoría con `measurementFields` obligue a cargarlas.

### F3 · Catálogo lento y sin aviso de error (Alta)

- En el celular, la primera página de una categoría tardó **20–60 s**. Una vez (16:00–16:09) se quedó en los cuadros de carga **más de 3 minutos**, sin error ni botón de reintento, aunque «Probar conexión» marcaba en línea y el mismo `GET /products?...&limit=50&sort=recent` respondía bien desde fuera.
- Cada página pide **50 productos completos**: descripción, medidas, 4 imágenes, tienda, subcategoría y ofertas, unos 60–70 KB por el devtunnel. En depuración, `LogInterceptor(responseBody: true)` además imprime cada respuesta entera en la consola.

**Arreglo:**
1. Bajar `limit` a 20 y cargar más al llegar al final (`cursor` o `page`).
2. Si la carga pasa de unos 20 s, mostrar «No pudimos cargar el catálogo» con «Reintentar», en lugar de dejar los cuadros de carga para siempre.
3. En depuración: `responseBody: false`, o recortar el texto del log.
4. Cuando el back tenga un DTO resumido para listados (ver el documento del back), usarlo.

### F4 · «★ 0,0» en las tarjetas (Media)

`productFromJson` toma la calificación de la tienda del directorio local (`CatalogMockData.sellerOf`). Si esa tienda todavía no se abrió, sale **0,0**: «Estilo Plus», «Pet Illimani» y «Pet del Sur» lo muestran, mientras que «Estilo Total» muestra 4,1 porque ya estaba cargada.

**Arreglo:** ocultar la estrella cuando la calificación no se conoce. Cuando el back mande `averageRating` en `seller` (ver el documento del back), mostrar esa.

### F5 y F6 · Tienda pública (Baja)

- **F5:** encima de la grilla aparece «Antes · 30 productos». «Antes» parece el título de un grupo por fecha y no se entiende. Usar «30 productos» o «Publicados antes».
- **F6:** «Acerca de» solo muestra la ciudad y «Escribir a la tienda». Si el perfil tiene descripción, horario o tipo de tienda (oficial o particular), mostrarlos ahí.

---

## 2. Faltantes para publicar la beta (no son fallos)

| Falta | Estado al 23-10 | Qué hacer |
|---|---|---|
| Firma de release | **No existen** `android/key.properties` ni `android/app/upload-keystore.jks`. El release se firma con la clave de debug | Correr `crear_keystore.bat`, guardar una copia del `.jks` y pasar el SHA-256 al back |
| Push (Firebase) | Falta `android/app/google-services.json` (y `ios/Runner/GoogleService-Info.plist`) | Crear el proyecto en Firebase y copiar los archivos; el back necesita las credenciales |
| `applicationId` definitivo | Sigue `devdrez.jota_store` | Decidirlo **antes** de la primera subida a Play: después no se puede cambiar |
| Tamaño del instalable | `Jast-testers.apk` pesa **81,6 MB** (todas las arquitecturas juntas) | Para Play: `flutter build appbundle`. Para testers por enlace: `flutter build apk --split-per-abi` |
| Requisitos de Play | Falta el logo definitivo, la política de privacidad y el enlace web para borrar la cuenta | Preparar los textos y las URLs |
| App Links / compartir | Esperando dominio (el back tiene `/config/share` en `enabled: false`) | Agregar el `intent-filter` cuando haya dominio |
| iOS | Sin probar | Compilar en una Mac antes de anunciar iOS |

---

## 3. Lo que funcionó (sin sesión)

- Conexión al servidor y cambio de demo a servidor; «Probar conexión» en línea (unos 1,4–1,5 s por pedido, por el túnel).
- Portada: «Destacados y más vistos» y «Tiendas destacadas».
- Filtros por categoría (Ropa, Calzado, Electrónica…) y por ciudad («En Santa Cruz» y «Del resto de Bolivia»), aunque lentos (F3).
- Detalle de producto: fotos, precio, stock, tienda verificada, descripción, aviso de reseñas.
- Tienda pública: cabecera (calificación, productos, visitas), productos, reseñas con respuesta del vendedor.
- Sin sesión, carrito, favoritos y notificaciones piden iniciar sesión o crear cuenta, con «Seguir mirando».
- Pantallas de login y registro.

## 4. Pendiente de probar (necesita iniciar sesión)

No se pudo seguir: las contraseñas las tiene que escribir el usuario. Con cada cuenta del seed queda por probar:

- **Comprador:** carrito y cotización, checkout hasta el QR (sin pagar), QR vencido / «Pagué un QR que venció», mis compras y detalle, PIN y QR de entrega, confirmar recepción, disputa, reseñas, favoritos, direcciones, notificaciones, chat, «Ayuda y reclamos», Mis datos (cambio de correo o celular), recuperar contraseña.
- **Tienda:** publicar y editar con tallas (F2), pausar, ofertas, ventas y «Marcar listo», etiqueta QR, ganancias, liquidaciones, pago fallido, cuenta bancaria, plan, destacados, encargados, responder reseñas, escribir al comprador.
- **Repartidor y depósito:** pool, rutas, paradas, GPS en segundo plano, escaneo de custodia, ganancias.
- **Admin:** buscar órdenes, disputas, verificación de pagos, moderación, identidad, zonas, planes, reindexar.
