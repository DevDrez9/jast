# Jast: fallos del BACK (prueba con la app)

**Fecha:** 29-10-2026 · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` · **Probado desde:** la app en un Galaxy S10 (build de depuración, logs de Dio en VS Code), con sesión de comprador `70000002`, tienda `70000003`, repartidor `70000006` y admin `70000001` (seed base, `Jota12345!`)

El front está en `FALLOS_FRONT_2026-10-29.md`.

---

## 1. Fallos

| # | Prioridad | Fallo | Endpoint |
|---|---|---|---|
| B1 | **Crítica** | **No se genera ningún QR de pago ni se hacen reembolsos**: checkout, destacados y reembolso de una disputa | `POST /cart/checkout`, `POST /featured/placements`, resolver disputa |
| B2 | **Alta** | Un celular con espacios se rechaza como «Teléfono inválido» | `POST /users/me/addresses` |
| B3 | Media | La notificación «Consulta recibida» llega como `SECURITY`, **sin `link`** y con el UUID completo en el texto | notificaciones de soporte |
| B4 | Media | Disputa automática por entrega fallida: el título lleva el UUID de la orden y dice «Reportado por» el comprador | disputa automática |
| B5 | Media | Seed: productos del seed base **sin fotos** y la marca vieja «JOTA» | `prisma/seed`, `seed-large` |
| B6 | Media | El comprador del seed no tiene órdenes | `prisma/seed` |
| B7 | Media | `GET /admin/delivery/map` tarda: la app no llegó a recibirlo en 35 s | `GET /admin/delivery/map` |
| B8 | Baja | Campos internos expuestos: `deletedAt`, `stockReserved` | `GET /categories`, `GET /products/:id` |
| B9 | Baja | Indicadores del panel que no cuadran con las listas | `GET /admin/…` (dashboard) |
| B10 | Baja | Repartidor «Sin verificar» que igual puede tomar envíos | usuarios / `POST /delivery/shipments/:id/claim` |
| B11 | Baja | Buscar usuarios por celular sin `+591` no encuentra nada | `GET /admin/users?q=` |

### B1 · Generación de QR y reembolsos (Crítica)

| Prueba | Pedido | Respuesta |
|---|---|---|
| Checkout, envío estándar | `POST /cart/checkout {addressId: 7e2545fb-ccbc-42eb-97bc-d98ea5760232}`. Carrito: 2 × «Falda midi rosado artesanal» talla S (Textiles Oriente, El Alto). Cotización correcta: 280 + 12 + 1 = 293 Bs | `400 {"message":"Fallo al generar la orden o el código QR. El stock fue liberado."}` |
| Checkout, envío prioritario | lo mismo, prioritario (20 Bs) | igual, 400 |
| Destacar un producto | `POST /featured/placements {target: PRODUCT, productId: 8f5470d4-…, days: 7}`. Disponibilidad OK: 70 Bs, 9 de 12 cupos | `500` «Error interno del servidor» |
| Reembolso total de una disputa | ticket `53050db9…`, orden `#JST-06B14F02` (245 Bs) | `500` «Error interno del servidor» |

Las tres cosas fallan en la pasarela o en la generación del QR: la configuración de sandbox, credenciales o URL. Mientras siga así no se puede probar **nada** del dinero: pagar, custodia, ventas, entrega con PIN o QR, liberación, reseñas de compras, disputas del comprador, destacados, cambio de plan, reembolsos.

**Pedido:**
1. Revisar el log del servidor a las 17:04–17:06 (checkout) y 18:04 (destacado) del 29-10, y corregir la configuración de la pasarela sandbox.
2. El 400 del checkout esconde la causa. Registrar el error real y devolver un código distinguible (por ejemplo `PAYMENT_PROVIDER_ERROR`, 502 o 503) para que la app diga «el cobro no está disponible, intenta en unos minutos» y no «quita ese producto».
3. Con la pasarela bien, confirmar el webhook `POST /orders/webhook/payment` en sandbox.

### B2 · Celular con espacios (Alta)

`POST /users/me/addresses {label: "Prueba", zoneId: 7eab1c4d-…, lat: -16.5, lng: -68.13, phone: "+591 70000002", isDefault: false}` → `400 {"message":["Teléfono inválido"]}`. El front lo corrige de su lado, pero conviene **normalizar en el back** (quitar espacios y guiones, y agregar `+591` si vienen 8 dígitos) antes de validar, en todos los DTO con celular: direcciones, recojo de la tienda, alta de repartidor, registro.

### B3 · Notificación de soporte (Media)

Al crear un ticket `GENERAL` («Otro»), la notificación llega con categoría «Cuenta» (tipo `SECURITY`), sin `link` y con el cuerpo «Recibimos tu consulta #17e40ca6-7f48-42a7-8e3b-d528349df40d…». La app, sin link, la abre en la verificación de identidad.

**Pedido:** `link: "/support/my-tickets"` (o el ticket), un tipo que no sea `SECURITY` (`SUPPORT`, o `LOGISTICS` si es de un pedido) y el código corto del ticket en el texto. Lo mismo para la respuesta de soporte.

### B4 · Disputa automática por entrega fallida (Media)

Al reportar «No se pudo entregar» (`Nadie atendio`) se crea el ticket «Disputa del pedido 06b14f02-59cb-474d-ab9b-e6a5a123d375: Kettlebell 8kg rojo» con «Reportado por Comprador024». La creó el repartidor o el sistema, no el comprador. Pedido: usar `#JST-06B14F02` en el título e indicar el origen real (repartidor o sistema).

### B5 · Seed (Media)

- **Productos del seed base sin fotos** (`imageUrls: []`, por ejemplo «Jean recto azul» y «Polera oversize negra» de la tienda `70000003`). La app exige al menos una foto para guardar, así que **no se pueden editar**. Agregar una foto a cada producto del seed.
- Siguen las fotos de picsum y la marca vieja: «Tienda Demo JOTA», «Admin JOTA», «Envíos a todo el país con JOTA», «Producto de carga para pruebas». Correr `npm run db:seed:large -- --reset` con el seed actualizado.

### B6 · Órdenes del seed (Media)

El comprador `70000002` no tiene compras: «En curso (0)», «Finalizadas (0)». La tienda `70000003` no tiene ventas. Hasta que B1 se arregle, el seed debería dejar órdenes en distintos estados para este comprador y esta tienda (pagada, lista, en camino, entregada, con disputa) y así probar esas pantallas.

### B7 · Mapa en vivo (Media)

La pantalla del admin se quedó cargando más de 35 s. Una parte es del front (refresca cada 10 s y corta el pedido), pero conviene medir cuánto tarda `GET /admin/delivery/map` por el túnel y, si pasa de 2–3 s, paginarlo o achicar la respuesta.

### B8 · Campos expuestos (Baja)

- `GET /categories`: `createdAt`, `updatedAt` y `deletedAt` en cada categoría y subcategoría.
- `GET /products/:id`: `stockReserved`, `sellerId`, `subcategoryId`, `createdAt`, `updatedAt` y `deletedAt` dentro de `subcategory`.

### B9 · Indicadores del panel (Baja)

- «KYC por revisar: **1**», pero en «Verificación de identidad» hay muchas solicitudes «En revisión». Si son cosas distintas (KYC de la tienda e identidad), mostrar las dos.
- «Entregas fallidas: **0**» justo después de reportar una. Confirmar qué cuenta.

### B10 · Repartidor sin verificar (Baja)

En «Usuarios y sanciones», Carlos Mamani (`70000006`) sale «Sin verificar», pero pudo tomar el envío. La documentación dice que `claim` responde 403 si la cuenta de repartidor no está verificada. Aclarar si «Sin verificar» es la identidad y no `deliveryProfile.isVerified`, o corregir uno de los dos.

### B11 · Búsqueda de usuarios por celular (Baja)

Buscar `70000002` no devuelve nada, y por nombre («Daniela») sí. Buscar por celular también sin `+591`.

---

## 2. Funciona

Login, sesión y perfil (`/users/me`), catálogo y búsqueda con Meili, categorías, detalle con tallas y medidas, tiendas, reseñas, favoritos, carrito y cotización, direcciones (crear sin espacios, editar), chat con filtro anti-contacto y strike, socket con sesión, soporte (crear, listar, responder y cerrar, con notificación), productos de la tienda (pausar, reactivar, `costPrice` y ganancia), ofertas (crear y cancelar), encargados y permisos, plan y renovación automática, cuenta bancaria, ingresos y cobros, perfil de la tienda, disponibilidad de destacados, pool prioritario del repartidor (tomar, recoger, en camino, PIN incorrecto con intentos, entrega fallida), panel admin (indicadores, tickets, identidad, usuarios, reiniciar strikes, categorías, auditoría, reindexar).

## 3. Pendiente de probar (depende de B1 o de otras cuentas)

Pagos y webhook, custodia y liberación, entrega con PIN o QR, ventas de la tienda y etiqueta, reseñas de compras, disputas y reembolsos, destacados y cambio de plan, repartidor estándar con rutas, depósito, encargado, registro, recuperación de contraseña y cambio de contacto por correo, push (FCM).
