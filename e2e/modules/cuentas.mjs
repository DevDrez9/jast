import { randomUUID } from 'node:crypto';
import { tok, ctx, config, call, rec, arr, apiOk, skip } from './core.mjs';
import { productWithStock, openChat } from './compra-chat.mjs';

export async function negativosAuth() {
  for (const [label, options] of [['sin token', {}], ['token inválido', { token: 'abc.def.ghi' }]]) {
    await call('perfil ' + label + ' devuelve 401', 'GET', '/users/me', options, (r) => r.status === 401);
  }
}

export async function ventas() {
  const seller = { token: tok.store };
  const list = await call('ventas de la tienda', 'GET', '/orders/my-sales', seller);
  await call('resumen de ventas', 'GET', '/orders/my-sales/summary', seller);
  await call('pagos a la tienda', 'GET', '/payments/my-payouts', seller);
  const id = ctx.orderId ?? arr(list.data)[0]?.id;
  if (id) {
    await call('detalle de una venta', 'GET', '/orders/' + id, seller,
      (r) => r.status === 200 && r.data?.id === id);
  } else if (apiOk(list)) skip('detalle de una venta', 'GET /orders/:id', 'la tienda seed no tiene ventas');
  if (tok.buyer) {
    await call('compras del comprador', 'GET', '/orders/my-purchases', { token: tok.buyer },
      (r) => r.status === 200 && (!ctx.orderId || arr(r.data).some((item) => item.id === ctx.orderId)));
  }
}

export async function chat() {
  const product = await productWithStock();
  if (!product) return;
  const session = await openChat(product);
  if (!session) return;
  const buyer = { token: tok.buyer };
  const text = 'Hola, prueba E2E ' + randomUUID().replaceAll('-', '').replace(/\d/g, (digit) => 'ghijklmnop'[Number(digit)]);
  const path = '/chat/sessions/' + session.id + '/messages';
  const sent = await call('comprador envía mensaje', 'POST', path, { ...buyer, body: { content: text } });
  await call('tienda puede leer el mensaje', 'GET', path, { token: tok.store },
    (r) => r.status === 200 && arr(r.data).some((m) => m.content === text));
  if (apiOk(sent)) {
    const location = '/chat/' + session.id + '/location';
    const pin = { lat: -16.5, lng: -68.15, label: 'Plaza Mayor' };
    await call('chat guarda ubicación', 'POST', location, { ...buyer, body: pin },
      (r) => r.status === 201 && r.data?.kind === 'LOCATION' && r.data.chatSessionId === session.id
        && r.data.meta?.lat === pin.lat && r.data.meta?.lng === pin.lng && r.data.meta?.label === pin.label);
    await call('chat rechaza latitud inválida', 'POST', location,
      { ...buyer, body: { ...pin, lat: 91 } }, (r) => r.status === 400);
  }
  await call('contador de chat sin leer', 'GET', '/chat/unread-count', buyer, (r) => r.status === 200);
}

export async function notificaciones() {
  for (const role of ['buyer', 'store', 'admin']) {
    if (tok[role]) await call('historial de notificaciones de ' + role, 'GET', '/notifications/history?limit=50',
      { token: tok[role] }, (r) => r.status === 200 && Array.isArray(r.data?.data ?? r.data?.items ?? r.data));
  }
}

const isPage = (r) => r.status === 200 && Array.isArray(r.data?.data)
  && Number.isInteger(r.data.total) && r.data.total >= r.data.data.length;

export async function admin() {
  const options = { token: tok.admin };
  const stats = await call('estadísticas de soporte', 'GET', '/support/stats', options,
    (r) => r.status === 200 && Number.isInteger(r.data?.openDisputes) && r.data.openDisputes >= 0);
  const orders = await call('buscador de órdenes paginado', 'GET', '/admin/orders?page=1&limit=20', options, isPage);
  const disputes = [];
  for (const status of ['OPEN', 'IN_PROGRESS']) {
    const page = await call('tickets de pedidos ' + status, 'GET',
      '/support/tickets?entityType=ORDER&status=' + status + '&page=1&limit=20', options,
      (r) => isPage(r) && r.data.data.every((item) => item.entityType === 'ORDER' && item.status === status));
    if (isPage(page)) disputes.push(page.data);
  }
  if (disputes.length === 2 && Number.isInteger(stats.data?.openDisputes)) {
    const count = disputes[0].total + disputes[1].total;
    rec('disputas abiertas coinciden con stats.openDisputes', 'GET /support/tickets y /support/stats',
      count === stats.data.openDisputes, null, 'tickets=' + count + ', stats=' + stats.data.openDisputes);
  }
  const ticket = disputes.flatMap((page) => page.data).find((item) => item.relatedEntityId);
  const ids = new Set([ctx.orderId ?? arr(orders.data)[0]?.id, ticket?.relatedEntityId].filter(Boolean));
  for (const id of ids) {
    const query = new URLSearchParams({ q: 'JST-' + id.slice(0, 8).toUpperCase(), page: '1', limit: '20' });
    await call('buscar orden por código JST', 'GET', '/admin/orders?' + query, options,
      (r) => isPage(r) && r.data.data.some((item) => item.id === id));
    await call('detalle de orden admin con tickets', 'GET', '/admin/orders/' + id, options,
      (r) => r.status === 200 && r.data?.id === id && Array.isArray(r.data.tickets)
        && (ticket?.relatedEntityId !== id || r.data.tickets.some((item) => item.id === ticket.id)));
  }
  if (!ids.size && isPage(orders)) skip('detalle de orden admin con tickets', 'GET /admin/orders/:id', 'sin órdenes seed');
}
