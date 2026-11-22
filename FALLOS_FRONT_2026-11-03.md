# Jast: fallos del FRONT (tercera prueba en el celular)

**Fecha:** 03-11-2026, 22:02–22:35 · **App:** `jota_store`, build de depuración en el Galaxy S10 por scrcpy · **Cuenta:** Marco Quispe (`70000003`), modo tienda y comprador

El back está en `FALLOS_BACK_2026-11-03.md`.

---

## 0. Arreglos del 30-10 comprobados hoy

| # | Resultado |
|---|---|
| N4 / N16 | ✅ «Mis ofertas» abre con las 2 ofertas canceladas y «en oferta fue Bs 225» |
| N5 | ✅ Zona Sopocachi → el mapa abre en -16.50950, -68.12600 |
| N7, N8 | ⚪ No apareció el error de cobro (el back ya genera QR) |
| N9 | ✅ Tooltips en español («Abrir el menú de navegación», «Atrás») |
| N11 | ✅ «¿Cerrar sesión?» desde el menú |

## 1. Fallos encontrados

| # | Prioridad | Fallo | Dónde | Estado |
|---|---|---|---|---|
| T1 | Media | Mis ventas: «RIGHT OVERFLOWED BY 120 / 90 PIXELS» en cada tarjeta (código + fecha + «Prioritario» + estado en una fila) | `order_tile.dart` | Arreglado |
| T2 | Media | Detalle de la venta: la fecha se escribe letra por letra en vertical («3 / n / o / v…») porque las etiquetas ocupan toda la fila | `order_detail_screen.dart` | Arreglado |
| T3 | Media | Mis compras: la compra dice **Bs 90** y el QR es de **Bs 91** (falta la tarifa de servicio en el resumen de `my-purchases`) | `commerce_dto_mappers.dart` | Arreglado |
| T4 | Media | «Pagar destacado» → «Cancelar compra» → «Este QR ya no se puede cancelar» con el QR vigente (no hay endpoint, back BB2) | `payment_screen.dart` | Arreglado: en destacados y planes no se ofrece cancelar y dice «Si no lo pagas, el QR se anula solo al vencer» |
| T5 | Baja | Mis compras: «El QR vence en 07:23» queda fijo, no cuenta | `my_purchases_screen.dart` | Arreglado |
| T6 | Baja | Detalle de la venta (tienda): «La tienda prepara **tu** pedido», «En camino a **tu** dirección» | `order_detail_screen.dart` | Arreglado (textos neutros para tienda y admin) |
| T7 | Baja | Venta marcada como lista: la etiqueta sigue «Pagado: prepara el pedido» | `order_tile.dart`, `order_detail_screen.dart` | Arreglado: «Listo: espera al repartidor» |
| T8 | Baja | Mensajes: la pestaña «En negociación» se corta («En negociac») | chats | Pendiente |
| T9 | Baja | Checkout: la dirección muestra «+59170000003» sin formato | `checkout_screen.dart` | Pendiente |
| T10 | Baja | La consola seguía pidiendo `GET /payment-intents/9bc4ca4c…` (el destacado) después de salir de «Pagar destacado» | `payment_screen.dart` | A revisar |
| T11 | Baja | Detalle del producto: «Stock disponible: 44» igual después de reservar 1 | detalle | A revisar (puede ser caché) |

Respaldo previo: `_tmp_claude/lib_antes_fix_front_2026-11-03.tgz`. Script: `_tmp_claude/patch_2026_11_03.py`.

**Ojo:** no pude correr el analizador ni confirmar el hot reload (el control del equipo se cortó al pulsar el rayo). Antes de seguir: hot reload o reinicio de la app y revisar «Problems» en VS Code.

## 2. Funciona

Inicio y destacados, detalle de producto, «Comprar ahora» → dirección nueva (zona, pin y celular) → cotización 75 + 15 + 1 → QR; notificación «Orden creada» con «Ver pedido»; chat nuevo con la tienda; Mis ventas con 2 ventas; marcar como listo con confirmación; etiqueta del paquete; Mi tienda; Mis ofertas; Destacados → nuevo destacado → QR; Mi plan y Comparar planes.

## 3. Nota sobre scrcpy

- El texto con letras sigue sin llegar si se manda de una vez: hay que mandarlo tecla por tecla (los números sí llegan).
- El celular se bloquea a los pocos minutos sin uso; conviene abrir scrcpy con `--stay-awake` (o `-w`).
