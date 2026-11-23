import { createRequire } from 'node:module';
import { createHmac, randomUUID } from 'node:crypto';
import { LIVE, sleep, notes, tok, ctx, config, http, rec, call, arr, skip, apiOk, has, errorIs, seedProducts } from './core.mjs';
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



const runId = randomUUID().slice(0, 8);
const money = (value) => value !== null && value !== '' && Number.isFinite(Number(value));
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


export async function cleanupFixtures() {
  for (const task of [...cleanup].reverse()) {
    try { await clean(task); }
    catch (error) { rec('limpieza: ' + task.caso, task.path, false, null, error.message); }
  }
  cleanup.length = 0;
}
const orderBody = (product) => {
  const size = product.sizes?.[0] ?? Object.keys(product.measurements?.sizes ?? {})[0];
  return { productId: product.id, quantity: 1, ...(size ? { size } : {}) };
};

const storePath = () => '/stores/' + ctx.store.sellerProfile.id;
const listData = (r) => r.status === 200 && Array.isArray(r.data?.data);
const followState = (r, following, count) => apiOk(r) && r.data?.isFollowing === following && r.data.followersCount === count;

export async function tienda() {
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
    if (config.deliveryEnabled) {
      const addresses = await call('direcciones para comprar desde el live', 'GET', '/users/me/addresses', buyer);
      const usable = arr(addresses.data).filter((address) => !address.needsUpdate);
      const address = usable.find((item) => item.isDefault) ?? usable[0];
      if (!address?.id) {
        skip('compra desde live con reparto', 'POST /orders', 'el comprador seed no tiene dirección utilizable');
        return;
      }
      body.addressId = address.id;
      body.deliveryType = 'STANDARD';
    }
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

export async function lives() {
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
  const required = config.liveMinFollowers;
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
    const attempt = await call('programar por debajo del mínimo: rechazo esperado', 'POST', '/lives',
      { ...seller, body: scheduled }, denied);
    if (apiOk(attempt) && attempt.data?.id) defer('cancelar live programado inesperado', 'POST', '/lives/' + attempt.data.id + '/end', { ...seller, body: {} });
    const made = await call('crear horario por debajo del mínimo: rechazo esperado', 'POST', '/lives/schedules',
      { ...seller, body: schedule }, denied);
    if (apiOk(made) && made.data?.id) defer('borrar horario inesperado', 'DELETE', '/lives/schedules/' + made.data.id, seller);
    skip('arranque, horarios, recordatorios y compra desde el live', '/lives',
      'Tienda con ' + count + ' seguidores, requiere ' + required + '. Ejecuta powershell -ExecutionPolicy Bypass -File e2e/habilitar-lives.ps1', 'seguidores');
    return;
  }
  const health = await call('health microlive', 'GET', '/v1/health', { base: LIVE });
  if (!apiOk(health)) return;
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

export async function regalos() {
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


