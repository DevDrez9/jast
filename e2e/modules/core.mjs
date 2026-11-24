
const BACK = process.env.E2E_BACK_URL || 'http://localhost:4000';
const LIVE = process.env.E2E_LIVE_URL || 'http://localhost:4100';
const PASS = process.env.SEED_TEST_PASSWORD || 'Jota12345!';
const ACC = { admin: '70000001', buyer: '70000002', store: '70000003', rider: '70000007' };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const results = [];
const notes = {};
const tok = {};
const ctx = {};
const loginTimes = [];

async function request(method, path, { token, body, base = BACK, headers = {} } = {}) {
  const t0 = performance.now();
  let status = 0, data = null, text = '', responseHeaders;
  try {
    const multipart = body instanceof FormData;
    const res = await fetch(base + path, {
      method,
      headers: { ...(multipart ? {} : { 'content-type': 'application/json' }), ...(token ? { authorization: `Bearer ${token}` } : {}), ...headers },
      body: multipart || body === undefined ? body : JSON.stringify(body),
      signal: AbortSignal.timeout(60000),
    });
    status = res.status;
    responseHeaders = res.headers;
    text = await res.text();
    try { data = JSON.parse(text); } catch { data = text; }
  } catch (e) { data = { error: String(e) }; }
  return { status, data, headers: responseHeaders, ms: Math.round(performance.now() - t0) };
}

async function http(method, path, opts) {
  if ((opts?.base ?? BACK) !== BACK || method !== 'POST' || path !== '/auth/login') {
    return request(method, path, opts);
  }
  const window = 62_000;
  while (loginTimes.length && Date.now() - loginTimes[0] >= window) loginTimes.shift();
  if (loginTimes.length >= 5) await sleep(Math.max(0, loginTimes.shift() + window - Date.now()));
  loginTimes.push(Date.now());
  const response = await request(method, path, opts);
  if (response.status !== 429) return response;
  const retryAfter = Number(response.headers?.get('retry-after'));
  const delay = retryAfter > 0 ? (retryAfter + 1) * 1000 : window;
  if (delay > window) return response;
  await sleep(delay);
  loginTimes.push(Date.now());
  return request(method, path, opts);
}

function rec(caso, endpoint, ok, ms, detail = '', status = '') {
  const r = { suite, caso, endpoint, resultado: ok === null ? 'N/A' : ok ? 'OK' : 'Fallo', ms: ok === null ? null : ms ?? null, status, ...(ok === null ? { motivo: ms ?? 'datos' } : {}), detalle: String(detail).replaceAll(PASS, '[oculta]').slice(0, 400) };
  results.push(r);
  console.log(`[${r.resultado}${r.motivo ? ' ' + r.motivo : ''}] ${caso} | ${endpoint} | ${status} | ${r.ms ?? '-'}ms | ${r.detalle.slice(0, 160)}`);
  return r;
}
// Ejecuta una llamada HTTP y la registra. check(res) -> true/false/string (string = fallo con ese texto)
async function call(caso, method, path, opts = {}, check = (r) => r.status >= 200 && r.status < 300, okDetail = () => '') {
  const r = await http(method, path, opts);
  if (r.status === 429) {
    skip(caso, `${method} ${path.split('?')[0]}`, 'el servidor limitó la frecuencia de solicitudes (HTTP 429)', 'throttle');
    return r;
  }
  let v;
  try { v = check(r); } catch (e) { v = `check lanzó: ${e.message}`; }
  const ok = v === true;
  const msg = ok ? okDetail(r) : typeof v === 'string' ? v : JSON.stringify(r.data?.message ?? r.data?.code ?? r.data?.error ?? '').slice(0, 300);
  rec(caso, `${method} ${path.split('?')[0]}${path.includes('?') ? '?…' : ''}`, ok, r.ms, msg, r.status);
  return r;
}
const arr = (d) => {
  const rows = Array.isArray(d) ? d : d?.data ?? d?.items;
  return Array.isArray(rows) ? rows : [];
};
const skip = (caso, endpoint, why, reason = 'datos') => rec(caso, endpoint, null, reason, why);



let suite = 'inicio';
const config = {};
const apiOk = (r) => r.status >= 200 && r.status < 300;
const has = (value, key) => Object.hasOwn(value ?? {}, key);
const errorIs = (status, pattern) => (r) => r.status === status && pattern.test(JSON.stringify(r.data?.message));
async function auth(name) {
  if (has(ctx, name)) return;
  ctx[name] = null;
  const r = await http('POST', '/auth/login', { body: { phone: '+591' + ACC[name], password: PASS } });
  const ok = r.status === 200 && !!(r.data?.accessToken ?? r.data?.access_token ?? r.data?.token);
  if (r.status === 429) return skip('login ' + name, 'POST /auth/login', 'límite de login agotado', 'throttle');
  rec('login ' + name, 'POST /auth/login', ok, r.ms, '', r.status);
  if (!ok) return;
  tok[name] = r.data.accessToken ?? r.data.access_token ?? r.data.token;
  const me = await call('perfil seed ' + name, 'GET', '/users/me', { token: tok[name] },
    (x) => x.status === 200 && !!x.data?.id);
  if (me.status === 200) ctx[name] = me.data;
}

async function seedProducts() {
  const list = await call('productos de la tienda seed', 'GET', '/products/mine?limit=50', { token: tok.store });
  return list.status === 200 ? arr(list.data).filter((p) => p.status === 'ACTIVE') : [];
}


export { LIVE, sleep, results, notes, tok, ctx, config, http, rec, call, arr, skip, apiOk, has, errorIs, auth, seedProducts };
export function setSuite(name) { suite = name; }

