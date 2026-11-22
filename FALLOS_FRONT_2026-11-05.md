# Jast: fallos y faltantes del FRONT (quinta prueba en el celular: turnos de reparto)

**Fecha:** 05-11-2026, 17:25–18:25 · **App:** `jota_store`, build de depuración en el Galaxy S10 por scrcpy (hot restart con el código de turnos y hot reload después de cada arreglo) · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` · **Cuentas:** Admin Jast `70000001`, Daniela Rojas `70000002`, Marco Quispe `70000003`, Carlos Mamani `70000006` (moto), Jorge Condori `70000007` (estándar)

El back está en `FALLOS_BACK_2026-11-05.md`. La guía probada es «Jast: nuevo ciclo de recojo y entrega por turnos» (05-11-2026). Copia de `lib` antes de los cambios de turnos: `_backup_lib_2026-11-05_turnos/`.

**Analizador (VS Code «Problems»):** 0 errores con el código de turnos. Quedaban 2 avisos (`_isVerified` y `_riderServes` sin usar) y un import sobrante: corregidos. Queda solo el `TODO` de `commerce_models.dart`.

---

## 1. Arreglado hoy en el código

| # | Prioridad | Fallo | Arreglo | Archivos | Comprobado |
|---|---|---|---|---|---|
| FT1 | **Alta** | Repartidor: después de «Ya lo recogí aquí» y «Salir a entregar» el detalle seguía igual (botón anterior, «lo va a recoger»), aunque la lista ya decía «Recogido» / «En camino». Es el F8 del 04-11. La entrega con PIN sí se refrescaba: la diferencia es que recoger y salir hacían `ref.invalidate(riderShipmentLoaderProvider)` justo después de la acción, y eso volvía a crear el loader en medio de un build (encaja con el «setState() called during build» del P1 de ayer) | Se quitó el `invalidate`: `pickupStore` y `start` ya vuelven a pedir la lista y el detalle (`_afterRiderAction`), igual que `deliver` | `rider_shipment_detail_screen.dart` | Pendiente (falta otro recojo para verlo) |
| FT2 | Media | Tienda: el bloque «Listo para recoger» tenía los textos del flujo viejo. Prioritario: «Esperando que un repartidor de tu zona **tome** el envío». Estándar: «lo marcado antes de las 13:00 sale hoy; si no, el siguiente día hábil». En depósito: «Sale a reparto en la ruta de la tarde» | Prioritario: «Se asigna a la primera moto libre en turno y te avisamos cuando vaya en camino». Estándar: «Se recogerá en el próximo turno de recojo de tu zona». En depósito: «Sale a reparto en el próximo turno de entrega de la zona del comprador» | `store_ready_block.dart` | Pendiente de verlo con la tienda |
| FT3 | Media | Admin › Envíos › «Asignar recojo» de un envío **prioritario** ofrecía también repartidores estándar (Jorge, Carla, Sergio) | Para un prioritario solo salen motos (`riderType` PRIORITY) y el título dice «Motos de la zona…» | `admin_shipments_screen.dart` | Pendiente |
| FT4 | Baja | «Ruta **de prioritaria**» en la lista de rutas del admin | `RunType.title`: «Ruta de recojo», «Ruta de entrega», «Ruta prioritaria» | `status_labels.dart`, `rider_runs_screen.dart` | ✅ «Ruta de entrega» en Mis rutas |
| FT5 | Baja | Formulario de turno: el botón «Entrega» del selector de tipo se partía en dos líneas («Entreg / a») | `SegmentedButton(showSelectedIcon: false)` | `admin_shifts_screen.dart` | Pendiente |
| FT6 | Baja | Celulares sin formato en el detalle del turno («+59170000007») y en Admin › Repartidores | `formatBoPhone` | `admin_shifts_screen.dart`, `admin_riders_screen.dart` | Pendiente |
| FT7 | — | Avisos del analizador | Quitadas `_isVerified` (mock identidad) y `_riderServes` (mock logística) sin uso y el import de `zone_models.dart` | `mock_v4_identity.dart`, `mock_v4_logistics.dart`, `admin_shifts_screen.dart` | ✅ «Problems» solo con el TODO |

**Nota:** los «Pendiente» entraron por hot reload sin errores en «Problems». Conviene un hot restart y mirarlos con la cuenta que corresponde.

---

## 2. Fallos y faltantes que quedan

| # | Prioridad | Fallo | Dónde |
|---|---|---|---|
| PT1 | **Media** | «Mis rutas» del repartidor estándar quedó **más de 2 minutos con el spinner**, sin error ni «Reintentar», mientras `GET /delivery/runs` no respondía a tiempo (back BT4). Con Riverpod 3 el `FutureProvider` reintenta solo y `V4Async` muestra «cargando» todo el tiempo. Mostrar el error después del primer timeout (con «Reintentar») o un `receiveTimeout` mayor solo para esa llamada | `rider_runs_screen.dart`, `myRunsProvider` |
| PT2 | Baja | El detalle de una ruta muestra «Iniciar ruta» aunque en la lista la misma ruta dice «En cola: inicia primero la anterior». Aplicar la misma regla en los dos lados | `rider_runs_screen.dart` (detalle) |
| PT3 | Baja | Vista semanal de turnos: empieza en lunes y el día de hoy queda fuera de pantalla. Todos los turnos «Toda la ciudad» salen del mismo guinda: conviene un color por tipo (recojo / entrega / motos) cuando no hay zona | `admin_shifts_screen.dart` |
| PT4 | Baja | Turnos: al volver a la pantalla se pierden la vista (lista o semana) y la ciudad elegidas | `admin_shifts_screen.dart` |
| PT5 | Baja | Detalle del turno y chips: «Ciudad: La Paz · El Alto · Viacha · …» cortado. Mostrar `city` («La Paz») | `admin_shifts_screen.dart` |
| PT6 | Baja | Formulario de turno: el error «Elige al menos un día de la semana» sigue visible después de elegir el día (se limpia recién al guardar). La repartidora deshabilitada (Verónica Guzmán) no dice por qué | `admin_shifts_screen.dart` |
| PT7 | Baja | Pago del prioritario: el detalle dice «Envío local · La Paz Bs 25» sin decir que es prioritario. En «¡Pago recibido!» falta la línea de la tarifa de servicio (Bs 1), aunque el total (Bs 276) la incluye | `payment_screen.dart` |
| PT8 | Baja | Mis ventas: debajo de «Recibes Bs 242,50» aparece «Sin valor de compra»: el texto no se entiende | tarjeta de venta |
| PT9 | Baja | Admin › Envíos: después de asignar a mano no hay confirmación inmediata. El aviso sale recién cuando termina de recargar toda la lista (lenta), y hubo que deslizar para ver el cambio | `admin_shipments_screen.dart` |
| PT10 | Baja | Admin › Repartidores: ícono de moto para todos, también para los estándar con auto | `admin_riders_screen.dart` |
| P2 | Media | (sigue) El modo «Mi tienda» no se guarda: Marco entró en «Comprar» | modo de cuenta |
| P4 | Baja | (sigue) El detalle del producto sigue con «Stock disponible: 50» después de comprar | detalle de producto |
| P6 | Baja | (sigue) Celular de la tienda sin formato en el detalle del envío del repartidor («70000010») | detalle del envío |

---

## 3. Funciona (con el back real)

**Admin › Turnos:**
- La lista y la vista semanal cargan, con el filtro de ciudad y de zona, el estado «En curso» y el aviso ⚠ en los turnos sin repartidores.
- El detalle muestra días, horario, «Próximos», repartidores con Personal/Asociado y el aviso «Sin repartidores disponibles».
- **Crear** turno («Prueba QA», validación del front sin días), **editar** (zona Sopocachi + sábado), **desactivar** (con confirmación), **eliminar**.
- **Cambiar repartidores** (`PUT …/riders`, se agregó y se quitó a Carla Áñez).
- **Generar ahora**: «No hay pedidos pendientes para rutear» y después «Se generaron 1 ruta(s)… 1 de 1 asignadas» con «Ver rutas».

**Admin › Repartidores:** turnos de cada uno y alta con Personal / Asociado (no se creó cuenta).

**Notificaciones:**
- «Turno sin repartidores» → abre Turnos.
- «Ruta asignada» → abre la ruta.

**Compradora:**
- Checkout con el prioritario disponible (hay moto en turno).
- Compra prioritaria #JST-6DAFF6A0 (Bs 276) y estándar #JST-D3CC692A (Bs 266), pagadas con «Simular pago (dev)».
- PIN de entrega.

**Tienda:** marcar listo con los mensajes nuevos del back (moto / próximo turno de recojo).

**Moto (Carlos):**
- «Mi turno» con «En turno · Motos prioritarias La Paz 08:00–22:00» y «Mis turnos».
- Ubicación activa (ícono de GPS) y «Mis envíos».
- Recojo, «Salir a entregar» y **entrega con PIN** del prioritario («Entregado el 5 nov, 18:14»).

**Estándar (Jorge):**
- «En turno · Entregas La Paz 14:00–19:00».
- 10 rutas asignadas en orden, con «Iniciar» solo en la primera y «En cola» en las demás.
- La ruta de recojo de «Generar ahora» y su mapa.

**Quitado según la guía:** no aparecen la bolsa de envíos, «Tomar», «Aceptar ruta» ni «Quiero ser repartidor».

## 4. Pendiente de probar

- Notificaciones «Nuevo envío prioritario» (no llegó porque se asignó a mano), «Nuevo turno asignado» y «Tu turno cambió de horario».
- Iniciar una ruta estándar y el aviso «Termina tu ruta en curso…».
- Recojo y entrega por rutas con escaneo de etiquetas.
- Operador del depósito: «Generar rutas» con `assigned`.
- Prioritario no disponible fuera de turno (después de las 22:00).
- FT1 a FT3 y FT5 a FT6 después de un hot restart.
