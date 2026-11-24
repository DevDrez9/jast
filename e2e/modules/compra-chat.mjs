import { randomUUID } from 'node:crypto';
import { tok, ctx, config, http, call, rec, arr, apiOk, skip, sleep, seedProducts, errorIs } from './core.mjs';

export const chatOnly = (r) => r.status === 400
  && (r.data?.code === 'MARKETPLACE_CHAT_ONLY' || r.data?.message?.code === 'MARKETPLACE_CHAT_ONLY');

export async function productWithStock(preferSized = false) {
  const products = (await seedProducts()).filter((p) =>
    p.id && Number(p.stockAvailable ?? p.stock) > 0 && !p.variants?.length);
  const product = (preferSized && products.find((p) => p.sizes?.length)) || products[0];
  rec('producto seed activo con stock', 'GET /products/mine', Boolean(product), null, product?.id);
  if (!product) return;
  const detail = await call('detalle del producto seed', 'GET', '/products/' + product.id, { token: tok.store },
    (r) => r.status === 200 && r.data?.id === product.id);
  if (apiOk(detail)) return { ...product, ...detail.data };
}

export async function openChat(product) {
  const id = (r) => r.data?.id ?? r.data?.session?.id;
  const chat = await call('comprador abre el chat del producto', 'POST', '/chat/sessions',
    { token: tok.buyer, body: { productId: product.id } }, (r) => apiOk(r) && !!id(r));
  if (apiOk(chat) && id(chat)) return { id: id(chat), isNew: chat.data.isNew };
}

async function paidOffer(chat, product, verifyCard = false) {
  const path = '/chat/sessions/' + chat.id;
  const seller = { token: tok.store };
  const buyer = { token: tok.buyer };
  const size = product.sizes?.[0];
  let usedSize;
  let offer = await http('POST', path + '/offers', { ...seller, body: { quantity: 1 } });
  if (size && [400, 422].includes(offer.status) && /size|talla/i.test(JSON.stringify(offer.data))) {
    rec('tarjeta sin talla rechazada cuando la exige el back', 'POST ' + path + '/offers', true, offer.ms, '', offer.status);
    usedSize = size;
    offer = await http('POST', path + '/offers', { ...seller, body: { quantity: 1, size } });
  }
  const offerId = offer.data?.id;
  rec('tienda crea tarjeta de venta', 'POST ' + path + '/offers', apiOk(offer) && !!offerId,
    offer.ms, offer.data?.message ?? '', offer.status);
  if (!apiOk(offer) || !offerId) return;

  if (verifyCard) {
    await call('comprador no puede crear tarjetas', 'POST', path + '/offers',
      { ...buyer, body: { quantity: 1, ...(usedSize ? { size: usedSize } : {}) } },
      (r) => [400, 403].includes(r.status));
  }
  const pay = await call('pagar la tarjeta crea orden y QR de unos 5 minutos', 'POST', '/chat/offers/' + offerId + '/pay',
    buyer, (r) => {
      const ttl = (Date.parse(r.data?.paymentIntent?.qrExpiresAt) - Date.now()) / 60000;
      return apiOk(r) && !!r.data?.order?.id && !!r.data?.paymentIntent?.id && ttl > 3 && ttl <= 5.5;
    });
  const id = pay.data?.order?.id;
  const intent = pay.data?.paymentIntent?.id;
  if (!apiOk(pay) || !intent || !id) return;
  const orderPath = '/orders/' + id;
  const confirmed = await call('pago simulado', 'POST', '/dev/payments/' + intent + '/confirm', buyer);
  if (!apiOk(confirmed)) {
    await call('limpieza del QR impago', 'POST', orderPath + '/cancel', buyer);
    return;
  }
  const held = (r) => r.status === 200 && r.data?.paymentStatus === 'HELD_IN_ESCROW'
    && r.data?.deliveryStatus === 'AWAITING_HANDOFF';
  const order = await call('orden coordinada retenida y pendiente de entrega', 'GET', orderPath, buyer, held);
  if (usedSize) rec('la orden guarda la talla elegida', 'GET ' + orderPath,
    order.status === 200 && order.data?.size === usedSize, order.ms, order.data?.size ?? '', order.status);
  if (!held(order)) return;
  if (verifyCard) {
    await call('tarjeta queda PAID', 'GET', path + '/offers', buyer,
      (r) => r.status === 200 && arr(r.data).some((item) => item.id === offerId && item.status === 'PAID'));
    await call('chat pasa a VENTA_CONCLUIDA', 'GET', path, buyer,
      (r) => r.status === 200 && r.data?.stage === 'VENTA_CONCLUIDA');
    await call('un solo mensaje de pago recibido', 'GET', path + '/messages', buyer,
      (r) => r.status === 200 && arr(r.data).filter((m) => m.kind === 'SYSTEM' && /Pago recibido/i.test(m.content)).length === 1);
  }
  return { id, path: orderPath };
}

async function pending(order, role, missing) {
  const token = role === 'buyer' ? tok.buyer : tok.store;
  let page = 1;
  let response;
  let row;
  do {
    response = await http('GET', '/orders/pending-handoff?role=' + role + '&limit=20&page=' + page, { token });
    row = arr(response.data).find((item) => item.id === order.id);
  } while (!row && response.status === 200 && page++ * 20 < Number(response.data?.total ?? response.data?.meta?.total));
  rec('entrega pendiente de ' + role + ' con missing=' + missing, 'GET /orders/pending-handoff',
    response.status === 200 && row?.missing === missing && !!row.chatId, response.ms, row?.missing ?? '', response.status);
}

async function deliveryNotice(order, since, previousIds) {
  const path = '/notifications/history?limit=50';
  const started = performance.now();
  let response;
  let found;
  do {
    response = await http('GET', path, { token: tok.buyer });
    found = arr(response.data).find((item) => {
      if (item.title !== 'Pedido marcado como entregado') return false;
      if (item.link) return item.link === order.path;
      const reference = item.orderId ?? item.data?.orderId ?? item.meta?.orderId;
      return reference ? reference === order.id
        : !!item.id && !previousIds.has(item.id) && Date.parse(item.createdAt) >= since;
    });
    if (found || response.status !== 200) break;
    await sleep(300);
  } while (performance.now() - started < 5000);
  rec('comprador recibe Pedido marcado como entregado', 'GET ' + path,
    response.status === 200 && !!found, Math.round(performance.now() - started), '', response.status);
}

export async function compraChat() {
  const product = await productWithStock(true);
  if (!product) return;
  if (!config.marketplaceDirectBuy) {
    const size = product.sizes?.[0];
    await call('cotización directa devuelve 400 MARKETPLACE_CHAT_ONLY', 'POST', '/orders/quote',
      { token: tok.buyer, body: { productId: product.id, quantity: 1, ...(size ? { size } : {}) } }, chatOnly);
  }
  const greeting = 'Hola, coordinemos la entrega por aquí. E2E ' +
    randomUUID().replaceAll('-', '').replace(/\d/g, (digit) => 'ghijklmnop'[Number(digit)]);
  const productPath = '/products/' + product.id;
  const updated = await call('guardar saludo automático', 'PATCH', productPath,
    { token: tok.store, body: { chatGreeting: greeting } });
  if (!apiOk(updated)) return;
  try {
    const chat = await openChat(product);
    if (!chat) return;
    if (chat.isNew) {
      await call('chat nuevo contiene saludo automático', 'GET', '/chat/sessions/' + chat.id + '/messages',
        { token: tok.buyer }, (r) => r.status === 200 && arr(r.data).some((m) =>
          m.kind === 'AUTO_REPLY' && String(m.content).includes(greeting)));
    } else skip('saludo automático al abrir chat nuevo', 'GET /chat/sessions/:id/messages', 'se reutilizó un chat abierto');
    const order = await paidOffer(chat, product, true);
    if (!order) return;
    ctx.orderId = order.id;
    await pending(order, 'buyer', 'BOTH');
    await pending(order, 'seller', 'BOTH');
    await call('rechazo de recepción con motivo demasiado corto', 'POST', order.path + '/reject-receipt',
      { token: tok.buyer, body: { reason: 'Nada' } }, errorIs(400, /reason|motivo/i));
    const history = await call('historial de notificaciones previo a la entrega', 'GET', '/notifications/history?limit=50',
      { token: tok.buyer }, (r) => r.status === 200);
    const previousIds = new Set(arr(history.data).map((item) => item.id));
    const since = Date.now() - 2000;
    const delivered = await call('tienda marca entregado y mantiene el escrow', 'POST', order.path + '/mark-delivered',
      { token: tok.store }, (r) => apiOk(r) && !!r.data?.sellerDeliveredAt && !r.data.buyerConfirmedAt
        && r.data.deliveryStatus === 'AWAITING_HANDOFF' && r.data.paymentStatus === 'HELD_IN_ESCROW');
    if (!apiOk(delivered)) return;
    await deliveryNotice(order, since, previousIds);
    await pending(order, 'buyer', 'BUYER');
    await call('revisión temprana devuelve plazo', 'POST', order.path + '/request-review', { token: tok.store },
      (r) => r.status === 400 && !!r.data?.availableAt
        && Date.parse(r.data.availableAt) === Date.parse(delivered.data.sellerDeliveredAt) + 7 * 86400000);
    const released = (r) => apiOk(r) && r.data?.deliveryStatus === 'DELIVERED' && !!r.data.buyerConfirmedAt
      && ['PROCESSING_PAYOUT', 'RELEASED_TO_SELLER'].includes(r.data.paymentStatus);
    await call('comprador confirma y se libera el pago', 'POST', order.path + '/confirm-receipt', { token: tok.buyer }, released);
    const completed = await call('orden persistida como entregada con liberación de pago', 'GET', order.path, { token: tok.buyer }, released);
    if (released(completed)) ctx.compraChatDeliveredOrder = order.id;
    const next = await openChat(product);
    rec('volver a comprar abre un chat diferente', 'POST /chat/sessions', !!next && next.id !== chat.id);
  } finally {
    await call('restaurar saludo del producto', 'PATCH', productPath,
      { token: tok.store, body: { chatGreeting: product.chatGreeting ?? null } });
  }
}
