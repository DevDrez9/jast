import { tok, ctx, notes, call, http, rec, arr, skip, seedProducts, apiOk, errorIs } from './core.mjs';
import { randomUUID } from 'node:crypto';
const runId = randomUUID().slice(0, 8);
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
  if (apiOk(high) && high.data?.id) await call('limpieza: producto sobre el tope', 'DELETE', '/products/' + high.data.id, seller);
  const temp = await call('crea producto temporal válido', 'POST', '/products', { ...seller, body },
    (r) => apiOk(r) && !!r.data?.id);
  if (!apiOk(temp) || !temp.data?.id) return skip('rechaza editar a 30.001 Bs', 'PATCH /products/:id', 'falló la creación del producto temporal');
  const path = '/products/' + temp.data.id;
  try {
    await call('rechaza editar a 30.001 Bs', 'PATCH', path, { ...seller, body: { price: 30001 } },
      errorIs(400, /precio máximo.*30\.000/i));
  } finally {
    await call('limpieza: producto temporal', 'DELETE', path, seller);
  }
}


export async function catalogo() {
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
  rec('catálogo: featured trae purchasable/unavailableReason en cada tarjeta', 'GET /home/featured', ff === fi.length, null, `${ff}/${fi.length} tarjetas`);
  ctx.products = items;
  const first = items[0];
  if (first) await call('catálogo: detalle producto', 'GET', `/products/${first.id}`, { token: b }, (r) => r.status === 200 && r.data?.id === first.id && 'purchasable' in r.data, (r) => `stockAvailable=${r.data.stockAvailable} purchasable=${r.data.purchasable}`);
  if (tok.store) await priceLimit(await seedProducts());
}

