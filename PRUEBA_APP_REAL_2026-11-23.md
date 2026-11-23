# Prueba de la app en teléfono real contra el back local (23-11-2026)

**Cómo:** Samsung SM-G973F por USB, `adb reverse` de :4000 / :4100 / :3003, app en modo servidor apuntando a `http://localhost:4000` (el devtunnel `82xmdjxm` estaba caído). Back, microlive e ImgeJast ya corrían con builds del 21–23 nov. Cuentas del seed: compradora 70000002, tienda 70000003, repartidor 70000007, admin 70000001.

**Config del back que limita lo probado** (`GET /config`): `marketplaceDirectBuy:false` (solo compra por chat), `deliveryEnabled:false` (reparto apagado: el repartidor ve la app de comprador), `liveMinFollowers:50` (la tienda de prueba tiene 0 seguidores y no puede iniciar lives; no había lives activos).

## Resultado por módulo

| Módulo | Estado | Notas |
|---|---|---|
| Conexión / modo servidor | OK | Cambio de demo a servidor y edición de URL funcionan |
| Login / logout | OK con bugs menores | F3, F9 |
| Catálogo, búsqueda, detalle | OK con bugs | F1, F6, F11 |
| Favoritos, seguir tienda, perfil de tienda | OK | |
| Compra por chat (UI + E2E API 14/14) | OK con hueco | F5 (talla), F12 |
| Mis compras / detalle de pedido | Bug | F2 |
| Entrega coordinada | OK con bugs | F4, B1 |
| Chats (pestañas, tiempo real) | OK | El chat se actualiza en vivo al pagar |
| Notificaciones, direcciones, reclamos | OK | |
| Mi tienda / publicar (validación) | OK con bugs menores | F7, F10 |
| Mis ventas | Bug | F4 |
| Panel admin (indicadores, órdenes, usuarios, planes, tickets, categorías, auditoría) | OK salvo Disputas | F8, F13 |
| Repartidor | No probable | Reparto apagado por config |
| Lives | No probable | 0 lives activos y la tienda no llega a 50 seguidores |
| E2E back general | 29 OK | Los 20 «fallos» son por la config actual (script desactualizado) |

## Hallazgos

### Front
- **F1 (alta) Teclado fantasma.** El foco de un TextField sobrevive al navegar: tras buscar en Inicio, o tras el login, cada toque o scroll en la pantalla siguiente (detalle de producto, detalle de pedido, panel admin) vuelve a abrir el teclado. → Codex lote 1 (observer en el router) + lote 2 (pop / shell).
- **F2 (alta) Detalle de pedido del comprador incompleto.** La lista dice Bs 266 y el detalle solo «Producto Bs 250»: falta envío, tarifa y total. → Codex lote 1.
- **F3 (baja) Login:** «Requerido» no se borra al escribir. → Codex lote 1. Enter en la contraseña no envía el formulario. → lote 2.
- **F4 (media) Mis ventas no se refresca** tras «Marcar como entregado»: la lista sigue en «Pagado: prepara el pedido» (el detalle sí cambia al reabrirlo). Marcar entregado no pide confirmación.
- **F5 (alta, decisión) Tarjeta de venta sin talla.** El contrato solo maneja `variantId`; los productos con `sizes` (p. ej. Jean `["30","32"]`) generan la orden sin talla.
- **F6 (media) Arranque en frío:** el catálogo queda ~12 s en esqueleto con «Buscando tu ciudad…».
- **F7 (baja)** «Plan Plan Tienda» en Mi tienda (`my_products_screen.dart:147`).
- **F8 (alta) Admin → Disputas vacía** con 2 disputas abiertas: `disputesLoaderProvider` usa `GET /orders/:id` (403 para admin, error silenciado) en vez de `loadAdminOrder`.
- **F9 (baja)** Con reparto apagado, el menú del repartidor dice «Modo repartidor» y la app sigue llamando `/delivery/me/shifts`.
- **F10 (baja)** Publicar: el error del título se pisa con el contador «0/80».
- **F11 (baja)** Tabla «Medidas por talla» corta la columna «Ancho de pec…»; tarjeta de tienda en resultados de búsqueda sin logo.
- **F12 (baja)** En el chat, el vendedor ve el texto para el comprador («…te enviará la tarjeta para pagar») y su respuesta automática a la izquierda, como si fuera del cliente.
- **F13 (baja)** Admin → Buscar órdenes: «Cancelado / reembolsado» junto a «Preparando en tienda».

### Back
- **B1 (media)** `confirmHandoff` no avisaba a la otra parte al marcar entregado / confirmar recibido. → Codex (notificaciones idempotentes).

## Estado tras los arreglos (Codex, verificado por Claude en el teléfono)

Front: `flutter analyze lib` sin issues, `flutter test` 85/85, APK debug instalado. Back: `npm run build` OK, `jest src/orders` 190/190, back reiniciado con el build nuevo.

| Hallazgo | Estado |
|---|---|
| F1 teclado fantasma | **Sigue abierto.** El foco de Flutter sí se suelta (verificado con log de foco), pero Android reabre el teclado con `SHOW_MY_SOFT_INPUT` porque la conexión `InputConnectionAdaptor` de Flutter queda activa (Flutter 3.35.6, Gboard, Android 12). Necesita investigación aparte |
| F2 detalle de pedido del comprador | Arreglado en código (desglose Producto / Envío / Tarifa / Total); no reprobado en pantalla |
| F3 login | Arreglado y verificado (Enter envía; el error se limpia) |
| F4 Mis ventas | Arreglado y verificado (diálogo de confirmación, chip y lista se actualizan) |
| F5 talla en tarjeta de venta | Pendiente de decisión (back + front) |
| F6 arranque | Mejorado y verificado: catálogo a ~7 s en debug, sin esperar el GPS |
| F7 «Plan Plan» | Arreglado y verificado |
| F8 Disputas admin | Arreglado y verificado. Nuevo detalle: muestra «Sin motivo detallado» aunque el ticket trae motivo |
| F9 repartidor con reparto apagado | Arreglado en código |
| F10, F11, F12, F13 | Arreglados; F12 y F13 verificados en pantalla |
| B1 avisos de entrega coordinada | Arreglado y verificado (la compradora recibió «Pedido marcado como entregado») |

Otros detalles vistos al reprobar: en Admin → Buscar órdenes, una venta marcada como entregada por la tienda sigue como «Entrega por coordinar».

## Segunda ronda (23-11, tarde)

| Tema | Estado |
|---|---|
| F1 teclado fantasma | **Arreglado y verificado** (búsqueda → tienda y tras el login). Causa: Android retenía la `InputConnectionAdaptor` de Flutter tras `clearClient` y Gboard se reabría solo (`SHOW_MY_SOFT_INPUT`). Solución: `lib/core/platform/ime_reset.dart` + canal `devdrez.jota_store/ime` en `MainActivity.kt`, que llama `InputMethodManager.restartInput` 50 ms después de salir de un campo de texto |
| F5 talla en la tarjeta de venta | **Hecho y verificado.** Back: `SaleOffer.size` (migración `20261123180000_sale_offer_size`, aplicada en la base local), talla obligatoria si el producto tiene tallas, la orden guarda `size` y el stock se reserva/descuenta como en la compra normal (35 → 34). Front: selector de talla obligatorio en «Crear tarjeta de venta» y «Talla X» en la burbuja y en el banner de entrega |
| Disputas sin motivo | Arreglado y verificado (usa el motivo del ticket) |
| Admin → Buscar órdenes | Arreglado y verificado («Entregado: espera confirmación») |
| E2E | Nuevo `node e2e/run.mjs`: 126 OK / 0 Fallo / 7 N/A (N/A = apagado por config o sin datos). `e2e/preparar-telefono.ps1` (adb reverse + pantalla encendida + health), `e2e/habilitar-lives.ps1` (opt-in, baja el mínimo de seguidores). Ver `e2e/README.md` |

### Descartados al verificar
- Custodia de la tienda vs. admin: definiciones distintas (la tienda suma disputado y en proceso de pago), el admin usa `GET /support/stats` del servidor. No es bug.
- Detalle de producto «sin scroll»: era el gesto de prueba.
