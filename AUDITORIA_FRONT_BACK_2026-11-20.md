# Auditoría del front Flutter de Jast · 20 de noviembre de 2026

Se compararon las APIs tipadas, las llamadas HTTP literales y los flujos principales con `BackJast/docs/openapi.json`, los controladores y DTOs de BackJast y los contratos de microlive. El inventario identificó 271 pares método/ruta y encontró su declaración en código. La comprobación es estática. La ejecución punta a punta requiere un entorno con cuentas, pasarela y LiveKit.

Respaldo previo en `_backup_lib_2026-11-20_auditoria/` (337 archivos). Los cambios de producto se limitan a `lib/`.

## Flujos y diferencias de contrato

| Módulo | Consumo del front | Contrato del back | Estado | Detalle |
| --- | --- | --- | --- | --- |
| Auth | `/auth/login`, 2FA, recuperación y `/users/me` | JWT Bearer, token temporal para verificar 2FA | OK | El 401 de la credencial activa puede cerrar sesión. Un 403 conserva la sesión. El contrato revisado carece de una operación de refresh. |
| Auth | Respuesta 401 tardía | Las solicitudes en vuelo pueden devolver un 401 de una sesión anterior | Desajuste corregido | El interceptor comprueba el Bearer enviado frente al token almacenado antes de cerrar sesión. |
| Errores | `ApiClient` y `ErrorHandler` | NestJS entrega `statusCode`, `message` (texto o lista) y `error` | OK | Se conservan mensajes de validación y del servidor y se distingue 429. Dio tiene límites de conexión, recepción y ahora envío. |
| Catálogo | Catálogo y destacados, mappers de producto | `purchasable`, `unavailableReason` y texto `unavailableMessage` donde aplica | OK | El DTO de destacados lee ambos nombres y la tarjeta refleja la disponibilidad. En lives se consulta la disponibilidad publicada y la cotización del back antes de comprar. |
| Carrito y compra directa | `POST /cart/quote`, `POST /cart/checkout`, `POST /orders/quote`, `POST /orders` | Cotización y QR por checkout, dirección, entrega y ventana de recepción | OK | La capa de mapeo lleva el horario, el tipo de envío y el contexto del live para la compra directa. Los DTOs usan conversión para decimales numéricos o en texto, valores nulos y fechas. |
| Compras y ventas | `GET /orders/my-purchases`, `GET /orders/my-sales` | `page`, `limit`, `deliveryType` en ventas, envoltura paginada | OK | Compras y ventas tienen carga por páginas. `SalesRepository` envía el filtro de entrega y distingue el costo y la ganancia visibles al dueño. |
| Resumen de ventas | Mis ventas y Mis cobros consultan `GET /orders/my-sales/summary` | Agregado neto del servidor sobre todas las ventas cobradas | Desajuste corregido | Ambas pantallas usaban importes de las páginas cargadas o de otro endpoint. Ahora comparten el resumen y conservan su cálculo local en demo y como respaldo. |
| Logística administrativa | `GET /admin/delivery/shipments` | Filtros `status`, `deliveryType`, `city` y paginación | OK | El API tipado dispone de los tres filtros. El provider envía estado y tipo de entrega del selector e ignora respuestas antiguas para que no alteren la página activa. |
| Logística del repartidor | `GET /delivery/runs`, `GET /delivery/runs/:id`, inicio y paradas | `canStart`, `queuePosition` | OK | La lista y el detalle aprovechan esos campos. La heurística local queda como respaldo para respuestas que los omiten y para el modo demo. |
| Seguimiento | `GET /shipments/:id/tracking`, DTO de envíos | `estimatedDispatchLabel` y `receptionWindow` | OK | El DTO interpreta la ventana anidada del seguimiento y el modelo de envío prioriza la etiqueta de despacho provista por el back. El helper `asDay` conserva la fecha de calendario. |
| Pagos | QR y polling del estado del pago | `GET /payment-intents/:id`; webhook HMAC `POST /orders/webhook/payment` | OK | La pasarela invoca el webhook. El front consulta el estado y aprovecha `paymentConfirmed`; la ruta webhook aparece en el inventario por el cliente generado. |
| Pagos de prueba | «Simular pago (dev)» | `GET /dev/payments/mode` y `POST /dev/payments/:intentId/confirm` | Desajuste corregido | En debug con API se muestra solo para pagos pendientes y si el servidor confirma `provider: fake`. Se conserva la simulación local del modo demo. |
| Socket BackJast · chat | JWT en `auth.token`; `joinChat`, envío y recepción de mensajes | `chatSessionId`, `newMessage`, `inboxMessage`, `storeMessage`, `newChatSession` | OK | Al reconectar se reingresa a las salas. Existe respaldo de envío por HTTP. |
| Socket BackJast · monedas | `coins.credited` y `coins.updated` | Saldo absoluto y, en recargas, identificador del intento | OK | El front publica el saldo y la pantalla de recarga puede correlacionar el intento. |
| Notificaciones | REST, badge y registro de dispositivos | `/notifications` y `/users/me/devices`; envío FCM por cola | OK | El código de notificaciones del back usa FCM y consultas HTTP. No se encontró evento Socket.IO de notificación genérica. La documentación del controlador aún describe polling y no menciona el FCM actual. |
| Microlive · conexión | `POST /lives/:id/join`, Socket.IO con credencial de sala | El join de BackJast entrega `wsUrl` y token; el gateway autentica durante el handshake | OK | El front escucha `live.state`, reintenta la conexión y gestiona credenciales vencidas a través del controlador de sala. |
| Microlive · video | `live.state.media` y `POST /v1/media/token` como respaldo | `media: {url, token}`; Bearer VIEWER o PUBLISHER | OK | Se usa Dio independiente y la URL HTTP se deriva del host WebSocket. No se comparte el JWT de BackJast con microlive. |
| Microlive · chat y likes | `comment.send/report/pin/delete`, `like.send`, `presence.ping` | Eventos y ACK del gateway, emisiones `comment.new/deleted/pinned` y `like.burst` | OK | El cliente registra esas emisiones y usa ACK con timeout para acciones de comentarios. |
| Microlive · moderación y fin | `moderation.muted`, `moderation.kicked`, `live.ended` | `MUTE` emite `moderation.muted`; `UNMUTE` modifica Redis | Desajuste | El front entiende `muted: false` en `moderation.muted`, pero el servidor no lo emite al desmutear. Un espectador conectado puede conservar el estado local de silencio. |
| Configuración | `API_URL`, `USE_MOCK`, `ALLOW_DEMO` | La respuesta de lives informa la URL de microlive | OK | `compilar_testers.bat` pasa API explícita con demo deshabilitada en release. `compilar_jota.bat` genera un APK debug y usa la configuración por defecto. No se necesita un define de microlive para estos flujos. |

## Cambios en el front

- `lib/core/network/auth_interceptor.dart` valida que el 401 corresponda al token almacenado antes de invalidar la sesión.
- `lib/core/network/dio_provider.dart` añade timeout de envío y oculta los cuerpos de peticiones y respuestas del registro debug para evitar exponer contraseñas, tokens y datos de pago.
- `lib/features/cart_checkout/presentation/screens/payment_screen.dart` consulta el modo de pasarela para habilitar la simulación de desarrollo. No cambia el flujo de pago normal ni el demo.

- `lib/core/providers/orders_provider.dart` reinicia el estado de paginación de envíos administrativos al cambiar el filtro y descarta respuestas que llegan fuera de orden.

- `lib/features/cart_checkout/data/sales_repository.dart`, `my_sales_screen.dart` y `my_payments_screen.dart` consultan y muestran los mismos totales netos del servidor, con el refresco de ventas existente.

## Pedidos al back

1. Microlive debe emitir `moderation.muted` con `{ liveId, muted: false }` tras `UNMUTE`, y devolver el estado de silencio actual para el espectador en `live.state` para recuperar sesiones tras perder eventos. Documentar ambas transiciones.
2. Documentar en el contrato publicado los endpoints de lives y monedas y los eventos Socket.IO con sus payloads, en especial `live.state.media` y `coins.credited`. Alinear la descripción de notificaciones con FCM y la consulta HTTP realmente implementados.
3. Si el producto requiere renovación silenciosa de sesión, definir primero el contrato de refresh y rotación en BackJast. El cliente actual vuelve a solicitar login al vencer el JWT.


## Verificación

| Comando | Resultado observado |
| --- | --- |
| `flutter analyze lib` | Bloqueado por permisos del SDK y del caché local de Pub. Con una copia temporal del SDK y `--no-pub`, Flutter terminó con código 69 al intentar resolver el paquete `test` en pub.dev. El analizador de Dart por separado reportó importaciones irresolubles por no poder leer paquetes como Riverpod. |
| `flutter test` | Bloqueado por el mismo entorno. El intento con el SDK temporal y `--no-pub` terminó con código 69 durante la resolución de dependencias. La suite de `test/` no llegó a ejecutarse. |
| `dart format --output=none` con entrada estándar | El parser de Dart aceptó los siete archivos modificados. Esta comprobación valida sintaxis y no sustituye el análisis de tipos ni las pruebas. |

## Inventario HTTP por módulo

El inventario incluye operaciones referenciadas por las APIs tipadas y rutas literales detectadas en el código. «OK» confirma el par método y ruta en un controlador. La revisión semántica y las brechas aparecen en la sección anterior. Una referencia en una API tipada puede corresponder a un método sin llamadas desde pantalla.

### /admin

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| DELETE /admin/delivery/intercity-rates/{} | delivery-admin.controller · /admin/delivery/intercity-rates/:id | OK | delivery_admin_api.dart. OpenAPI. |
| DELETE /admin/delivery/rates/{} | delivery-admin.controller · /admin/delivery/rates/:id | OK | delivery_admin_api.dart. OpenAPI. |
| DELETE /admin/delivery/shifts/{} | shifts.controller · /admin/delivery/shifts/:id | OK | delivery_shifts_api.dart. Fuera del OpenAPI local. |
| DELETE /admin/delivery-zones/{} | delivery-zones.controller · /admin/delivery-zones/:id | OK | admin_delivery_zones_api.dart. OpenAPI. |
| DELETE /admin/featured/rates/{} | featured.controller · /admin/featured/rates/:id | OK | featured_admin_api.dart. OpenAPI. |
| DELETE /admin/lives/coin-packages/{} | lives.controller · /admin/lives/coin-packages/:id | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| DELETE /admin/lives/gifts/{} | lives.controller · /admin/lives/gifts/:id | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| DELETE /admin/plans/{} | plans.controller · /admin/plans/:id | OK | admin_plans_api.dart. OpenAPI. |
| DELETE /admin/plans/{}/options/{} | plans.controller · /admin/plans/:id/options/:optionId | OK | admin_plans_api.dart. OpenAPI. |
| DELETE /admin/warehouses/{}/staff/{} | logistics.controller · /admin/warehouses/:id/staff/:staffId | OK | admin_logistics_api.dart. OpenAPI. |
| GET /admin/audit-logs | admin.controller · /admin/audit-logs | OK | admin_api.dart. OpenAPI. |
| GET /admin/delivery/intercity-rates | delivery-admin.controller · /admin/delivery/intercity-rates | OK | delivery_admin_api.dart. OpenAPI. |
| GET /admin/delivery/map | logistics.controller · /admin/delivery/map | OK | admin_logistics_api.dart. OpenAPI. |
| GET /admin/delivery/rates | delivery-admin.controller · /admin/delivery/rates | OK | delivery_admin_api.dart. OpenAPI. |
| GET /admin/delivery/report | delivery-admin.controller · /admin/delivery/report | OK | delivery_admin_api.dart. OpenAPI. |
| GET /admin/delivery/riders | delivery-admin.controller · /admin/delivery/riders | OK | delivery_admin_api.dart. OpenAPI. |
| GET /admin/delivery/runs | logistics.controller · /admin/delivery/runs | OK | admin_logistics_api.dart. OpenAPI. |
| GET /admin/delivery/runs/{} | logistics.controller · /admin/delivery/runs/:id | OK | admin_logistics_api.dart. OpenAPI. |
| GET /admin/delivery/shifts | shifts.controller · /admin/delivery/shifts | OK | delivery_shifts_api.dart. Fuera del OpenAPI local. |
| GET /admin/delivery/shifts/{} | shifts.controller · /admin/delivery/shifts/:id | OK | delivery_shifts_api.dart. Fuera del OpenAPI local. |
| GET /admin/delivery/shipments | delivery-admin.controller · /admin/delivery/shipments | OK | delivery_admin_api.dart. OpenAPI. |
| GET /admin/delivery-zones | delivery-zones.controller · /admin/delivery-zones | OK | admin_delivery_zones_api.dart. OpenAPI. |
| GET /admin/delivery-zones/{} | delivery-zones.controller · /admin/delivery-zones/:id | OK | admin_delivery_zones_api.dart. OpenAPI. |
| GET /admin/featured/credits | featured.controller · /admin/featured/credits | OK | featured_admin_api.dart. OpenAPI. |
| GET /admin/featured/placements | featured.controller · /admin/featured/placements | OK | featured_admin_api.dart. OpenAPI. |
| GET /admin/featured/rates | featured.controller · /admin/featured/rates | OK | featured_admin_api.dart. OpenAPI. |
| GET /admin/featured/revenue | featured.controller · /admin/featured/revenue | OK | featured_admin_api.dart. OpenAPI. |
| GET /admin/identity/verifications | identity.controller · /admin/identity/verifications | OK | admin_identity_api.dart. OpenAPI. |
| GET /admin/identity/verifications/{} | identity.controller · /admin/identity/verifications/:id | OK | admin_identity_api.dart. OpenAPI. |
| GET /admin/kyc-pending | admin.controller · /admin/kyc-pending | OK | admin_api.dart. OpenAPI. |
| GET /admin/lives | lives.controller · /admin/lives | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| GET /admin/lives/coin-packages | lives.controller · /admin/lives/coin-packages | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| GET /admin/lives/gift-payouts | lives.controller · /admin/lives/gift-payouts | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| GET /admin/lives/gifts | lives.controller · /admin/lives/gifts | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| GET /admin/orders | admin-orders.controller · /admin/orders | OK | admin_orders_api.dart. OpenAPI. |
| GET /admin/orders/{} | admin-orders.controller · /admin/orders/:id | OK | admin_orders_api.dart, orders_provider.dart. OpenAPI. |
| GET /admin/payment-intents/{} | late-payment.controller · /admin/payment-intents/:id | OK | admin_payment_intents_api.dart. OpenAPI. |
| GET /admin/plans | plans.controller · /admin/plans | OK | admin_plans_api.dart. OpenAPI. |
| GET /admin/plans/{} | plans.controller · /admin/plans/:id | OK | admin_plans_api.dart. OpenAPI. |
| GET /admin/plans/revenue | plans.controller · /admin/plans/revenue | OK | admin_plans_api.dart. OpenAPI. |
| GET /admin/plans/subscriptions | plans.controller · /admin/plans/subscriptions | OK | admin_plans_api.dart. OpenAPI. |
| GET /admin/users | admin.controller · /admin/users | OK | admin_api.dart. OpenAPI. |
| GET /admin/warehouses | logistics.controller · /admin/warehouses | OK | admin_logistics_api.dart. OpenAPI. |
| GET /admin/warehouses/{} | logistics.controller · /admin/warehouses/:id | OK | admin_logistics_api.dart. OpenAPI. |
| PATCH /admin/delivery/riders/{} | delivery-admin.controller · /admin/delivery/riders/:id | OK | delivery_admin_api.dart. OpenAPI. |
| PATCH /admin/delivery/runs/{}/rider | logistics.controller · /admin/delivery/runs/:id/rider | OK | admin_logistics_api.dart. OpenAPI. |
| PATCH /admin/delivery/shifts/{} | shifts.controller · /admin/delivery/shifts/:id | OK | delivery_shifts_api.dart. Fuera del OpenAPI local. |
| PATCH /admin/delivery/shipments/{}/assign | delivery-admin.controller · /admin/delivery/shipments/:id/assign | OK | delivery_admin_api.dart. OpenAPI. |
| PATCH /admin/delivery-zones/{} | delivery-zones.controller · /admin/delivery-zones/:id | OK | admin_delivery_zones_api.dart. OpenAPI. |
| PATCH /admin/featured/placements/{}/cancel | featured.controller · /admin/featured/placements/:id/cancel | OK | featured_admin_api.dart. OpenAPI. |
| PATCH /admin/kyc/{} | admin.controller · /admin/kyc/:sellerId | OK | admin_api.dart. OpenAPI. |
| PATCH /admin/lives/coin-packages/{} | lives.controller · /admin/lives/coin-packages/:id | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| PATCH /admin/lives/gifts/{} | lives.controller · /admin/lives/gifts/:id | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| PATCH /admin/orders/{}/resolve-dispute | admin.controller · /admin/orders/:orderId/resolve-dispute | OK | admin_api.dart. OpenAPI. |
| PATCH /admin/plans/{} | plans.controller · /admin/plans/:id | OK | admin_plans_api.dart. OpenAPI. |
| PATCH /admin/products/{}/status | admin-orders.controller · /admin/products/:id/status | OK | admin_orders_api.dart. OpenAPI. |
| PATCH /admin/users/{}/status | admin.controller · /admin/users/:userId/status | OK | admin_api.dart. OpenAPI. |
| PATCH /admin/users/{}/strikes/reset | admin.controller · /admin/users/:userId/strikes/reset | OK | admin_api.dart. OpenAPI. |
| PATCH /admin/warehouses/{} | logistics.controller · /admin/warehouses/:id | OK | admin_logistics_api.dart. OpenAPI. |
| POST /admin/delivery/intercity-rates | delivery-admin.controller · /admin/delivery/intercity-rates | OK | delivery_admin_api.dart. OpenAPI. |
| POST /admin/delivery/rates | delivery-admin.controller · /admin/delivery/rates | OK | delivery_admin_api.dart, delivery_repository.dart. OpenAPI. |
| POST /admin/delivery/riders | delivery-admin.controller · /admin/delivery/riders | OK | delivery_admin_api.dart. OpenAPI. |
| POST /admin/delivery/runs/{}/cancel | logistics.controller · /admin/delivery/runs/:id/cancel | OK | admin_logistics_api.dart. OpenAPI. |
| POST /admin/delivery/shifts | shifts.controller · /admin/delivery/shifts | OK | delivery_shifts_api.dart. Fuera del OpenAPI local. |
| POST /admin/delivery/shifts/{}/generate | shifts.controller · /admin/delivery/shifts/:id/generate | OK | delivery_shifts_api.dart. Fuera del OpenAPI local. |
| POST /admin/delivery/shipments/{}/arrived | delivery-admin.controller · /admin/delivery/shipments/:id/arrived | OK | delivery_admin_api.dart. OpenAPI. |
| POST /admin/delivery/shipments/{}/fail | delivery-admin.controller · /admin/delivery/shipments/:id/fail | OK | delivery_admin_api.dart. OpenAPI. |
| POST /admin/delivery/shipments/{}/retry | delivery-admin.controller · /admin/delivery/shipments/:id/retry | OK | delivery_admin_api.dart. OpenAPI. |
| POST /admin/delivery/shipments/{}/return | delivery-admin.controller · /admin/delivery/shipments/:id/return | OK | delivery_admin_api.dart. OpenAPI. |
| POST /admin/delivery-zones | delivery-zones.controller · /admin/delivery-zones | OK | admin_delivery_zones_api.dart. OpenAPI. |
| POST /admin/featured/rates | featured.controller · /admin/featured/rates | OK | featured_admin_api.dart. OpenAPI. |
| POST /admin/identity/verifications/{}/decision | identity.controller · /admin/identity/verifications/:id/decision | OK | admin_identity_api.dart. OpenAPI. |
| POST /admin/lives/{}/end | lives.controller · /admin/lives/:id/end | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| POST /admin/lives/coin-packages | lives.controller · /admin/lives/coin-packages | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| POST /admin/lives/coins/adjust | lives.controller · /admin/lives/coins/adjust | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| POST /admin/lives/gift-payouts/{}/retry | lives.controller · /admin/lives/gift-payouts/:id/retry | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| POST /admin/lives/gift-payouts/run | lives.controller · /admin/lives/gift-payouts/run | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| POST /admin/lives/gifts | lives.controller · /admin/lives/gifts | OK | admin_lives_api.dart. Fuera del OpenAPI local. |
| POST /admin/orders/{}/payout/retry | admin-orders.controller · /admin/orders/:id/payout/retry | OK | admin_orders_api.dart. OpenAPI. |
| POST /admin/payment-intents/{}/reject-report | late-payment.controller · /admin/payment-intents/:id/reject-report | OK | admin_payment_intents_api.dart. OpenAPI. |
| POST /admin/payment-intents/{}/verify | late-payment.controller · /admin/payment-intents/:id/verify | OK | admin_payment_intents_api.dart. OpenAPI. |
| POST /admin/plans | plans.controller · /admin/plans | OK | admin_plans_api.dart. OpenAPI. |
| POST /admin/plans/{}/options | plans.controller · /admin/plans/:id/options | OK | admin_plans_api.dart. OpenAPI. |
| POST /admin/plans/sellers/{}/assign | plans.controller · /admin/plans/sellers/:sellerId/assign | OK | admin_plans_api.dart. OpenAPI. |
| POST /admin/warehouses | logistics.controller · /admin/warehouses | OK | admin_logistics_api.dart. OpenAPI. |
| POST /admin/warehouses/{}/staff | logistics.controller · /admin/warehouses/:id/staff | OK | admin_logistics_api.dart. OpenAPI. |
| PUT /admin/delivery/shifts/{}/riders | shifts.controller · /admin/delivery/shifts/:id/riders | OK | delivery_shifts_api.dart. Fuera del OpenAPI local. |
| PUT /admin/lives/coin-value | lives.controller · /admin/lives/coin-value | OK | admin_lives_api.dart. Fuera del OpenAPI local. |

### /analytics

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| POST /analytics/views | analytics.controller · /analytics/views | OK | analytics_api.dart. OpenAPI. |

### /auth

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| POST /auth/2fa/disable | auth.controller · /auth/2fa/disable | OK | auth_api.dart, auth_repository.dart. OpenAPI. |
| POST /auth/2fa/enable | auth.controller · /auth/2fa/enable | OK | auth_api.dart, auth_repository.dart. OpenAPI. |
| POST /auth/2fa/generate | auth.controller · /auth/2fa/generate | OK | auth_api.dart, auth_repository.dart. OpenAPI. |
| POST /auth/2fa/verify | auth.controller · /auth/2fa/verify | OK | auth_api.dart, auth_repository.dart. OpenAPI. |
| POST /auth/change-password | auth.controller · /auth/change-password | OK | auth_api.dart. OpenAPI. |
| POST /auth/forgot-password | auth.controller · /auth/forgot-password | OK | auth_api.dart, auth_repository.dart. OpenAPI. |
| POST /auth/kyc/upload | auth.controller · /auth/kyc/upload | OK | auth_api.dart. OpenAPI. |
| POST /auth/login | auth.controller · /auth/login | OK | auth_api.dart, auth_repository.dart. OpenAPI. |
| POST /auth/register | auth.controller · /auth/register | OK | auth_api.dart, auth_repository.dart. OpenAPI. |
| POST /auth/reset-password | auth.controller · /auth/reset-password | OK | auth_api.dart, auth_repository.dart. OpenAPI. |

### /cart

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| DELETE /cart/items/{} | cart.controller · /cart/items/:itemId | OK | cart_api.dart, orders_repository.dart. OpenAPI. |
| GET /cart | cart.controller · /cart | OK | cart_api.dart, orders_repository.dart. OpenAPI. |
| PATCH /cart/items/{} | cart.controller · /cart/items/:itemId | OK | cart_api.dart, orders_repository.dart. OpenAPI. |
| POST /cart/checkout | cart.controller · /cart/checkout | OK | cart_api.dart. OpenAPI. |
| POST /cart/items | cart.controller · /cart/items | OK | cart_api.dart, orders_repository.dart. OpenAPI. |
| POST /cart/quote | cart.controller · /cart/quote | OK | cart_api.dart. OpenAPI. |

### /categories

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| DELETE /categories/{} | categories.controller · /categories/:id | OK | catalog_repository.dart, categories_api.dart. OpenAPI. |
| DELETE /categories/subcategories/{} | categories.controller · /categories/subcategories/:id | OK | categories_api.dart. OpenAPI. |
| GET /categories | categories.controller · /categories | OK | catalog_repository.dart, categories_api.dart. OpenAPI. |
| GET /categories/subcategories/{}/measurement-fields | categories.controller · /categories/subcategories/:id/measurement-fields | OK | categories_api.dart. OpenAPI. |
| PATCH /categories/{} | categories.controller · /categories/:id | OK | catalog_repository.dart, categories_api.dart. OpenAPI. |
| PATCH /categories/subcategories/{} | categories.controller · /categories/subcategories/:id | OK | categories_api.dart. OpenAPI. |
| POST /categories | categories.controller · /categories | OK | catalog_repository.dart, categories_api.dart. OpenAPI. |
| POST /categories/{}/subcategories | categories.controller · /categories/:id/subcategories | OK | categories_api.dart. OpenAPI. |

### /chat

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /chat/sessions | chat.controller · /chat/sessions | OK | chat_api.dart. OpenAPI. |
| GET /chat/sessions/{}/messages | chat.controller · /chat/sessions/:sessionId/messages | OK | chat_api.dart. OpenAPI. |
| GET /chat/sessions/counts | chat.controller · /chat/sessions/counts | OK | chat_api.dart. OpenAPI. |
| GET /chat/unread-count | chat.controller · /chat/unread-count | OK | chat_api.dart. OpenAPI. |
| POST /chat/sessions | chat.controller · /chat/sessions | OK | chat_api.dart. OpenAPI. |
| POST /chat/sessions/{}/messages | chat.controller · /chat/sessions/:sessionId/messages | OK | chat_api.dart. OpenAPI. |
| POST /chat/sessions/{}/read | chat.controller · /chat/sessions/:sessionId/read | OK | chat_api.dart. OpenAPI. |

### /coins

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /coins/history | lives.controller · /coins/history | OK | coins_api.dart. Fuera del OpenAPI local. |
| GET /coins/packages | lives.controller · /coins/packages | OK | coins_api.dart. Fuera del OpenAPI local. |
| GET /coins/wallet | lives.controller · /coins/wallet | OK | coins_api.dart. Fuera del OpenAPI local. |
| POST /coins/purchase | lives.controller · /coins/purchase | OK | coins_api.dart. Fuera del OpenAPI local. |

### /config

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /config/maps | logistics.controller · /config/maps | OK | maps_config_api.dart. OpenAPI. |
| GET /config/share | share.controller · /config/share | OK | share_api.dart. OpenAPI. |

### /delivery

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /delivery/me/earnings | delivery.controller · /delivery/me/earnings | OK | delivery_api.dart. OpenAPI. |
| GET /delivery/me/shifts | logistics.controller · /delivery/me/shifts | OK | delivery_shifts_api.dart. Fuera del OpenAPI local. |
| GET /delivery/runs | logistics.controller · /delivery/runs | OK | rider_runs_api.dart. OpenAPI. |
| GET /delivery/runs/{} | logistics.controller · /delivery/runs/:id | OK | rider_runs_api.dart. OpenAPI. |
| GET /delivery/shipments | delivery.controller · /delivery/shipments | OK | delivery_api.dart. OpenAPI. |
| GET /delivery/shipments/{} | delivery.controller · /delivery/shipments/:id | OK | delivery_api.dart. OpenAPI. |
| POST /delivery/location | logistics.controller · /delivery/location | OK | rider_runs_api.dart. OpenAPI. |
| POST /delivery/orders/{}/pickup | delivery.controller · /delivery/orders/:orderId/pickup | OK | delivery_api.dart. OpenAPI. |
| POST /delivery/runs/{}/start | logistics.controller · /delivery/runs/:id/start | OK | rider_runs_api.dart. OpenAPI. |
| POST /delivery/runs/{}/stops/{}/arrived | logistics.controller · /delivery/runs/:id/stops/:stopId/arrived | OK | rider_runs_api.dart. OpenAPI. |
| POST /delivery/runs/{}/stops/{}/fail | logistics.controller · /delivery/runs/:id/stops/:stopId/fail | OK | rider_runs_api.dart. OpenAPI. |
| POST /delivery/shipments/{}/deliver | delivery.controller · /delivery/shipments/:id/deliver | OK | delivery_api.dart. OpenAPI. |
| POST /delivery/shipments/{}/dispatch | delivery.controller · /delivery/shipments/:id/dispatch | OK | delivery_api.dart. OpenAPI. |
| POST /delivery/shipments/{}/fail | delivery.controller · /delivery/shipments/:id/fail | OK | delivery_api.dart. OpenAPI. |
| POST /delivery/shipments/{}/start | delivery.controller · /delivery/shipments/:id/start | OK | delivery_api.dart. OpenAPI. |

### /delivery-zones

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /delivery-zones | delivery-zones.controller · /delivery-zones | OK | delivery_zones_api.dart. OpenAPI. |

### /dev

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /dev/payments/mode | dev-payments.controller · /dev/payments/mode | OK | payment_screen.dart. Fuera del OpenAPI local. |
| POST /dev/payments/{}/confirm | dev-payments.controller · /dev/payments/:intentId/confirm | OK | payment_screen.dart. Fuera del OpenAPI local. |

### /featured

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /featured/availability | featured.controller · /featured/availability | OK | featured_api.dart. OpenAPI. |
| GET /featured/credits | featured.controller · /featured/credits | OK | featured_api.dart. OpenAPI. |
| GET /featured/placements/mine | featured.controller · /featured/placements/mine | OK | featured_api.dart. OpenAPI. |
| GET /featured/rates | featured.controller · /featured/rates | OK | featured_api.dart. OpenAPI. |
| POST /featured/credits/{}/redeem | featured.controller · /featured/credits/:id/redeem | OK | featured_api.dart. OpenAPI. |
| POST /featured/placements | featured.controller · /featured/placements | OK | featured_api.dart. OpenAPI. |

### /handoffs

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| POST /handoffs/scan | logistics.controller · /handoffs/scan | OK | handoff_api.dart. OpenAPI. |

### /health

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /health | health.controller · /health | OK | app_drawer.dart, health_api.dart. OpenAPI. |

### /home

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /home/featured | home.controller · /home/featured | OK | home_api.dart. OpenAPI. |

### /identity

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /identity/verifications/me | identity.controller · /identity/verifications/me | OK | identity_api.dart. OpenAPI. |
| POST /identity/verifications | identity.controller · /identity/verifications | OK | identity_api.dart. OpenAPI. |
| POST /identity/verifications/{}/submit | identity.controller · /identity/verifications/:id/submit | OK | identity_api.dart. OpenAPI. |
| PUT /identity/verifications/{}/documents/{} | identity.controller · /identity/verifications/:id/documents/:kind | OK | identity_api.dart. OpenAPI. |

### /lives

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /lives | lives.controller · /lives | OK | lives_api.dart. Fuera del OpenAPI local. |
| GET /lives/{} | lives.controller · /lives/:id | OK | lives_api.dart. Fuera del OpenAPI local. |
| GET /lives/{}/gifts/summary | lives.controller · /lives/:id/gifts/summary | OK | lives_api.dart. Fuera del OpenAPI local. |
| GET /lives/gifts | lives.controller · /lives/gifts | OK | lives_api.dart. Fuera del OpenAPI local. |
| GET /lives/me | lives.controller · /lives/me | OK | lives_api.dart. Fuera del OpenAPI local. |
| GET /lives/me/earnings | lives.controller · /lives/me/earnings | OK | lives_api.dart. Fuera del OpenAPI local. |
| GET /lives/recommended | lives.controller · /lives/recommended | OK | lives_api.dart. Fuera del OpenAPI local. |
| PATCH /lives/{} | lives.controller · /lives/:id | OK | lives_api.dart. Fuera del OpenAPI local. |
| POST /lives | lives.controller · /lives | OK | lives_api.dart. Fuera del OpenAPI local. |
| POST /lives/{}/end | lives.controller · /lives/:id/end | OK | lives_api.dart. Fuera del OpenAPI local. |
| POST /lives/{}/gifts | lives.controller · /lives/:id/gifts | OK | lives_api.dart. Fuera del OpenAPI local. |
| POST /lives/{}/join | lives.controller · /lives/:id/join | OK | lives_api.dart. Fuera del OpenAPI local. |
| POST /lives/{}/moderation | lives.controller · /lives/:id/moderation | OK | lives_api.dart. Fuera del OpenAPI local. |
| POST /lives/{}/pin | lives.controller · /lives/:id/pin | OK | lives_api.dart. Fuera del OpenAPI local. |
| POST /lives/{}/start | lives.controller · /lives/:id/start | OK | lives_api.dart. Fuera del OpenAPI local. |
| PUT /lives/{}/products | lives.controller · /lives/:id/products | OK | lives_api.dart. Fuera del OpenAPI local. |

### /notifications

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /notifications | notifications.controller · /notifications | OK | notifications_api.dart. OpenAPI. |
| GET /notifications/history | notifications.controller · /notifications/history | OK | notifications_api.dart. OpenAPI. |
| PATCH /notifications/{}/read | notifications.controller · /notifications/:id/read | OK | notifications_api.dart. OpenAPI. |
| PATCH /notifications/read-all | notifications.controller · /notifications/read-all | OK | notifications_api.dart. OpenAPI. |

### /offers

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /offers/mine | offers.controller · /offers/mine | OK | offers_api.dart. OpenAPI. |
| GET /offers/product/{} | offers.controller · /offers/product/:id | OK | offers_api.dart. OpenAPI. |
| PATCH /offers/{}/cancel | offers.controller · /offers/:id/cancel | OK | offers_api.dart. OpenAPI. |
| POST /offers | offers.controller · /offers | OK | offers_api.dart. OpenAPI. |

### /orders

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /orders/{} | orders.controller · /orders/:id | OK | orders_api.dart. OpenAPI. |
| GET /orders/{}/delivery-code | orders.controller · /orders/:id/delivery-code | OK | orders_api.dart. OpenAPI. |
| GET /orders/{}/delivery-qr | logistics.controller · /orders/:orderId/delivery-qr | OK | handoff_api.dart. OpenAPI. |
| GET /orders/{}/label | logistics.controller · /orders/:orderId/label | OK | handoff_api.dart. OpenAPI. |
| GET /orders/my-purchases | orders.controller · /orders/my-purchases | OK | orders_api.dart. OpenAPI. |
| GET /orders/my-sales | orders.controller · /orders/my-sales | OK | orders_api.dart, sales_repository.dart. OpenAPI. |
| GET /orders/my-sales/summary | orders.controller · /orders/my-sales/summary | OK | sales_repository.dart. |
| PATCH /orders/{}/ready | orders.controller · /orders/:id/ready | OK | orders_api.dart. OpenAPI. |
| POST /orders | orders.controller · /orders | OK | orders_api.dart. OpenAPI. |
| POST /orders/{}/cancel | orders.controller · /orders/:id/cancel | OK | orders_api.dart. OpenAPI. |
| POST /orders/{}/confirm-receipt | orders.controller · /orders/:id/confirm-receipt | OK | orders_api.dart. OpenAPI. |
| POST /orders/{}/dispute | orders.controller · /orders/:id/dispute | OK | orders_api.dart. OpenAPI. |
| POST /orders/quote | orders.controller · /orders/quote | OK | orders_api.dart. OpenAPI. |
| POST /orders/webhook/payment | orders.controller · /orders/webhook/payment | OK | orders_api.dart. OpenAPI. |

### /payment-intents

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /payment-intents/{} | late-payment.controller · /payment-intents/:id | OK | payment_intents_api.dart. OpenAPI. |
| GET /payment-intents/me/last-expired | late-payment.controller · /payment-intents/me/last-expired | OK | payment_intents_api.dart. OpenAPI. |
| POST /payment-intents/{}/report-payment | late-payment.controller · /payment-intents/:id/report-payment | OK | payment_intents_api.dart. OpenAPI. |

### /payments

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /payments/my-payouts | payments.controller · /payments/my-payouts | OK | payments_api.dart. OpenAPI. |

### /plans

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /plans | plans.controller · /plans | OK | plans_public_api.dart. OpenAPI. |

### /products

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| DELETE /products/{} | products.controller · /products/:id | OK | catalog_repository.dart, products_api.dart. OpenAPI. |
| GET /products | products.controller · /products | OK | catalog_repository.dart, products_api.dart. OpenAPI. |
| GET /products/{} | products.controller · /products/:id | OK | catalog_repository.dart, products_api.dart. OpenAPI. |
| GET /products/mine | products.controller · /products/mine | OK | catalog_repository.dart, products_api.dart. OpenAPI. |
| PATCH /products/{} | products.controller · /products/:id | OK | catalog_repository.dart, products_api.dart. OpenAPI. |
| PATCH /products/{}/status | products.controller · /products/:id/status | OK | catalog_repository.dart, products_api.dart. OpenAPI. |
| POST /products | products.controller · /products | OK | catalog_repository.dart, products_api.dart. OpenAPI. |
| POST /products/reindex | products.controller · /products/reindex | OK | products_api.dart. OpenAPI. |

### /reviews

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| DELETE /reviews/{} | reviews.controller · /reviews/:id | OK | reviews_api.dart. OpenAPI. |
| DELETE /reviews/mine/{} | reviews.controller · /reviews/mine/:id | OK | reviews_api.dart. OpenAPI. |
| GET /reviews/mine | reviews.controller · /reviews/mine | OK | reviews_api.dart. OpenAPI. |
| GET /reviews/product/{} | reviews.controller · /reviews/product/:productId | OK | reviews_api.dart. OpenAPI. |
| GET /reviews/seller/{} | reviews.controller · /reviews/seller/:sellerId | OK | reviews_api.dart. OpenAPI. |
| PATCH /reviews/{} | reviews.controller · /reviews/:id | OK | reviews_api.dart. OpenAPI. |
| POST /reviews/{}/reply | reviews.controller · /reviews/:id/reply | OK | reviews_api.dart. OpenAPI. |
| POST /reviews/order/{} | reviews.controller · /reviews/order/:orderId | OK | reviews_api.dart. OpenAPI. |

### /shipments

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /shipments/{}/custody | logistics.controller · /shipments/:id/custody | OK | handoff_api.dart. OpenAPI. |
| GET /shipments/{}/tracking | logistics.controller · /shipments/:id/tracking | OK | handoff_api.dart. OpenAPI. |

### /storage

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| POST /storage/upload | storage.controller · /storage/upload | OK | storage_api.dart, storage_repository.dart. OpenAPI. |
| POST /storage/upload-multiple | storage.controller · /storage/upload-multiple | OK | storage_api.dart, storage_repository.dart. OpenAPI. |

### /stores

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| DELETE /stores/me/subscription/pending | plans.controller · /stores/me/subscription/pending | OK | my_subscription_api.dart. OpenAPI. |
| DELETE /stores/staff/{} | staff.controller · /stores/staff/:id | OK | staff_api.dart. OpenAPI. |
| GET /stores/{} | stores.controller · /stores/:sellerId | OK | store_repository.dart, stores_api.dart. OpenAPI. |
| GET /stores/{}/catalog | stores.controller · /stores/:sellerId/catalog | OK | stores_api.dart. OpenAPI. |
| GET /stores/bank-details | stores.controller · /stores/bank-details | OK | store_repository.dart, stores_api.dart. OpenAPI. |
| GET /stores/me/earnings | stores.controller · /stores/me/earnings | OK | stores_api.dart. OpenAPI. |
| GET /stores/me/subscription | plans.controller · /stores/me/subscription | OK | my_subscription_api.dart. OpenAPI. |
| GET /stores/staff | staff.controller · /stores/staff | OK | staff_api.dart. OpenAPI. |
| GET /stores/staff/me/metrics | staff.controller · /stores/staff/me/metrics | OK | staff_api.dart. OpenAPI. |
| GET /stores/staff/metrics | staff.controller · /stores/staff/metrics | OK | staff_api.dart. OpenAPI. |
| GET /stores/subscription/plans | stores.controller · /stores/subscription/plans | OK | stores_api.dart. OpenAPI. |
| GET /stores/top-rated | stores.controller · /stores/top-rated | OK | store_repository.dart, stores_api.dart. OpenAPI. |
| PATCH /stores/bank-details | stores.controller · /stores/bank-details | OK | store_repository.dart, stores_api.dart. OpenAPI. |
| PATCH /stores/me/subscription | plans.controller · /stores/me/subscription | OK | my_subscription_api.dart. OpenAPI. |
| PATCH /stores/profile | stores.controller · /stores/profile | OK | stores_api.dart. OpenAPI. |
| PATCH /stores/staff/{} | staff.controller · /stores/staff/:id | OK | staff_api.dart. OpenAPI. |
| POST /stores/me/subscription | plans.controller · /stores/me/subscription | OK | my_subscription_api.dart. OpenAPI. |
| POST /stores/me/subscription/renew | plans.controller · /stores/me/subscription/renew | OK | my_subscription_api.dart. OpenAPI. |
| POST /stores/staff | staff.controller · /stores/staff | OK | staff_api.dart. OpenAPI. |

### /support

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /support/my-tickets | support.controller · /support/my-tickets | OK | support_api.dart. OpenAPI. |
| GET /support/stats | support.controller · /support/stats | OK | support_api.dart. OpenAPI. |
| GET /support/tickets | support.controller · /support/tickets | OK | support_api.dart. OpenAPI. |
| PATCH /support/ticket/{}/resolve | support.controller · /support/ticket/:id/resolve | OK | support_api.dart. OpenAPI. |
| POST /support | support.controller · /support | OK | support_api.dart. OpenAPI. |

### /users

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| DELETE /users/me/addresses/{} | addresses.controller · /users/me/addresses/:id | OK | addresses_api.dart. OpenAPI. |
| DELETE /users/me/devices/{} | devices.controller · /users/me/devices/:token | OK | devices_api.dart. OpenAPI. |
| DELETE /users/me/favorites/{} | favorites.controller · /users/me/favorites/:productId | OK | favorites_api.dart. OpenAPI. |
| GET /users/me | users.controller · /users/me | OK | auth_repository.dart, users_api.dart. OpenAPI. |
| GET /users/me/addresses | addresses.controller · /users/me/addresses | OK | addresses_api.dart. OpenAPI. |
| GET /users/me/devices | devices.controller · /users/me/devices | OK | devices_api.dart. OpenAPI. |
| GET /users/me/favorites | favorites.controller · /users/me/favorites | OK | favorites_api.dart, favorites_provider.dart. OpenAPI. |
| GET /users/me/favorites/ids | favorites.controller · /users/me/favorites/ids | OK | favorites_api.dart. OpenAPI. |
| PATCH /users/me | users.controller · /users/me | OK | users_api.dart. OpenAPI. |
| PATCH /users/me/addresses/{} | addresses.controller · /users/me/addresses/:id | OK | addresses_api.dart. OpenAPI. |
| POST /users/delete-account | users.controller · /users/delete-account | OK | users_api.dart. OpenAPI. |
| POST /users/export-data | users.controller · /users/export-data | OK | users_api.dart. OpenAPI. |
| POST /users/me/addresses | addresses.controller · /users/me/addresses | OK | addresses_api.dart. OpenAPI. |
| POST /users/me/contact-change | contact-change.controller · /users/me/contact-change | OK | auth_repository.dart, contact_change_api.dart. OpenAPI. |
| POST /users/me/contact-change/{}/confirm | contact-change.controller · /users/me/contact-change/:changeId/confirm | OK | auth_repository.dart, contact_change_api.dart. OpenAPI. |
| POST /users/me/devices | devices.controller · /users/me/devices | OK | devices_api.dart. OpenAPI. |
| POST /users/me/favorites | favorites.controller · /users/me/favorites | OK | favorites_api.dart. OpenAPI. |
| POST /users/me/favorites/sync | favorites.controller · /users/me/favorites/sync | OK | favorites_api.dart. OpenAPI. |
| POST /users/upgrade-to-seller | users.controller · /users/upgrade-to-seller | OK | auth_repository.dart, users_api.dart. OpenAPI. |

### /v1

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| POST /v1/media/token | media.controller · /v1/media/token | OK | live_media_api.dart. Fuera del OpenAPI local. |

### /warehouse

| Endpoint front | Endpoint back | Estado | Detalle |
| --- | --- | --- | --- |
| GET /warehouse/discrepancies | logistics.controller · /warehouse/discrepancies | OK | warehouse_operator_api.dart. OpenAPI. |
| GET /warehouse/inventory | logistics.controller · /warehouse/inventory | OK | warehouse_operator_api.dart. OpenAPI. |
| GET /warehouse/me | logistics.controller · /warehouse/me | OK | warehouse_operator_api.dart. OpenAPI. |
| GET /warehouse/runs | logistics.controller · /warehouse/runs | OK | warehouse_operator_api.dart. OpenAPI. |
| POST /warehouse/receive | logistics.controller · /warehouse/receive | OK | warehouse_operator_api.dart. OpenAPI. |
| POST /warehouse/runs/generate | logistics.controller · /warehouse/runs/generate | OK | warehouse_operator_api.dart. OpenAPI. |
| POST /warehouse/shipments/{}/dispatch | logistics.controller · /warehouse/shipments/:id/dispatch | OK | warehouse_operator_api.dart. OpenAPI. |

