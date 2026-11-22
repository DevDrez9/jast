# Jast: fallos y faltantes del BACK (19-11-2026)

**Servidor probado:** `https://82xmdjxm-4000.brs.devtunnels.ms` (pago simulado) · **Probado desde:** Galaxy S10 por scrcpy · **Cuentas:** Admin `70000001`, Daniela `70000002`, Marco `70000003`, Jorge `70000007` · **Guía probada:** «Jast: correcciones del back (respuesta a los fallos B1–B7 del 19-11)»

El front está en `FALLOS_FRONT_2026-11-19.md`. Detalle de las pruebas: `PRUEBA_PRODUCCION_2026-11-19.md` y `PRUEBA_BACK_CORREGIDO_2026-11-19.md`.

---

## 1. Fallos abiertos

| # | Prioridad | Fallo | Endpoint / proceso | Pedido |
|---|---|---|---|---|
| N1 | Media | **Un aviso «Prioritario vencido en cola» por envío:** el admin recibió decenas seguidos (#0EEFF050, #F52FB5F5, #2CCC3110, #A6AA9E4F, #01519413, #41194CE5…) | notificaciones de prioritarios | Uno por día que los agrupe: «12 prioritarios vencidos en cola: #0EEFF050, #F52FB5F5…», con link a la lista filtrada |
| N2 | Media | **Productos de tiendas en el límite de su plan** salen en el catálogo y en «Destacados» (ej. «Pelota de fútbol N°5 rosado», Fit Sajama) | `GET /products`, `GET /home/featured` | El front ya los marca «No disponible» si la tarjeta trae `purchasable: false` (+ `unavailableReason`). Confirmar que `GET /products` y `GET /home/featured` lo mandan en cada tarjeta, o excluirlos de los destacados |
| N3 | Media | **Prioritario no disponible a las 14:58** («todas las motos ocupadas»). Según la guía, las motos siguen ocupadas hasta ~16:26 por los envíos viejos asignados a las 13:26 | `POST /orders/quote`, despacho prioritario | Volver a probar después de las 16:30. Si sigue, revisar la regla de 3 h |
| N4 | — | ~~`GET /orders/my-sales` sin `estimatedDispatchLabel`~~: no hace falta, la tienda ya ve «mañana» desde `GET /orders/:id` | — | — |
| N5 | Baja | **Admin › Envíos tarda ~35 s** en la primera carga (100 envíos). Antes también «Mis rutas» (~45 s) y el mapa en vivo | `GET /admin/delivery/shipments`, `GET /delivery/runs`, `GET /admin/delivery/map` | Páginas más chicas, respuesta más liviana o caché |
| N7 | Media | **Búsqueda con error 500 intermitente:** a las 15:39 «pelota» dio «Ocurrió un error en el servidor» dos veces seguidas; «falda» funcionaba y a las 15:40 «pelota» volvió a andar. ¿Puede ser el reindexado de Meilisearch después del seed? | `GET /products?q=` | Revisar el log de las 15:39. Si es el reindexado, que la búsqueda caiga a la base mientras tanto en vez de dar 500 |
| N8 | Baja | **Fotos del seed (B7):** «Pelota de fútbol N°5 …» (Activa Mix, Fit Nova) sale con foto de una **pelota de básquet** Wilson | seed de fotos | Usar para «pelota de fútbol» solo fotos de fútbol |
| N6 | Baja | «Recojo Sopocachi» (09:00–11:00) sigue «Rutas de hoy sin generar»; los otros dos recojos se recuperaron | recuperación de turnos (B1) | Confirmar que es por la regla de 3 h (el back corregido arrancó después de las 14:00) y no un fallo |

## 2. Pendientes de datos (no son fallos del código)

- **Stock inflado (B5):** «Jean recto azul» y «Polera oversize negra» de Tienda Demo Jast siguen con el stock que puso el seed viejo. Ajustarlo a mano.
- **#3F818BB2** (prioritario) sigue «En camino» desde el 4 nov: cerrarlo o reasignarlo desde el admin.
- **416 payouts en espera** porque las tiendas del seed de carga no tienen cuenta bancaria: es lo esperado.

## 3. Sin probar todavía

| # | Qué |
|---|---|
| T1 | B5: que el stock baje con una compra nueva |
| T2 | B6: el prioritario disponible con una moto libre (después de las ~16:30) |
| T3 | Avisos «El servidor estuvo apagado», «Rutas de recojo generadas tarde», «Rutas vencidas cerradas» y «Tu pedido cambió de fecha» (no aparecieron en las cuentas probadas) |
| T4 | `canStart` / `queuePosition` con un repartidor con 2 o más rutas |
| T5 | `npx tsc --noEmit` y `npx jest src/delivery src/orders`: la guía dice que no se pudieron correr en tu PC |

## 4. Funciona (comprobado hoy)

- **B1:** «Carga · Recojo La Paz» y «Recojo La Paz (resto de zonas)» se recuperaron.
- **B2:** las 9 rutas vacías del 5 nov de Jorge se cerraron solas («Cancelada» en Historial).
- **B3:** #JST-D3CC692A se reprogramó (del 5 nov al 20 nov) y llegó «Envíos atrasados» al admin.
- **B4:** `estimatedDispatchLabel` («mañana») en `GET /orders/:id` y en el rastreo, con `receptionWindow`.
- **B7:** fotos del seed por producto (imagen lisa con el nombre y el color del título).
- **Filtros** `?status=` y `?deliveryType=` en `GET /admin/delivery/shipments`.
- Además: catálogo, búsqueda, carrito, cotización, checkout con QR y pago simulado, chat, notificaciones, ventas, etiqueta QR, ingresos y cobros, panel del admin y turnos.

## 5. Faltantes para producción

### Bloqueantes
1. **Pasarela de pago real:** QR del banco con el webhook firmado (`POST /orders/webhook/payment`). Probarlo primero en sandbox: pago, QR vencido, pago tardío, reembolso de disputa y pago a la tienda (`PAYOUT_COMPLETED` / `PAYOUT_FAILED`).
2. **Servidor estable:** dominio propio con https (no devtunnels), `NODE_ENV=production`, `SEED_TEST_ACCOUNTS=false`, base con respaldos automáticos.
3. **Proceso supervisado:** PM2 con `ecosystem.config.js` (o servicio con NSSM en Windows) para que los cron no se pierdan (B1).
4. **Secretos de producción nuevos:** `QR_ENCRYPTION_KEYS` / `QR_ENCRYPTION_KID`, `IDENTITY_HASH_SECRET`, `ENCRYPTION_SECRET` y los de JWT.
5. **Push:** `FCM_SERVICE_ACCOUNT_JSON`.
6. **Correo con dominio** (Resend): recuperar contraseña y cambio de contacto.
7. **Compilación y tests** (T5) antes de desplegar.

### Recomendados
8. Monitoreo: `/health`, logs centralizados y alertas (caída del proceso, errores 5xx, cola de prioritarios).
9. Rendimiento con datos reales (N5).
10. Términos y política de privacidad publicados (los pide Play Store y los enlaza la app).
