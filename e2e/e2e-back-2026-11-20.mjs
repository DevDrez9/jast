// E2E por API + Socket.IO del back de Jast (BackJast :4001 + microlive :4100).
// Uso: node e2e-back-2026-11-20.mjs   (SEED_TEST_PASSWORD opcional; por defecto la del seed)
// No imprime ni guarda la contraseña. Resultados en e2e-results-2026-11-20.json dentro de os.tmpdir()
import { createRequire } from 'node:module';
import { writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { randomUUID } from 'node:crypto';
const require = createRequire('C:/Proyectos/Jast/microlive/package.json');
const { io } = require('socket.io-client');

const BACK = process.env.E2E_BACK_URL || 'http://localhost:4000';
const LIVE = 'http://localhost:4100';
const PASS = process.env.SEED_TEST_PASSWORD || 'Jota12345!';
const ACC = { admin: '70000001', buyer: '70000002', store: '70000003', rider: '70000007' };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const results = [];
const notes = {};
const tok = {};
const ctx = {};

async function http(method, path, { token, body, base = BACK, headers = {} } = {}) {
  const t0 = performance.now();
  let status = 0, data = null, text = '';
  try {
    const res = await fetch(base + path, {
      method,
      headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}), ...headers },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: AbortSignal.timeout(60000),
    });
    status = res.status;
    text = await res.text();
    try { data = JSON.parse(text); } catch { data = text; }
  } catch (e) { data = { error: String(e) }; }
  return { status, data, ms: Math.round(performance.now() - t0) };
}

function rec(caso, endpoint, ok, ms, detail = '', status = '') {
  const r = { caso, endpoint, resultado: ok === null ? 'Sin probar' : ok ? 'OK' : 'Fallo', ms: ms ?? null, status, detalle: String(detail).slice(0, 400) };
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
  const msg = ok ? okDetail(r) : (typeof v === 'string' ? v + ' | ' : '') + JSON.stringify(r.data).slice(0, 300);
  rec(caso, `${method} ${path.split('?')[0]}${path.includes('?') ? '?…' : ''}`, ok, r.ms, msg, r.status);
  return r;
}
const arr = (d) => (Array.isArray(d) ? d : d?.data ?? d?.items ?? []);
const skip = (caso, endpoint, why) => rec(caso, endpoint, null, null, why);

// ------------------------------------------------------------------ 1. auth
async function login(name) {
  for (let i = 0; i < 3; i++) {
    const r = await http('POST', '/auth/login', { body: { phone: '+591' + ACC[name], password: PASS } });
    if (r.status === 429) { console.log('429 en login, espero 61 s'); await sleep(61000); continue; }
    return r;
  }
}
async function auth() {
  for (const name of Object.keys(ACC)) {
    const r = await login(name);
    const ok = r.status === 200 && !!r.data?.accessToken;
    if (ok) { tok[name] = r.data.accessToken; ctx[name] = r.data.user; }
    rec(`auth: login ${name} (${ACC[name]})`, 'POST /auth/login', ok, r.ms, ok ? `roles=${(r.data.user?.roles || []).join(',')}` : JSON.stringify(r.data).slice(0, 200), r.status);
    if (ok) {
      await call(`auth: /users/me ${name}`, 'GET', '/users/me', { token: tok[name] }, (x) => x.status === 200 && !!x.data?.id, (x) => `id=${x.data.id.slice(0, 8)} roles=${(x.data.roles || []).join(',')}`);
    }
  }
  await call('auth: sin token -> 401', 'GET', '/users/me', {}, (x) => x.status === 401, () => '401 correcto');
  await call('auth: token basura -> 401', 'GET', '/users/me', { token: 'abc.def.ghi' }, (x) => x.status === 401, () => '401 correcto');
}

// ------------------------------------------------------------------ 2. catálogo
async function catalog() {
  const b = tok.buyer;
  const list = await call('catálogo: lista productos', 'GET', '/products?limit=20', { token: b }, (r) => r.status === 200 && arr(r.data).length > 0, (r) => `${arr(r.data).length} items`);
  const items = arr(list.data);
  const withFlags = items.filter((p) => 'purchasable' in p && 'unavailableReason' in p).length;
  rec('catálogo: /products trae purchasable/unavailableReason', 'GET /products', withFlags === items.length && items.length > 0, null, `${withFlags}/${items.length} tarjetas con ambos campos`);
  const q = (items[0]?.title || 'polera').split(' ')[0];
  notes.q = q;
  const times = [], statuses = [];
  for (let i = 1; i <= 10; i++) {
    const r = await http('GET', `/products?q=${encodeURIComponent(q)}`, { token: b });
    times.push(r.ms); statuses.push(r.status);
    if (r.status !== 200) console.log('  busqueda', i, r.status, JSON.stringify(r.data).slice(0, 200));
    ctx.lastSearch = r;
  }
  const bad = statuses.filter((s) => s !== 200);
  rec(`catálogo: búsqueda q=${q} x10`, 'GET /products?q=', bad.length === 0, Math.max(...times), `estados=[${statuses.join(',')}] tiempos=[${times.join(',')}]ms ${bad.length ? 'ERRORES INTERMITENTES' : ''}`, bad.length ? bad.join('/') : 200);
  await call('catálogo: búsqueda sin resultados', 'GET', '/products?q=zzzzqxj', { token: b }, (r) => r.status === 200, (r) => `${arr(r.data).length} items`);
  const feat = await call('catálogo: home/featured', 'GET', '/home/featured', { token: b }, (r) => r.status === 200 && Array.isArray(r.data?.items), (r) => `type=${r.data.type} items=${r.data.items.length}`);
  const fi = feat.data?.items || [];
  const ff = fi.filter((p) => 'purchasable' in p && 'unavailableReason' in p).length;
  rec('catálogo: featured trae purchasable/unavailableReason en cada tarjeta', 'GET /home/featured', fi.length > 0 && ff === fi.length, null, `${ff}/${fi.length} tarjetas`);
  ctx.products = items;
  const first = items[0];
  if (first) await call('catálogo: detalle producto', 'GET', `/products/${first.id}`, { token: b }, (r) => r.status === 200 && r.data?.id === first.id && 'purchasable' in r.data, (r) => `stockAvailable=${r.data.stockAvailable} purchasable=${r.data.purchasable}`);
}

// ------------------------------------------------------------------ 3. compradora
async function buyerFlow() {
  const b = tok.buyer, s = tok.store;
  if (!b || !s) return skip('compradora: flujo', '-', 'falta token buyer/store');
  // producto de la tienda 70000003
  const mine = await call('tienda: mis productos (para elegir uno)', 'GET', '/products/mine?limit=50', { token: s }, (r) => r.status === 200, (r) => `${arr(r.data).length} items`);
  const myProds = arr(mine.data).filter((p) => (p.stockAvailable ?? p.stock ?? 1) > 1 && p.purchasable !== false);
  ctx.storeProducts = myProds;
  const addrs = arr((await http('GET', '/users/me/addresses', { token: b })).data);
  const addr = addrs.find((a) => a.isDefault && !a.needsUpdate) || addrs.find((a) => !a.needsUpdate) || addrs[0];
  ctx.addr = addr;
  if (!addr || !myProds.length) return skip('compradora: flujo', '-', `sin dirección (${addrs.length}) o sin productos de la tienda (${myProds.length})`);
  const prod = myProds[0];
  ctx.prod = prod;
  const before = (await http('GET', `/products/${prod.id}`, { token: b })).data;
  ctx.stockBefore = before.stockAvailable ?? before.stock;
  const size = before.sizes?.length ? before.sizes[0] : undefined;
  ctx.size = size;
  const orderBody = (extra = {}) => ({ productId: prod.id, quantity: 1, addressId: addr.id, ...(size ? { size } : {}), ...extra });

  // carrito
  await call('compradora: carrito vacío/inicial', 'GET', '/cart', { token: b }, (r) => r.status === 200, (r) => `items=${r.data.items?.length}`);
  const add = await call('compradora: agregar al carrito', 'POST', '/cart/items', { token: b, body: { productId: prod.id, quantity: 1, ...(size ? { size } : {}) } }, (r) => r.status < 300, () => 'ok');
  await call('compradora: carrito con item', 'GET', '/cart', { token: b }, (r) => r.status === 200 && r.data.items?.length >= 1, (r) => `items=${r.data.items.length}`);
  const cq = await call('compradora: cotizar carrito', 'POST', '/cart/quote', { token: b, body: { addressId: addr.id } }, (r) => r.status === 200, (r) => JSON.stringify(r.data).slice(0, 150));
  // limpiar carrito para no duplicar con compra directa
  const cart = (await http('GET', '/cart', { token: b })).data;
  for (const it of cart.items || []) await http('DELETE', `/cart/items/${it.id}`, { token: b });
  await call('compradora: carrito limpio tras borrar', 'GET', '/cart', { token: b }, (r) => r.status === 200 && (r.data.items?.length ?? 0) === 0, () => 'vacío');

  // quotes
  const qs = await call('compradora: quote estándar', 'POST', '/orders/quote', { token: b, body: orderBody({ deliveryType: 'STANDARD' }) }, (r) => r.status === 200 || r.status === 201, (r) => `canCheckout=${r.data.canCheckout} total=${r.data.total ?? r.data.grandTotal} errors=${JSON.stringify(r.data.errors || [])}`);
  const qp = await call('compradora: quote prioritario', 'POST', '/orders/quote', { token: b, body: orderBody({ deliveryType: 'PRIORITY' }) }, (r) => r.status === 200 || r.status === 201, (r) => `canCheckout=${r.data.canCheckout} deliveryError=${r.data.deliveryError ?? ''} opts=${JSON.stringify(r.data.deliveryOptions)}`.slice(0, 300));
  notes.priorityQuote = { canCheckout: qp.data?.canCheckout, deliveryError: qp.data?.deliveryError, deliveryOptions: qp.data?.deliveryOptions };
  notes.standardQuote = { canCheckout: qs.data?.canCheckout, errors: qs.data?.errors };

  // checkout / orden
  const ord = await call('compradora: POST /orders (comprar ahora)', 'POST', '/orders', { token: b, body: orderBody({ deliveryType: 'STANDARD' }) }, (r) => r.status === 201 || r.status === 200, (r) => `orden=${(r.data.order?.id || r.data.id || '').slice(0, 8)} intent=${r.data.paymentIntent?.id ? 'si' : 'no'}`);
  const orderId = ord.data?.order?.id || ord.data?.orders?.[0]?.id || ord.data?.id;
  const intentId = ord.data?.paymentIntent?.id || ord.data?.paymentIntentId;
  ctx.orderId = orderId; ctx.orderRaw = ord.data;
  if (ord.status >= 300) { notes.orderFail = ord.data; return; }
  const stockMid = (await http('GET', `/products/${prod.id}`, { token: b })).data.stockAvailable;
  rec('compradora: stock se reserva al crear la orden', 'GET /products/:id', null, null, `stock antes=${ctx.stockBefore}, tras crear orden=${stockMid} (informativo)`);
  if (!intentId) return skip('compradora: pago simulado', 'POST /dev/payments/:id/confirm', 'la orden no trajo paymentIntent.id: ' + JSON.stringify(Object.keys(ord.data)));
  const pay = await call('compradora: pago simulado', 'POST', `/dev/payments/${intentId}/confirm`, { token: b }, (r) => r.status === 200 || r.status === 201, (r) => JSON.stringify(r.data).slice(0, 150));
  await sleep(800);
  const det = await call('compradora: detalle orden pagada', 'GET', `/orders/${orderId}`, { token: b }, (r) => r.status === 200 && r.data.paymentStatus === 'HELD_IN_ESCROW', (r) => `payment=${r.data.paymentStatus} delivery=${r.data.deliveryStatus}`);
  const after = (await http('GET', `/products/${prod.id}`, { token: b })).data;
  ctx.stockAfter = after.stockAvailable ?? after.stock;
  rec('compradora: el stock baja tras la compra', 'GET /products/:id', ctx.stockAfter === ctx.stockBefore - 1, null, `antes=${ctx.stockBefore} despues=${ctx.stockAfter}`);
  await call('compradora: PIN de entrega', 'GET', `/orders/${orderId}/delivery-code`, { token: b }, (r) => r.status === 200, (r) => `claves=${Object.keys(r.data).join(',')}`);
  await call('compradora: mis compras', 'GET', '/orders/my-purchases', { token: b }, (r) => r.status === 200, (r) => `${arr(r.data).length} items`);
  const nt = await call('compradora: notificaciones', 'GET', '/notifications/history?limit=10', { token: b }, (r) => r.status === 200, (r) => `titulos=${arr(r.data).slice(0, 4).map((n) => n.title).join(' | ')}`);
  const hasPay = arr(nt.data).some((n) => /pag|pedido|compra/i.test(n.title + n.body));
  rec('compradora: notificación del pedido/pago', 'GET /notifications/history', hasPay, null, hasPay ? 'hay notificación relacionada' : 'no se vio notificación de pedido/pago en las 10 últimas');
  // chat
  const cs = await call('compradora: abrir chat por producto', 'POST', '/chat/sessions', { token: b, body: { productId: prod.id } }, (r) => r.status < 300 && !!r.data?.id, (r) => `session=${r.data.id.slice(0, 8)}`);
  if (cs.data?.id) {
    await call('compradora: enviar mensaje chat', 'POST', `/chat/sessions/${cs.data.id}/messages`, { token: b, body: { content: 'Hola, prueba E2E' } }, (r) => r.status < 300, () => 'ok');
    await call('compradora: leer mensajes chat', 'GET', `/chat/sessions/${cs.data.id}/messages`, { token: b }, (r) => r.status === 200, (r) => `${arr(r.data).length} mensajes`);
    ctx.chatId = cs.data.id;
  }
  await call('compradora: no-leídos chat', 'GET', '/chat/unread-count', { token: b }, (r) => r.status === 200, (r) => JSON.stringify(r.data));
}

// ------------------------------------------------------------------ 4. tienda
async function storeFlow() {
  const s = tok.store;
  if (!s) return skip('tienda', '-', 'sin token');
  const sales = await call('tienda: my-sales', 'GET', '/orders/my-sales', { token: s }, (r) => r.status === 200, (r) => `${arr(r.data).length} ventas`);
  await call('tienda: my-sales/summary', 'GET', '/orders/my-sales/summary', { token: s }, (r) => r.status === 200, (r) => JSON.stringify(r.data).slice(0, 200));
  const oid = ctx.orderId || arr(sales.data)[0]?.id;
  if (!oid) return skip('tienda: detalle/ready/etiqueta', '-', 'no hay orden');
  await call('tienda: detalle de venta', 'GET', `/orders/${oid}`, { token: s }, (r) => r.status === 200, (r) => `payment=${r.data.paymentStatus} delivery=${r.data.deliveryStatus}`);
  await call('tienda: marcar listo', 'PATCH', `/orders/${oid}/ready`, { token: s }, (r) => r.status === 200 || r.status === 201, (r) => `delivery=${r.data.deliveryStatus ?? JSON.stringify(r.data).slice(0, 80)}`);
  const lb = await call('tienda: etiqueta', 'GET', `/orders/${oid}/label`, { token: s }, (r) => r.status === 200 && !!r.data.labelSvg, (r) => `claves=${Object.keys(r.data).join(',')}`);
  const po = await call('tienda: mis payouts', 'GET', '/payments/my-payouts', { token: s }, (r) => r.status === 200, (r) => JSON.stringify(r.data).slice(0, 200));
  notes.payouts = JSON.stringify(po.data).slice(0, 300);
}

// ------------------------------------------------------------------ 5. admin
async function adminFlow() {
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
  const nt = await call('admin: notificaciones (historial 50)', 'GET', '/notifications/history?limit=50', { token: a }, (r) => r.status === 200, (r) => `${arr(r.data).length} notif`);
  const list = arr(nt.data);
  const venc = list.filter((n) => /vencid/i.test(n.title));
  const byDay = {};
  for (const n of venc) { const d = String(n.createdAt).slice(0, 10); byDay[d] = (byDay[d] || 0) + 1; }
  const maxPerDay = Math.max(0, ...Object.values(byDay));
  rec('admin: prioritarios vencidos = 1 aviso (resumen) por día, no uno por envío', 'GET /notifications/history', maxPerDay <= 1, null, `avisos vencidos en las últimas 50: ${venc.length}; por día=${JSON.stringify(byDay)}; títulos distintos=${[...new Set(venc.map((n) => n.title))].join(' | ')}`);
  notes.adminNotifTitles = list.slice(0, 15).map((n) => `${String(n.createdAt).slice(0, 16)} ${n.title}`);
}

// ------------------------------------------------------------------ 6. repartidor
async function riderFlow() {
  const t = tok.rider;
  if (!t) return skip('repartidor', '-', 'sin token');
  const runs = await call('repartidor: /delivery/runs', 'GET', '/delivery/runs', { token: t }, (r) => r.status === 200 && Array.isArray(r.data), (r) => `${r.data.length} rutas`);
  const rs = Array.isArray(runs.data) ? runs.data : [];
  const withBoth = rs.filter((x) => 'canStart' in x && 'queuePosition' in x).length;
  if (rs.length) rec('repartidor: runs traen canStart y queuePosition', 'GET /delivery/runs', withBoth === rs.length, null, `${withBoth}/${rs.length}; claves=${Object.keys(rs[0]).join(',')}`);
  else rec('repartidor: runs traen canStart y queuePosition', 'GET /delivery/runs', null, null, 'el repartidor no tiene rutas activas: no se puede comprobar. Claves esperadas no verificables');
  await call('repartidor: /delivery/runs?all=true', 'GET', '/delivery/runs?all=true', { token: t }, (r) => r.status === 200, (r) => `${r.data.length} rutas`);
  await call('repartidor: mis turnos', 'GET', '/delivery/shifts', { token: t }, (r) => r.status === 200 || r.status === 404, (r) => `claves=${Object.keys(r.data || {}).join(',')}`);
  await call('repartidor: envíos', 'GET', '/delivery/shipments', { token: t }, (r) => r.status === 200, (r) => `${arr(r.data).length}`);
}

// ------------------------------------------------------------------ 7. lives
function connect(token, label) {
  return new Promise((resolve) => {
    const sock = io(LIVE, { auth: { token }, transports: ['websocket'], reconnection: false });
    const ev = [];
    sock.onAny((name, payload) => ev.push({ name, payload, t: Date.now() }));
    const to = setTimeout(() => resolve({ sock, ev, ok: false, why: 'timeout 8s sin live.state' }), 8000);
    sock.on('live.state', () => { clearTimeout(to); resolve({ sock, ev, ok: true }); });
    sock.on('connect_error', (e) => { clearTimeout(to); resolve({ sock, ev, ok: false, why: 'connect_error ' + e.message }); });
    sock.on('disconnect', (r) => ev.push({ name: '__disconnect', payload: r }));
  });
}
const emitAck = (sock, name, data) => new Promise((res) => { const to = setTimeout(() => res({ timeout: true }), 5000); sock.emit(name, data, (a) => { clearTimeout(to); res(a); }); });
const waitEv = async (ev, name, pred = () => true, ms = 4000) => { const end = Date.now() + ms; while (Date.now() < end) { const f = ev.find((e) => e.name === name && pred(e.payload)); if (f) return f; await sleep(100); } return null; };

async function livesFlow() {
  const s = tok.store, b = tok.buyer, a = tok.admin;
  if (!s || !b) return skip('lives', '-', 'faltan tokens');
  const prods = (ctx.storeProducts?.length ? ctx.storeProducts : arr((await http('GET', '/products/mine?limit=20', { token: s })).data)).slice(0, 3);
  const cr = await call('lives: crear live (tienda)', 'POST', '/lives', { token: s, body: { title: 'E2E live ' + new Date().toISOString().slice(11, 19), description: 'prueba e2e', productIds: prods.slice(0, 2).map((p) => p.id) } }, (r) => r.status < 300 && !!r.data?.id, (r) => `id=${r.data.id.slice(0, 8)} status=${r.data.status}`);
  const liveId = cr.data?.id;
  if (!liveId) return;
  ctx.liveId = liveId;
  const pid = ctx.prod?.id || prods[0]?.id;
  await call('lives: agregar catálogo (PUT products)', 'PUT', `/lives/${liveId}/products`, { token: s, body: { items: prods.map((p, i) => ({ productId: p.id, sortOrder: i })) } }, (r) => r.status < 300, (r) => `claves=${Object.keys(r.data || {}).join(',')}`);
  const st = await call('lives: start', 'POST', `/lives/${liveId}/start`, { token: s }, (r) => r.status < 300 && !!r.data?.publish, (r) => `status=${r.data.status} publishKeys=${Object.keys(r.data.publish || {}).join(',')}`);
  const feed = await call('lives: feed GET /lives', 'GET', '/lives', { token: b }, (r) => r.status === 200 && arr(r.data).some((l) => l.id === liveId), (r) => `${arr(r.data).length} lives; está el mío`);
  const rec1 = await call('lives: detalle del live', 'GET', `/lives/${liveId}`, { token: b }, (r) => r.status === 200, (r) => `status=${r.data.status} viewers=${r.data.viewerCount ?? r.data.viewers ?? '?'}`);
  const join = await call('lives: join (compradora)', 'POST', `/lives/${liveId}/join`, { token: b }, (r) => r.status < 300 && !!r.data?.token, (r) => `canInteract=${r.data.canInteract} wsUrl=${r.data.wsUrl} playback=${!!r.data.playbackUrl}`);
  const viewerToken = join.data?.token;
  const wsUrl = join.data?.wsUrl && join.data.wsUrl.startsWith('ws') ? join.data.wsUrl.replace(/^ws/, 'http') : LIVE;
  notes.joinWsUrl = join.data?.wsUrl;
  if (join.data?.wsUrl && !/localhost:4100/.test(join.data.wsUrl)) notes.joinWsUrlNote = 'wsUrl de join no apunta a localhost:4100: ' + join.data.wsUrl;
  // sockets
  let vs = null, ps = null;
  if (viewerToken) {
    vs = await connect(viewerToken, 'viewer');
    rec('lives: socket espectador conecta y recibe live.state', 'WS microlive', vs.ok, null, vs.ok ? 'live.state recibido' : vs.why);
  }
  const pubTok = st.data?.publish?.token;
  if (pubTok) {
    ps = await connect(pubTok, 'publisher');
    rec('lives: socket tienda (PUBLISHER) conecta', 'WS microlive', ps.ok, null, ps.ok ? 'ok' : ps.why);
  }
  if (vs?.ok) {
    const ack = await emitAck(vs.sock, 'comment.send', { text: 'Hola desde E2E', clientId: randomUUID() });
    rec('lives: comment.send (ack)', 'WS comment.send', ack?.ok === true, null, JSON.stringify(ack));
    const cn = await waitEv(vs.ev, 'comment.new');
    rec('lives: llega comment.new', 'WS comment.new', !!cn, null, cn ? JSON.stringify(cn.payload).slice(0, 150) : 'no llegó en 4 s; eventos=' + [...new Set(vs.ev.map((e) => e.name))].join(','));
    const la = await emitAck(vs.sock, 'like.send', { count: 3 });
    rec('lives: like.send (ack)', 'WS like.send', la?.ok === true, null, JSON.stringify(la));
    const lb = await waitEv(vs.ev, 'like.burst', () => true, 5000);
    rec('lives: llega like.burst', 'WS like.burst', !!lb, null, lb ? JSON.stringify(lb.payload).slice(0, 150) : 'no llegó en 5 s (¿es por lotes?); eventos=' + [...new Set(vs.ev.map((e) => e.name))].join(','));
  }
  // regalo
  const w0 = await call('lives: wallet antes', 'GET', '/coins/wallet', { token: b }, (r) => r.status === 200, (r) => `balance=${r.data.balance}`);
  const gifts = await call('lives: catálogo de regalos', 'GET', '/lives/gifts', { token: b }, (r) => r.status === 200 && arr(r.data).length > 0, (r) => `${arr(r.data).length} regalos`);
  const g = arr(gifts.data).filter((x) => (x.coins ?? x.price ?? 0) <= (w0.data?.balance ?? 0)).sort((x, y) => (x.coins ?? x.price ?? 0) - (y.coins ?? y.price ?? 0))[0] || arr(gifts.data)[0];
  if (g) {
    const gr = await call('lives: enviar regalo', 'POST', `/lives/${liveId}/gifts`, { token: b, body: { giftTypeId: g.id, quantity: 1, clientRequestId: 'e2e-' + randomUUID() } }, (r) => r.status < 300, (r) => JSON.stringify(r.data).slice(0, 200));
    const w1 = await call('lives: wallet después', 'GET', '/coins/wallet', { token: b }, (r) => r.status === 200, (r) => `balance=${r.data.balance}`);
    const cost = g.coins ?? g.price;
    rec('lives: el saldo baja por el regalo', 'GET /coins/wallet', w0.data.balance - w1.data.balance === cost, null, `antes=${w0.data.balance} despues=${w1.data.balance} costo regalo=${cost}`);
    if (vs?.ok) { const gs = await waitEv(vs.ev, 'gift.sent'); rec('lives: llega gift.sent por socket', 'WS gift.sent', !!gs, null, gs ? JSON.stringify(gs.payload).slice(0, 150) : 'no llegó'); }
    // duplicado
    const cid = 'e2e-dup-' + randomUUID();
    const d1 = await http('POST', `/lives/${liveId}/gifts`, { token: b, body: { giftTypeId: g.id, clientRequestId: cid } });
    const d2 = await http('POST', `/lives/${liveId}/gifts`, { token: b, body: { giftTypeId: g.id, clientRequestId: cid } });
    rec('lives: regalo duplicado (mismo clientRequestId) no descuenta dos veces', 'POST /lives/:id/gifts', d1.status < 300 && d2.status < 300 && d2.data?.duplicate === true, d2.ms, `d1=${d1.status} d2=${d2.status} duplicate=${d2.data?.duplicate}`, d2.status);
  } else skip('lives: regalo', 'POST /lives/:id/gifts', 'no hay regalos');
  // regalo a propio live: tienda
  // pin
  if (pid) {
    const pin = await call('lives: fijar producto', 'POST', `/lives/${liveId}/pin`, { token: s, body: { productId: prods[0].id } }, (r) => r.status < 300, (r) => JSON.stringify(r.data).slice(0, 120));
    if (vs?.ok) { const pe = await waitEv(vs.ev, 'product.pinned'); rec('lives: llega product.pinned por socket', 'WS product.pinned', !!pe, null, pe ? JSON.stringify(pe.payload).slice(0, 150) : 'no llegó'); }
  }
  // compra con liveId
  if (ctx.addr && prods[0]) {
    const p0 = prods[0];
    const pd0 = (await http('GET', `/products/${p0.id}`, { token: b })).data; const size = pd0?.sizes?.length ? pd0.sizes[0] : undefined;
    const body = { productId: p0.id, quantity: 1, addressId: ctx.addr.id, ...(size ? { size } : {}), liveId };
    const q = await call('lives: quote con liveId', 'POST', '/orders/quote', { token: b, body }, (r) => r.status < 300, (r) => `canCheckout=${r.data.canCheckout} errors=${JSON.stringify(r.data.errors || [])}`);
    const po = await call('lives: compra con liveId', 'POST', '/orders', { token: b, body }, (r) => r.status < 300, (r) => `orden=${(r.data.order?.id || r.data.id || '').slice(0, 8)}`);
    const intent = po.data?.paymentIntent?.id;
    const oid = po.data?.order?.id || po.data?.orders?.[0]?.id || po.data?.id || po.data?.orderId; notes.liveOrderKeys = Object.keys(po.data || {});
    ctx.liveOrderId = oid;
    if (intent) {
      await call('lives: pago simulado de la compra del live', 'POST', `/dev/payments/${intent}/confirm`, { token: b }, (r) => r.status < 300, () => 'ok');
      await sleep(600);
      const od = await http('GET', `/orders/${oid}`, { token: b });
      rec('lives: la orden queda ligada al live', 'GET /orders/:id', od.data?.liveId === liveId || od.data?.live?.id === liveId, od.ms, `liveId=${od.data?.liveId ?? od.data?.live?.id ?? 'ausente'}; claves=${Object.keys(od.data || {}).slice(0, 25).join(',')}`, od.status);
      if (vs?.ok) { const op = await waitEv(vs.ev, 'order.purchased', () => true, 3000); rec('lives: llega order.purchased por socket', 'WS order.purchased', !!op, null, op ? JSON.stringify(op.payload).slice(0, 150) : 'no llegó'); }
    }
  }
  // moderación
  const uid = ctx.buyer?.id;
  if (uid) {
    await call('lives: mute espectador', 'POST', `/lives/${liveId}/moderation`, { token: s, body: { userId: uid, action: 'MUTE' } }, (r) => r.status < 300, () => 'ok');
    const mm = await waitEv(vs?.ev || [], 'moderation.muted');
    rec('lives: llega moderation.muted al mutear', 'WS moderation.muted', !!mm, null, mm ? JSON.stringify(mm.payload) : 'no llegó');
    if (vs?.ok) {
      const ack = await emitAck(vs.sock, 'comment.send', { text: 'mensaje mutado', clientId: randomUUID() });
      rec('lives: comentario bloqueado mientras está muteado', 'WS comment.send', ack?.ok === false, null, JSON.stringify(ack));
    }
    const nBefore = (vs?.ev || []).filter((e) => e.name === 'moderation.muted').length;
    await call('lives: unmute espectador', 'POST', `/lives/${liveId}/moderation`, { token: s, body: { userId: uid, action: 'UNMUTE' } }, (r) => r.status < 300, () => 'ok');
    await sleep(2500);
    const evs = (vs?.ev || []).filter((e) => e.name === 'moderation.muted');
    const unm = evs.slice(nBefore).find((e) => e.payload?.muted === false);
    rec('lives: al desmutear llega moderation.muted con muted:false', 'WS moderation.muted', !!unm, null, unm ? JSON.stringify(unm.payload) : `NO llegó evento al desmutear (eventos muted nuevos=${evs.length - nBefore}); payload del mute=${JSON.stringify(mm?.payload)}`);
    if (vs?.ok) {
      const ack2 = await emitAck(vs.sock, 'comment.send', { text: 'ya puedo hablar', clientId: randomUUID() });
      rec('lives: puede comentar tras desmutear', 'WS comment.send', ack2?.ok === true, null, JSON.stringify(ack2));
    }
  }
  // media token
  if (viewerToken) await call('lives: microlive /v1/media/token (viewer)', 'POST', '/v1/media/token', { base: LIVE, token: viewerToken }, (r) => r.status === 200, (r) => `claves=${Object.keys(r.data).join(',')}`);
  await call('lives: microlive /v1/media/token sin token -> 401', 'POST', '/v1/media/token', { base: LIVE }, (r) => r.status === 401, () => '401 correcto');
  // fin
  const gsum = await call('lives: resumen de regalos', 'GET', `/lives/${liveId}/gifts/summary`, { token: s }, (r) => r.status === 200, (r) => JSON.stringify(r.data).slice(0, 200));
  const end = await call('lives: end', 'POST', `/lives/${liveId}/end`, { token: s, body: {} }, (r) => r.status < 300, (r) => `status=${r.data.status} claves=${Object.keys(r.data).join(',')}`);
  if (vs?.ok) { const le = await waitEv(vs.ev, 'live.ended', () => true, 3000) || await waitEv(vs.ev, 'live.ending', () => true, 500); rec('lives: socket recibe fin del live', 'WS live.ended', !!le, null, le ? le.name : 'eventos=' + [...new Set(vs.ev.map((e) => e.name))].join(',')); }
  const fin = await call('lives: estadísticas (detalle live terminado)', 'GET', `/lives/${liveId}`, { token: s }, (r) => r.status === 200, (r) => JSON.stringify(r.data.stats ?? r.data).slice(0, 300));
  notes.liveStats = JSON.stringify(fin.data?.stats ?? {}).slice(0, 400);
  const mine = await call('lives: GET /lives/me', 'GET', '/lives/me', { token: s }, (r) => r.status === 200, (r) => `${arr(r.data).length} lives`);
  const ea = await call('lives: GET /lives/me/earnings', 'GET', '/lives/me/earnings', { token: s }, (r) => r.status === 200, (r) => `claves=${Object.keys(r.data).join(',')}`);
  const e = ea.data || {};
  const hasNext = 'nextPayoutAt' in e;
  const rows = e.sales?.byLive ?? e.lives ?? e.byLive ?? e.items ?? e.data;
  const hasSales = Array.isArray(rows) && rows.length > 0 && rows.some((x) => 'salesTotal' in x || 'sales' in x || 'salesAmount' in x || 'orders' in x || 'ordersCount' in x || 'salesCount' in x);
  rec('lives: earnings trae nextPayoutAt', 'GET /lives/me/earnings', hasNext, null, `nextPayoutAt=${JSON.stringify(e.nextPayoutAt)}`);
  rec('lives: earnings trae ventas por live', 'GET /lives/me/earnings', hasSales, null, `claves por live=${Array.isArray(rows) && rows[0] ? Object.keys(rows[0]).join(',') : 'sin lista de lives'}; json=${JSON.stringify(e).slice(0, 350)}`);
  notes.earnings = JSON.stringify(e).slice(0, 600);
  for (const x of [vs, ps]) try { x?.sock?.close(); } catch {}
}

// ------------------------------------------------------------------ main
const steps = [auth, catalog, buyerFlow, storeFlow, adminFlow, riderFlow, livesFlow];
for (const f of steps) {
  try { await f(); } catch (e) { rec(`EXCEPCIÓN del script en ${f.name}`, '-', false, null, e.stack || String(e)); }
}
const sum = { OK: 0, Fallo: 0, 'Sin probar': 0 };
for (const r of results) sum[r.resultado]++;
console.log('\nRESUMEN', sum);
writeFileSync(join(tmpdir(), 'e2e-results-2026-11-20.json'), JSON.stringify({ sum, results, notes }, null, 1));
process.exit(0);
