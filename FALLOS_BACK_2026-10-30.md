# Jast: fallos del BACK (segunda prueba con la app)

**Fecha:** 30-10-2026 · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` · **Probado desde:** la app en el Galaxy S10 (build de depuración, logs de Dio en VS Code), con comprador `70000002`, tienda `70000003`, repartidor `70000006` y admin `70000001` (seed base)

El front está en `FALLOS_FRONT_2026-10-30.md`.

---

## 0. Fallos del 29-10: cómo quedaron

| # | Fallo del 29-10 | Estado |
|---|---|---|
| B1 | No se genera ningún QR ni se hacen reembolsos | ❌ **Sigue.** Mejoró el error: ahora es `502 PAYMENT_PROVIDER_ERROR` con mensaje claro |
| B2 | Celular con espacios | ✅ La dirección con `+59170000002` se guarda (el front ya quita los espacios). Los formatos quedan mezclados (BN7) |
| B3 | Notificación de soporte | 🟡 Ya trae `link` y el código corto (`#40CBC9D6`). Sigue llegando con tipo `SYSTEM`, que la app muestra como «Cuenta» |
| B4 | Disputa automática | 🟡 El título ya usa `#JST-…`. Sigue diciendo «Reportado por Comprador209» |
| B5 | Seed sin fotos y con la marca JOTA | ❌ Sigue: «Jean recto azul» y «Polera oversize negra» sin fotos, «Tienda Demo JOTA», «Admin JOTA», correos `@jota.test` |
| B6 | Comprador y tienda del seed sin órdenes | ❌ Sigue: «Mis compras» y «Mis ventas» vacías |
| B7 | `GET /admin/delivery/map` lento | 🟡 Ahora llega, pero tarda entre 15 y 30 s |
| B8 | Campos internos expuestos | ⚪ No revisado esta vez |
| B9 | Indicadores del panel | 🟡 «Entregas fallidas» ya marca 1. «KYC por revisar: 1» con muchas identidades «En revisión» |
| B10 | Repartidor «Sin verificar» que toma envíos | ❌ Sigue: Carlos Mamani «Sin verificar» y tomó `#8149F57D` |
| B11 | Buscar usuario por celular | ✅ Arreglado |

---

## 1. Fallos

| # | Prioridad | Fallo | Endpoint |
|---|---|---|---|
| B1 | **Crítica** | La pasarela no genera QR ni devuelve dinero | `POST /orders`, `POST /cart/checkout`, `POST /featured/placements`, resolver disputa |
| BN1 | **Alta** | Una tienda que superó su límite de ventas sigue en el catálogo y en «Destacados», con stock y «Comprar ahora»; recién falla en el checkout | `GET /products`, portada, `GET /products/:id` |
| BN2 | Media | `GET /featured/credits` devuelve `benefitActive: false` para una tienda con plan **Tienda oficial** | `GET /featured/credits` |
| BN3 | Media | El recojo prioritario es por orden: con 2 órdenes de la misma tienda hacen falta 2 llamadas; pedir un recojo por tienda | `POST /delivery/orders/:orderId/pickup` |
| BN4 | Media | 48 disputas automáticas abiertas de golpe sobre órdenes del seed de hace 6 días, todas «Reportado por» el comprador | job de auto-disputa, seed |
| BN5 | Baja | Auditoría: los logins salen como `CREATE · Sistema · AUTH` y se registran acciones que fallaron (destacado con 502, recojo con 400) | auditoría |
| BN6 | Baja | `GET /maps/config` sin `mapboxPublicToken`: la app usa los tiles públicos de OpenStreetMap | `GET /maps/config` |
| BN7 | Baja | Celulares guardados en formatos distintos: `70000002` y `+59170000002` en la misma cuenta | direcciones, usuarios |
| BN8 | Media (infra) | En el log de la app hay respuestas `406` que redirigen a `github.com/login` (túnel privado) | devtunnel |

### B1 · Pasarela de pagos (Crítica)

| Prueba | Pedido | Respuesta |
|---|---|---|
| «Comprar ahora» | `POST /orders {productId: 8f5470d4-dfde-4c97-94d1-2877fabe0c86, quantity: 1, addressId: 7e2545fb-ccbc-42eb-97bc-d98ea5760232, size: "30"}` (Jean recto azul, 250 + 15 + 1 = 266 Bs), 30-10 12:55 | `502 {"code":"PAYMENT_PROVIDER_ERROR","operation":"QR","message":"El cobro no está disponible en este momento. Intenta de nuevo en unos minutos."}` |
| Destacar producto | Polera oversize negra, 7 días, 70 Bs (9 de 12 cupos), 13:08 | mismo error |
| Reembolso total | disputa `#5FDF176F`, orden `#JST-F74167F6` (259,90 Bs), 13:21 | «La pasarela de pagos no pudo procesar la devolución…»; el ticket sigue abierto |

El manejo del error ya es correcto (no se crea la orden, el stock se libera, el código se distingue). Lo que falla es la conexión con la pasarela. **Pedido:**

1. Revisar el log del servidor a las 12:55, 13:08 y 13:21 del 30-10: credenciales, URL de sandbox, certificado o IP permitida.
2. Si la pasarela sandbox no va a estar disponible pronto, agregar un **modo simulado** solo para desarrollo (`PAYMENT_PROVIDER=fake`): genera un QR de prueba y un `POST /dev/payments/:id/confirm` que dispara el mismo flujo del webhook. Sin eso no se puede probar nada del dinero ni de la entrega.
3. Con la pasarela bien, confirmar el webhook `POST /orders/webhook/payment`.

### BN1 · Tienda con el límite de ventas lleno (Alta)

«Protector solar FPS 50 gris» (Bijou Plus) sale en «Destacados y más vistos», con «Stock disponible: 44» y «Comprar ahora». Al pasar al checkout: «La tienda Bijou Plus superó su límite de ventas para este periodo», y no se puede pagar. **Pedido:** no listar (o marcar) los productos de una tienda que llegó al límite de su plan: un campo `purchasable: false` con `unavailableReason` en el listado y el detalle, y no mostrarla en destacados mientras dure el bloqueo.

### BN2 · Premios de destacado con plan oficial (Media)

Marco Quispe (`70000003`) tiene «Plan actual: Tienda oficial · comisión 3 %», pero `GET /featured/credits` responde con `benefitActive: false` y sin créditos, así que la app le ofrece cambiar de plan. Revisar si el plan OFICIAL tiene configurado el premio («1 destacado cada N ventas») y si el cálculo mira el plan vigente.

### BN3 · Recojo por tienda (Media)

`POST /delivery/orders/:orderId/pickup` marca una orden, y el envío pasa a `PICKED_UP` recién cuando están todas. En la tienda, el repartidor recoge todo junto. **Pedido:** agregar `POST /delivery/shipments/:id/pickup {sellerId}` que marque todas las órdenes de esa tienda en ese envío y devuelva el envío actualizado con `shipmentPickedUp`. El front corrige su parte (front N1).

El envío `#8149F57D` quedó con una orden recogida y la otra no, en `ASSIGNED`.

### BN4 · Disputas automáticas (Media)

En «Tickets de soporte» hay 48 abiertas, creadas hace unas horas: «Disputa del pedido #JST-F74167F6: Perfume floral 100ml gris · Auto-disputa: orden pagada sin entrega dentro del plazo esperado · Reportado por Comprador209». Son órdenes del seed de carga de hace 6 días.

- Que el «reportado por» de una auto-disputa sea **Sistema**, no el comprador.
- Que el seed cree las órdenes con fechas recientes, o que el job ignore las órdenes del seed, para que el panel no se llene cada vez que se reinicia el seed.

### BN5 · Auditoría (Baja)

- Los inicios de sesión salen como acción `CREATE`, usuario «Sistema», entidad `AUTH`. Usar `LOGIN` y el usuario que entró.
- El destacado que falló con 502 (13:08, Marco Quispe, `FEATURED`) y el recojo rechazado con 400 (13:14, Carlos Mamani, `DELIVERY #1B156CA1`) aparecen como `CREATE`, igual que una acción exitosa. Registrar solo lo que se completó o guardar el resultado.
- Todas las filas dicen `CREATE`. Usar el nombre de la acción (`CLAIM`, `PICKUP`, `REFUND`, `RESOLVE_TICKET`…).

### BN6 · Tiles del mapa (Baja, antes de la beta)

La app usa Mapbox solo si `GET /maps/config` trae `mapboxPublicToken`; hoy cae a `tile.openstreetmap.org` y `flutter_map` avisa en el log que esos servidores no son para apps. Cargar el token público de Mapbox (o un proveedor de tiles) en la configuración.

### BN7 · Formato del celular (Baja)

Guardar siempre el mismo formato (`+591XXXXXXXX`) en todos los DTO con celular, y migrar los que hay. En «Mis direcciones» del comprador conviven «70000002» y «+59170000002».

### BN8 · Túnel privado (Media para la beta)

En la consola de la app hay respuestas `406` a `GET /products?...` que redirigen a `https://github.com/login?...redirect_uri=...global.rel.tunnels.api.visualstudio.com/auth/github/signin`. Fue antes de esta prueba: durante la prueba el túnel respondió bien. Pasa cuando el devtunnel queda con acceso privado (por ejemplo, al reiniciarlo). Para los testers, usar un dominio estable o dejar el túnel con acceso anónimo fijo.

### B3, B4, B9 y B10 (pendientes del 29-10)

- **B3:** usar un tipo `SUPPORT` (o `LOGISTICS` si es de un pedido) para «Consulta recibida» y «Ticket de soporte resuelto».
- **B4:** ver BN4.
- **B9:** aclarar qué cuenta «KYC por revisar» frente a «Verificación de identidad» y, si son cosas distintas, mostrar las dos.
- **B10:** Carlos Mamani tiene que salir «Verificado» si `deliveryProfile.isVerified` es true, o `claim` tiene que responder 403.

---

### Agregado después de arreglar el front (30-10, tarde)

- **B7 empeora el uso:** `GET /admin/delivery/map` pasó los 15 s del `receiveTimeout` de la app y el mapa mostró «Algo salió mal» (al reintentar cargó). Hay que bajar ese tiempo.
- **Notificación «Nueva consulta de soporte» (admin):** el texto trae el valor crudo del enum: «Consulta #40CBC9D6 **(OTHER)**: prueba QA…». Usar «Otro» o quitarlo.
- **Zonas:** el front ahora centra el mapa con una tabla propia de zonas conocidas. Conviene que `GET /delivery-zones` mande el centro (`lat`, `lng`) y, si se puede, el radio o el polígono de cada zona.
- **Envío `#8149F57D`:** quedó **Recogido** (`PICKED_UP`) después de probar el arreglo del front, ya no está trabado.

## 2. Funciona

Login, sesión, catálogo, detalle con tallas, cotización, `PAYMENT_PROVIDER_ERROR` claro y sin crear la orden, direcciones (crear y borrar), chat con mensaje oculto, soporte (crear, notificación con `link` y código corto, responder y cerrar, notificación de respuesta), ofertas (crear y cancelar), disponibilidad de destacados, pool prioritario, tomar envío (devuelve la dirección del comprador), recojo por orden, búsqueda de usuarios por celular, indicador de entregas fallidas, error claro del reembolso.

## 3. Pendiente de probar (depende de B1)

Pagos y webhook, custodia y liberación, salir a entregar y entrega con PIN o QR, ventas de la tienda y etiqueta, reseñas de compras, disputas del comprador, reembolsos, destacados y cambio de plan, repartidor estándar con rutas, depósito, encargado, registro, recuperación de contraseña, push (FCM).

## 4. Datos que cambió la prueba

- Ticket `#40CBC9D6` del comprador, respondido y cerrado.
- Oferta del 10 % en «Polera oversize negra», creada y cancelada.
- Envío `#8149F57D` tomado por Carlos Mamani: quedó **Recogido** (`PICKED_UP`) después de la prueba del arreglo. Falta salir a entregar y entregar.
- Disputa `#5FDF176F`: intento de reembolso fallido, sigue abierta.
