# Jast: fallos y faltantes del BACK (cuarta prueba en el celular)

**Fecha:** 04-11-2026, 21:30–23:00 · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` (modo de pago simulado) · **Probado desde:** Galaxy S10 por scrcpy, build de depuración con logs de Dio · **Cuentas:** invitado, compradora Daniela Rojas `70000002`, tienda Marco Quispe `70000003` (Tienda Demo Jast), repartidor Carlos Mamani `70000006`, admin `70000001` (Admin Jast)

El front está en `FALLOS_FRONT_2026-11-04.md`.

---

## 0. Pendientes anteriores: cómo quedaron

| # | Fallo | Estado hoy |
|---|---|---|
| B1 | La pasarela no genera QR | ✅ **Arreglado.** QR simulado (`JAST-PAGO-SIMULADO\|id\|monto`) en compra directa, carrito y destacado. `POST /dev/payments/:id/confirm` dispara el flujo completo: compra → «¡Pago recibido!» y «Preparando en tienda»; destacado → `ACTIVE` y primero en la portada |
| — | QR vencido | ✅ El QR que no se pagó pasó a vencido solo (cron) y la compradora ve «Un QR de Bs 146 venció. ¿Pagaste y no se confirmó?» |
| BN1 | Tienda con el límite lleno seguía en venta | ✅ El listado y el detalle ya traen `purchasable`, `unavailableReason` y `unavailableMessage`. No hubo ninguna tienda bloqueada para verlo en uso; el front ya los lee |
| BN2 | Premio de destacados con plan oficial | ✅ «Destacados de premio»: «1 de 100 ventas concretadas. Te faltan 99 para ganar 7 días» |
| B5 | Seed con fotos que no cargan y marca JOTA | 🟡 Las fotos de «Jean recto azul» y «Polera oversize negra» son de `loremflickr.com` y **no cargan** en la app (las de `picsum.photos` sí). La descripción de Smart Store del Sur dice «Envíos a todo el país con JOTA» |
| B6 | Tienda del seed sin ventas | ✅ |
| BN7 | Celulares en formatos distintos | ✅ Todas las direcciones de la compradora salen igual |
| BB1 | Plan de la tienda distinto entre endpoints | ❌ **Sigue**: «Mi plan» = Tienda oficial (3 %), pero `GET /users/me` dice Particular («Plan actual: Particular · comisión 3 %», «2 de 20 activos permitidos · Plan Particular») |
| BB2 | No se puede anular el QR de un destacado o plan | ❌ Sigue sin endpoint (el front ya no ofrece el botón) |
| BN6 | Tiles del mapa | 🟡 `GET /maps/config` ya trae el estilo `mapbox://styles/mapbox/streets-v12`, pero sin `mapboxPublicToken` la app sigue con OpenStreetMap (aviso de `flutter_map` en el log) |
| B4 | «Reportado por» de la auto-disputa | ✅ El back manda `reportedBy { type: SYSTEM, displayName: "Sistema" }` (el front ya lo muestra) |
| BN4 | 48 disputas automáticas del seed | ❌ **Sigue**: 50 disputas abiertas creadas «hace 1 h» sobre órdenes del seed de carga cada vez que se reinicia |
| BN5 | Auditoría | ✅ `LOGIN`, `CLAIM`, `PICKUP`, `START`, `DELIVER` con el nombre de quien lo hizo. 🟡 Queda una fila `CREATE · Carlos Mamani · DELIVERY` (22:47) sin id, que coincide con el PIN incorrecto: parece que se sigue registrando un intento fallido |
| B7 | `GET /admin/delivery/map` lento | ❌ **Sigue**: el primer intento pasó los 15 s («Algo salió mal»); al reintentar cargó (73 rutas abiertas) |
| B1 (reembolso) | Reembolso de disputa | ✅ Disputa `#4006EDA3` resuelta con reembolso total: «Reembolsado: Bs 179,80» |
| B5 (marca) | Nombres con JOTA | ✅ «Admin Jast», «Tienda Demo Jast». 🟡 Correos del seed de carga siguen en `@carga.jota.test` |
| B3, B9, B10, BN3 | Tipo de notificación de soporte, KYC, repartidor sin verificar, recojo por tienda | ⚪ No revisados esta vez |

---

## 1. Fallos y faltantes nuevos

| # | Prioridad | Fallo | Endpoint |
|---|---|---|---|
| BK1 | **Media** | `my-sales` trae compras que **nunca se pagaron** (QR vencido) como si fueran ventas | `GET /orders/my-sales` |
| BK2 | **Media** | No hay totales de la tienda: el front suma páginas y las pantallas no coinciden | `GET /orders/my-sales` o `/payments/summary` |
| BK3 | Media | Falta endpoint para anular un QR que no es de compra (destacado, plan) | nuevo `POST /payment-intents/:id/cancel` |
| BK4 | Baja | Textos de notificación con número crudo: «Paga 146.00 Bs con el QR» | notificación `ORDER` «Orden creada» |
| BK5 | Baja | Seed: fotos de `loremflickr` que no cargan, fotos de `picsum` que no tienen que ver con el producto (un perro en «Short de jean verde»), «JOTA» en la descripción de una tienda | seed |
| BK6 | Baja | `mapboxPublicToken` vacío en `GET /maps/config` | config |
| BK7 | Media | Se crea el **envío** de una compra que nunca se pagó: en Admin › Envíos aparece `#F5D04471` «Preparando en tienda» (Tienda Demo Jast → Daniela) para la compra `#JST-4A08C066` cuyo QR venció | creación de envíos / cron de QR vencidos |

### BK1 · Ventas que nunca se pagaron (Media)

La compra `#JST-4A08C066` (Daniela → Tienda Demo Jast, Bs 146) se creó a las 21:52 y su QR venció a las 22:07 sin pagarse. En «Mis ventas» de la tienda aparece con `paymentStatus: REFUNDED` y `deliveryStatus: AWAITING_STORE`, junto a las ventas reales, y el resumen la cuenta. **Pedido:** que `GET /orders/my-sales` solo devuelva órdenes que se cobraron (o mandar `paidAt` / `intentStatus` para que el front las distinga). El front ya las muestra como «Cancelado» sin «Recibes».

### BK2 · Totales de la tienda (Media)

| Pantalla | En custodia | Liberado |
|---|---|---|
| Mis ventas (suma de la página cargada) | Bs 959,20 | Bs 362,60 |
| Mis cobros (5 páginas + `my-payouts`) | Bs 714,20 | Bs 725,20 |

El front ya usa la misma cuenta en las dos, pero con paginación nunca va a ser exacto. **Pedido:** `summary: { inEscrow, processingPayout, released, disputed }` en `GET /orders/my-sales` (o un `GET /payments/summary`), calculado en el servidor.

### BK3 · Anular un QR de destacado o plan (Media)

Igual que BB2 del 03-11: `POST /payment-intents/:id/cancel` para el dueño mientras esté en `AWAITING_PAYMENT`, que libere el cupo del destacado.

---

## 2. Funciona (comprobado en el celular)

- **Invitado:** portada, destacados, tiendas destacadas, búsqueda («jean», «polera»), perfil de tienda con productos por día, reseñas y «Acerca de», pedir sesión al abrir el carrito, «Olvidé mi contraseña» (validación), registro (solo la pantalla).
- **Compradora:** Mis compras con 6 pedidos y totales correctos (producto + envío + tarifa), reseña publicada (`POST /reviews`), PIN de entrega, carrito con +/− y `POST /cart/checkout`, cotización estándar y prioritaria, QR, pago simulado, QR vencido con aviso, chat con la tienda, favoritos, direcciones, notificaciones con «Ver pedido».
- **Tienda:** Mis ventas, marcar como listo (`PATCH /orders/:id/ready`), etiqueta, chat «Concretadas», destacado pagado → `ACTIVE` y `sponsored: true` en la portada, «Destacados de premio», Mis cobros con banco.
- **Admin:** panel con indicadores, Admin › Envíos con «Intentos de PIN: 1/5», detalle de la orden, seguimiento del repartidor en el mapa, auditoría con acciones con nombre, mapa en vivo (al reintentar), tickets y reembolso total con el pago simulado.
- **Repartidor:** pool de disponibles, tomar envío (`claim`), «Ya lo recogí aquí», «Salir a entregar», **entrega con PIN** (`#93A348FF` entregado), PIN incorrecto con «Intentos restantes: 4», ganancias por día (Bs 75, 3 entregas), envío de ubicación (`POST /delivery/location`).

## 3. Pendiente de probar

- **Admin** (`70000001`): KYC e identidad (B9), repartidor sin verificar (B10), verificación de pagos vencidos, planes, zonas, depósitos y rutas, destacados del admin, usuarios y sanciones.
- Entrega del envío `#3F818BB2` (`#JST-21DE3D35`, Daniela): quedó «En camino»; falta el PIN de la compradora.
- Disputa del comprador, reembolso parcial y total, liberación del pago a la tienda a las 24 h.
- Encargado, depósito, repartidor estándar con rutas, registro real, recuperar contraseña con correo, 2FA, push (FCM).

## 4. Datos que cambió la prueba

- Reseña de 5 estrellas «Bien qa» de Daniela en «Jean recto azul» (`#JST-58158E99`).
- Compra `#JST-4A08C066` (QR vencido, sin pagar) y compra `#JST-21DE3D35` (pagada con el pago simulado, Bs 146, prioritaria) marcada como lista; envío `#3F818BB2` tomado, recogido y en camino.
- Envío `#93A348FF` entregado con PIN.
- Destacado de «Jean recto azul» del 04-11 al 11-11 (Bs 70) **activo**.
- Disputa automática `#4006EDA3` (`#JST-991188EC`, Pet del Sur) resuelta con **reembolso total** de Bs 179,80.
- Chat Daniela ↔ Tienda Demo Jast: «hola», «ok» (quedó guardado como si lo hubiera escrito Daniela, por el fallo del socket del front) y «listo».
