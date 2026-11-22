# Pedidos al back: funciones del front sin endpoint en la API v4

**Fecha:** 15-10-2026 · **Front:** `jota_store` (Flutter) · **API de referencia:** JOTA-API-v4 (`openapi.json`, 226 operaciones)

Se revisó cada pantalla y cada botón de la app contra la API v4. Todo lo que la app hace en modo servidor ya llama a un endpoint existente, salvo lo que aparece abajo. Hay tres listas:

1. **Pedidos al back**: funciones necesarias que la API todavía no tiene. Mientras no existan, el front las deja ocultas o con un camino alternativo, para no mostrar nada que falle.
2. **Quitado del front**: funciones que no hacen falta. Se borraron y no hay que implementarlas.
3. **Corregido en el front**: fallas que se arreglaron sin cambios en el back. Va como referencia, por si el back nota llamadas nuevas.

---

## 1. Pedidos al back

Prioridad: **Alta** = hoy hay un flujo que el usuario no puede completar. **Media** = falta una vía importante, pero hay un rodeo.

### 1.1 Cambiar correo y celular con la sesión iniciada · Alta

**Problema.** En «Mis datos» el correo y el celular son de solo lectura. El celular es el usuario del login, así que quien cambia de número pierde el acceso. El propio back lo tiene como pendiente en `07-cambios-desde-v2.md`.

**Propuesta (con verificación por código):**

| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| `POST` | `/users/me/contact-change` | `{ "email"?: string, "phone"?: string, "currentPassword": string }` (uno de los dos) | `201 { "changeId": string, "channel": "EMAIL" \| "SMS", "expiresAt": date-time }` |
| `POST` | `/users/me/contact-change/{changeId}/confirm` | `{ "code": "123456" }` | `200` el perfil (`GET /users/me`) |

Reglas sugeridas:

- Código de 6 dígitos, 10 minutos de vida y 5 intentos como máximo.
- `409` si el correo o el celular ya está en uso. `401` si la contraseña actual no es correcta.
- Al confirmar, revocar los JWT anteriores si es posible (el back hoy no revoca: ver `01-auth.md`).
- Rate limit: 3 solicitudes por hora.

**Front cuando exista:** «Mis datos» pasa a tener «Cambiar correo» y «Cambiar celular» (contraseña actual, luego código). Hoy muestra: *«El correo y el celular todavía no se pueden cambiar desde la app.»*

### 1.2 Recuperar la contraseña desde el teléfono · Alta

**Problema.** `POST /auth/forgot-password` envía el enlace `FRONTEND_URL/reset-password?token=…`. En el celular ese enlace se abre en el navegador, no en la app (no hay web en `FRONTEND_URL` ni App Links configurados), así que el usuario no llega a la pantalla para poner la contraseña nueva.

**Rodeo que ya está en el front:** «Olvidé mi contraseña» ahora lleva a una pantalla donde el usuario **pega el enlace del correo**. La app saca el `token` del enlace y llama a `POST /auth/reset-password`. Funciona con la API actual, pero es incómodo.

**Propuesta (una de las dos):**

- **A, recomendada:** que el correo incluya además un **código de 6 dígitos**. `POST /auth/reset-password` aceptaría `{ "email": string, "code": "123456", "password": string }` como alternativa a `{ token, password }`. Mismo vencimiento (15 min) y un máximo de 5 intentos.
- **B:** publicar `FRONTEND_URL` en un dominio propio (p. ej. `https://jota.bo/reset-password`) con `/.well-known/assetlinks.json` (Android) y `apple-app-site-association` (iOS) para que el enlace abra la app. En ese caso hace falta pasar al front el dominio y el SHA-256 del certificado de firma.

### 1.3 Ticket de soporte sin pedido ni reseña · Media

**Problema.** `POST /support` solo acepta `ORDER` (disputa) y `REVIEW`. El usuario no tiene cómo escribir a soporte por otros problemas: cuenta, cobros de la tienda, solicitud de repartidor, un pago que no aparece, etc. Antes había textos en la app que decían «escríbenos desde Ayuda», y ese camino no existía.

**Propuesta:** agregar `GENERAL` a `entityType`.

```json
POST /support
{ "entityType": "GENERAL", "topic": "ACCOUNT" | "PAYOUT" | "RIDER" | "OTHER", "reason": "texto", "imageUrls": [] }
```

- `relatedEntityId` pasa a ser opcional cuando el tipo es `GENERAL`.
- `PATCH /support/ticket/:id/resolve` con `DISMISS` (o sin acción) cierra el ticket con `resolutionNote`, que el usuario ve en «Mis tickets».
- Que aparezca en `GET /support/tickets?entityType=GENERAL` y en `/support/my-tickets`.

**Front cuando exista:** «Ayuda y reclamos» ofrecerá «Otro problema» además de pedido y reseña.

### 1.4 La tienda escribe al comprador de una venta · Media

**Problema.** `POST /chat/sessions` solo lo puede llamar el comprador (`Solo un comprador puede iniciar una consulta de chat`). Si hay un problema con una venta (falta stock, talla equivocada), la tienda no puede escribirle al comprador si él nunca abrió el chat.

**Rodeo actual en el front:** en el detalle de la venta, el botón de chat de la tienda **solo aparece si ya existe la conversación** con ese comprador por ese producto.

**Propuesta:**

```json
POST /chat/sessions
{ "orderId": "…" }   // alternativa a { productId }, permitida a la tienda dueña de la orden (dueño o encargado)
```

Devuelve la sesión (comprador, tienda, producto de la orden), idempotente como hoy. El filtro de contenido y los strikes se aplican igual.

### 1.5 Enlaces para compartir productos y tiendas · Media (infraestructura)

**Problema.** La app tenía «Compartir» en el producto y en la tienda. Copiaba `https://jota.bo/p/:id` y `https://jota.bo/t/:sellerId`, que no existen. **Se quitó** hasta que haya dónde apuntar.

**Lo que hace falta:** un dominio con una página pública mínima (o redirección a la tienda de apps) para `/p/:productId` y `/t/:sellerId`, y App Links / Universal Links para abrir la app. Puede usar los endpoints públicos que ya existen (`GET /products/:id`, `GET /stores/:sellerId`). Con eso, el front vuelve a poner los botones y registra el `intent-filter`.

### 1.6 Ganancias del repartidor · Media

**Problema.** El repartidor no tiene dónde ver cuánto ganó: el reporte por repartidor existe solo para el admin (`GET /admin/delivery/report`).

**Propuesta:** `GET /delivery/me/earnings?from=&to=&groupBy=day|week` (rol DELIVERY) con la misma forma que una fila del reporte del admin: `deliveries`, `priorityDeliveries`, `fees`, `priorityFees`, `failed`, `pendingSettlement`, `settled`, y `items[]` por período. **Front cuando exista:** pestaña «Ganancias» en el panel del repartidor.

### 1.7 Buscar órdenes (admin) · Media

**Problema.** El admin no puede buscar una orden por su código (`#JST-…`), comprador o tienda. Hoy solo llega a una orden desde un envío, un ticket o un pago, y soporte no puede atender un «mi pedido #JST-98440 no llegó» si no hay un ticket.

**Propuesta:** `GET /admin/orders?q=&status=&paymentStatus=&sellerId=&buyerId=&from=&to=&page=&limit=` → `{ data, total, page, limit }` con la misma forma que `GET /orders/:id` (o un resumen). `q` acepta el código corto, el correo o el celular.

### 1.8 Moderar productos (admin) · Media

**Problema.** `PATCH /products/:id/status` menciona productos `BANNED` «por la plataforma», pero no hay endpoint para que un admin baje o restituya una publicación (artículos prohibidos, fotos con datos de contacto, etc.).

**Propuesta:** `PATCH /admin/products/:id/status { status: "BANNED" | "ACTIVE", reason }`. Que notifique a la tienda con el motivo y quede en `/admin/audit-logs`. Con eso, el front agrega «Bajar publicación» en el detalle del producto para el admin.

### 1.9 Revisar el servidor de pruebas · Alta (configuración, no código)

En la revisión con la app conectada al servidor (`https://82xmdjxm-4000.brs.devtunnels.ms`):

- El catálogo sale **vacío** en todas las ciudades («Sin resultados», también con «Todo Bolivia»).
- El login con las cuentas del seed (`+59170000003` / `Jota12345!`) responde **«Credenciales inválidas»**.

Falta correr el seed de staging (`SEED_TEST_ACCOUNTS=true npx prisma db seed`) o la contraseña es otra. Si hay productos en la base y el catálogo igual sale vacío, MeiliSearch no está indexado: el admin ahora tiene «Reindexar búsqueda del catálogo» (`POST /products/reindex`) en su panel.

---

## 2. Quitado del front (no hay que implementarlo)

| Función que estaba en la app | Por qué se quitó |
|---|---|
| **«Marcar en revisión»** en el detalle del ticket (admin) | Solo cambiaba el estado en el teléfono. Además, `PATCH /support/ticket/:id/resolve` solo resuelve tickets `OPEN`: un ticket «en revisión» ya no se podría resolver. `IN_PROGRESS` lo usa el back internamente. |
| **«Borrar las leídas»** en Notificaciones | No hay endpoint para borrar notificaciones; volvían en el siguiente refresco (60 s). Queda «Marcar todo como leído» (`PATCH /notifications/read-all`). |
| **Adjuntar fotos en el chat** | El chat de la API es solo texto. Las fotos además saltarían el filtro anti-contacto (teléfonos o enlaces dentro de una imagen). El botón solo mostraba «estará disponible al conectar el backend». |
| **«Ticket manual»** en el panel de tickets (admin) | Abría el formulario del comprador. `POST /support` exige ser el comprador de la orden o parte de la reseña, así que el admin siempre recibía un error. |
| **Compartir producto / tienda** | Copiaba enlaces a una web que no existe (ver 1.5). |
| **Textos del registro con promesas falsas** | «Confirmación por WhatsApp o SMS», «para tus facturas», «Pagos QR y **efectivo**», «más de 24.000 compradores», «cobra al instante». Nada de eso existe en el back. Se reemplazaron por lo que sí hace la app: QR, pago en custodia y pago a la tienda al confirmarse la entrega. |
| **Pantalla KYC vieja** (`KycVerificationScreen`, `POST /auth/kyc/upload`) | La ruta `/auth/kyc` ya usaba la verificación de identidad v4 (`/identity/*`); la pantalla vieja no se usaba. |
| Código muerto | `QrPaymentScreen` (el QR de planes se paga en `/checkout/payment`), `ReviewReplyBlock`, `NotificationBellWidget`, `OrdersRepository` (v2, esperaba listas en lugar de páginas), `StoreRepository.updateProfile`, `StorageRepository.uploadKyc`, `AuthNotifier.submitKyc`. |

Los archivos borrados quedaron respaldados en `_backup_lib_2026-10-15_sin_back/eliminados/`. Todo `lib/` previo a los cambios está en `_tmp_claude/backup_lib_antes_2026-10-15.tgz`.

---

## 3. Corregido en el front (sin cambios en el back)

| Qué | Antes | Ahora (endpoint) |
|---|---|---|
| Fotos de evidencia en disputas y reportes de reseña | El cuadro «Fotos» era decorativo y no hacía nada | Sube hasta 3 fotos (`POST /storage/upload`, `context=documents`) y las manda en `imageUrls`. Una disputa con fotos usa `POST /support { entityType: ORDER, imageUrls }`; sin fotos sigue `POST /orders/:id/dispute`. El admin ve las fotos en el detalle del ticket. |
| Logo de la tienda | No había forma de subirlo | «Mi tienda» → «Subir logo» (`POST /storage/upload`, `context=profiles` → `PATCH /stores/profile { logoUrl }`) |
| «Ver mi tienda pública» y «Ver como comprador» | Abrían siempre `seller_1` (tienda del demo) | Abren la tienda de la sesión (`sellerProfile.id`) |
| «Modo pruebas» | Se veía también con el servidor y dejaba entrar a paneles de admin o repartidor sin el rol (→ 403) | Solo existe en modo demo; con el servidor los modos salen de `GET /users/me` |
| Visitas en la tienda pública | `seguidores × 3 + vistas locales` (inventado) | `viewCount` de `GET /stores/:sellerId` |
| Chat de la tienda desde una venta | Intentaba crear la sesión y fallaba con 400 | Solo aparece si la conversación existe (ver 1.4) |
| «¿Quieres repartir con JOTA?» (Quiero vender) | Mandaba a «Reportar un problema con un pedido» | Abre la solicitud de repartidor (`/delivery/application`) |
| Restablecer contraseña | Sin token en la URL no se podía continuar | Se pega el enlace del correo (ver 1.2) |
| Asignar plan a una tienda (admin) | Con el servidor había que escribir el `sellerId` a mano | Lista de tiendas desde `GET /admin/users` (`sellerProfile { id, storeName }`) |
| «Mis reclamos» | El usuario no tenía dónde ver sus disputas y reportes ni la respuesta | Pantalla nueva con `GET /support/my-tickets` (`resolutionNote`, `refundedAmount`) |
| Guardar el QR de pago | Comprando y pagando en el mismo celular no había forma de escanearlo | «Guardar QR en la galería» (la app del banco lo lee de la galería) |
| Repartidor: «Cómo llegar» y «Llamar» | Solo se veía el mapa y el número | Abre Google Maps con la ruta y el marcador del teléfono, en cada parada, tienda y comprador |
| Reindexar el catálogo (admin) | `POST /products/reindex` no tenía botón | «Reindexar búsqueda del catálogo» en el panel |
| Ids del modo demo | Una compra nueva reusaba `PI-1010` / `SH-510` y mezclaba órdenes de otra compra (detalle, total y seguimiento incoherentes) | Los ids nuevos siguen al mayor de los datos de ejemplo |
| Pantallas con letra grande | «BOTTOM/RIGHT OVERFLOWED» en guardados, tienda pública, ventas, encargados y pool del repartidor | Grilla de productos que crece con la letra; filas que bajan de línea; letra limitada a 1,15× |
| Barra inferior | Al entrar con otra cuenta quedaba en la pantalla del usuario anterior y la pestaña no respondía | Las pantallas de otro rol no se reabren tras el login; la pestaña siempre navega |
| «Mi plan» en el perfil | Comisión 2,5 % se mostraba como «3 %» | Muestra el decimal |
| Login y registro | Sin botón para ver la contraseña; teclado de letras para el celular; flecha de país que no hacía nada | Ojo para mostrar la contraseña, teclado numérico de 8 dígitos, sin flecha |
| Detalle de la compra | Dos botones «Tengo un problema» distintos | Uno solo, que abre el formulario completo con fotos |
| Nueva dirección | Arrancaba en Cochabamba (orden alfabético) | Arranca en la ciudad del inicio |

---

## 4. Pendiente del lado del front (necesita datos, no endpoints)

- **Push (FCM).** El back ya envía push si tiene las credenciales de Firebase. Al front le falta integrar `firebase_messaging`, que necesita el `google-services.json` del proyecto Firebase de JOTA. Hasta entonces, «Notificaciones en este teléfono» muestra «Sin registrar» y los avisos llegan por la bandeja (`GET /notifications/history`, cada 60 s).
- **Mapbox.** Cuando el back configure `MAPBOX_PUBLIC_TOKEN`, el mapa lo toma solo de `GET /config/maps`; mientras tanto usa OpenStreetMap.
