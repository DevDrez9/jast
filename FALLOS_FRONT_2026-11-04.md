# Jast: fallos y faltantes del FRONT (cuarta prueba en el celular)

**Fecha:** 04-11-2026, 21:30–23:00 · **App:** `jota_store`, build de depuración en el Galaxy S10 por scrcpy (hot restart después de cada arreglo) · **Cuentas:** invitado, Daniela Rojas `70000002`, Marco Quispe `70000003`, Carlos Mamani `70000006`, Admin Jast `70000001`

El back está en `FALLOS_BACK_2026-11-04.md`. Respaldo antes de los cambios: `_tmp_claude/lib_antes_fix_front_2026-11-04.tgz` (el del 03-11 sigue en `_tmp_claude/lib_antes_fix_front_2026-11-03.tgz`).

> La app estaba en **modo demo** al empezar (datos de ejemplo). Se apagó desde el menú ☰ → «Modo demo» → «Conectar».

---

## 0. Arreglos del 03-11 comprobados hoy

| # | Resultado |
|---|---|
| T1 | ✅ Mis ventas sin «RIGHT OVERFLOWED» |
| T2 | ✅ La fecha del detalle de la venta se lee en una línea |
| T3 | ✅ Mis compras: Bs 146 (antes faltaba la tarifa de servicio) |
| T4 | ✅ «Pagar destacado» ya no ofrece cancelar: «Si no lo pagas, el QR se anula solo al vencer» |
| T5 | ✅ La cuenta regresiva del QR en Mis compras avanza |
| T6 | ✅ «La tienda prepara el pedido», «En camino al comprador» para la tienda |
| T7 | ✅ «Listo: espera al repartidor» en Mis ventas |
| T8 | ✅ Pestañas de Mensajes: «Nuevos · Negociando · Concretadas» sin cortarse |

---

## 1. Arreglado hoy en el código

| # | Prioridad | Fallo | Arreglo | Archivos | Comprobado |
|---|---|---|---|---|---|
| F1 | **Alta** | Chat: después de cambiar de cuenta, la tienda escribía y el mensaje se guardaba **con la compradora que había cerrado sesión** (`senderId` y `kind: BUYER` de Daniela, y la notificación le llegaba a la tienda). `socket_io_client` reutilizaba la conexión de la URL | `enableForceNew()`, `disconnect()` al cerrar y se limpian salas, envíos seguidos y puntos pendientes al cambiar de sesión | `socket_service.dart` | ✅ «listo» sale del lado de la tienda |
| F2 | **Alta** | No había forma de confirmar un pago simulado desde la app | Botón **«Simular pago (dev)»** en la pantalla del QR, solo en depuración y con la API: `POST /dev/payments/:id/confirm` | `payment_screen.dart` | ✅ compra y destacado pagados |
| F3 | **Alta** | El producto de una tienda bloqueada (límite del plan) se podía comprar hasta el checkout (BN1) | Se leen `purchasable` y `unavailableMessage`/`unavailableReason`: el detalle muestra el motivo y «No disponible por ahora», y no sale en «Destacados y más vistos» | `catalog_models.dart`, `catalog_mappers.dart`, `featured.dart` (DTO), `catalog_dto_mappers.dart`, `product_detail_screen.dart`, `home_featured_widget.dart` | ⚪ No hubo tienda bloqueada |
| F4 | Media | Destacados: después de pagar seguía «Esperando pago» aunque el back ya lo tenía `ACTIVE` | Se recarga `GET /featured/placements/mine` al confirmarse el pago y al volver de la pantalla del QR | `payment_screen.dart`, `featured_screen.dart` | ✅ «Activo» |
| F5 | Media | Mis ventas: una compra cuyo QR venció sin pagarse salía «Preparando en tienda» con «Recibes Bs 116,40» | Se marca como no cobrada: etiqueta «Cancelado» y sin monto | `commerce_dto_mappers.dart`, `order_tile.dart` | Pendiente de verla tras el reinicio |
| F6 | Media | «En custodia / Liberado» distintos en Mis ventas (959,20 / 362,60) y Mis cobros (714,20 / 725,20) | Las dos pantallas usan la misma cuenta (custodia = pagado sin liberar, con disputas y pagos en curso; liberado = `my-payouts`). El total exacto lo tiene que dar el back (BK2) | `my_sales_screen.dart`, `my_payments_screen.dart` | Pendiente |
| F7 | Media | Detalle de la venta: después de «Marcar como listo» seguía el botón; el título decía «Pagado: prepara el pedido» | Se marca al instante, se vuelve a pedir el detalle y el título dice «Listo para recoger» | `orders_provider.dart`, `store_ready_block.dart` | Pendiente |
| F8 | Media | Repartidor: después de «Ya lo recogí aquí» y «Salir a entregar» el detalle no cambiaba (la lista sí) | Se vuelve a pedir el detalle (`invalidate`) al terminar cada acción | `rider_shipment_detail_screen.dart` | Pendiente (ver P1) |
| F9 | Baja | Mis cobros: «Pagado: prepara el pedido» en pedidos listos, recogidos o entregados | Etiqueta según el estado real («Listo: espera al repartidor», «En camino al comprador», «Entregado: se libera en 24 h») | `my_payments_screen.dart` | Pendiente |
| F10 | Baja | Mis compras: QR vencido seguía «Esperando pago» hasta que el back lo pasaba a vencido | Etiqueta «Vencido» en cuanto pasa la hora | `my_purchases_screen.dart` | Pendiente |
| F11 | Baja | «Problema con el pedido»: el código se partía («#JST-806797D» / «0») | Código en una línea y la etiqueta de estado debajo | `report_issue_screen.dart` | Pendiente |
| F12 | Baja | Checkout: «+59170000002» sin formato | `formatBoPhone` | `checkout_screen.dart` | Pendiente |
| F13 | Media | Admin › Ticket: «Reportado por Comprador166» en las auto-disputas aunque el back ya manda «Sistema» | Se lee `reportedBy.displayName` | `support.dart` (DTO), `social_dto_mappers.dart` | ✅ «Reportado por Sistema» |

**Nota:** no hay analizador en esta máquina; los cambios compilaron en el hot restart (F1, F2, F4 se vieron funcionando). Los marcados «Pendiente» entraron después y conviene un hot restart y mirar «Problems».

---

## 2. Fallos y faltantes que quedan

| # | Prioridad | Fallo | Dónde |
|---|---|---|---|
| P1 | **Alta** | Aparece **«Exception caught by riverpod: setState() or markNeedsBuild() called during build»** después de pagar, marcar listo, tomar y recoger. Coincide con pantallas que no se redibujan (F7, F8): un provider cambia de estado mientras se construye un widget. Hace falta el stack: correr con `flutter run` y ver el primer error completo, o registrar un `ProviderObserver` que imprima `providerDidFail` | varios |
| P2 | Media | El modo «Mi tienda» no se guarda: después de reiniciar la app vuelve a «Comprar» | modo de cuenta |
| P3 | Baja | «Compra Hace 4 min» no cambia mientras la pantalla está abierta | Mis compras |
| P4 | Baja | El detalle del producto sigue con el stock anterior después de comprar | detalle de producto |
| P5 | Baja | Mis compras no tiene «deslizar para refrescar» | Mis compras |
| P6 | Baja | Celulares sin formato en el detalle del repartidor («+59170000002», «70000010») | detalle del envío |
| P7 | Baja | Barra inferior: «Mis guarda…» cortado | navegación del comprador |
| P8 | Baja | Mapas con OpenStreetMap mientras el back no mande `mapboxPublicToken` (BN6) | mapas |
| P9 | Baja | Seguimiento visto por el admin: «Tu entrega es la siguiente parada» (texto del comprador) y «Hora estimada: 22:50» a las 23:01 sin actualizar | seguimiento |
| P10 | Baja | Admin › Repartidores: celulares sin formato («+59179900457») y sin marca de «Verificado» | lista de repartidores |
| P11 | Baja | Mapa en vivo: con el `receiveTimeout` de 15 s el primer intento falla (back B7); conviene un tiempo mayor solo para ese pedido | mapa en vivo |

---

## 3. Funciona

- **Invitado:** portada, búsqueda, tiendas, reseñas, «Acerca de», login pedido al abrir el carrito, «Olvidé mi contraseña» (validación), pantalla de registro.
- **Compradora:** Mis compras y finalizadas, reseña nueva y «Editar reseña», PIN de entrega, «Tengo un problema con el pedido» (pantalla), carrito +/−, checkout del carrito, envío prioritario, QR, pago simulado → «¡Pago recibido!», QR vencido con aviso, chat, favoritos, direcciones, notificaciones.
- **Tienda:** Mis ventas sin desbordes, marcar como listo, etiqueta, chat, destacado → QR → pago → «Activo» y primero en la portada, Destacados de premio, Mis cobros, Mi plan.
- **Repartidor:** disponibles, tomar, recoger, salir a entregar, entregar con PIN, PIN incorrecto con intentos restantes, ganancias.
- **Admin:** panel, envíos con intentos de PIN, detalle de orden, seguimiento en mapa, auditoría, mapa en vivo (al reintentar), tickets, reembolso total.

## 4. Pendiente de probar

Admin: KYC, pagos por verificar, planes, zonas, depósitos y rutas, destacados, usuarios. Entrega del envío `#3F818BB2` (falta el PIN de Daniela). Disputa abierta por el comprador, liberación del pago a la tienda, encargado, depósito, repartidor estándar con rutas, registro real, 2FA, push.
