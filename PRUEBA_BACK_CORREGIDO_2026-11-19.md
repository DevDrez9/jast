# Jast: segunda prueba con el back corregido (B1–B7)

**Fecha:** 19-11-2026, 14:30–14:58 · **Guía probada:** «Jast: correcciones del back (respuesta a los fallos B1–B7 del 19-11)» · **App:** build de depuración reinstalada desde VS Code (la sesión de depuración se había cortado) · **Cuentas:** Marco `70000003`, Admin `70000001`, Jorge `70000007`, Daniela `70000002` · **Ojo:** el seed se corrió después de las 14:00 (borró #JST-9CECA448 y los envíos del seed de carga)

**Respaldo de `lib` antes de estos cambios:** `_tmp_claude/lib_antes_back_2026-11-19.tgz` · **Analizador (VS Code):** 0 errores, 0 avisos (solo el TODO)

---

## 1. Resultado por punto de la guía

| # | Estado | Comprobado en el celular |
|---|---|---|
| B1 | ✅ | «Carga · Recojo La Paz» y «Recojo La Paz (resto de zonas)» ya no dicen «Rutas de hoy sin generar» (recuperados). «Recojo Sopocachi» (terminó 11:00) sigue sin generar: encaja con la regla de 3 h si el back nuevo arrancó después de las 14:00 |
| B2 | ✅ | «Mis rutas» de Jorge ya no muestra las 9 rutas vacías del 5 nov: están en Historial como «Cancelada». Las 2 rutas de hoy (SUR, VFA) también quedaron canceladas con 0 paquetes, por el seed que se corrió después |
| B3 | ✅ | #JST-D3CC692A pasó de «sale el 5 nov» a «sale a reparto el 20 nov» (tienda) y llegó «Envíos atrasados» al admin |
| B4 | ✅ | Compradora: «Sale a reparto **mañana**» en el detalle y en la línea de tiempo; Seguimiento: «Sale a reparto mañana (turno de entrega de tu zona · recibes de 15:00–19:00)» |
| B5 | Sin probar | Stock: no se hizo otra compra (el seed borró la de hoy) |
| B6 | ⚠️ | El checkout sigue con «Todas las motos de delivery prioritario están ocupadas» a las 14:58. Según la guía, las motos quedan ocupadas hasta ~16:26 por los envíos viejos. Hay que volver a probar después de esa hora |
| B7 | ✅ | Fotos nuevas: imagen lisa con el nombre y el color del producto («Jean recto azul» azul, «Mancuernas 5kg gris» gris). `placehold.co` carga bien en el front |

## 2. Cambios en el front (sección 4 de la guía)

| # | Cambio | Archivos | Comprobado |
|---|---|---|---|
| 1 | **Fechas de solo día:** `asDay()` toma año, mes y día como fecha local (sirve con `2026-11-20` y con el formato viejo `…T00:00:00.000Z`). Se usa en todos los `estimatedDispatchDate` | `json_utils.dart`, `dto/common.dart`, `dto/delivery.dart`, `dto/logistics.dart` | ✅ |
| 1b | **`estimatedDispatchLabel`:** se lee en `ShipmentEntity` y en el rastreo. `Shipment.dispatchDayText` muestra «mañana» / «el vie 20 nov» o, si no viene, «el 20 nov». Se usa en el detalle de la compra, la línea de tiempo y el seguimiento | `dto/common.dart`, `dto/logistics.dart`, `commerce_models.dart`, `commerce_dto_mappers.dart`, `order_detail_screen.dart`, `shipment_timeline.dart`, `tracking_screen.dart` | ✅ «Sale a reparto mañana» |
| 2 | **«Mis rutas»:** `canStart` y `queuePosition` en `DeliveryRunDto`. La cola se ordena por `queuePosition`; la siguiente tiene «Iniciar ruta» y las demás, si el back dice `canStart`, «Iniciar antes (n.º N en la cola)». En el detalle: «Orden sugerido… Puedes iniciar esta igual». Sin esos campos (demo), queda la regla anterior | `dto/logistics.dart`, `rider_runs_screen.dart` | Pendiente: Jorge no tenía rutas abiertas |
| 3 | **Links de los avisos nuevos:** `/admin/delivery/shipments?…` conserva `?status=` y `?deliveryType=`; `/admin/delivery/runs?status=` → Admin › Rutas con ese filtro; `/admin/delivery/runs/<id>`; `/orders` → «Mis compras» | `notification_history_screen.dart`, `app_router.dart`, `admin_logistics_v4_screens.dart` | ✅ «Envíos atrasados» abre Envíos en «Listo para recoger» |
| 4 | **Admin › Envíos con filtro del back:** el estado y «Prioritarios» se piden a `GET /admin/delivery/shipments?status=&deliveryType=`. Antes se filtraban en el celular solo los 100 más recientes, así que el envío de un aviso podía no aparecer. Mientras carga se ve un indicador en vez de «Sin envíos» | `orders_provider.dart` (`loadAdminShipmentsFor`, `adminShipmentsFilteredLoaderProvider`), `admin_shipments_screen.dart` | ✅ |
| 5 | Turnos: `generationToday` | Ya se vuelve a pedir cada vez | ✅ |
| 6 | Rastreo: `receptionWindow` | `ShipmentTrackingDto.receptionFrom/To` | ✅ «recibes de 15:00–19:00» |
| 7 | `placehold.co` | No hacía falta (Flutter no restringe dominios) | ✅ |

También comprobado en el admin: la lista de turnos ya no aprieta el nombre (P2) y Mi perfil no muestra «Quiero vender en Jast» (P4).

## 3. Lo que queda

| # | Prioridad | Dónde | Qué |
|---|---|---|---|
| N1 | Media | Back | **Avisos «Prioritario vencido en cola» uno por envío:** el admin recibió decenas seguidos (uno por cada envío viejo). Mejor uno por día que los agrupe: «12 prioritarios vencidos en cola: #0EEFF050, #F52FB5F5…» |
| N2 | Media | Back + front | **Productos de una tienda que llegó a su límite del plan** salen en la portada y en «Destacados» («Pelota de fútbol N°5 rosado», Fit Sajama), y recién en el detalle dicen «No disponible por ahora». El back podría excluirlos del catálogo o mandar `available: false` en la tarjeta para que el front los marque |
| N3 | Baja | Back | Admin › Envíos tarda ~35 s en la primera carga (100 envíos). Paginar más chico o aligerar la respuesta |
| N4 | — | Prueba | B6 (prioritario disponible) después de las ~16:30, y B5 (el stock baja) con una compra nueva |
| N5 | — | Prueba | «Iniciar antes (n.º N en la cola)» cuando Jorge tenga 2 o más rutas asignadas |

Los pendientes para producción (pasarela real, dominio, keystore, `applicationId`, Firebase, build de producción) siguen como en `PRUEBA_PRODUCCION_2026-11-19.md`, sección 5.
