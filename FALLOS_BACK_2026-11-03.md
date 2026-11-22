# Jast: fallos del BACK (tercera prueba con la app)

**Fecha:** 03-11-2026, 22:02–22:35 · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` · **Probado desde:** la app en el Galaxy S10 (build de depuración, scrcpy), sesión de **Marco Quispe** (`70000003`, tienda «Tienda Demo Jast», en modo tienda y comprador)

Solo se probó con la cuenta que ya estaba abierta en el celular: no inicié sesión con otras cuentas. Repartidor, admin y comprador del seed quedan para la siguiente ronda.

---

## 0. Fallos del 30-10: cómo quedaron

| # | Fallo | Estado |
|---|---|---|
| B1 | La pasarela no genera QR | ✅ **Arreglado.** «Comprar ahora» y «Destacar» generan QR. El QR trae `JAST-PAGO-SIMULADO\|<intentId>\|<monto>` (modo simulado). **No pude confirmar un pago** (desde mi lado no llego al servidor); el webhook queda sin probar |
| B5 | Seed con la marca JOTA y sin fotos | 🟡 La etiqueta y el destacado ya dicen «Tienda Demo Jast». «Jean recto azul» y «Polera oversize negra» tienen 3 fotos cada uno pero **no cargan** (se ve el ícono de imagen en Editar producto, Mis ventas y Mi tienda) |
| B6 | Tienda del seed sin ventas | ✅ «Mis ventas» trae 2 ventas pagadas y prioritarias de Daniela Rojas (`#JST-806797D0`, `#JST-58158E99`) |
| BN1 | Tienda con el límite lleno sigue en el catálogo | ⚪ No se pudo comprobar: Bijou Plus ya no está bloqueada (la cotización de «Protector solar» pasó: 75 + 15 + 1 = 91) |
| BN2 | Premios de destacado con plan oficial | ❌ Sigue: «Mi plan» → Tienda oficial, «Beneficios: Tu plan no incluye beneficios extra» |
| B10, BN3–BN8, B3, B4, B7, B9 | — | ⚪ No revisados (hace falta el repartidor o el admin) |

---

## 1. Fallos nuevos

| # | Prioridad | Fallo | Endpoint |
|---|---|---|---|
| BB1 | **Alta** | El plan de la tienda no coincide entre endpoints | `GET /users/me`, `GET /subscriptions/me`, órdenes del seed |
| BB2 | Media | No hay forma de anular el QR de un destacado (o de un plan) | falta endpoint |
| BB3 | Baja | Las ventas del seed no tienen chat | seed |
| BB4 | Baja | El resumen del QR en `my-purchases` no trae `serviceFeeAmount` | `GET /orders/my-purchases` |

### BB1 · Plan de la tienda (Alta)

Marco Quispe (`70000003`):

| Dónde | Qué dice |
|---|---|
| `GET /subscriptions/me` («Mi plan») | **Tienda oficial**, activa, anual, 29/10/2026 → 29/10/2027, comisión 3 %, productos ilimitados, nota «Seed de staging» |
| `GET /users/me` (`sellerProfile.plan`) | **Particular**, 20 productos activos («2 de 20 activos permitidos · Plan Particular»), pero comisión **3 %** (Particular es 5 % en «Comparar planes») |
| Venta `#JST-806797D0` | «Comisión del plan (**2 %**) −Bs 2,40» (ningún plan muestra 2 %) |

**Pedido:** que el plan de `/users/me` salga de la suscripción vigente (Tienda oficial, sin límite de productos) y revisar con qué comisión crea el seed sus órdenes.

### BB2 · Anular el QR de un destacado (Media)

En «Pagar destacado» (QR `9bc4ca4c-ca36-455f-a9fa-30c6138efa39`, Bs 70, Jean recto azul, 7 días) la única forma de cancelar del front es `POST /orders/:id/cancel`, y un destacado no tiene órdenes. **Pedido:** `POST /payment-intents/:id/cancel` para el dueño del QR (compra, destacado o plan) mientras esté en `AWAITING_PAYMENT`, que libere el cupo del destacado. Mientras tanto el front quitó el botón en destacados y planes. El destacado quedó «Esperando pago» hasta que venza.

### BB3 · Ventas del seed sin chat (Baja)

La tienda tiene 2 ventas pagadas, pero «Mensajes» está vacío en «Nuevos», «En negociación» y «Concretadas». Que el seed cree la conversación de cada compra, como en una compra real.

### BB4 · Tarifa de servicio en `my-purchases` (Baja)

El resumen del QR de cada compra trae `itemsAmount`, `deliveryAmount` y `totalAmount`, pero no `serviceFeeAmount`. El front la calcula como `total − productos − envío`. Conviene mandarla explícita.

---

## 2. Funciona

QR simulado de compra y de destacado, cotización con tarifa de servicio, «Mis ventas» con datos, marcar como listo (`PATCH /orders/:id/ready`, «Listo desde 3 nov, 22:06 · Marco Quispe»), etiqueta del paquete (`SOP · SOPOCACHI`, prioritario, QR), notificación «Orden creada» con «Ver pedido», dirección nueva con zona y celular, chat nuevo con la tienda, ofertas canceladas, «Comparar planes».

## 3. Pendiente de probar

- **Confirmar un pago simulado** (y el webhook): el QR `cd8cd365-4560-4c14-a362-524efe5f557e` (Bs 91) quedó esperando pago y vencía a las 22:34.
- Repartidor: tomar `#JST-806797D0` (lista, prioritaria, Sopocachi), recoger, entregar con PIN o QR. B10 y BN3.
- Admin: BN4, BN5, B7, B9; reembolsos.
- Comprador Daniela Rojas: Mis compras con las 2 compras pagadas, PIN de entrega, reseñas.

## 4. Datos que cambió la prueba

- Venta `#JST-806797D0` marcada como **lista para recoger** (22:06).
- Destacado de «Jean recto azul» (7 días, Bs 70): QR `9bc4ca4c…`, sin pagar.
- Compra `#JST-DC38CC20` de Marco Quispe a Bijou Plus (Protector solar, Bs 91): QR `cd8cd365…`, sin pagar.
- Dirección «Sopocachi» (+591 7000 0003) en la cuenta de Marco Quispe.
- Mensaje «Hola qa» en el chat de Marco Quispe con Bijou Plus.
