# Prueba E2E del back de Jast, 2026-11-20

## Entorno
- BackJast `http://localhost:4001` (instancia temporal; el :4000 no se tocó). Health degradado: Meilisearch caído, la búsqueda usa Postgres (`searchEngine: postgres`).
- microlive `http://localhost:4100` (`ws://localhost:4100`), `MEDIA_PROVIDER=fake`. Pago solo con el simulado `POST /dev/payments/:intentId/confirm`.
- Cuentas usadas, todas existen: Admin 70000001 (ADMIN, SUPPORT), compradora 70000002 (BUYER), tienda 70000003 (BUYER, SELLER), repartidor 70000007 (DELIVERY, "Jorge Condori", El Alto, STANDARD). La contraseña es la del seed y no se anota aquí.
- Script: `e2e/e2e-back-2026-11-20.mjs` (resultados crudos en `e2e/e2e-results-2026-11-20.json`). Se corrió 3 veces: la 1ª y la 2ª tenían errores del script (talla del producto y un filtro de estado inválido), corregidos; la tabla es de la corrida final.
- Efectos en la base (datos de prueba, no se reseteó nada): varias órdenes de "Jean recto azul" pagadas, 3 lives E2E creados y terminados, regalos descontados de la billetera de la compradora, un chat y un mensaje. En la 1ª corrida también se marcó como "lista" una orden de seed de la tienda.
- Resultado final: 98 OK, 3 Fallo, 2 Sin probar.

## Resultados

| Caso | Endpoint | Resultado | Tiempo | Detalle |
|---|---|---|---|---|
| auth: login admin (70000001) | POST /auth/login [200] | OK | 187 ms | roles=ADMIN,SUPPORT |
| auth: /users/me admin | GET /users/me [200] | OK | 142 ms | id=c329dcf5 roles=ADMIN,SUPPORT |
| auth: login buyer (70000002) | POST /auth/login [200] | OK | 83 ms | roles=BUYER |
| auth: /users/me buyer | GET /users/me [200] | OK | 89 ms | id=4137f0b2 roles=BUYER |
| auth: login store (70000003) | POST /auth/login [200] | OK | 131 ms | roles=BUYER,SELLER |
| auth: /users/me store | GET /users/me [200] | OK | 185 ms | id=b577d491 roles=BUYER,SELLER |
| auth: login rider (70000007) | POST /auth/login [200] | OK | 79 ms | roles=DELIVERY |
| auth: /users/me rider | GET /users/me [200] | OK | 30 ms | id=1e628874 roles=DELIVERY |
| auth: sin token -> 401 | GET /users/me [401] | OK | 5 ms | 401 correcto |
| auth: token basura -> 401 | GET /users/me [401] | OK | 8 ms | 401 correcto |
| catálogo: lista productos | GET /products?… [200] | OK | 32 ms | 3 items |
| catálogo: /products trae purchasable/unavailableReason | GET /products | OK | - | 3/3 tarjetas con ambos campos |
| catálogo: búsqueda q=Polera x10 | GET /products?q= [200] | OK | 2068 ms | estados=[200,200,200,200,200,200,200,200,200,200] tiempos=[2068,8,8,9,9,7,6,8,8,7]ms  |
| catálogo: búsqueda sin resultados | GET /products?… [200] | OK | 2478 ms | 0 items |
| catálogo: home/featured | GET /home/featured [200] | OK | 16 ms | type=products items=3 |
| catálogo: featured trae purchasable/unavailableReason en cada tarjeta | GET /home/featured | OK | - | 3/3 tarjetas |
| catálogo: detalle producto | GET /products/96a02b93-2616-44ba-bab0-7c6346b587ab [200] | OK | 25 ms | stockAvailable=50 purchasable=true |
| tienda: mis productos (para elegir uno) | GET /products/mine?… [200] | OK | 59 ms | 2 items |
| compradora: carrito vacío/inicial | GET /cart [200] | OK | 25 ms | items=0 |
| compradora: agregar al carrito | POST /cart/items [201] | OK | 18 ms | ok |
| compradora: carrito con item | GET /cart [200] | OK | 13 ms | items=1 |
| compradora: cotizar carrito | POST /cart/quote [200] | OK | 63 ms | {"currency":"BOB","deliveryType":"STANDARD","deliveryError":null,"deliveryOptions":[{"type":"STANDARD","available":true,"reason":null,"deliveryAmount" |
| compradora: carrito limpio tras borrar | GET /cart [200] | OK | 9 ms | vacío |
| compradora: quote estándar | POST /orders/quote [200] | OK | 47 ms | canCheckout=true total=undefined errors=[] |
| compradora: quote prioritario | POST /orders/quote [200] | OK | 19 ms | canCheckout=false deliveryError=Todas las motos de delivery prioritario están ocupadas en este momento. Prueba en unos minutos o elige el envío estándar opts=[{"type":"ST |
| compradora: POST /orders (comprar ahora) | POST /orders [201] | OK | 69 ms | orden= intent=si |
| compradora: stock se reserva al crear la orden | GET /products/:id | Sin probar | - | stock antes=45, tras crear orden=44 (informativo) |
| compradora: pago simulado | POST /dev/payments/b8fd45b7-1651-4553-9308-1ce6499cd829/confirm [200] | OK | 57 ms | {"simulated":true,"previousStatus":"AWAITING_PAYMENT","paymentIntent":{"id":"b8fd45b7-1651-4553-9308-1ce6499cd829","purpose":"CHECKOUT","status":"PAID |
| compradora: detalle orden pagada | GET /orders/f64c8d06-074a-4c00-9530-1939ddca77b5 [200] | OK | 89 ms | payment=HELD_IN_ESCROW delivery=AWAITING_STORE |
| compradora: el stock baja tras la compra | GET /products/:id | OK | - | antes=45 despues=44 |
| compradora: PIN de entrega | GET /orders/f64c8d06-074a-4c00-9530-1939ddca77b5/delivery-code [200] | OK | 22 ms | claves=shipmentId,code,status |
| compradora: mis compras | GET /orders/my-purchases [200] | OK | 38 ms | 10 items |
| compradora: notificaciones | GET /notifications/history?… [200] | OK | 13 ms | titulos=Pago exitoso / Orden creada / Pago exitoso / Orden creada |
| compradora: notificación del pedido/pago | GET /notifications/history | OK | - | hay notificación relacionada |
| compradora: abrir chat por producto | POST /chat/sessions [201] | OK | 27 ms | session=7bdeab95 |
| compradora: enviar mensaje chat | POST /chat/sessions/7bdeab95-c6e8-405c-abd4-c6d798b29c10/messages [201] | OK | 24 ms | ok |
| compradora: leer mensajes chat | GET /chat/sessions/7bdeab95-c6e8-405c-abd4-c6d798b29c10/messages [200] | OK | 11 ms | 2 mensajes |
| compradora: no-leídos chat | GET /chat/unread-count [200] | OK | 13 ms | {"conversations":0,"messages":0} |
| tienda: my-sales | GET /orders/my-sales [200] | OK | 22 ms | 9 ventas |
| tienda: my-sales/summary | GET /orders/my-sales/summary [200] | OK | 13 ms | {"currency":"BOB","inEscrow":"1592.80","processingPayout":"0.00","released":"117.60","disputed":"245.00","refunded":"0.00","counts":{"inEscrow":7,"processingPayout":0,"re |
| tienda: detalle de venta | GET /orders/f64c8d06-074a-4c00-9530-1939ddca77b5 [200] | OK | 25 ms | payment=HELD_IN_ESCROW delivery=AWAITING_STORE |
| tienda: marcar listo | PATCH /orders/f64c8d06-074a-4c00-9530-1939ddca77b5/ready [200] | OK | 51 ms | delivery={"message":"Orden lista. Se recogerá en el próximo turno de recojo de tu zona (m |
| tienda: etiqueta | GET /orders/f64c8d06-074a-4c00-9530-1939ddca77b5/label [200] | OK | 51 ms | claves=orderId,shipmentId,labelVersion,code,qrImageBase64,zone,labelSvg,print |
| tienda: mis payouts | GET /payments/my-payouts [200] | OK | 20 ms | [{"id":"4d618285-c2c0-476b-b645-1d6ff393351a","orderId":"5ecddd8f-ec31-474f-8054-f16e5fbc4ef2","paymentIntentId":null,"shipmentId":null,"sellerId":null,"subscriptionPlanI |
| admin: shipments | GET /admin/delivery/shipments [200] | OK | 59 ms | total=9 |
| admin: shipments?status=AWAITING_STORE | GET /admin/delivery/shipments?… [200] | OK | 36 ms | total=1 |
| admin: shipments?status=READY_FOR_PICKUP | GET /admin/delivery/shipments?… [200] | OK | 32 ms | total=2 |
| admin: shipments?status=IN_TRANSIT | GET /admin/delivery/shipments?… [200] | OK | 15 ms | total=1 |
| admin: shipments?status=DELIVERED | GET /admin/delivery/shipments?… [200] | OK | 19 ms | total=2 |
| admin: shipments?deliveryType=STANDARD | GET /admin/delivery/shipments?… [200] | OK | 12 ms | total=3 |
| admin: shipments?deliveryType=PRIORITY | GET /admin/delivery/shipments?… [200] | OK | 12 ms | total=6 |
| admin: shipments?deliveryType=PRIORITY&status=READY_FOR_PICKUP | GET /admin/delivery/shipments?… [200] | OK | 12 ms | total=0 |
| admin: turnos | GET /admin/delivery/shifts [200] | OK | 15 ms | 9 turnos |
| admin: runs | GET /admin/delivery/runs [200] | OK | 25 ms | total=2 |
| admin: notificaciones (historial 50) | GET /notifications/history?… [200] | OK | 11 ms | 6 notif |
| admin: prioritarios vencidos = 1 aviso (resumen) por día, no uno por envío | GET /notifications/history | OK | - | avisos vencidos en las últimas 50: 0; por día={}; títulos distintos= |
| repartidor: /delivery/runs | GET /delivery/runs [200] | OK | 27 ms | 0 rutas |
| repartidor: runs traen canStart y queuePosition | GET /delivery/runs | Sin probar | - | el repartidor no tiene rutas activas: no se puede comprobar. Claves esperadas no verificables |
| repartidor: /delivery/runs?all=true | GET /delivery/runs?… [200] | OK | 24 ms | 0 rutas |
| repartidor: mis turnos | GET /delivery/shifts [404] | OK | 2 ms | claves=message,error,statusCode |
| repartidor: envíos | GET /delivery/shipments [200] | OK | 13 ms | 0 |
| lives: crear live (tienda) | POST /lives [201] | OK | 31 ms | id=e1eeb661 status=SCHEDULED |
| lives: agregar catálogo (PUT products) | PUT /lives/e1eeb661-6e7b-4490-8640-059d3b0f626b/products [200] | OK | 45 ms | claves=id,title,description,coverUrl,status,tags,category,scheduledAt,startedAt,endedAt,viewerCount,likesCount,productsCount,replayUrl,store,isOwner,roomId,playbackUrl,pe |
| lives: start | POST /lives/e1eeb661-6e7b-4490-8640-059d3b0f626b/start [200] | OK | 28 ms | status=undefined publishKeys=ingestUrl,streamKey,wsUrl,token,tokenExpiresAt |
| lives: feed GET /lives | GET /lives [200] | OK | 11 ms | 1 lives; está el mío |
| lives: detalle del live | GET /lives/e1eeb661-6e7b-4490-8640-059d3b0f626b [200] | OK | 16 ms | status=LIVE viewers=0 |
| lives: join (compradora) | POST /lives/e1eeb661-6e7b-4490-8640-059d3b0f626b/join [200] | OK | 12 ms | canInteract=true wsUrl=ws://localhost:4100 playback=false |
| lives: socket espectador conecta y recibe live.state | WS microlive | OK | - | live.state recibido |
| lives: socket tienda (PUBLISHER) conecta | WS microlive | OK | - | ok |
| lives: comment.send (ack) | WS comment.send | OK | - | {"ok":true,"id":"cmt_5de73e3ca9d658b649f7","clientId":"b3b93b11-23d4-4c88-ab1b-509befccfffa"} |
| lives: llega comment.new | WS comment.new | OK | - | {"id":"cmt_5de73e3ca9d658b649f7","liveId":"e1eeb661-6e7b-4490-8640-059d3b0f626b","user":{"userId":"4137f0b2-922b-42f7-bc24-25db4bf6b9d3","name":"Danie |
| lives: like.send (ack) | WS like.send | OK | - | {"ok":true} |
| lives: llega like.burst | WS like.burst | OK | - | {"liveId":"e1eeb661-6e7b-4490-8640-059d3b0f626b","delta":3,"likesCount":3} |
| lives: wallet antes | GET /coins/wallet [200] | OK | 22 ms | balance=184 |
| lives: catálogo de regalos | GET /lives/gifts [200] | OK | 13 ms | 4 regalos |
| lives: enviar regalo | POST /lives/e1eeb661-6e7b-4490-8640-059d3b0f626b/gifts [201] | OK | 42 ms | {"giftId":"6b04a44f-bf1d-4e4a-82cc-14022458c280","liveId":"e1eeb661-6e7b-4490-8640-059d3b0f626b","quantity":1,"coinsTotal":1,"clientRequestId":"e2e-385ae60a-4c61-439f-a0d |
| lives: wallet después | GET /coins/wallet [200] | OK | 17 ms | balance=183 |
| lives: el saldo baja por el regalo | GET /coins/wallet | OK | - | antes=184 despues=183 costo regalo=1 |
| lives: llega gift.sent por socket | WS gift.sent | OK | - | {"liveId":"e1eeb661-6e7b-4490-8640-059d3b0f626b","giftId":"6b04a44f-bf1d-4e4a-82cc-14022458c280","giftTypeId":"82db17e6-7030-443a-b107-9cf208e48234"," |
| lives: regalo duplicado (mismo clientRequestId) no descuenta dos veces | POST /lives/:id/gifts [201] | OK | 18 ms | d1=201 d2=201 duplicate=true |
| lives: fijar producto | POST /lives/e1eeb661-6e7b-4490-8640-059d3b0f626b/pin [200] | OK | 23 ms | {"id":"e1eeb661-6e7b-4490-8640-059d3b0f626b","title":"E2E live 18:37:00","description":"prueba e2e","coverUrl":null,"sta |
| lives: llega product.pinned por socket | WS product.pinned | OK | - | {"liveId":"e1eeb661-6e7b-4490-8640-059d3b0f626b","product":{"productId":"77020705-a857-463b-a1f7-1a98b8cc38ca","title":"Jean recto azul","imageUrl":"h |
| lives: quote con liveId | POST /orders/quote [200] | OK | 39 ms | canCheckout=true errors=[] |
| lives: compra con liveId | POST /orders [201] | OK | 108 ms | orden= |
| lives: pago simulado de la compra del live | POST /dev/payments/6c41f48e-905a-4e9f-81a5-dc40d113fe60/confirm [200] | OK | 147 ms | ok |
| lives: la orden queda ligada al live | GET /orders/:id [200] | OK | 16 ms | liveId=e1eeb661-6e7b-4490-8640-059d3b0f626b; claves=id,totalAmount,quantity,size,commissionPercentage,serviceFeeAmount,warehouseId,shelfCode,receivedAtWarehouseAt,pickupS |
| lives: llega order.purchased por socket | WS order.purchased | OK | - | {"liveId":"e1eeb661-6e7b-4490-8640-059d3b0f626b","productId":"77020705-a857-463b-a1f7-1a98b8cc38ca","title":"Jean recto azul","quantity":1} |
| lives: mute espectador | POST /lives/e1eeb661-6e7b-4490-8640-059d3b0f626b/moderation [200] | OK | 93 ms | ok |
| lives: llega moderation.muted al mutear | WS moderation.muted | OK | - | {"liveId":"e1eeb661-6e7b-4490-8640-059d3b0f626b"} |
| lives: comentario bloqueado mientras está muteado | WS comment.send | OK | - | {"ok":false,"error":"MUTED","clientId":"adfcd7bd-b4ca-4380-906c-0f3c73884b28"} |
| lives: unmute espectador | POST /lives/e1eeb661-6e7b-4490-8640-059d3b0f626b/moderation [200] | OK | 18 ms | ok |
| lives: al desmutear llega moderation.muted con muted:false | WS moderation.muted | Fallo | - | NO llegó evento al desmutear (eventos muted nuevos=0); payload del mute={"liveId":"e1eeb661-6e7b-4490-8640-059d3b0f626b"} |
| lives: puede comentar tras desmutear | WS comment.send | OK | - | {"ok":true,"id":"cmt_2594db6e37f2f2288d5b","clientId":"f306daf6-9f45-4e9a-8109-98dc0f2a4737"} |
| lives: microlive /v1/media/token (viewer) | POST /v1/media/token [200] | OK | 9 ms | claves=url,token,expiresAt |
| lives: microlive /v1/media/token sin token -> 401 | POST /v1/media/token [401] | OK | 4 ms | 401 correcto |
| lives: resumen de regalos | GET /lives/e1eeb661-6e7b-4490-8640-059d3b0f626b/gifts/summary [200] | OK | 32 ms | {"gifts":2,"coins":2,"sellerAmount":"0.14","topSenders":[{"userId":"4137f0b2-922b-42f7-bc24-25db4bf6b9d3","displayName":"Daniela Rojas","avatarUrl":null,"coins":2}]} |
| lives: end | POST /lives/e1eeb661-6e7b-4490-8640-059d3b0f626b/end [200] | OK | 1353 ms | status=ENDED claves=id,title,description,coverUrl,status,tags,category,scheduledAt,startedAt,endedAt,viewerCount,likesCount,productsCount,replayUrl,store,isOwner,roomId,p |
| lives: socket recibe fin del live | WS live.ended | OK | - | live.ended |
| lives: estadísticas (detalle live terminado) | GET /lives/e1eeb661-6e7b-4490-8640-059d3b0f626b [200] | OK | 14 ms | {"id":"e1eeb661-6e7b-4490-8640-059d3b0f626b","title":"E2E live 18:37:00","description":"prueba e2e","coverUrl":null,"status":"ENDED","tags":[],"category":null,"scheduledA |
| lives: GET /lives/me | GET /lives/me [200] | OK | 13 ms | 7 lives |
| lives: GET /lives/me/earnings | GET /lives/me/earnings [200] | OK | 14 ms | claves=pending,processing,failed,paid,holdHours,minimumBs,payouts |
| lives: earnings trae nextPayoutAt | GET /lives/me/earnings | Fallo | - | nextPayoutAt=undefined |
| lives: earnings trae ventas por live | GET /lives/me/earnings | Fallo | - | claves por live=sin lista de lives; json={"pending":{"amount":"1.26","coins":18,"gifts":9},"processing":"0","failed":"0","paid":"0","holdHours":72,"minimumBs":20,"payouts |

Notas sobre las filas "Sin probar": "stock se reserva" es informativo (se mide: baja 1 al crear la orden y se mantiene tras pagar). "runs traen canStart y queuePosition" no se pudo verificar porque el repartidor 70000007 no tiene rutas (`[]`); por código sí se devuelven (`runs.service.ts:232`).

Otras observaciones (no son fallos):
- `GET /products?q=Polera` x10: 10/10 en 200, sin 500 intermitente. Solo la primera llamada fue lenta (~2.3-2.6 s, también `q` sin resultados ~2.1-2.6 s); las siguientes 8-260 ms.
- Prioritario: `POST /orders/quote` con `deliveryType=PRIORITY` devolvió `canCheckout:false` con el mensaje "Todas las motos de delivery prioritario están ocupadas en este momento. Prueba en unos minutos o elige el envío estándar" (`deliveryOptions[PRIORITY].available=false`). El estándar sí fue cotizable (envío 15, total 266).
- `GET /home/featured` y `GET /products`: todas las tarjetas (3/3) traen `purchasable`, `unavailableReason` y `unavailableMessage`.
- Avisos de "prioritarios vencidos" al admin: 0 en el historial, no hay envíos vencidos en esta base, así que no se pudo comprobar que sea uno por día. El código ya manda un resumen diario (`priority-dispatch.service.ts:174-225`, `digestDue`).
- El admin tiene 6 notificaciones idénticas "No se generaron las rutas de un turno" a la misma hora (01:33). Una por turno fallido, sin agrupar (`shifts.service.ts:420`, `:550`, `:579`). Posible ruido, prioridad baja.
- `GET /admin/delivery/shipments?status=PENDING` da 400 porque `PENDING` no es un estado válido (válidos: `AWAITING_STORE, READY_FOR_PICKUP, ASSIGNED...`, `delivery-admin.dto.ts:159`); era un error del script en la 1ª corrida, ya corregido.
- `GET /delivery/shifts` del repartidor responde 404 (el script probó esa ruta por intuición; en el contrato los turnos del repartidor están en otro path, `logistics.controller.ts:~85` `myShifts`). No se cuenta como fallo del back.
- Lives: join devuelve `wsUrl=ws://localhost:4100`; `playbackUrl` es null con `MEDIA_PROVIDER=fake` (esperado). `POST /lives/:id/end` tardó 1.3-3 s. Las estadísticas del live terminado están en el detalle (`likesCount`, `peakViewers`...), no hay endpoint aparte.

## Fallos del back

| # | Prioridad | Fallo | Causa probable |
|---|---|---|---|
| 1 | Alta | Al desmutear (`POST /lives/:id/moderation` `UNMUTE`) el espectador NO recibe ningún evento por socket; el cliente se queda creyendo que sigue muteado. Además, el evento `moderation.muted` del mute viaja sin el campo `muted` (payload `{"liveId":...}`). El servidor sí lo desmutea: el siguiente `comment.send` dio `ok:true`. | `microlive/src/realtime/moderation.service.ts:37-40`: en la rama `UNMUTE` solo hace `srem` y `return`, sin `emitToUser`. El mute (`:32-34`) emite `{ liveId }` sin `muted:true`. Falta emitir `moderation.muted` con `muted:false` (o un evento `moderation.unmuted`) y añadir `muted:true` al mute. El emisor está tipado solo para `'moderation.muted' \| 'moderation.kicked'` (`realtime-emitter.ts:45`). |
| 2 | Media | `GET /lives/me/earnings` no trae `nextPayoutAt`. | `BackJast/src/lives/gift-payouts.service.ts:158-176`: devuelve solo `pending, processing, failed, paid, holdHours (72), minimumBs (20), payouts`. Habría que calcular la fecha del próximo pago (corte `GIFT_PAYOUT_HOLD_HOURS` sobre el regalo más antiguo sin pagar, línea 13 y 61) y exponerla. |
| 3 | Media | `GET /lives/me/earnings` no trae ventas por live (compras con `liveId`); solo ganancias de regalos, sin desglose por live. | Mismo método (`gift-payouts.service.ts:158-176`): agrega `LiveGift` por tienda, no consulta órdenes con `liveId` (`Order.liveId` existe, `schema.prisma:913`). Falta una lista por live con regalos y ventas. |

Sin otros fallos: login, `/users/me`, 401, catálogo, carrito, quote, orden, pago simulado, stock, notificaciones, chat, ventas de la tienda, etiqueta, payouts, admin (turnos, runs, shipments), y en lives: crear, catálogo, start, feed, join, comentarios, likes, regalo (saldo 186 a 185, idempotente con `duplicate:true`), fijar producto, compra con `liveId` (orden con `liveId` y `order.purchased` por socket), mute, `/v1/media/token` (200 con token, 401 sin él), end y `live.ended`.
