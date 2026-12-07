import { randomUUID } from 'node:crypto';
import { writeFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';
import { arr } from './modules/core.mjs';

const back = process.env.E2E_BACK_URL || 'http://localhost:4000';
const image = process.env.E2E_IMAGE_URL || 'http://localhost:3003';
const live = process.env.E2E_LIVE_URL || 'http://localhost:4100';
const roles = { buyer: '70000002', store: '70000003', admin: '70000001' };
const names = { a: 'Público', b: 'Comprador', c: 'Tienda/admin', d: 'Escrituras', e: 'ImgeJast', f: 'Microlive' };
const ok = (status) => status >= 200 && status < 300;
const failed = (status) => status === 0 || status >= 500;

function options(args) {
  const config = {
    escenarios: Object.keys(names),
    etapas: [10, 50, 100, 200],
    duracion: 30,
    json: join(tmpdir(), 'jota-carga-' + randomUUID() + '.json'),
  };
  const seen = new Set();
  for (const arg of args) {
    const match = /^--(escenarios|etapas|duracion|json)=(.+)$/.exec(arg);
    if (!match || seen.has(match[1])) throw new Error('Argumento inválido: ' + arg);
    const [, key, value] = match;
    seen.add(key);
    if (key === 'json') config.json = resolve(value);
    if (key === 'escenarios') {
      config.escenarios = value.split(',');
      if (config.escenarios.some((id) => !Object.hasOwn(names, id))) throw new Error('Escenarios válidos: a,b,c,d,e,f');
    }
    if (key === 'etapas') {
      config.etapas = value.split(',').map(Number);
      if (!/^\d+(,\d+)*$/.test(value) || config.etapas.some((n) => !Number.isSafeInteger(n) || n < 1)) {
        throw new Error('--etapas requiere enteros positivos separados por comas');
      }
    }
    if (key === 'duracion') {
      config.duracion = Number(value);
      if (!Number.isFinite(config.duracion) || config.duracion <= 0) throw new Error('--duracion debe ser positiva');
    }
  }
  config.socketStages = seen.has('etapas') ? config.etapas : [10, 50, 200];
  return config;
}

async function request(path, { base = back, method = 'GET', token, body, json = false } = {}) {
  const start = performance.now();
  let status = 0;
  try {
    const res = await fetch(base + path, {
      method,
      redirect: 'manual',
      signal: AbortSignal.timeout(10_000),
      headers: {
        ...(token ? { authorization: 'Bearer ' + token } : {}),
        ...(body === undefined ? {} : { 'content-type': 'application/json' }),
      },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    status = res.status;
    let data;
    if (json) {
      const content = await res.text();
      try { data = JSON.parse(content); } catch { /* A non-JSON response still has an HTTP status. */ }
    } else if (res.body) {
      for await (const chunk of res.body) { /* Drain the response for connection reuse. */ }
    }
    return { status, ms: performance.now() - start, data };
  } catch (error) {
    return { status, network: true, ms: performance.now() - start, error: error.cause?.code ?? error.name };
  }
}

function metrics() {
  return { latencies: [], byStatus: {}, errors: {}, throttled: 0, serverErrors: 0, networkErrors: 0 };
}

function record(stats, result) {
  stats.latencies.push(result.ms);
  if (result.status) {
    stats.byStatus[result.status] = (stats.byStatus[result.status] ?? 0) + 1;
    if (result.status === 429) stats.throttled++;
    if (result.status >= 500) stats.serverErrors++;
  }
  if (result.network) {
    stats.networkErrors++;
    stats.errors[result.error] = (stats.errors[result.error] ?? 0) + 1;
  }
}

function summarize(stats, seconds) {
  const { latencies, ...counts } = stats;
  latencies.sort((a, b) => a - b);
  const percentile = (p) => latencies.length ? +latencies[Math.ceil(p * latencies.length) - 1].toFixed(2) : null;
  const byClass = { '1xx': 0, '2xx': 0, '3xx': 0, '4xx': 0, '5xx': 0 };
  for (const [status, count] of Object.entries(stats.byStatus)) byClass[Math.floor(status / 100) + 'xx'] += count;
  return {
    ...counts, byClass, seconds: +seconds.toFixed(3), requests: latencies.length,
    rps: seconds > 0 ? +(latencies.length / seconds).toFixed(2) : 0,
    p50: percentile(0.5), p95: percentile(0.95), p99: percentile(0.99),
  };
}

async function connectStage(io, token, users, holdSeconds, stats) {
  const sockets = [];
  let connected = 0;
  let dropped = 0;
  try {
    await Promise.all(Array.from({ length: users }, () => new Promise((done) => {
      const start = performance.now();
      const socket = io(live, {
        auth: { token }, transports: ['websocket'], reconnection: false, forceNew: true, timeout: 8000,
      });
      sockets.push(socket);
      const fail = (error) => {
        clearTimeout(timer);
        record(stats, { status: 0, network: true, ms: performance.now() - start, error: error.message });
        socket.disconnect();
        done();
      };
      const timer = setTimeout(() => fail(new Error('socket handshake timeout')), 10_000);
      socket.once('connect', () => {
        clearTimeout(timer);
        socket.off('connect_error', fail);
        connected++;
        stats.latencies.push(performance.now() - start);
        socket.once('disconnect', () => dropped++);
        done();
      });
      socket.once('connect_error', fail);
    })));
    if (connected) await sleep(holdSeconds * 1000);
    stats.networkErrors += dropped;
    if (dropped) stats.errors.disconnect = dropped;
    return { attempted: users, connected, dropped, heldSeconds: connected ? holdSeconds : 0 };
  } finally {
    for (const socket of sockets) socket.disconnect();
  }
}

async function run(config) {
  const { escenarios, etapas, duracion, socketStages } = config;
  const selected = (id) => escenarios.includes(id);
  const tokens = {};
  const setup = [];
  const stages = [];
  const skipped = [];
  let failure = false;
  const note = (id, reason) => {
    skipped.push({ scenario: id, reason });
    console.log(`[${id}] ${reason}`);
  };
  async function probe(label, path, opts) {
    const result = await request(path, opts);
    setup.push({ label, status: result.status, ms: result.ms, error: result.error });
    failure ||= failed(result.status) || !!result.network;
    return result;
  }

  for (const [role, phone] of Object.entries(roles)) {
    const login = await probe('login ' + role, '/auth/login', {
      method: 'POST', json: true,
      body: { phone: '+591' + phone, password: process.env.SEED_TEST_PASSWORD || 'Jota12345!' },
    });
    if (ok(login.status)) tokens[role] = login.data?.accessToken ?? login.data?.access_token ?? login.data?.token;
    if (!tokens[role]) console.log(`[login] ${role}: HTTP ${login.status}, sin token`);
  }

  const get = (path, opts) => (send) => send(path, opts);
  const buyer = { token: tokens.buyer };
  const readMixes = {
    a: ['/config', '/health', '/home/featured', '/products?q=polera', '/categories', '/lives?status=LIVE'].map((path) => get(path)),
    b: tokens.buyer ? ['/cart', '/notifications/history', '/chat/unread-count', '/orders/my-purchases',
      '/users/me/favorites'].map((path) => get(path, buyer)) : [],
    c: [
      ...(tokens.store ? [get('/products/mine', { token: tokens.store })] : []),
      ...(tokens.admin ? ['/support/stats', '/admin/orders'].map((path) => get(path, { token: tokens.admin })) : []),
    ],
    e: [get('/', { base: image })],
  };
  if (selected('b') && !tokens.buyer) note('b', 'Falta el token buyer.');
  if (selected('c') && (!tokens.store || !tokens.admin)) note('c', 'Se omiten las rutas de los roles sin token.');

  if (selected('a') || selected('e')) {
    const catalog = await probe('catálogo público', '/products?limit=50', { json: true });
    const products = arr(catalog.data);
    if (selected('a')) {
      if (products[0]?.id) readMixes.a.push(get('/products/' + encodeURIComponent(products[0].id)));
      else note('a', 'Sin producto público para medir el detalle.');
    }
    if (selected('e')) {
      const candidates = [process.env.E2E_CARGA_UPLOAD, ...products.map((p) => p.imageUrl)];
      for (const candidate of candidates.filter(Boolean)) {
        let url;
        try { url = new URL(candidate, image); } catch { continue; }
        if (url.origin !== image || !url.pathname.startsWith('/uploads/')) continue;
        const result = await probe('archivo público ImgeJast', url.pathname, { base: image });
        if (result.status === 200 && !result.network) {
          readMixes.e.push(get(url.pathname, { base: image }));
          break;
        }
      }
      if (readMixes.e.length === 1) note('e', 'Sin archivo público local. Define E2E_CARGA_UPLOAD para medir /uploads.');
    }
  }

  let fixture;
  let chatPath;
  const runId = randomUUID();
  if (selected('d') && tokens.buyer && tokens.store) {
    const cart = await probe('carrito inicial', '/cart', { ...buyer, json: true });
    const inventory = await probe('inventario seed', '/products/mine?limit=50', { token: tokens.store, json: true });
    const items = cart.data?.items;
    if (ok(cart.status) && Array.isArray(items)) {
      const product = arr(inventory.data).find((p) => p.status === 'ACTIVE' && p.id && p.stockAvailable > 0
        && !p.variants?.length && !items.some((item) => item.productId === p.id));
      if (product) {
        const size = product.sizes?.[0] ?? Object.keys(product.measurements?.sizes ?? {})[0];
        fixture = { productId: product.id, quantity: 1, ...(size ? { size } : {}) };
        const chat = await probe('chat E2E', '/chat/sessions', {
          ...buyer, json: true, method: 'POST', body: { productId: product.id },
        });
        const id = chat.data?.id ?? chat.data?.session?.id;
        if (ok(chat.status) && id) chatPath = '/chat/sessions/' + encodeURIComponent(id) + '/messages';
      }
    }
  }
  if (selected('d') && !fixture) note('d', 'Sin producto seed disponible fuera del carrito ni credenciales suficientes.');
  if (selected('d') && fixture && !chatPath) note('d', 'Sin sesión E2E para mensajes.');

  let liveId;
  let io;
  if (selected('f')) {
    const list = await probe('lives activos', '/lives?status=LIVE', { json: true });
    liveId = arr(list.data)[0]?.id;
    if (!liveId) note('f', 'Sin live activo para obtener un token de espectador.');
    else {
      try { ({ io } = createRequire('C:/Proyectos/Jast/microlive/package.json')('socket.io-client')); }
      catch (error) { note('f', 'No se pudo cargar socket.io-client: ' + error.code); }
    }
  }

  let pendingCartCleanup = false;
  async function cleanCart(send) {
    const current = await send('/cart', { ...buyer, json: true });
    if (!ok(current.status) || !Array.isArray(current.data?.items)) return;
    const item = current.data.items.find((entry) => entry.productId === fixture.productId);
    if (!item) {
      pendingCartCleanup = false;
      return;
    }
    const removed = await send('/cart/items/' + encodeURIComponent(item.id), { ...buyer, method: 'DELETE' });
    if (ok(removed.status) || removed.status === 404) pendingCartCleanup = false;
  }

  async function writeMix(send) {
    if (pendingCartCleanup) {
      await cleanCart(send);
      return;
    }
    const added = await send('/cart/items', { ...buyer, json: true, method: 'POST', body: fixture });
    pendingCartCleanup = ok(added.status) || failed(added.status) || !!added.network;
    if (pendingCartCleanup && added.data?.id) {
      const removed = await send('/cart/items/' + encodeURIComponent(added.data.id), { ...buyer, method: 'DELETE' });
      if (ok(removed.status) || removed.status === 404) pendingCartCleanup = false;
    }
    if (chatPath) await send(chatPath, { ...buyer, method: 'POST', body: { content: 'Carga E2E ' + runId } });
  }

  try {
    for (const scenario of escenarios) {
      const workers = scenario === 'f' ? socketStages : etapas;
      for (const users of workers) {
        const stats = metrics();
        const send = async (path, opts) => {
          const result = await request(path, opts);
          record(stats, result);
          return result;
        };
        let sockets;
        let token;
        if (scenario === 'f' && io) {
          const viewer = await probe('token espectador', '/lives/' + encodeURIComponent(liveId) + '/join', {
            method: 'POST', json: true,
          });
          token = viewer.data?.token;
        }
        const start = performance.now();
        let reason;
        if (scenario === 'f' && token) {
          sockets = await connectStage(io, token, users, 20, stats);
        } else if (scenario === 'd' && fixture) {
          const deadline = start + duracion * 1000;
          // All virtual users share the same seed cart. Only one writer can mutate it at a time.
          while (performance.now() < deadline) {
            await writeMix(send);
            const remaining = deadline - performance.now();
            if (remaining > 0) await sleep(Math.min(2000, remaining));
          }
        } else if (readMixes[scenario]?.length) {
          const mix = readMixes[scenario];
          const deadline = start + duracion * 1000;
          let next = 0;
          await Promise.all(Array.from({ length: users }, async () => {
            while (performance.now() < deadline) await mix[next++ % mix.length](send);
          }));
        } else {
          reason = 'Sin los datos o credenciales requeridos.';
        }
        const summary = summarize(stats, (performance.now() - start) / 1000);
        const health = await probe('health BackJast ' + scenario + '/' + users, '/health');
        const healthOk = health.status === 200 && !health.network;
        let serviceHealth;
        if (scenario === 'e' || scenario === 'f') {
          const result = await probe('health ' + names[scenario], scenario === 'e' ? '/' : '/v1/health',
            { base: scenario === 'e' ? image : live });
          serviceHealth = { status: result.status, ok: result.status === 200 && !result.network };
        }
        const row = {
          scenario, name: names[scenario], users, ...summary, health: health.status, healthOk, serviceHealth,
          ...(scenario === 'd' && fixture ? { activeWriters: 1 } : {}),
          ...(sockets ? { sockets } : {}), ...(reason ? { skipped: reason } : {}),
        };
        stages.push(row);
        failure ||= !!(summary.serverErrors || summary.networkErrors || !healthOk || serviceHealth?.ok === false);
        console.log(`[${scenario}/${users}] ${reason ?? (summary.requests + ' intentos, ' + summary.rps + '/s, p95 ' + summary.p95 + ' ms')}, 429=${summary.throttled}, 5xx=${summary.serverErrors}, red=${summary.networkErrors}, health=${health.status}`);
      }
    }
  } catch (error) {
    failure = true;
    throw error;
  } finally {
    if (pendingCartCleanup) {
      for (const delay of [0, 1000, 60_000]) {
        if (delay) await sleep(delay);
        await cleanCart((path, opts) => probe('limpieza carrito', path, opts));
        if (!pendingCartCleanup) break;
      }
      if (pendingCartCleanup) {
        failure = true;
        note('d', 'No se pudo confirmar la limpieza del carrito para el producto ' + fixture.productId);
      }
    }
    console.table(stages.map((s) => ({
      escenario: s.scenario, usuarios: s.users, intentos: s.requests, RPS: s.rps,
      p50: s.p50, p95: s.p95, p99: s.p99, ...s.byClass,
      429: s.throttled, red: s.networkErrors, sockets: s.sockets?.connected, health: s.health,
    })));
    await writeFile(config.json, JSON.stringify({ runId, config, setup, skipped, stages, failure }, null, 2) + '\n');
    console.log('JSON: ' + config.json);
  }
  return failure ? 1 : 0;
}

try {
  const config = options(process.argv.slice(2));
  try { process.exitCode = await run(config); }
  catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
} catch (error) {
  console.error(error.message);
  process.exitCode = 2;
}
