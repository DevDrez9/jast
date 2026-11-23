// E2E rápido de la compra por chat (B5) contra el back local.
// Uso: node e2e/e2e-compra-chat-2026-11-23.mjs   (SEED_TEST_PASSWORD opcional)
const BACK = process.env.E2E_BACK_URL || 'http://localhost:4000';
const PASS = process.env.SEED_TEST_PASSWORD || 'Jota12345!';
let ok = 0, fail = 0;
const res = [];

async function http(method, path, token, body) {
  const r = await fetch(BACK + path, {
    method,
    headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await r.text();
  let data; try { data = JSON.parse(text); } catch { data = text; }
  return { status: r.status, data };
}
function check(caso, cond, detail = '') {
  cond ? ok++ : fail++;
  res.push(caso);
  console.log(`[${cond ? 'OK' : 'Fallo'}] ${caso}${detail ? ' | ' + String(detail).slice(0, 200) : ''}`);
  return cond;
}
async function login(phone) {
  const r = await http('POST', '/auth/login', null, { phone: '+591' + phone, password: PASS });
  return r.data?.accessToken || r.data?.access_token || r.data?.token;
}

const buyer = await login('70000002');
const store = await login('70000003');
check('login comprador y tienda', !!buyer && !!store);

const mine = await http('GET', '/products/mine?page=1&limit=50', store);
const list = Array.isArray(mine.data) ? mine.data : mine.data?.data ?? mine.data?.items ?? [];
const product = list.find((p) => p.status === 'ACTIVE' && Number(p.stock ?? p.stockAvailable ?? 0) > 0 && !(p.variants?.length));
if (!check('producto activo con stock y sin variantes', !!product, product?.id)) process.exit(1);

const greeting = 'Hola, gracias por tu interés. Coordinemos la entrega por aquí. (E2E)';
const prev = product.chatGreeting ?? null;
const upd = await http('PATCH', `/products/${product.id}`, store, { chatGreeting: greeting });
check('guardar mensaje automático del producto', upd.status === 200, upd.status);

const direct = await http('POST', '/orders/quote', buyer, { productId: product.id, quantity: 1 });
check('compra directa del marketplace → 400 MARKETPLACE_CHAT_ONLY', direct.status === 400 && JSON.stringify(direct.data).includes('MARKETPLACE_CHAT_ONLY'), direct.status);

const chat = await http('POST', '/chat/sessions', buyer, { productId: product.id });
const sessionId = chat.data?.id ?? chat.data?.session?.id;
check('comprar por chat crea/abre el chat del producto', (chat.status === 200 || chat.status === 201) && !!sessionId, `isNew=${chat.data?.isNew}`);

const msgs = await http('GET', `/chat/sessions/${sessionId}/messages`, buyer);
const items = Array.isArray(msgs.data) ? msgs.data : msgs.data?.data ?? msgs.data?.items ?? [];
if (chat.data?.isNew) check('el chat nuevo trae el mensaje automático', items.some((m) => m.kind === 'AUTO_REPLY' && String(m.content).includes('(E2E)')));

const offer = await http('POST', `/chat/sessions/${sessionId}/offers`, store, { quantity: 1 });
check('la tienda crea la tarjeta de venta', offer.status === 201 || offer.status === 200, `total=${offer.data?.totalAmount} fee=${offer.data?.serviceFeeAmount} vence=${offer.data?.expiresAt}`);
const offerId = offer.data?.id;

const foreign = await http('POST', `/chat/sessions/${sessionId}/offers`, buyer, { quantity: 1 });
check('el comprador no puede crear tarjetas', foreign.status === 403 || foreign.status === 400, foreign.status);

const pay = await http('POST', `/chat/offers/${offerId}/pay`, buyer);
const intentId = pay.data?.paymentIntent?.id;
const orderId = pay.data?.order?.id;
const ttl = pay.data?.paymentIntent?.qrExpiresAt ? (Date.parse(pay.data.paymentIntent.qrExpiresAt) - Date.now()) / 60000 : null;
check('pagar la tarjeta crea la orden y el QR (~5 min)', !!intentId && !!orderId && ttl > 3 && ttl <= 5.5, `ttl=${ttl?.toFixed(1)} min`);

const conf = await http('POST', `/dev/payments/${intentId}/confirm`, buyer);
check('pago simulado', conf.status < 300, conf.status);

const order = await http('GET', `/orders/${orderId}`, buyer);
check('orden coordinada retenida y esperando entrega', order.data?.paymentStatus === 'HELD_IN_ESCROW' && order.data?.deliveryStatus === 'AWAITING_HANDOFF', `${order.data?.paymentStatus} / ${order.data?.deliveryStatus}`);

const offers = await http('GET', `/chat/sessions/${sessionId}/offers`, buyer);
const after = (Array.isArray(offers.data) ? offers.data : []).find((o) => o.id === offerId);
check('la tarjeta queda PAID', after?.status === 'PAID', after?.status);

const s = await http('GET', `/chat/sessions/${sessionId}`, buyer);
check('el chat pasa a Concretado (VENTA_CONCLUIDA)', s.data?.stage === 'VENTA_CONCLUIDA', s.data?.stage);

const msgs2 = await http('GET', `/chat/sessions/${sessionId}/messages`, buyer);
const items2 = Array.isArray(msgs2.data) ? msgs2.data : msgs2.data?.data ?? msgs2.data?.items ?? [];
check('un solo mensaje «Pago recibido»', items2.filter((m) => m.kind === 'SYSTEM' && /Pago recibido/i.test(m.content)).length === 1);

const again = await http('POST', '/chat/sessions', buyer, { productId: product.id });
check('volver a comprar el mismo producto abre un chat nuevo', (again.data?.id ?? again.data?.session?.id) !== sessionId, `isNew=${again.data?.isNew}`);

await http('PATCH', `/products/${product.id}`, store, { chatGreeting: prev });
console.log(`\nRESUMEN: ${ok} OK, ${fail} fallos (orden ${orderId?.slice(0, 8)}, chat ${sessionId?.slice(0, 8)})`);
process.exit(fail ? 1 : 0);
