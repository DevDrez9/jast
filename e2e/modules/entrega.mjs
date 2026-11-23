import { config, tok, call, http, apiOk, rec, skip, arr } from './core.mjs';
import { productWithStock, chatOnly } from './compra-chat.mjs';

const orderId = (r) => r.data?.orders?.[0]?.id ?? r.data?.order?.id ?? r.data?.id;

async function cancelOrder(result) {
  const ids = Array.isArray(result.data?.orders) ? result.data.orders.map((order) => order.id) : [orderId(result)];
  if (!apiOk(result)) return;
  for (const id of ids.filter(Boolean)) {
    await call('limpieza: cancelar QR impago', 'POST', '/orders/' + id + '/cancel', { token: tok.buyer });
  }
}

async function marketplace() {
  const buyer = { token: tok.buyer };
  const direct = config.marketplaceDirectBuy;
  const expected = direct ? apiOk : chatOnly;
  const label = direct ? '' : ' devuelve 400 MARKETPLACE_CHAT_ONLY';
  if (!direct) skip('pago de compra directa del marketplace', 'POST /dev/payments/:id/confirm', 'marketplaceDirectBuy=false', 'config');
  const product = await productWithStock();
  if (!product) return;
  const size = product.sizes?.[0];
  const productBody = { productId: product.id, quantity: 1, ...(size ? { size } : {}) };
  const body = { ...productBody };
  const cartBody = {};
  if (config.deliveryEnabled) {
    const addresses = await call('direcciones del comprador', 'GET', '/users/me/addresses', buyer);
    const list = arr(addresses.data).filter((item) => !item.needsUpdate);
    const address = list.find((item) => item.isDefault) ?? list[0];
    if (address) {
      body.addressId = cartBody.addressId = address.id;
      body.deliveryType = 'STANDARD';
    } else if (direct) {
      rec('dirección utilizable para compra con reparto', 'GET /users/me/addresses', false);
      return;
    }
  }
  await call('cotización directa' + label, 'POST', '/orders/quote', { ...buyer, body }, expected);
  if (direct && config.deliveryEnabled) {
    await call('cotización prioritaria', 'POST', '/orders/quote',
      { ...buyer, body: { ...body, deliveryType: 'PRIORITY' } });
  }
  const initial = await call('carrito inicial', 'GET', '/cart', buyer, (r) => r.status === 200 && Array.isArray(r.data?.items));
  if (Array.isArray(initial.data?.items)) {
    const empty = initial.data.items.length === 0;
    let added;
    try {
      if (empty) {
        added = await call('agregar producto al carrito seed', 'POST', '/cart/items',
          { ...buyer, body: productBody });
      }
      const cart = await call('consultar carrito para cotizar', 'GET', '/cart', buyer,
        (r) => r.status === 200 && r.data?.items?.length > 0);
      await call('cotización del carrito' + label, 'POST', '/cart/quote', { ...buyer, body: cartBody }, expected);
      if (!direct || (empty && added && apiOk(added) && cart.data?.items?.length === 1)) {
        const checkout = await call('checkout del carrito' + label, 'POST', '/cart/checkout',
          { ...buyer, body: cartBody }, direct ? (r) => apiOk(r) && !!orderId(r) : expected);
        await cancelOrder(checkout);
      } else if (direct) skip('checkout del carrito', 'POST /cart/checkout', 'requiere un carrito seed con solo el artículo agregado por la prueba');
    } finally {
      if (empty && added && apiOk(added)) {
        const state = await call('carrito tras la prueba', 'GET', '/cart', buyer);
        for (const item of state.data?.items ?? []) {
          if (item.id && (added.data?.id ? item.id === added.data.id : (item.productId ?? item.product?.id) === product.id)) {
            await call('limpieza: quitar artículo de prueba', 'DELETE', '/cart/items/' + item.id, buyer);
          }
        }
        await call('carrito vuelve a estar vacío', 'GET', '/cart', buyer,
          (r) => r.status === 200 && r.data?.items?.length === 0);
      }
    }
  }

  const before = direct ? await http('GET', '/products/' + product.id, buyer) : null;
  const placed = await call('crear compra directa' + label, 'POST', '/orders', { ...buyer, body },
    direct ? (r) => apiOk(r) && !!orderId(r) && !!r.data?.paymentIntent?.id : expected);
  if (!apiOk(placed)) return;
  if (!direct || !orderId(placed) || !placed.data?.paymentIntent?.id) {
    await cancelOrder(placed);
    return;
  }
  const path = '/orders/' + orderId(placed);
  const payment = await call('compra directa: pago simulado', 'POST',
    '/dev/payments/' + placed.data.paymentIntent.id + '/confirm', buyer);
  if (!apiOk(payment)) {
    await cancelOrder(placed);
    return;
  }
  const detail = await call('compra directa: orden pagada en escrow', 'GET', path, buyer,
    (r) => r.status === 200 && r.data?.paymentStatus === 'HELD_IN_ESCROW');
  await call('stock baja tras la compra directa', 'GET', '/products/' + product.id, buyer,
    (r) => r.status === 200 && Number(r.data?.stockAvailable) === Number(before?.data?.stockAvailable) - 1);
  if (config.deliveryEnabled && detail.data?.fulfillmentMode !== 'COORDINATED') {
    const seller = { token: tok.store };
    await call('PIN de entrega', 'GET', path + '/delivery-code', buyer);
    await call('tienda marca la orden lista', 'PATCH', path + '/ready', seller);
    await call('etiqueta de entrega', 'GET', path + '/label', seller, (r) => r.status === 200 && !!r.data?.labelSvg);
  }
}

async function deliveryAdmin() {
  const a = tok.admin;
  if (!a) return skip('admin', '-', 'sin token');
  const all = await call('admin: shipments', 'GET', '/admin/delivery/shipments', { token: a }, (r) => r.status === 200, (r) => `total=${r.data.meta?.total ?? arr(r.data).length}`);
  for (const st of ['AWAITING_STORE', 'READY_FOR_PICKUP', 'IN_TRANSIT', 'DELIVERED']) {
    await call(`admin: shipments?status=${st}`, 'GET', `/admin/delivery/shipments?status=${st}`, { token: a }, (r) => r.status === 200, (r) => `total=${r.data.meta?.total ?? arr(r.data).length}`);
  }
  for (const dt of ['STANDARD', 'PRIORITY']) {
    await call(`admin: shipments?deliveryType=${dt}`, 'GET', `/admin/delivery/shipments?deliveryType=${dt}`, { token: a }, (r) => r.status === 200, (r) => `total=${r.data.meta?.total ?? arr(r.data).length}`);
  }
  await call('admin: shipments?deliveryType=PRIORITY&status=READY_FOR_PICKUP', 'GET', '/admin/delivery/shipments?deliveryType=PRIORITY&status=READY_FOR_PICKUP', { token: a }, (r) => r.status === 200, (r) => `total=${r.data.meta?.total ?? arr(r.data).length}`);
  await call('admin: turnos', 'GET', '/admin/delivery/shifts', { token: a }, (r) => r.status === 200, (r) => `${arr(r.data).length} turnos`);
  await call('admin: runs', 'GET', '/admin/delivery/runs', { token: a }, (r) => r.status === 200, (r) => `total=${r.data.meta?.total ?? arr(r.data).length}`);

}

async function riderFlow() {
  const t = tok.rider;
  if (!t) return skip('repartidor', '-', 'sin token');
  const runs = await call('repartidor: /delivery/runs', 'GET', '/delivery/runs', { token: t }, (r) => r.status === 200 && Array.isArray(r.data), (r) => `${r.data.length} rutas`);
  const rs = Array.isArray(runs.data) ? runs.data : [];
  const withBoth = rs.filter((x) => 'canStart' in x && 'queuePosition' in x).length;
  if (rs.length) rec('repartidor: runs traen canStart y queuePosition', 'GET /delivery/runs', withBoth === rs.length, null, `${withBoth}/${rs.length}; claves=${Object.keys(rs[0]).join(',')}`);
  else rec('repartidor: runs traen canStart y queuePosition', 'GET /delivery/runs', null, null, 'el repartidor no tiene rutas activas: no se puede comprobar. Claves esperadas no verificables');
  await call('repartidor: /delivery/runs?all=true', 'GET', '/delivery/runs?all=true', { token: t }, (r) => r.status === 200, (r) => `${r.data.length} rutas`);
  await call('repartidor: mis turnos', 'GET', '/delivery/shifts', { token: t }, (r) => r.status === 200, (r) => `claves=${Object.keys(r.data || {}).join(',')}`);
  await call('repartidor: envíos', 'GET', '/delivery/shipments', { token: t }, (r) => r.status === 200, (r) => `${arr(r.data).length}`);
}


export async function entrega() {
  if (tok.buyer && tok.store) await marketplace();
  if (!config.deliveryEnabled) {
    skip('rutas, turnos y envíos de reparto', '/delivery/* y /admin/delivery/*', 'deliveryEnabled=false', 'config');
    skip('etiqueta y orden lista para reparto', '/orders/:id/label y /orders/:id/ready',
      'deliveryEnabled=false; las entregas son coordinadas', 'config');
    const unavailable = (r) => r.status === 404
      && /función no disponible/i.test(r.data?.message ?? r.data ?? '');
    if (tok.rider) await call('reparto deshabilitado devuelve 404', 'GET', '/delivery/runs', { token: tok.rider }, unavailable);
    if (tok.admin) await call('reparto admin deshabilitado devuelve 404', 'GET', '/admin/delivery/shipments', { token: tok.admin }, unavailable);
    return;
  }
  if (tok.admin) await deliveryAdmin();
  if (tok.rider) await riderFlow();
  if (!config.marketplaceDirectBuy) skip('PIN, etiqueta y listo de una orden de reparto',
    '/orders/:id', 'el flujo seed crea órdenes coordinadas por chat');
}
