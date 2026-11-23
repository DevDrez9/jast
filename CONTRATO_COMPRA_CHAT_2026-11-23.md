# Contrato: compra por chat en el marketplace (2026-11-23)

Decisiones del usuario:
- **Lives:** la compra sigue directa al pago (como hoy: «Comprar» → QR de 5 min).
- **Marketplace:** «Comprar» ya NO va al checkout. Abre el chat del producto con el vendedor. Coordinan la entrega y el vendedor envía una **tarjeta de venta**; el comprador la abre y paga.
- **Carrito:** se elimina del marketplace (sin «Agregar al carrito» ni checkout de carrito).
- **Tarjeta de venta:** el vendedor elige solo **cantidad y variante**. El precio es el precio publicado del producto (se congela al crear la tarjeta). La tarifa por uso de la app se suma igual que hoy, por tramo.
- **Stock:** la tarjeta NO reserva. Al pagar, el QR de 5 min reserva como hoy. La tarjeta vence a las **24 h** y el vendedor puede mandar otra.
- **Un chat por comprador + vendedor + producto.** Si ya hay uno activo para ese trío, se reutiliza. Si el anterior quedó concluido (`VENTA_CONCLUIDA`) o en disputa (`CERRADO_DISPUTA`), se crea uno nuevo.
- **Mensaje predeterminado por producto:** el vendedor lo escribe en el producto. Se manda al comprador automáticamente al iniciarse el chat. Si el producto no tiene, se usa la respuesta automática actual de la tienda.
- **Pestañas Nuevo / Negociando / Concretado** por avance: `CONSULTA_NUEVA` (la tienda aún no respondió) → `POR_CONCRETAR` (hay conversación o tarjeta sin pagar) → `VENTA_CONCLUIDA` (tarjeta pagada).

## Back (BackJast)

### Schema (SQL idempotente en `prisma/sql/2026-11-23-compra-por-chat.sql`)
- `Product.chatGreeting String?` (máx. 500 caracteres).
- `MessageKind` + `SALE_OFFER`.
- `enum SaleOfferStatus { PENDING, PAYING, PAID, CANCELLED, EXPIRED }`
- `model SaleOffer`: `id`, `chatSessionId`, `productId`, `variantId?`, `sellerId`, `buyerId`, `quantity Int`, `unitPrice Decimal(10,2)` (snapshot), `serviceFeeAmount Decimal(10,2)`, `totalAmount Decimal(10,2)` (productos + tarifa), `status`, `expiresAt`, `orderId? @unique`, `createdAt`, `updatedAt`. Índices por `chatSessionId` y `status, expiresAt`.
- `ChatSession`: se quita `@@unique([buyerId, sellerId, productId])`. En su lugar va un índice único parcial en SQL sobre `(buyerId, sellerId, productId) WHERE stage IN ('CONSULTA_NUEVA','POR_CONCRETAR')` (solo uno activo por trío) y un `@@index([buyerId, sellerId, productId])` en Prisma.

### Endpoints
- `POST /chat/sessions` (ya existe; crear/obtener chat por producto). Con `{ productId }` devuelve el chat activo del trío o crea uno nuevo. Al crearlo inserta el mensaje predeterminado (`kind AUTO_REPLY`, `senderId null`) con `product.chatGreeting`, o si no hay, la respuesta automática actual. Respuesta igual que hoy más `isNew: boolean`.
- `PATCH /products/:id` y `POST /products` aceptan `chatGreeting` (≤ 500, opcional, `null` lo borra). Se devuelve en la ficha del dueño (`/products/mine`, detalle) y en la ficha pública.
- `POST /chat/sessions/:sessionId/offers` (vendedor dueño o encargado). Body `{ quantity: int ≥ 1, variantId?: string }`.
  - Valida: producto activo, variante del producto, stock disponible ≥ cantidad, precio ≤ 30.000.
  - Si había una tarjeta PENDING en ese chat, la cancela.
  - Crea la tarjeta con `expiresAt = now + 24 h` (AppSetting `chat.saleOfferTtlHours`, por defecto 24) e inserta un mensaje `kind SALE_OFFER`, `meta: { offerId }`, emitido por socket. Si el chat estaba en `CONSULTA_NUEVA`, pasa a `POR_CONCRETAR`.
  - Respuesta: `SaleOfferDto`.
- `GET /chat/sessions/:sessionId/offers` (participantes) → `SaleOfferDto[]` (la más reciente primero).
- `POST /chat/offers/:offerId/cancel` (vendedor) → `SaleOfferDto` CANCELLED + mensaje SYSTEM «La tienda canceló la tarjeta de venta».
- `POST /chat/offers/:offerId/pay` (comprador del chat). Solo PENDING y no vencida.
  - Crea la orden COORDINATED por el camino actual (tarifa por tienda, comisión 0, QR de 5 min con reserva de stock) usando `unitPrice` congelado, vinculada a ESTE chat (`ChatSession.orderId`), y pasa la tarjeta a `PAYING`.
  - Respuesta igual que `POST /orders`: `{ order, paymentIntent }` con `qrExpiresAt`.
  - Si ya está `PAYING` con un QR vigente, devuelve el mismo intento.
- Al confirmarse el pago (webhook/settlement actual) la tarjeta pasa a `PAID`. La orden queda `HELD_IN_ESCROW` + `AWAITING_HANDOFF` como hoy, y el chat a `VENTA_CONCLUIDA`. El flujo de «Entregado» / «Recibí» sigue igual dentro de ese chat. No se crea otro chat ni otro mensaje de «Pago recibido» duplicado.
- Si el QR vence sin pagar (`releaseUnpaid`): la tarjeta vuelve a `PENDING` si no venció, o pasa a `EXPIRED`, y se desvincula la orden cancelada.
- Cron horario: PENDING con `expiresAt` pasado → EXPIRED + mensaje SYSTEM «La tarjeta de venta venció».
- **Compra directa del marketplace apagada:** `POST /orders` (comprar ahora), `POST /cart/checkout`, `POST /orders/quote` y `POST /cart/quote` con ítems **sin `liveId`** → 400 `{ message: 'Las compras del marketplace se coordinan por chat con la tienda', code: 'MARKETPLACE_CHAT_ONLY' }`. Se controla con el AppSetting `orders.marketplaceDirectBuy` (por defecto `false`). Las compras con `liveId` siguen igual.
- `GET /config` agrega `marketplaceDirectBuy: false`.
- `GET /chat/sessions` y el detalle agregan `activeOffer?: SaleOfferDto` (la PENDING/PAYING vigente). Los filtros por etapa siguen como hoy.

### SaleOfferDto
```json
{
  "id": "uuid", "chatSessionId": "uuid", "productId": "uuid",
  "product": { "id": "uuid", "title": "Zapatillas", "imageUrl": "https://..." },
  "variantId": "uuid", "variant": { "id": "uuid", "label": "Talla 42 · Negro" },
  "quantity": 1, "unitPrice": "250.00", "subtotal": "250.00",
  "serviceFeeAmount": "2.00", "totalAmount": "252.00",
  "status": "PENDING", "expiresAt": "2026-11-24T15:00:00.000Z",
  "orderId": null, "createdAt": "2026-11-23T15:00:00.000Z"
}
```
Mensaje de socket/REST para la tarjeta: `{ ...Message, kind: 'SALE_OFFER', meta: { offerId }, offer: SaleOfferDto }`. El back adjunta `offer` al listar mensajes y al emitir.

## Front (jota_store)
- Ficha de producto: «Comprar» y «Consultar» se unifican en **«Comprar por chat»**, que hace `POST /chat/sessions { productId }` y abre la conversación. En la ficha y en el chat se explica en una línea: «Coordina la entrega con la tienda; cuando esté lista te enviará la tarjeta para pagar».
- Se quita el carrito del marketplace: icono, pantalla, «Agregar al carrito», badge y rutas `/cart` y checkout de carrito (la ruta redirige a home). El checkout queda solo para compras desde el live.
- Chat (vendedor/encargado): botón «Crear tarjeta de venta» (sheet con cantidad y variante, precio publicado, tarifa por tramo y total; respeta el stock). Una sola tarjeta activa; «Cancelar tarjeta».
- Chat (comprador): burbuja de tarjeta con producto, variante, cantidad, subtotal, «Tarifa por uso de la app», total, vencimiento y botón **«Pagar»**. Abre la pantalla de pago actual (QR con cuenta regresiva). Estados PAYING/PAID/CANCELLED/EXPIRED con su texto. Al pagar, el banner de entrega coordinada del chat sigue como hoy.
- Formulario de producto: campo «Mensaje automático para el comprador» (opcional, ≤ 500, con ayuda y vista previa).
- Lista de chats: pestañas Nuevo / Negociando / Concretado (ya existen). Cada chat es por producto; si el comprador vuelve a comprar el mismo producto tras una venta concluida, aparece como chat nuevo.
- Mock: fixtures para todo lo anterior.
