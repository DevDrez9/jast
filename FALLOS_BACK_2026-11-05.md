# Jast: fallos y faltantes del BACK (quinta prueba en el celular: turnos de reparto)

**Fecha:** 05-11-2026, 17:25–18:25 · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` (pago simulado) · **Probado desde:** Galaxy S10 por scrcpy, build de depuración · **Cuentas:** Admin Jast `70000001`, Daniela Rojas `70000002`, Marco Quispe `70000003` (Tienda Demo Jast), Carlos Mamani `70000006` (moto), Jorge Condori `70000007` (estándar)

El front está en `FALLOS_FRONT_2026-11-05.md`. Guía probada: «Jast: nuevo ciclo de recojo y entrega por turnos» (05-11-2026).

---

## 1. Fallos y faltantes nuevos

| # | Prioridad | Fallo | Endpoint |
|---|---|---|---|
| BT1 | **Alta** | El prioritario quedó **en cola más de 10 min** con motos en turno | asignación automática del prioritario |
| BT2 | **Media** | El checkout ofrece el prioritario aunque **todas** las motos estén ocupadas | `POST /orders/quote`, checkout |
| BT3 | **Media** | Texto técnico en el mensaje a la tienda: «Pega la etiqueta QR al paquete **(GET /orders/:id/label)**» | `PATCH /orders/:id/ready` |
| BT4 | **Media** | `GET /delivery/runs` tardó **más de 2 min** en responder (varios timeouts de 15 s) | `GET /delivery/runs`, `GET /admin/delivery/runs` |
| BT5 | Media | `estimatedDispatchDate` no usa los turnos | envío estándar |
| BT6 | Baja | Una notificación «Ruta asignada» por ruta: Jorge recibió 10 seguidas | notificaciones de turnos |
| BT7 | Baja | Los links de «Turno sin repartidores» y «No se generaron las rutas…» no llevan el id del turno | notificaciones de turnos |
| BT8 | Baja | La ruta PRIORITY que crea la asignación manual sale «En curso» antes de que la moto recoja | `PATCH /admin/delivery/shipments/:id/assign` |
| BT9 | Baja | Seed: colores de zona repetidos y la misma placa en dos repartidores | seed |
| BT10 | Baja | «Recojo Sopocachi» (09:00–11:00, hoy jueves) tiene `lastGeneratedOn: null` | cron de turnos |

### BT1 · Prioritario en cola con motos en turno (Alta)

- **Qué pasó:** #JST-6DAFF6A0 (envío `#2D5E1646`, Tienda Demo Jast → Daniela, Sopocachi) quedó listo a las 17:53. A las 18:03 seguía «Listo para recoger» sin moto. El mensaje a la tienda fue «Se asignará a la primera moto libre en turno».
- **Turnos PRIORITY de La Paz en curso a esa hora:**
  - «Motos prioritarias La Paz» (08:00–22:00): solo Carlos Mamani, ocupado con `#3F818BB2` (en camino desde ayer). Que no se lo diera a él está bien.
  - «Carga · Motos prioritarias La Paz» (08:00–21:00): **4 motos**. Una de ellas, Patricia Mamani, tenía otro prioritario asignado (`#79A89949`).
- **Qué revisar:**
  - Si las 4 motos de carga estaban todas ocupadas, inactivas o sin verificar.
  - Si el reintento de cada minuto no está corriendo o no mira ese turno.
- **Para seguir la prueba:** se asignó a mano a Carlos.

### BT2 · Prioritario ofrecido sin moto libre (Media)

`deliveryOptions[PRIORITY].available = true` porque hay un turno con motos activas, aunque todas estén ocupadas (BT1). El comprador paga Bs 25 por «directo de la tienda a tu puerta» y queda esperando sin plazo. **Pedido:**
- `available` solo si hay al menos una moto **libre**; o
- mantenerlo disponible, pero con un aviso y un tiempo estimado («todas las motos están ocupadas: puede demorar ~X min»).

### BT3 · Texto técnico a la tienda (Media)

El `message` de `PATCH /orders/:id/ready` muestra a la tienda «Orden lista. Se asignará a la primera moto libre en turno. Pega la etiqueta QR al paquete (GET /orders/:id/label).» Pasa lo mismo con «…próximo turno de recojo de tu zona…». **Quitar «(GET /orders/:id/label)»**.

### BT4 · Rutas del repartidor lentas (Media)

- **Repartidor:** con 10 rutas abiertas, «Mis rutas» de Jorge (`GET /delivery/runs`) no cargó en más de 2 minutos. Con `?all=true` respondió enseguida.
- **Admin:** `GET /admin/delivery/runs` tardó ~25 s.
- **Relación con B7:** es parecido al B7 (mapa en vivo).
- **Pedido:** revisar la consulta (¿se calculan paradas, ETA o distancias por ruta en cada pedido?) y paginar o cachear lo que no cambia.

### BT5 · Fecha estimada sin turnos (Media)

#JST-D3CC692A (estándar) se pagó a las 17:48 y la cotización decía «Llega mañana entre 15:00–19:00». Al marcarlo listo (17:54), el envío trae `estimatedDispatchDate` = **5 nov (hoy)**, y la línea de tiempo dice «En el depósito · sale a reparto el 5 nov». Los turnos de recojo de La Paz de hoy ya habían terminado (último a las 13:00). **Pedido:** calcular la fecha con el próximo turno de recojo de la zona de la tienda y el turno de entrega de la zona del comprador.

### BT6 · Una notificación por ruta (Baja)

«Entregas La Paz» armó 9 rutas de entrega (una por zona, ~55 paquetes) y se las dio todas a Jorge, el único del turno. Le llegaron 9 notificaciones «Ruta asignada» seguidas, más la de recojo. **Pedido:**
- Una sola notificación por turno: «Entregas La Paz: tienes 9 rutas de entrega (55 paquetes)».
- Opcional: avisar al admin cuando un turno arma muchas rutas para pocos repartidores.

### BT7 · Links de las notificaciones de turnos (Baja)

«Turno sin repartidores» y «No se generaron las rutas…» llevan `link: /admin/delivery/shifts`. **Pedido:** mandar `/admin/delivery/shifts/<id>` para abrir el turno con el problema. El front ya traduce los dos formatos.

### BT8 · Ruta PRIORITY «En curso» al asignar (Baja)

En Admin › Rutas, la ruta prioritaria de Carlos aparecía «En curso» a las 18:04, apenas asignada y antes de que recogiera. Confirmar si es intencional (para el rastreo) o si debería estar `ASSIGNED` hasta el recojo.

### BT9 · Datos del seed (Baja)

- **Colores de zona repetidos:** Ciudad Satélite y Centro (rojo), La Ceja y Sopocachi (azul), Villa Adela y Zona Sur (verde), Río Seco y Miraflores (naranja). En la vista semanal de turnos y en las rutas no se distinguen.
- **Placa repetida:** Carlos Mamani y Jorge Condori tienen la misma placa `1234TST`.
- **Fotos que no cargan (sigue B5):** «Jean recto azul» sigue sin foto (`loremflickr`).

### BT10 · Turno de hoy sin rutas generadas (Baja)

El detalle de «Recojo Sopocachi» dice «Rutas generadas: Todavía no». Si el servidor estaba arriba a las 08:45, el cron tendría que haberlo marcado aunque no hubiera pedidos. Verificar si se actualiza `lastGeneratedOn` cuando no hay nada que rutear, o si el seed se corrió después de las 09:00.

---

## 2. Pendientes anteriores revisados

| # | Estado hoy |
|---|---|
| B5 | 🟡 Sigue: «Jean recto azul» sin foto |
| B7 | 🟡 Sigue la lentitud, ahora también en las rutas (BT4) |
| `#3F818BB2` | Sigue «En camino» desde ayer (falta el PIN de la compra `#JST-21DE3D35` de Daniela) y dejó a Carlos ocupado para los prioritarios |

---

## 3. Funciona (comprobado en el celular)

**Turnos (admin):**
- `GET /admin/delivery/shifts` con filtros y `GET /admin/delivery/shifts/:id`, con `onNow`, `next`, `riders[].employmentType` y `available`.
- `POST` (crear), `PATCH` (zona, días, `isActive`), `PUT …/riders` y `DELETE`.
- `POST …/generate`, sin pedidos y con 1 ruta asignada al repartidor del turno.

**Notificaciones:** «Turno sin repartidores» (Carga · Entregas Sucre) y «Ruta asignada» con link `/delivery/runs/<id>`.

**Repartidor:**
- `GET /delivery/me/shifts`: `onDuty`, `current` y `shifts` (Carlos: 1 turno; Jorge: 3).
- `GET /delivery/runs` con varias rutas `ASSIGNED` (cuando respondió).
- Ubicación en turno.

**Cotización y tienda:**
- El prioritario disponible con turno PRIORITY en curso.
- Mensajes nuevos de `PATCH /orders/:id/ready` (salvo BT3).

**Ciclo del prioritario:** asignación manual (`PATCH /admin/delivery/shipments/:id/assign`), recojo, salida y **entrega con PIN**.

**Pagos:** pago simulado de compra prioritaria (Bs 276) y estándar (Bs 266).

**Endpoints quitados:** el front ya no los llama. No se probaron los 404 directamente.

## 4. Datos que cambió la prueba

- **Compras:** #JST-6DAFF6A0 (prioritaria, Bs 276) quedó **entregada** (envío `#2D5E1646`, Carlos). #JST-D3CC692A (estándar, Bs 266) quedó **lista**, con la ruta de recojo CEN · Centro asignada a Jorge (en cola).
- **Turnos:** se creó, editó, desactivó y eliminó «Prueba QA». En «Recojo Sopocachi» se agregó y se quitó a Carla Áñez (quedó como estaba). «Generar ahora» se usó en «Recojo Sopocachi» (sin pedidos) y en «Recojo La Paz (resto de zonas)» (1 ruta).
