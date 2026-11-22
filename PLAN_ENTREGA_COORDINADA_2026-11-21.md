# Jast: entrega coordinada, tarifa por uso, lives y perfil de tienda

**Armado:** 21-11-2026 · **Versión final:** 21-11-2026 (respuestas D1–D12, S1–S4, P1–P3 y los pedidos N1–N3).
**Estado:** cerrado y listo para delegar. Los supuestos menores están en §8.
**Reparto:** Codex programa en las copias (`.jast-verify-BackJast`, `.jast-verify-microlive`, `jota_store/lib`, `test`). Claude revisa los diffs, compila, corre jest, `flutter analyze` y el E2E, y pasa los cambios al repo real.
**Reglas:** las mismas de `PLAN_INTEGRACION_PRODUCCION_2026-11-20.md` §0. No se borra código de reparto, solo se apaga (vuelve en la fase 2). Migraciones solo aditivas y nunca contra la BD real sin OK del usuario.

---

## 0. Decisiones

| # | Decisión |
|---|---|
| D1 | La tarifa por uso se cobra **por cada tienda dentro de una misma compra** y la paga el comprador. |
| D2 | **Tramos por el subtotal de cada tienda:** ≤ 5.000 → 2 Bs · 5.000,01–10.000 → 5 Bs · 10.000,01–20.000 → 10 Bs · 20.000,01–30.000 → 20 Bs · > 30.000 → 50 Bs. **El precio de un producto no puede pasar de 30.000 Bs** (tampoco en el catálogo de un live). |
| D3 | La orden se libera solo con **las dos confirmaciones** (vendedor «Entregado» + comprador «Recibí»). Si falta alguna, queda en **«Entregas pendientes»** para los dos. A los 7 días del «Entregado» sin respuesta, el vendedor puede **pedir revisión al admin**. Nada se libera solo. |
| D4 | **Al vendedor no se le cobra comisión por venta**, solo la suscripción. |
| D5 | **Chat:** se puede compartir la ubicación (texto o pin del mapa). Los teléfonos y otros contactos se tapan, suman **1 strike** y muestran la leyenda «Si la compra se hace por fuera de la app, Jast no se hace responsable de estafas». |
| P1 | **Sanciones:** 3 strikes → **suspensión de 7 días** · 5 strikes → **baneo permanente**. |
| D6 | Puede seguir tiendas cualquier cuenta registrada (compradora o vendedora), pero no la tienda propia. |
| D7 | Pantalla de lives con pestañas **Todos** y **Seguidos**, más el bloque «Para ti». |
| D8 | Se mantiene la **programación de lives**. Para programar y para iniciar se exigen **50 seguidores**. Al iniciar se notifica a los seguidores. |
| P2 | Botón **«Recordarme»** en los lives programados (push 10 min antes). Los **lives programados se ven en el perfil de la tienda**. La tienda puede crear **horarios recurrentes** (por ejemplo, todos los martes y jueves a las 20:00). |
| D9 | En el catálogo del live, el vendedor escribe el **precio final** y la app muestra el % de descuento. |
| D10 | **Duración del QR:** compras (normal y live) **5 min** · monedas, destacados y suscripciones **10 min**. Mientras el QR está activo, el producto queda reservado; si vence, vuelve a estar disponible. |
| D11 | Se ocultan el delivery prioritario, el estándar, las rutas, los repartidores y los almacenes (fase 2). |
| D12 | **El comprador no acepta la entrega:** escribe el motivo y se abre una disputa. **El vendedor indica que no hubo entrega:** se reembolsa al comprador **sin la tarifa por uso**. |
| N1 | **Algoritmo de recomendación de lives** según las búsquedas (§5). |
| N2 | **Foto de portada** en el perfil de tienda (§6). |
| P3 | **El historial de búsquedas no se puede borrar** desde la app. |
| D13 | **Regalos de lives:** la app se queda con el **50 %** de cada regalo por defecto, y **el admin puede seguir editando el % de cada tipo de regalo**. **No hay pagos automáticos:** la tienda pide el retiro y solo puede hacerlo cuando su saldo llega a **1.000 Bs** (§4.6). |

---

## 1. Lo que ya existe y se reutiliza

| Pieza | Dónde | Qué aporta |
|---|---|---|
| Precio de live | `LiveProduct.livePrice`, `checkout.service.ts:610-620` | Solo se aplica con `liveId` y con el live `LIVE`. |
| Reserva de stock | `checkout.service.ts:190-210` | El QR reserva el stock y `releaseUnpaid` lo libera. |
| Escrow + payout | `escrow.service.ts` | `releaseNow` y el payout. |
| Chat por orden | `ChatSession.orderId` | Chat atado a la orden. |
| Filtro del chat | `chat.service.ts:379-420` | Detecta contacto, suma strikes y banea a los 3. |
| Disputas | `POST /orders/:id/dispute` | Congela los fondos y abre un ticket. |
| Programación de lives | `Live.scheduledAt`, `SCHEDULED`, `lives.service.ts:153-190` | Lives programados individuales. |
| Recomendador v1 | `live-recommendations.util.ts`, `GET /lives/recommended` | Puntaje por términos (de la app), categorías y popularidad. |
| Portada de tienda | `SellerProfile.bannerUrl`, `PATCH /stores/profile` | El back ya la acepta. El front no la usa. |
| Push y notificaciones | `notifications/`, `UserDevice` | Infraestructura de push. |

---

## 2. Apagar delivery, conductores y rutas (D11)

### Back
- Interruptor `DELIVERY_ENABLED=false`. Con el interruptor apagado:
  - Un `DeliveryEnabledGuard` responde 404 «Función no disponible» en los controllers de delivery, logistics, carrier-pickup, delivery-admin, runs, shifts, warehouses, handoff, tracking y custody.
  - No se registran los crons ni las colas de rutas, turnos, recojos y asignación.
  - `upgrade-to-courier` y la postulación de repartidor responden 404.
- `GET /config` expone `{ deliveryEnabled, liveMinFollowers, maxProductPrice, serviceFeeTiers, qrTtlMinutes }`.

### Front
- `AppFeatures.deliveryEnabled`, leído de `/config`.
- Quitar del router `/rider*`, `/warehouse*`, `/scan`, `/tracking/:id`, la etiqueta del paquete, `/admin/warehouses`, el admin de logística y `/auth/seller-courier-signup`. Un deep link viejo redirige a home.
- Ocultar el rol de repartidor, los menús, los botones de etiqueta/QR, el seguimiento, el selector de dirección, STANDARD/PRIORITY y el horario de recepción.

### Microservicios
- Sin cambios.

---

## 3. Compra con entrega coordinada (D1–D5, D12, P1)

### Estados (modo `COORDINATED`)

```
AWAITING_QR ──pago──► AWAITING_HANDOFF (escrow retenido, chat abierto)
   │                        │
 vence 5 min                ├─ vendedor «Entregado» + comprador «Recibí» ──► DELIVERED → payout inmediato
   ▼                        ├─ comprador «No lo recibí» + motivo ──────────► DISPUTED (lo resuelve el admin)
 stock liberado             ├─ vendedor «No se hizo la entrega» ───────────► REFUNDED (sin la tarifa)
                            └─ vendedor marcó y +7 días sin respuesta ─────► el vendedor puede pedir revisión (ticket al admin)
```

### Back
- **Schema (migración aditiva):**
  - `enum FulfillmentMode { PLATFORM_DELIVERY, COORDINATED }` y `OrderTicket.fulfillmentMode`, por defecto `COORDINATED`.
  - `OrderTicket.shipmentId` pasa a nullable.
  - `OrderTicket`: `sellerDeliveredAt`, `buyerConfirmedAt`, `sellerNotDeliveredAt`, `sellerNotDeliveredReason`, `reviewRequestedAt`.
  - `DeliveryStatus.AWAITING_HANDOFF`.
  - `MessageKind.LOCATION` + `Message.meta Json?` (`{ lat, lng, label }`).
  - `User.suspendedUntil DateTime?` (P1).
- **Tarifa (`orders/service-fee.util.ts`):**
  - `serviceFeeFor(storeSubtotal)` con los 5 tramos en `AppSetting` (editables por el admin).
  - Se agrupa por tienda dentro del checkout. La tarifa va en la primera orden de esa tienda y `PaymentIntent.serviceFeeAmount` es la suma.
  - Reemplaza `assignServiceFees` y `SERVICE_FEE_PER_PRODUCT`.
- **Comisión 0 (D4):** las órdenes nuevas guardan `commissionPercentage = 0` y el payout es el 100 % de los productos.
- **Precio máximo de 30.000:** al crear y editar producto (y variantes), y en el `livePrice`.
- **Checkout y quote coordinados:** sin dirección ni `Shipment`, con `deliveryAmount = 0`. Se rechazan `deliveryType` y `addressId` con el interruptor apagado.
- **Al pagar:**
  - `HELD_IN_ESCROW` + `AWAITING_HANDOFF`.
  - Se crea o reabre el chat de la orden (stage `POR_CONCRETAR`) con un mensaje `SYSTEM`: «Pago recibido. Coordinen aquí la entrega o el envío. El dinero se libera cuando los dos confirmen la entrega».
  - Push a los dos.
- **Endpoints:**
  - `POST /orders/:id/mark-delivered`: vendedor o encargado.
  - `POST /orders/:id/confirm-receipt`: comprador.
  - Con las dos confirmaciones: `DELIVERED` + `releaseNow` + chat `VENTA_CONCLUIDA` + reseña habilitada. Es idempotente.
  - `POST /orders/:id/reject-receipt { reason }`: comprador, motivo obligatorio. Abre la disputa y el chat pasa a `CERRADO_DISPUTA`.
  - `POST /orders/:id/mark-not-delivered { reason? }`: vendedor. Reembolsa los productos sin la tarifa, devuelve el stock y avisa a los dos.
  - `POST /orders/:id/request-review`: vendedor, solo con más de 7 días desde `sellerDeliveredAt` y sin `buyerConfirmedAt`. Crea un `SupportTicket` y avisa al comprador.
  - `GET /orders/pending-handoff?role=buyer|seller`: las órdenes `AWAITING_HANDOFF`, indicando qué confirmación falta.
- **Filtro del chat (D5):**
  - **Prohibido:** teléfonos (7 o más dígitos, con o sin separadores, `+591`), `wa.me`, `t.me`, correos y frases del tipo «escríbeme al…». Se tapa con `•••`, se suma 1 strike, se marca `flaggedByFilter` y el socket envía `showDisclaimer: true`.
  - **Permitido:** direcciones, calles, zonas y montos («50 Bs», «2 unidades»).
  - `POST /chat/:id/location { lat, lng, label? }` crea un mensaje `LOCATION`.
- **Sanciones (P1):**
  - 3 strikes → `SUSPENDED` con `suspendedUntil = ahora + 7 días`.
  - 5 strikes → `BANNED`.
  - Un cron horario reactiva a los suspendidos vencidos.
  - El guard JWT ya revalida el estado en cada request y debe aceptar `suspendedUntil` vencido como `ACTIVE`.
  - Notificación al usuario con el motivo y la fecha de fin.
  - El gateway desconecta los sockets (como hoy).
- **Tests jest:**
  - Los límites de los tramos (5.000 / 5.000,01 / 30.000 / 30.000,01).
  - Precio máximo.
  - Doble confirmación en los dos órdenes.
  - Rechazo → disputa.
  - No entrega → reembolso sin tarifa.
  - Revisión antes y después de 7 días.
  - Lista de pendientes.
  - Comisión 0.
  - Filtro: teléfono → strike; dirección y precio → sin strike.
  - 3 strikes → suspensión de 7 días y reactivación; 5 → baneo.
  - Mensaje de ubicación.

### Front
- **Checkout:**
  - Sin dirección.
  - Desglose por tienda con «Tarifa por uso de la app».
  - Aviso «La entrega la coordinas con el vendedor por chat».
- **Pago:**
  - Cuenta regresiva de 5:00.
  - Al confirmar, se abre el chat de la orden.
- **Detalle de la orden:**
  - Stepper: Pagado → Entregado por el vendedor → Recibido por el comprador.
  - Comprador: «Confirmar que recibí» y «No lo recibí» (sheet con motivo obligatorio).
  - Vendedor: «Marcar como entregado», «No se hizo la entrega» (con confirmación) y «Pedir revisión» (visible a los 7 días).
- **Chat:**
  - Banner fijo con el estado de la orden y los botones.
  - «Compartir ubicación»: GPS + mapa para elegir el punto (`core/location`).
  - Burbuja de ubicación con un mapa estático y «Abrir en Maps».
  - Leyenda bajo el mensaje tapado.
  - Aviso «Tienes N de 3 advertencias».
- **Cuenta suspendida:** pantalla con el motivo y la fecha de reactivación (al hacer login o ante un 403).
- **Entregas pendientes:** pantalla nueva desde «Mis compras» y «Mis ventas», con badge.
- **Formulario de producto:** precio ≤ 30.000 y el error del back.
- **DTOs, mappers y tests de contrato.**

---

## 4. Lives

### 4.1 Seguidores (D6)
- **Back:**
  - `model StoreFollow { userId, sellerId, createdAt, @@unique([userId, sellerId]) }` y `SellerProfile.followersCount` (contador en transacción).
  - `POST /stores/:id/follow` y `DELETE /stores/:id/follow`: JWT obligatorio, cualquier cuenta registrada, no la tienda propia.
  - `followersCount` e `isFollowing` en la tienda, la ficha del producto y el live.
  - `GET /users/me/following`.
- **Front:**
  - Botón Seguir / Siguiendo en el perfil de tienda, la ficha del producto y el header del live. Sin sesión, lleva al login.
  - Contador de seguidores.
  - «Tiendas que sigo» en la cuenta.

### 4.2 Programación, horarios recurrentes, recordatorios y aviso (D8, P2)
- **Back (schema):**
  - `model LiveSchedule`:
    - Campos: `{ id, sellerId, title, description?, coverUrl?, categoryId?, tags[], weekdays Int[] (1=lun…7=dom), startTime "HH:mm", timezone "America/La_Paz", startsOn, endsOn?, isActive, createdAt }`.
    - Es el horario recurrente que define la tienda.
  - `Live.scheduleId String?`: el live generado desde un horario.
  - `model LiveReminder { userId, liveId, notifiedAt?, @@unique([userId, liveId]) }`.
- **Back (reglas):**
  - **Para programar** (un live suelto o un horario recurrente) **y para iniciar**, se exigen 50 seguidores: 403 con `{ followersCount, required: 50 }`.
  - Horarios recurrentes:
    - CRUD con `POST/GET/PATCH/DELETE /lives/schedules`. La tienda puede pausar o borrar un horario.
    - Un cron diario (y uno al crear o editar el horario) genera los `Live` `SCHEDULED` de los **próximos 7 días** para cada horario activo. No duplica si ya existe ese día y hora.
    - Al editar el horario, se regeneran los futuros que no empezaron. Si un live ya tiene recordatorios, se mantiene y se avisa a quienes lo pidieron.
    - Cada live generado se puede editar o cancelar por separado (por ejemplo, «este martes no»).
  - Live programado que no inicia: sigue visible hasta 2 h después de la hora y después pasa a `CANCELLED` (cron). Si cancela, se avisa a quienes pidieron el recordatorio.
  - **Recordarme:**
    - `POST /lives/:id/remind` y `DELETE /lives/:id/remind`: con sesión, solo en lives `SCHEDULED`.
    - Un job Bull con delay en `scheduledAt − 10 min` manda el push «{tienda} empieza en 10 min: {título}». Si cambia la hora, se reprograma.
  - **Aviso al iniciar:** en `start`, un job `notifyFollowers(liveId)` manda push en lotes de 500 + una `Notification` en la app a los **seguidores y a quienes pidieron el recordatorio** (sin duplicar). Es idempotente por `liveId`.
  - Endpoints de lectura:
    - `GET /stores/:id/lives?status=SCHEDULED|LIVE`: los programados y el actual de la tienda.
    - `GET /stores/:id/live-schedules`: los horarios recurrentes activos, para mostrarlos en el perfil.
    - `GET /lives?scope=all|following&status=LIVE|SCHEDULED`.
- **Front:**
  - **Vendedor:**
    - El formulario de live tiene tres opciones: «Iniciar ahora», «Programar una vez» u «Horario recurrente» (días de la semana + hora + desde/hasta).
    - Pantalla «Mis horarios» con la lista y un switch de activo/pausado.
    - En «Mis lives», los próximos con la opción «Cancelar este».
    - Con menos de 50 seguidores, pantalla de bloqueo con progreso («32/50 seguidores») en lugar de los botones.
  - **Comprador:**
    - Tarjeta de live programado con la fecha y la hora, el contador «Empieza en…» y el botón **Recordarme / Te avisaremos**.
    - **Perfil de tienda:** una sección «En vivo ahora» (si hay), «Próximos lives» (con Recordarme) y «Horarios» («Martes y jueves · 20:00»).
    - El push abre la sala, o el detalle del programado si todavía no empezó.

### 4.3 Pantalla de lives (D7)
- **Todos:**
  - «Para ti» (recomendador, §5).
  - «En vivo ahora».
  - «Próximos» (con Recordarme).
- **Seguidos:** en vivo y próximos de las tiendas que sigo. Estado vacío: «Sigue tiendas para ver sus lives aquí».

### 4.4 Precio en el live (D9)
- **Back:**
  - Ya existe.
  - Agregar un test de que carrito, «Comprar ahora» y la ficha fuera del live nunca usan `livePrice`.
  - Validar `livePrice < price` y `≤ 30.000`.
- **Front:**
  - El campo se llama «Precio final en el live» y muestra el % calculado.
  - En la sala: precio tachado + precio de live + badge «Solo en este live».

### 4.5 QR y producto reservado (D10)
- **Back:**
  - TTL por propósito en `AppSetting`: `CHECKOUT` 5 min · `COINS`, `FEATURED` y `SUBSCRIPTION` 10 min. Se aplica en `payments.service.ts:57` y en el proveedor real.
  - Un job Bull con delay al vencer el QR → `releaseUnpaid`. El cron de respaldo pasa de 15 a 5 min.
  - `isReserved` (`stockAvailable = 0` y `stockReserved > 0`) en el catálogo del live y en la ficha.
  - Al reservar y al liberar un producto de un live activo, se avisa a microlive.
- **microlive:**
  - Evento `live.product.stock { productId, stockAvailable, reserved }` (en `back-events.service.ts`), que se reenvía a la sala.
  - Specs.
- **Front:**
  - Cuenta regresiva (5 o 10 min según el tipo).
  - Al vencer: «El QR venció, el producto volvió a estar disponible».
  - Badge «Reservado» y botón deshabilitado en tiempo real.

### 4.6 Ganancias de regalos: 50 % y retiro desde 1.000 Bs (D13)

**Hoy:**
- `splitGift` (`lives/gift-split.util.ts`) reparte cada regalo con el `platformPercentage` que el admin fija **por tipo de regalo** (`GiftType`).
- `gift-payouts.service.ts` paga solo **cada semana** cuando el saldo llega a `GIFT_PAYOUT_MIN_BS = 20` (después de la retención).

**Cambio:**
- **Back:**
  - **50 % por defecto, editable por el admin:**
    - Se mantiene el `platformPercentage` por `GiftType` y el admin lo sigue editando como hoy.
    - Un tipo de regalo nuevo arranca con **50 %** (default en el DTO y en el schema).
    - Los tipos de regalo existentes que no tengan 50 % se pasan a 50 % con un script. Claude lo corre con tu OK.
    - Los regalos ya enviados conservan el reparto con el que se registraron (`LiveGift.platformPercentage`); no se recalculan.
  - **Mínimo de 1.000 Bs:** `GIFT_PAYOUT_MIN_BS = 1000`, en `AppSetting lives.giftPayoutMinBs` (editable por el admin). Se mide sobre el **saldo disponible de la tienda** (su parte, ya pasada la retención). Con 50 %, la tienda necesita 2.000 Bs en regalos para llegar a 1.000 Bs.
  - **Retiro a pedido:**
    - `POST /lives/me/earnings/withdraw`: crea un `LiveGiftPayout` `PENDING` con todo el saldo disponible y lo envía (`send`).
    - Responde 400 si el saldo es menor a 1.000 Bs, si no hay cuenta bancaria o si ya hay un retiro `PENDING` o `PROCESSING`.
    - Tiene un lock por tienda para que dos toques no creen dos retiros.
  - **Sin pagos automáticos:**
    - Se elimina el `@Cron` semanal (`weeklyJob`) y `POST /admin/lives/gift-payouts/run`. Un payout solo nace de un retiro de la tienda.
    - El admin conserva el reintento de un retiro fallido.
    - Se quita `nextPayoutAt` del cálculo de ganancias.
  - `GET /lives/me/earnings` agrega:
    - `available`: lo que ya se puede retirar.
    - `minimumBs: 1000`.
    - `canWithdraw` y `missingBs`: cuánto falta.
    - El desglose por live: bruto, parte de la app (según el % de cada regalo) y neto para la tienda.
  - **Admin:** el listado de payouts muestra los retiros pedidos, y el total de la plataforma sale de `platformAmount` (ya existe).
  - **Tests jest:**
    - Reparto 50/50 con redondeo (la tienda absorbe el centavo).
    - Un % editado por el admin se aplica solo a los regalos posteriores.
    - Los regalos viejos no cambian.
    - Ya no existe ningún cron que cree payouts.
    - Retiro con 999,99 → 400 y con 1.000 → ok.
    - Doble toque → un solo retiro.
    - Sin cuenta bancaria → 400.
    - El webhook de la pasarela, aceptado y rechazado, devuelve el saldo si falla.
- **Front (ganancias de lives del vendedor):**
  - Tarjeta de saldo: «Disponible para retirar», con una barra de progreso hacia 1.000 Bs («Te faltan 240 Bs»).
  - Botón **«Retirar»**, deshabilitado debajo del mínimo. Al tocarlo, una confirmación con el monto y la cuenta bancaria.
  - Desglose por live: regalos recibidos → parte de Jast → tu ganancia.
  - Historial de retiros con su estado (pendiente, procesando, pagado, fallido + reintentar).
  - Texto: «Jast se queda con una parte de cada regalo (50 % por defecto). Puedes retirar desde 1.000 Bs».
  - En el admin de regalos: el campo de % se mantiene, con 50 como valor inicial.
  - En el admin: se quita el botón «Correr pagos semanales».

---

## 5. Recomendación de lives según las búsquedas (N1, P3)

**Objetivo:** que cada usuario vea primero los lives (en vivo y próximos) relacionados con lo que busca. Sin ML: reglas explicables y baratas.

### Señales

| Señal | Origen | Peso | Vida útil |
|---|---|---|---|
| Términos buscados | `SearchQuery { userId, query, terms[], categoryId?, createdAt }`, que se registra al buscar productos o lives con sesión | 3 en el título o los tags · 2 en los productos del catálogo · 1 en el nombre de la tienda | Decaimiento 0,5^(días/7). Se usa la ventana de 30 días. |
| Categoría buscada o tocada | Filtro de la búsqueda o clic en un resultado | 2 | 30 días, con decaimiento |
| Productos vistos | `ViewDaily` + `userId` | 1 por categoría | 14 días |
| Favoritos y compras | Ya se usan | 2 por categoría (máx. 3) | 90 días |
| Sigue a la tienda | `StoreFollow` | **+8** | — |
| Pidió recordatorio | `LiveReminder` | **+10** (para ese live) | — |
| Afinidad con la tienda | `LiveViewer { userId, liveId, watchedSec }`, que llega de microlive | +2 si vio más de 60 s | 30 días |
| Popularidad | `viewerCount` | log10(1 + viewers) × 0,5 | En el momento |
| Frescura | `startedAt` | +1 si empezó hace menos de 15 min | — |
| Cercanía (próximos) | `scheduledAt` | +1 si empieza en menos de 2 h | — |

### Reglas de la lista
1. Primero los que coinciden con algo del usuario (`matched`), después el resto por popularidad.
2. **Diversidad:** máximo 2 seguidos de la misma tienda o categoría en el top 10.
3. **Arranque en frío** (sin sesión o sin señales): seguidas → popularidad → frescura. Sin sesión, se usan los `interests` que manda la app (búsquedas locales), como hoy.
4. Se excluyen las tiendas suspendidas, baneadas o eliminadas, y los lives de la tienda propia.
5. Cada resultado trae `reason` («Porque buscaste "zapatillas"», «Tienda que sigues», «Popular ahora») para el chip de la tarjeta.

### Implementación
- **Back:**
  - `live-recommendations.util.ts` pasa a la v2: pesos en una constante, decaimiento, diversidad y `reason`. Funciones puras con tests de tabla.
  - `lives.service.ts recommended()`:
    - Carga las señales con un caché Redis de 5 min (`reco:signals:<userId>`).
    - Puntúa los `LIVE` y los `SCHEDULED` de las próximas 24 h.
    - Expone `GET /lives/recommended?section=live|upcoming&limit`.
  - **Registro de búsquedas:** en `products.controller` / `search`, de forma asíncrona y sin frenar la respuesta, con los términos normalizados por `interestTerms`.
  - **Retención (P3):**
    - El usuario no puede borrar su historial y no hay endpoint para hacerlo.
    - Para el algoritmo solo se leen 30 días.
    - Se guardan 180 días y después un cron los resume en contadores por categoría (para no crecer sin límite).
    - Mencionarlo en los términos y en la política de privacidad.
  - **Medición:** `recoImpression` / `recoClick` con `section` y `reason`, para ajustar los pesos después.
- **microlive:**
  - Al salir un espectador, el evento `live.viewer.left { userId, liveId, watchedSec }` va al back (`back-client.ts`), que hace upsert en `LiveViewer`.
  - Specs.
- **Front:**
  - «Para ti» en la pantalla de lives, con el chip del `reason`.
  - Carrusel «Lives para ti» en el home.
  - Bloque «En vivo sobre "{búsqueda}"» en los resultados de búsqueda.

---

## 6. Foto de portada del perfil de tienda (N2)

- **Back:**
  - Ya acepta `bannerUrl` en `PATCH /stores/profile`.
  - Verificar que `GET /stores/:id` y `/users/me` lo devuelvan, y que `storage/upload` con context `profiles` acepte imágenes 3:1 de hasta 5 MB.
  - Agregar un test.
- **ImgeJast:** confirmar que genera la variante optimizada (webp). Si no, agregar el preset `banner` (1500×500 y 750×250).
- **Front:**
  - **Editar tienda:** «Cambiar portada» → galería o cámara → recorte 3:1 → subida en dos pasos → `PATCH`.
  - **Perfil público:** portada arriba con el logo superpuesto, el nombre, el botón Seguir, los seguidores y debajo las secciones de lives (§4.2). Sin portada, se usa un degradado de la marca.
  - **Miniatura de la portada** en el header del live y en la tarjeta de la tienda de los resultados.

---

## 7. Orden de trabajo (una tarea a Codex por fila)

| # | Tarea | Repo | Depende de |
|---|---|---|---|
| T1 | Interruptor `DELIVERY_ENABLED` + guard + crons + `/config` | Back | — |
| T2 | Ocultar delivery en el front + `/config` | Front | T1 |
| T3 | Migración única: `FulfillmentMode`, `shipmentId` nullable, campos de confirmación, revisión y no entrega, `AWAITING_HANDOFF`, `LOCATION` + `meta`, `suspendedUntil`, `StoreFollow`, `followersCount`, `LiveSchedule`, `Live.scheduleId`, `LiveReminder`, `SearchQuery`, `LiveViewer` | Back | — |
| T4 | Tarifa de 5 tramos + comisión 0 + precio máximo de 30.000 | Back | T3 |
| T5 | Checkout coordinado + chat automático + confirmar, rechazar, no entrega y revisión + pendientes + filtro + ubicación + suspensión y baneo | Back | T3, T4 |
| T6 | Front de la compra (checkout, pago, chat con ubicación, detalle, pendientes, suspensión, producto) | Front | T5 |
| T7 | QR por propósito (5 y 10 min) + liberación con delay + evento de stock reservado | Back + microlive | — |
| T8 | Seguidores + mínimo de 50 + horarios recurrentes (CRUD + generador) + recordatorios + aviso al iniciar + endpoints de la tienda y `scope` | Back | T3 |
| T9 | Recomendador v2 + registro de búsquedas y retención + `LiveViewer` (evento de microlive) | Back + microlive | T3, T8 |
| T10 | Front de lives: pantalla Todos/Seguidos/Para ti, seguir, formulario (ahora, una vez, recurrente), «Mis horarios», Recordarme, bloqueo, precio final, reservado, carruseles | Front | T7, T8, T9 |
| T11 | Portada + perfil de tienda con sus lives y horarios | Back + ImgeJast + Front | T8 (solo la sección de lives) |
| T13 | Regalos: 50 % por defecto (editable por el admin) + solo retiro a pedido desde 1.000 Bs + quitar el cron y el run manual + pantalla de ganancias y retiro | Back + Front | — |
| T12 | E2E `--solo=coordinada,lives,tienda,regalos` + fixtures + contrato + `integration_test` | Todos | Todo |

**Paralelo:** T1, T3, T7 y T13 (back) desde el inicio. Al cerrar T3: T4 y T8. Después: T5, T9 y T11. El front (T2, T6, T10) va detrás de su back.

**Verificación de cada tarea:**
- `npm run build`, `npm test` y `npm run lint` en el repo afectado.
- `flutter analyze lib` y `flutter test`.
- El E2E del módulo.

---

## 8. Supuestos menores (se aplican salvo que digas otra cosa)

- **Strikes:** no se reinician con el tiempo, se acumulan.
- **Horario recurrente sin iniciar:** si la tienda no inicia 3 lives seguidos de un horario, el horario se **pausa solo** y se le avisa (para que los seguidores no reciban recordatorios de lives que no ocurren).
- **Zona horaria:** todos los horarios en `America/La_Paz`.
- **Límite de recordatorios:** sin límite por usuario; un push por live.
- **Retiro de regalos:** se retira **todo** el saldo disponible de una vez (no montos parciales). La retención antes de que un regalo pase a disponible se mantiene como está hoy.
