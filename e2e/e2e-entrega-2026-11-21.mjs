import { createRequire } from 'node:module';
import { writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createHmac, randomUUID } from 'node:crypto';

const BACK = process.env.E2E_BACK_URL || 'http://localhost:4000';
const LIVE = 'http://localhost:4100';
const PASS = process.env.SEED_TEST_PASSWORD || 'Jota12345!';
const ACC = { admin: '70000001', buyer: '70000002', store: '70000003' };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const results = [];
const notes = {};
const tok = {};
const ctx = {};

async function http(method, path, { token, body, base = BACK, headers = {} } = {}) {
  const t0 = performance.now();
  let status = 0, data = null, text = '', responseHeaders;
  try {
    const res = await fetch(base + path, {
      method,
      headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}), ...headers },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: AbortSignal.timeout(60000),
    });
    status = res.status;
    responseHeaders = res.headers;
    text = await res.text();
    try { data = JSON.parse(text); } catch { data = text; }
  } catch (e) { data = { error: String(e) }; }
  return { status, data, headers: responseHeaders, ms: Math.round(performance.now() - t0) };
}

function rec(caso, endpoint, ok, ms, detail = '', status = '') {
  const r = { suite, caso, endpoint, resultado: ok === null ? 'Sin probar' : ok ? 'OK' : 'Fallo', ms: ms ?? null, status, detalle: String(detail).replaceAll(PASS, '[oculta]').slice(0, 400) };
  results.push(r);
  console.log(`[${r.resultado}] ${caso} | ${endpoint} | ${status} | ${ms ?? '-'}ms | ${r.detalle.slice(0, 160)}`);
  return r;
}
// Ejecuta una llamada HTTP y la registra. check(res) -> true/false/string (string = fallo con ese texto)
async function call(caso, method, path, opts = {}, check = (r) => r.status >= 200 && r.status < 300, okDetail = () => '') {
  const r = await http(method, path, opts);
  let v;
  try { v = check(r); } catch (e) { v = `check lanzó: ${e.message}`; }
  const ok = v === true;
  const msg = ok ? okDetail(r) : (typeof v === 'string' ? v + ' | ' : '') + (JSON.stringify(r.data) ?? '').slice(0, 300);
  rec(caso, `${method} ${path.split('?')[0]}${path.includes('?') ? '?…' : ''}`, ok, r.ms, msg, r.status);
  return r;
}
const arr = (d) => {
  const rows = Array.isArray(d) ? d : d?.data ?? d?.items;
  return Array.isArray(rows) ? rows : [];
};
const skip = (caso, endpoint, why) => rec(caso, endpoint, null, null, why);


function connect(token) {
  return new Promise((resolve) => {
    const sock = createRequire('C:/Proyectos/Jast/microlive/package.json')('socket.io-client').io(LIVE, { auth: { token }, transports: ['websocket'], reconnection: false });
    const ev = [];
    sock.onAny((name, payload) => ev.push({ name, payload, t: Date.now() }));
    const to = setTimeout(() => resolve({ sock, ev, ok: false, why: 'timeout 8s sin live.state' }), 8000);
    sock.on('live.state', () => { clearTimeout(to); resolve({ sock, ev, ok: true }); });
    sock.on('connect_error', (e) => { clearTimeout(to); resolve({ sock, ev, ok: false, why: 'connect_error ' + e.message }); });
    sock.on('disconnect', (r) => ev.push({ name: '__disconnect', payload: r }));
  });
}
async function waitEv(events, name, predicate = () => true, timeout = 4000, offset = 0) {
  const deadline = Date.now() + timeout;
  do {
    for (; offset < events.length; offset++) {
      const event = events[offset];
      if (event.name === name && predicate(event.payload)) return event;
    }
    await sleep(100);
  } while (Date.now() < deadline);
  return null;
}


// Uso desde la raíz: node e2e/e2e-entrega-2026-11-21.mjs [--solo=coordinada,lives,tienda,regalos]
// SEED_TEST_PASSWORD permite sustituir la clave seed. No se cargan archivos de entorno.
let suite;
const runId = randomUUID().slice(0, 8);
const apiOk = (r) => r.status >= 200 && r.status < 300;
const has = (value, key) => Object.hasOwn(value ?? {}, key);
const money = (value) => value !== null && value !== '' && Number.isFinite(Number(value));
const errorIs = (status, pattern) => (r) => r.status === status && pattern.test(JSON.stringify(r.data?.message));
const cleanup = [];

function defer(caso, method, path, opts, check = (r) => apiOk(r) || r.status === 404) {
  const task = { caso, method, path, opts, check };
  cleanup.push(task);
  return task;
}

async function clean(task) {
  const r = await call((task.label ?? 'limpieza: ') + task.caso, task.method, task.path, task.opts, task.check);
  if (task.check(r)) cleanup.splice(cleanup.indexOf(task), 1);
}

async function auth(name) {
  if (has(ctx, name)) return;
  ctx[name] = null;
  let r;
  for (let i = 0; i < 3; i++) {
    r = await http('POST', '/auth/login', { body: { phone: '+591' + ACC[name], password: PASS } });
    if (r.status !== 429 || i === 2) break;
    await sleep(61000);
  }
  const ok = r.status === 200 && !!r.data?.accessToken;
  rec('login ' + name, 'POST /auth/login', ok, r.ms, '', r.status);
  if (!ok) return;
  tok[name] = r.data.accessToken;
  const me = await call('perfil seed ' + name, 'GET', '/users/me', { token: tok[name] },
    (x) => x.status === 200 && !!x.data?.id);
  if (me.status === 200) ctx[name] = me.data;
}

async function seedProducts() {
  const list = await call('productos de la tienda seed', 'GET', '/products/mine?limit=50', { token: tok.store });
  return list.status === 200 ? arr(list.data).filter((p) => p.status === 'ACTIVE') : [];
}

const orderBody = (product) => {
  const size = product.sizes?.[0] ?? Object.keys(product.measurements?.sizes ?? {})[0];
  return { productId: product.id, quantity: 1, ...(size ? { size } : {}) };
};
const confirmPayment = (id, label) =>
  call(label, 'POST', '/dev/payments/' + id + '/confirm', { token: tok.buyer });

async function priceLimit(products) {
  const template = products.find((p) => p.subcategoryId || p.subcategory?.id);
  if (!template) return skip('tope al crear y editar producto', '/products', 'sin producto seed para obtener categoría y ubicación');
  const body = {
    title: 'Producto temporal E2E ' + runId,
    description: 'Producto temporal para verificar el tope de precio',
    price: 100,
    stockAvailable: 1,
    department: template.department,
    city: template.city,
    subcategoryId: template.subcategoryId ?? template.subcategory.id,
    ...(template.measurements ? { measurements: template.measurements } : {}),
  };
  const seller = { token: tok.store };
  const high = await call('rechaza crear a 30.001 Bs', 'POST', '/products',
    { ...seller, body: { ...body, price: 30001 } }, errorIs(400, /precio máximo.*30\.000/i));
  if (apiOk(high) && high.data?.id) defer('producto sobre el tope', 'DELETE', '/products/' + high.data.id, seller);
  const temp = await call('crea producto temporal válido', 'POST', '/products', { ...seller, body },
    (r) => apiOk(r) && !!r.data?.id);
  if (!apiOk(temp) || !temp.data?.id) return skip('rechaza editar a 30.001 Bs', 'PATCH /products/:id', 'falló la creación del producto temporal');
  const path = '/products/' + temp.data.id;
  const remove = defer('producto temporal', 'DELETE', path, seller);
  await call('rechaza editar a 30.001 Bs', 'PATCH', path, { ...seller, body: { price: 30001 } },
    errorIs(400, /precio máximo.*30\.000/i));
  await clean(remove);
}

async function paidOrder(label, product) {
  const before = Date.now();
  const order = await call(label + ': crea intento coordinado sin envío', 'POST', '/orders',
    { token: tok.buyer, body: orderBody(product) },
    (r) => apiOk(r) && r.data?.fulfillmentMode === 'COORDINATED' && !!r.data.paymentIntent?.id
      && r.data.paymentIntent.status === 'AWAITING_PAYMENT' && r.data.shipments?.length === 0
      && !!r.data.orders?.[0]?.id && r.data.orders[0].shipmentId === null);
  const intent = order.data?.paymentIntent;
  const id = order.data?.orders?.[0]?.id;
  if (!apiOk(order) || !intent?.id || !id) {
    skip(label + ': QR, pago y estado pagado', '/orders', 'faltan ID de orden o intento');
    return null;
  }
  const expires = Date.parse(intent.qrExpiresAt);
  rec(label + ': QR de aproximadamente 5 minutos', 'POST /orders',
    expires >= before + 270000 && expires <= Date.now() + 330000, null, 'qrExpiresAt=' + intent.qrExpiresAt);
  const unpaid = defer(label + ': QR impago', 'POST', '/orders/' + id + '/cancel', { token: tok.buyer });
  const pay = await confirmPayment(intent.id, label + ': pago simulado');
  if (!apiOk(pay)) {
    skip(label + ': estado pagado', 'GET /orders/:id', 'falló el pago simulado');
    return null;
  }
  cleanup.splice(cleanup.indexOf(unpaid), 1);
  const path = '/orders/' + id;
  const held = await call(label + ': escrow retenido y entrega pendiente', 'GET', path, { token: tok.buyer },
    (r) => r.status === 200 && r.data?.paymentStatus === 'HELD_IN_ESCROW'
      && r.data.deliveryStatus === 'AWAITING_HANDOFF' && r.data.confirmationDeadline === null);
  return held.data?.paymentStatus === 'HELD_IN_ESCROW' && held.data?.deliveryStatus === 'AWAITING_HANDOFF'
    ? { id, path } : null;
}

async function pending(role, id, missing) {
  const token = role === 'buyer' ? tok.buyer : tok.store;
  let page = 1;
  let response;
  let row;
  do {
    response = await http('GET', '/orders/pending-handoff?role=' + role + '&limit=20&page=' + page, { token });
    row = arr(response.data).find((order) => order.id === id);
    page++;
  } while (!row && response.status === 200 && (page - 1) * 20 < response.data?.total);
  rec('pendientes de ' + role + ': missing=' + missing, 'GET /orders/pending-handoff',
    response.status === 200 && row?.missing === missing && !!row.chatId, response.ms,
    'missing=' + (row?.missing ?? 'orden ausente'), response.status);
  return row?.chatId;
}

async function orderChat(chatId, id) {
  if (!chatId) return skip('chat SYSTEM, contacto y ubicación', '/chat', 'la entrega pendiente no devolvió chatId');
  const buyer = { token: tok.buyer };
  const messages = '/chat/sessions/' + chatId + '/messages';
  await call('chat de la orden contiene mensaje SYSTEM', 'GET', messages, buyer,
    (r) => r.status === 200 && arr(r.data).some((m) => m.kind === 'SYSTEM' && m.meta?.orderId === id));
  const location = '/chat/' + chatId + '/location';
  const pin = { lat: -16.5, lng: -68.15, label: 'Plaza Mayor' };
  await call('ubicación LOCATION con meta', 'POST', location, { ...buyer, body: pin },
    (r) => r.status === 201 && r.data?.kind === 'LOCATION' && r.data.chatSessionId === chatId
      && r.data.meta?.lat === pin.lat && r.data.meta?.lng === pin.lng && r.data.meta?.label === pin.label);
  await call('ubicación con latitud 91 rechazada', 'POST', location, { ...buyer, body: { ...pin, lat: 91 } },
    errorIs(400, /lat/i));
  const before = await http('GET', '/users/me', buyer);
  const strikes = before.data?.strikes;
  if (before.status !== 200 || !Number.isInteger(strikes) || strikes >= 2) {
    notes.contacto = 'No se envió el teléfono. Strikes previos: ' + (strikes ?? 'desconocidos');
    return skip('enmascara teléfono y muestra aviso', 'POST ' + messages, notes.contacto);
  }
  const phone = '71234567';
  notes.contacto = { intentos: 1, strikesAntes: strikes, efectoEsperado: '+1 strike en comprador seed' };
  await call('enmascara teléfono y muestra aviso', 'POST', messages, { ...buyer, body: { content: 'Te cuento: ' + phone } },
    (r) => apiOk(r) && r.data?.kind === 'BUYER' && r.data.flaggedByFilter === true
      && r.data.showDisclaimer === true && /•••/.test(r.data.content) && !r.data.content.includes(phone));
  const after = await call('contacto suma exactamente un strike', 'GET', '/users/me', buyer,
    (r) => r.status === 200 && r.data?.strikes === strikes + 1);
  notes.contacto.strikesDespues = after.data?.strikes ?? null;
}

async function coordinada() {
  const config = await call('configuración pública', 'GET', '/config', {}, (r) =>
    r.status === 200 && r.data?.deliveryEnabled === false && r.data.maxProductPrice === 30000
    && JSON.stringify(r.data.serviceFeeTiers?.map(({ upTo, fee }) => [upTo, fee]))
      === JSON.stringify([[5000, 2], [10000, 5], [20000, 10], [30000, 20], [null, 50]])
    && ['checkout', 'coins', 'featured', 'subscription'].every((k) => r.data.qrTtlMinutes?.[k] === (k === 'checkout' ? 5 : 10)));
  if (!tok.store) return skip('productos y entregas coordinadas', '-', 'falta sesión de tienda');
  const products = await seedProducts();
  await priceLimit(products);
  if (!tok.buyer) return skip('cotización, órdenes y chat', '-', 'falta sesión de comprador');
  const available = products.filter((p) => Number(p.stockAvailable) > 0 && Number(p.price) > 0 && p.purchasable !== false);
  if (!available.length) return skip('cotización, órdenes y chat', '/orders', 'sin producto activo con stock');
  const buyer = { token: tok.buyer };
  const seller = { token: tok.store };
  await call('cotización sin dirección con tarifa por tramo', 'POST', '/orders/quote',
    { ...buyer, body: orderBody(available[0]) }, (r) => {
      const q = r.data;
      const store = q?.stores?.[0];
      const tier = config.data?.serviceFeeTiers?.find(({ upTo }) => upTo === null || Number(store?.itemsAmount) <= upTo);
      return apiOk(r) && q?.canCheckout === true && q.fulfillmentMode === 'COORDINATED'
        && q.stores?.length === 1 && !!store?.sellerId && money(store.itemsAmount) && money(store.serviceFeeAmount)
        && !!tier && Number(store.serviceFeeAmount) === tier.fee && Number(q.serviceFeeAmount) === tier.fee
        && Number(q.deliveryAmount) === 0 && Number(q.itemsAmount) === Number(store.itemsAmount);
    });
  // Selecciona unidades distintas si el producto inicial se agota.
  const units = available.flatMap((p) => Array(Math.min(3, Number(p.stockAvailable))).fill(p));
  const first = await paidOrder('orden 1', units[0]);
  if (first) {
    const chatId = await pending('buyer', first.id, 'BOTH');
    await pending('seller', first.id, 'BOTH');
    const delivered = await call('tienda marca entregado, escrow sigue retenido', 'POST', first.path + '/mark-delivered',
      seller, (r) => apiOk(r) && !!r.data?.sellerDeliveredAt && !r.data.buyerConfirmedAt
        && r.data.deliveryStatus === 'AWAITING_HANDOFF' && r.data.paymentStatus === 'HELD_IN_ESCROW');
    if (delivered.data?.sellerDeliveredAt) {
      await pending('buyer', first.id, 'BUYER');
      await call('revisión temprana devuelve availableAt a 7 días', 'POST', first.path + '/request-review', seller,
        (r) => r.status === 400 && Date.parse(r.data?.availableAt) === Date.parse(delivered.data.sellerDeliveredAt) + 7 * 86400000);
    } else skip('revisión temprana', 'POST /orders/:id/request-review', 'tienda no confirmó entrega');
    await orderChat(chatId, first.id);
    await call('comprador confirma: DELIVERED y liberación iniciada', 'POST', first.path + '/confirm-receipt', buyer,
      (r) => apiOk(r) && r.data?.deliveryStatus === 'DELIVERED' && !!r.data.buyerConfirmedAt
        && ['PROCESSING_PAYOUT', 'RELEASED_TO_SELLER'].includes(r.data.paymentStatus));
  } else skip('pendientes, chat, revisión y confirmaciones', '/orders/:id', 'orden 1 sin pago confirmado');
  const second = units[1] && await paidOrder('orden 2', units[1]);
  if (second) {
    await call('rechazo con motivo de 4 caracteres', 'POST', second.path + '/reject-receipt',
      { ...buyer, body: { reason: 'Nada' } }, errorIs(400, /reason|motivo/i));
    await call('rechazo válido abre disputa', 'POST', second.path + '/reject-receipt',
      { ...buyer, body: { reason: 'No llegó el pedido' } },
      (r) => apiOk(r) && r.data?.status === 'DISPUTED' && r.data.orderId === second.id && !!r.data.ticketId);
  } else skip('rechazo corto y disputa', 'POST /orders/:id/reject-receipt', 'orden 2 sin stock o pago confirmado');
  const third = units[2] && await paidOrder('orden 3', units[2]);
  if (third) {
    await call('no entrega reembolsa los productos', 'POST', third.path + '/mark-not-delivered',
      { ...seller, body: { reason: 'No se concretó la entrega' } },
      (r) => apiOk(r) && r.data?.orderId === third.id && r.data.paymentStatus === 'REFUNDED' && Number(r.data.refundedAmount) > 0);
    await call('orden persistida como REFUNDED', 'GET', third.path, buyer,
      (r) => r.status === 200 && r.data?.paymentStatus === 'REFUNDED');
  } else skip('no entrega y reembolso', 'POST /orders/:id/mark-not-delivered', 'orden 3 sin stock o pago confirmado');
}

const storePath = () => '/stores/' + ctx.store.sellerProfile.id;
const listData = (r) => r.status === 200 && Array.isArray(r.data?.data);
const followState = (r, following, count) => apiOk(r) && r.data?.isFollowing === following && r.data.followersCount === count;

async function tienda() {
  if (!ctx.store?.sellerProfile?.id || !tok.buyer) return skip('perfil, seguimiento y agenda', '/stores', 'faltan perfil de tienda o sesión de comprador');
  const buyer = { token: tok.buyer };
  const path = storePath();
  const follow = path + '/follow';
  const base = await call('estado inicial y contador de seguimiento', 'GET', follow, buyer,
    (r) => r.status === 200 && typeof r.data?.isFollowing === 'boolean' && Number.isInteger(r.data.followersCount)
      && /no-store/i.test(r.headers?.get('cache-control') ?? ''));
  await call('seguir la tienda propia devuelve 400', 'POST', follow, { token: tok.store }, errorIs(400, /propia tienda/i));
  await call('lives públicos de la tienda', 'GET', path + '/lives', {}, listData);
  await call('horarios públicos de la tienda', 'GET', path + '/live-schedules', {},
    (r) => r.status === 200 && Array.isArray(r.data) && r.data.every((x) => x.isActive === true));
  if (!Number.isInteger(base.data?.followersCount) || typeof base.data.isFollowing !== 'boolean') {
    return skip('mutaciones, lista personal y perfil cacheado', follow, 'estado inicial desconocido');
  }
  const count = base.data.followersCount + (base.data.isFollowing ? 0 : 1);
  if (!base.data.isFollowing) defer('dejar de seguir tienda seed', 'DELETE', follow, buyer);
  const profile = (expected) => (r) => r.status === 200 && r.data?.followersCount === expected
    && has(r.data, 'bannerUrl') && !has(r.data, 'isFollowing');
  await call('perfil público cacheado inicial con bannerUrl', 'GET', path, {}, profile(base.data.followersCount));
  await call('seguir tienda e incrementar contador', 'POST', follow, buyer, (r) => r.status === 201 && followState(r, true, count));
  await call('seguir dos veces es idempotente', 'POST', follow, buyer, (r) => r.status === 201 && followState(r, true, count));
  await call('consulta personal tras seguir', 'GET', follow, buyer, (r) => r.status === 200 && followState(r, true, count));
  await call('la tienda aparece en following/me', 'GET', '/stores/following/me', buyer,
    (r) => listData(r) && arr(r.data).some((x) => x.id === ctx.store.sellerProfile.id && x.isFollowing === true));
  await call('perfil cacheado actualizado tras seguir', 'GET', path, buyer, profile(count));
  await call('perfil cacheado repetido sin isFollowing', 'GET', path, {}, profile(count));
  if (base.data.isFollowing) defer('restaurar seguimiento previo', 'POST', follow, buyer);
  await call('dejar de seguir y decrementar contador', 'DELETE', follow, buyer, (r) => followState(r, false, count - 1));
  await call('dejar de seguir dos veces es idempotente', 'DELETE', follow, buyer, (r) => followState(r, false, count - 1));
  await call('consulta personal tras dejar de seguir', 'GET', follow, buyer, (r) => followState(r, false, count - 1));
}

async function recommendations() {
  for (const section of ['live', 'upcoming']) {
    const opts = { token: tok.buyer };
    const r = await call('recomendaciones ' + section, 'GET', '/lives/recommended?section=' + section, opts,
      (x) => listData(x) && typeof x.data.personalized === 'boolean'
        && x.data.data.every((item) => !!item.id && typeof item.reason === 'string' && item.reason.length > 0));
    const first = arr(r.data)[0];
    if (!first?.id || !first.reason) {
      skip('reason, impresión y clic de ' + section, 'POST /lives/recommended/events', 'sin recomendación utilizable');
      continue;
    }
    for (const kind of ['impression', 'click']) {
      const body = { liveId: first.id, section, reason: first.reason, kind };
      await call(section + ': evento ' + kind, 'POST', '/lives/recommended/events', { ...opts, body },
        (x) => apiOk(x) && x.data?.ok === true);
    }
  }
}

async function simulatedStream(roomId) {
  const secret = process.env.LIVES_SERVICE_SECRET;
  if (!secret) return;
  const ts = String(Math.floor(Date.now() / 1000));
  const body = {};
  const signature = createHmac('sha256', secret).update(ts + '.' + JSON.stringify(body)).digest('hex');
  await call('microlive: publicación simulada', 'POST', '/v1/dev/rooms/' + encodeURIComponent(roomId) + '/publish', {
    base: LIVE, body, headers: { 'x-lives-timestamp': ts, 'x-lives-signature': signature },
  }, (r) => r.status === 200 && r.data?.ok === true);
}

async function stockSocket(path, liveId, product, livePrice, ownedFixture) {
  const buyer = { token: tok.buyer };
  const event = 'live.product.stock';
  const join = await call('comprador se une al live', 'POST', path + '/join', buyer,
    (r) => apiOk(r) && typeof r.data?.token === 'string' && !!r.data.roomId);
  if (!apiOk(join) || !join.data?.token) return skip('reserva y liberación por socket', 'WS ' + event, 'falló join');
  const socket = await connect(join.data.token);
  try {
    rec('socket recibe live.state', 'WS microlive', socket.ok, null, socket.why ?? '');
    if (!socket.ok) return skip('reserva y liberación por socket', 'WS ' + event, 'no se conectó el espectador');
    const onAir = (p) => p?.liveId === liveId && p.status === 'LIVE';
    let ready = socket.ev.some((e) => e.name === 'live.state' && onAir(e.payload));
    if (!ready && ownedFixture && join.data.roomId && process.env.LIVES_SERVICE_SECRET) {
      await simulatedStream(join.data.roomId);
      // Una conexión nueva consulta el estado efectivo de la sala tras publicar.
      const fresh = await connect(join.data.token);
      try {
        ready = fresh.ev.some((e) => e.name === 'live.state' && onAir(e.payload));
      } finally {
        fresh.sock.close();
      }
    }
    if (!ready) skip('reserva y liberación por socket', 'WS ' + event,
      'microlive está WAITING. Para un live nuevo, la simulación requiere LIVES_SERVICE_SECRET y el proveedor de media fake');
    const body = { ...orderBody(product), liveId };
    await call('cotización aplica livePrice', 'POST', '/orders/quote', { ...buyer, body },
      (r) => apiOk(r) && r.data?.canCheckout === true && Number(r.data.itemsAmount) === livePrice);
    const offset = socket.ev.length;
    const placed = await call('checkout desde el live reserva stock', 'POST', '/orders', { ...buyer, body },
      (r) => apiOk(r) && !!r.data?.orders?.[0]?.id && !!r.data.paymentIntent?.id
        && Number(r.data.paymentIntent.itemsAmount) === livePrice);
    const id = placed.data?.orders?.[0]?.id;
    if (!apiOk(placed) || !id) return skip('liberar stock reservado', 'POST /orders/:id/cancel', 'no se creó la orden');
    const release = defer('cancelar QR del live y liberar reserva', 'POST', '/orders/' + id + '/cancel', buyer);
    const matches = (p) => p?.liveId === liveId && p.productId === product.id
      && Number.isInteger(p.stockAvailable) && Number.isInteger(p.reserved);
    const reserved = ready
      ? await waitEv(socket.ev, event, (p) => matches(p) && p.reserved > 0, 8000, offset)
      : null;
    if (ready) rec('reserva emite reserved > 0', 'WS ' + event, !!reserved, null, reserved ? JSON.stringify(reserved.payload) : 'sin evento en 8 s');
    await call('catálogo refleja stock reservado e isReserved', 'GET', path, buyer, (r) => {
      const p = r.data?.products?.find((item) => item.productId === product.id);
      return r.status === 200 && p?.stockReserved > 0
        && p.isReserved === (p.stockAvailable === 0 && p.stockReserved > 0);
    });
    const releaseOffset = socket.ev.length;
    await clean(release);
    if (ready) {
      const released = await waitEv(socket.ev, event, (p) => matches(p) && (!reserved
        || (p.reserved < reserved.payload.reserved && p.stockAvailable > reserved.payload.stockAvailable)), 8000, releaseOffset);
      rec('liberar el QR emite otro evento de stock', 'WS ' + event, !!released, null,
        released ? JSON.stringify(released.payload) : 'sin evento de liberación en 8 s');
    }
  } finally {
    socket.sock.close();
  }
}

async function liveCatalog(liveId, ownedFixture) {
  const path = '/lives/' + liveId;
  const seller = { token: tok.store };
  const detail = await call('detalle del live en curso', 'GET', path, seller,
    (r) => r.status === 200 && r.data?.status === 'LIVE' && Array.isArray(r.data.products));
  if (!Array.isArray(detail.data?.products)) return skip('catálogo y compra desde el live', path, 'no se obtuvo el catálogo');
  const catalog = detail.data.products;
  const original = catalog.map(({ productId, livePrice, sortOrder }) =>
    ({ productId, ...(livePrice != null ? { livePrice: Number(livePrice) } : {}), sortOrder }));
  const buyable = catalog.filter((p) => p.purchasable && Number(p.price) > 0.5);
  const existing = buyable.find((p) => p.stockAvailable === 1) ?? buyable[0];
  const seed = !existing && (ownedFixture || original.length < 100)
    ? (await seedProducts()).filter((p) => p.stockAvailable > 0 && Number(p.price) > 0.5)
    : [];
  const seedProduct = seed.find((p) => p.stockAvailable === 1) ?? seed[0];
  const product = existing ? { ...existing, id: existing.productId } : seedProduct;
  if (!product) return skip('catálogo y compra desde el live', path, 'sin producto comprable con un precio que admita descuento');
  const price = Number(product.price);
  const livePrice = Math.min(30000, Math.max(0.5, Math.floor(price * 50) / 100));
  const catalogPath = path + '/products';
  const items = original.filter((p) => p.productId !== product.id);
  const update = (value) => ({ ...seller, body: { items: [...items, {
    productId: product.id, livePrice: value, sortOrder: product.sortOrder ?? original.length,
  }] } });
  if (!ownedFixture) defer('restaurar catálogo del live existente', 'PUT', catalogPath, { ...seller, body: { items: original } });
  await call('livePrice mayor de 30.000 Bs rechazado', 'PUT', catalogPath, update(30001), errorIs(400, /precio máximo.*30\.000/i));
  if (price <= 30000) {
    await call('livePrice igual al precio normal rechazado', 'PUT', catalogPath, update(price), errorIs(400, /menor al precio normal/i));
  } else skip('livePrice igual al precio normal', 'PUT ' + catalogPath, 'el precio base supera el máximo y prima esa validación');
  const saved = await call('catálogo acepta descuento y publica isReserved', 'PUT', catalogPath, update(livePrice), (r) => {
    const p = r.data?.products?.find((item) => item.productId === product.id);
    return apiOk(r) && Number(p?.livePrice) === livePrice && Number(p.currentPrice) === livePrice
      && livePrice < Number(p.price) && livePrice <= 30000
      && p.isReserved === (p.stockAvailable === 0 && p.stockReserved > 0);
  });
  if (!apiOk(saved) || !tok.buyer) return skip('compra y eventos de stock', 'POST /orders', 'falta catálogo actualizado o sesión buyer');
  await stockSocket(path, liveId, product, livePrice, ownedFixture);
}

async function lives() {
  for (const scope of ['all', 'following']) {
    for (const status of ['LIVE', 'SCHEDULED']) {
      const path = '/lives?scope=' + scope + '&status=' + status;
      if (scope === 'following' && !tok.buyer) {
        skip('feed following ' + status, path, 'falta sesión de comprador');
        continue;
      }
      await call('feed ' + scope + ' ' + status, 'GET', path, { token: tok.buyer },
        (r) => listData(r) && r.data.data.every((x) => x.status === status && (scope === 'all' || x.isFollowing === true)));
    }
  }
  await call('feed following anónimo devuelve 401', 'GET', '/lives?scope=following', {}, (r) => r.status === 401);
  const query = '/products?q=polera';
  for (const attempt of [1, 2]) {
    await call('búsqueda repetida de productos #' + attempt, 'GET', query, { token: tok.buyer }, (r) => r.status === 200);
  }
  try {
    await liveFixtures();
  } finally {
    await recommendations();
  }
}

async function liveFixtures() {
  if (!ctx.store?.sellerProfile?.id) return skip('elegibilidad, horarios y live seed', '/lives', 'falta perfil de tienda');
  const seller = { token: tok.store };
  const cfg = await http('GET', '/config');
  const required = Number.isInteger(cfg.data?.liveMinFollowers) ? cfg.data.liveMinFollowers : 50;
  notes.liveMinFollowers = required;
  // E2E_FOLLOW_FIRST=1: el comprador seed sigue a la tienda para alcanzar un mínimo bajado solo para la prueba.
  if (process.env.E2E_FOLLOW_FIRST === '1' && tok.buyer) {
    const pre = await http('GET', storePath() + '/follow', { token: tok.buyer });
    if (pre.status === 200 && pre.data?.isFollowing === false) {
      await call('comprador sigue a la tienda para alcanzar el mínimo', 'POST', storePath() + '/follow', { token: tok.buyer }, apiOk);
      defer('limpieza: dejar de seguir tras lives', 'DELETE', storePath() + '/follow', { token: tok.buyer });
    }
  }
  // Estado personal sin caché. Primero se lee la elegibilidad, antes de cualquier follow de esta corrida.
  const countResponse = await call('contador vigente de seguidores', 'GET', storePath() + '/follow', seller,
    (r) => r.status === 200 && Number.isInteger(r.data?.followersCount));
  const count = countResponse.data?.followersCount;
  if (!Number.isInteger(count)) return skip('elegibilidad, horarios y live seed', '/lives', 'contador desconocido');
  const own = await call('live activo de la tienda seed', 'GET', '/lives/me?status=LIVE', seller, listData);
  const active = arr(own.data).find((l) => l.status === 'LIVE');
  const tomorrow = new Date(Date.now() + 86400000);
  const startsOn = new Date(tomorrow.getTime() - 4 * 3600000).toISOString().slice(0, 10);
  const schedule = { title: 'Horario E2E ' + runId, weekdays: [1, 4], startTime: '20:00', startsOn };
  const scheduled = { title: 'Live E2E ' + runId, scheduledAt: tomorrow.toISOString() };
  if (count < required) {
    const denied = (r) => r.status === 403 && r.data?.followersCount === count && r.data.required === required;
    const attempt = await call('programar por debajo de 50: rechazo esperado', 'POST', '/lives',
      { ...seller, body: scheduled }, denied);
    if (apiOk(attempt) && attempt.data?.id) defer('cancelar live programado inesperado', 'POST', '/lives/' + attempt.data.id + '/end', { ...seller, body: {} });
    const made = await call('crear horario por debajo de 50: rechazo esperado', 'POST', '/lives/schedules',
      { ...seller, body: schedule }, denied);
    if (apiOk(made) && made.data?.id) defer('borrar horario inesperado', 'DELETE', '/lives/schedules/' + made.data.id, seller);
    const existing = active ? own : await call('buscar programado seed para probar start', 'GET', '/lives/me?status=SCHEDULED', seller, listData);
    const target = active ?? arr(existing.data).find((l) => l.status === 'SCHEDULED') ?? (apiOk(attempt) ? attempt.data : null);
    if (target?.id) await call('iniciar por debajo de 50: rechazo esperado', 'POST', '/lives/' + target.id + '/start', seller, denied);
    else skip('iniciar por debajo de 50', 'POST /lives/:id/start', 'no hay live propio iniciable y programar requiere 50 seguidores');
    skip('CRUD de horarios y recordatorios', '/lives/schedules', 'tienda seed con ' + count + ' seguidores; requiere ' + required);
    if (active) await liveCatalog(active.id, false);
    else skip('catálogo, compra y eventos de stock', '/lives/:id/products', 'sin live LIVE y mínimo de 50 seguidores');
    return;
  }
  const made = await call('crear horario recurrente', 'POST', '/lives/schedules', { ...seller, body: schedule },
    (r) => r.status === 201 && !!r.data?.id && r.data.isActive === true && r.data.timezone === 'America/La_Paz');
  if (apiOk(made) && made.data?.id) {
    const path = '/lives/schedules/' + made.data.id;
    const remove = defer('borrar horario recurrente', 'DELETE', path, seller, (r) => apiOk(r) && r.data?.ok === true);
    await call('listar horario propio', 'GET', '/lives/schedules', seller,
      (r) => r.status === 200 && Array.isArray(r.data) && r.data.some((x) => x.id === made.data.id && x.isActive));
    await call('pausar horario', 'PATCH', path, { ...seller, body: { isActive: false } },
      (r) => apiOk(r) && r.data?.id === made.data.id && r.data.isActive === false);
    remove.label = '';
    await clean(remove);
  } else skip('listar, pausar y borrar horario de prueba', '/lives/schedules', 'falló el alta');
  const live = await call('programar live de prueba', 'POST', '/lives', { ...seller, body: scheduled },
    (r) => apiOk(r) && !!r.data?.id && r.data.status === 'SCHEDULED' && Date.parse(r.data.scheduledAt) === tomorrow.getTime());
  const id = apiOk(live) ? live.data?.id : null;
  if (id) {
    const path = '/lives/' + id;
    const stop = defer('cancelar live programado', 'POST', path + '/cancel', { ...seller, body: { reason: 'Limpieza E2E' } },
      (r) => apiOk(r) && r.data?.status === 'CANCELLED');
    if (tok.buyer) {
      const buyer = { token: tok.buyer };
      const remind = path + '/remind';
      const check = (value) => (r) => apiOk(r) && r.data?.isReminded === value;
      const remove = defer('quitar recordatorio', 'DELETE', remind, buyer, check(false));
      await call('alta de recordatorio', 'POST', remind, buyer, check(true));
      await call('detalle muestra isReminded=true', 'GET', path, buyer, check(true));
      remove.label = '';
      await clean(remove);
      await call('detalle muestra isReminded=false', 'GET', path, buyer, check(false));
    } else skip('recordatorio e isReminded', path + '/remind', 'falta sesión de comprador');
    if (!active && own.status === 200) {
      const end = defer('terminar live nuevo', 'POST', path + '/end', { ...seller, body: {} });
      const started = await call('iniciar live de prueba', 'POST', path + '/start', seller,
        (r) => apiOk(r) && r.data?.live?.status === 'LIVE' && !!r.data.publish?.token);
      if (apiOk(started) && started.data?.live?.status === 'LIVE') {
        cleanup.splice(cleanup.indexOf(stop), 1);
        await liveCatalog(id, true);
      } else {
        skip('catálogo, compra y eventos de stock', path, 'falló start');
        // /end conoce ambos estados y también cubre un start que falló tras mutar.
        end.caso = 'cancelar o terminar live nuevo tras fallo de start';
        cleanup.splice(cleanup.indexOf(stop), 1);
      }
    }
  } else skip('recordatorio y arranque del live de prueba', '/lives/:id', 'falló la programación');
  if (active) await liveCatalog(active.id, false);
}

async function regalos() {
  await call('catálogo público de regalos', 'GET', '/lives/gifts', {}, (r) => listData(r) && money(r.data.coinValueBs));
  if (tok.admin) {
    const types = await call('catálogo admin con platformPercentage', 'GET', '/admin/lives/gifts', { token: tok.admin },
      (r) => listData(r) && money(r.data.coinValueBs) && r.data.data.every((g) => money(g.platformPercentage)
        && Number(g.platformPercentage) >= 0 && Number(g.platformPercentage) <= 100));
    if (listData(types) && !types.data.data.length) skip('porcentaje de un tipo de regalo', 'GET /admin/lives/gifts', 'catálogo vacío');
  } else skip('catálogo con porcentaje de plataforma', 'GET /admin/lives/gifts', 'falta sesión admin');

  notes.cronRegalos = 'El cron semanal se eliminó y queda fuera de la batería API.';
  const path = '/lives/me/earnings';
  const withdraw = path + '/withdraw';
  if (!tok.store) return skip('ganancias y retiro', path, 'falta sesión de tienda');
  const opts = { token: tok.store };
  const earnings = await call('ganancias, saldo y mínimo de retiro', 'GET', path, opts, (r) => {
    const e = r.data;
    return r.status === 200 && money(e?.available) && money(e?.missingBs) && e.minimumBs === 1000
      && Number(e.available) >= 0 && Math.abs(Number(e.missingBs) - Math.max(1000 - Number(e.available), 0)) < 0.000001
      && typeof e.canWithdraw === 'boolean' && (Number(e.available) >= 1000 || !e.canWithdraw)
      && Array.isArray(e.byLive) && Array.isArray(e.payouts) && !has(e, 'nextPayoutAt');
  });
  const e = earnings.data;
  if (earnings.status !== 200 || !money(e?.available) || e.minimumBs !== 1000 || Number(e.available) >= 1000 || e.canWithdraw !== false) {
    return skip('retiro por debajo de 1.000 Bs', 'POST ' + withdraw, 'saldo disponible: ' + (e?.available ?? 'desconocido') + '; no se cumplen las condiciones para un retiro negativo seguro');
  }
  if (ctx.store?.sellerProfile?.hasBankAccount === false || e.payouts?.some((p) => ['PENDING', 'PROCESSING'].includes(p.status))) {
    return skip('retiro por debajo de 1.000 Bs', 'POST ' + withdraw, 'la validación bancaria o de retiro activo precede a la del mínimo');
  }
  await call('retiro inferior al mínimo devuelve 400 con 1.000 Bs', 'POST', withdraw, opts, errorIs(400, /al menos 1\.000 Bs/i));
}

const suites = { coordinada, lives, tienda, regalos };
const selection = process.argv.slice(2);
const names = selection.length === 0 ? Object.keys(suites) : selection[0].slice('--solo='.length).split(',');
if (selection.length > 1 || (selection.length && !selection[0].startsWith('--solo='))
    || names.some((name) => !has(suites, name))) {
  console.error('Uso: node e2e/e2e-entrega-2026-11-21.mjs [--solo=coordinada,lives,tienda,regalos]');
  process.exitCode = 2;
} else {
  const selected = [...new Set(names)];
  notes.supuestos = [
    'Se conserva la relación de seguimiento cuando el comprador ya seguía a la tienda antes de la prueba.',
    'Las mediciones de caché verifican respuestas repetidas y coherencia del contador; no usan latencia como prueba de HIT.',
    'La segunda emisión de stock se comprueba cancelando un QR sin pagar.',
    'El cron semanal de regalos fue retirado y queda fuera de la batería API.',
  ];
  for (suite of selected) {
    try {
      await auth('store');
      if (suite === 'regalos') await auth('admin');
      else await auth('buyer');
      await suites[suite]();
    } catch (error) {
      rec('excepción de la suite', '-', false, null, error.stack ?? String(error));
    } finally {
      for (const task of [...cleanup].reverse()) {
        try {
          await clean(task);
        } catch (error) {
          rec('excepción de limpieza: ' + task.caso, task.path, false, null, String(error));
        }
      }
      cleanup.length = 0;
    }
  }
  const sum = Object.fromEntries(selected.map((name) => [name, { OK: 0, Fallo: 0, 'Sin probar': 0 }]));
  for (const result of results) sum[result.suite][result.resultado]++;
  console.log('\nRESUMEN POR SUITE');
  console.table(sum);
  writeFileSync(join(tmpdir(), 'e2e-results-2026-11-21.json'), JSON.stringify({ sum, results, notes }, null, 2) + '\n');
  process.exitCode = results.some((r) => r.resultado === 'Fallo') ? 1 : 0;
}
