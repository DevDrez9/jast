import { apiOk, arr, call, config, ctx, errorIs, LIVE, skip, tok } from './core.mjs';
import { freshAccount, marker } from './registro.mjs';

async function support(buyer, admin) {
  if (!buyer?.token || !admin.token) {
    return skip('consulta y respuesta de soporte', '/support', 'requiere comprador E2E y administrador');
  }
  const ticket = await call('comprador abre consulta general', 'POST', '/support', {
    token: buyer.token,
    body: { entityType: 'GENERAL', topic: 'OTHER', reason: marker + ' Consulta de prueba' },
  }, (r) => apiOk(r) && !!r.data?.id && r.data.status === 'OPEN');
  if (!ticket.data?.id) return;
  const id = ticket.data.id;
  const resolutionNote = marker + ' Respuesta de soporte';
  try {
    await call('administrador lista consultas abiertas', 'GET', '/support/tickets?entityType=GENERAL&status=OPEN', admin,
      (r) => apiOk(r) && arr(r.data).some((item) => item.id === id));
  } finally {
    await call('administrador responde y cierra consulta', 'PATCH', '/support/ticket/' + id + '/resolve',
      { ...admin, body: { resolutionAction: 'DISMISS', resolutionNote } },
      (r) => apiOk(r) && r.data?.status === 'RESOLVED');
  }
  await call('comprador ve respuesta y cierre', 'GET', '/support/my-tickets', buyer,
    (r) => apiOk(r) && arr(r.data).some((item) => item.id === id && item.resolutionNote === resolutionNote));
  const unread = await call('respuesta de soporte llega a bandeja sin leer', 'GET', '/notifications', buyer,
    (r) => apiOk(r) && !!findReply(r.data));
  const reply = findReply(unread.data);
  if (reply) {
    await call('marcar respuesta de soporte leída', 'PATCH', '/notifications/' + reply.id + '/read', buyer,
      (r) => apiOk(r) && r.data?.isRead === true);
  }

  function findReply(data) {
    return arr(data).find((row) => row.type === 'SUPPORT' && row.message?.includes(resolutionNote));
  }
}

async function reviews(product, storeId) {
  const buyer = { token: tok.buyer };
  const order = ctx.compraChatDeliveredOrder;
  if (!order || !buyer.token) {
    skip('crear reseña de compra coordinada', 'POST /reviews/order/:orderId', 'compra-chat no dejó una orden entregada en esta ejecución');
  } else {
    const detail = await call('estado del pedido para reseñar', 'GET', '/orders/' + order, buyer);
    if (detail.data?.paymentStatus === 'RELEASED_TO_SELLER') {
      const review = await call('reseñar orden entregada', 'POST', '/reviews/order/' + order,
        { ...buyer, body: { rating: 5, comment: 'E2E Buena atención' } },
        (r) => apiOk(r) && !!r.data?.id && r.data.rating === 5);
      if (review.data?.id) {
        try {
          await call('reseña nueva en mis reseñas', 'GET', '/reviews/mine', buyer,
            (r) => apiOk(r) && arr(r.data).some((row) => row.id === review.data.id));
        } finally {
          await call('eliminar reseña E2E', 'DELETE', '/reviews/mine/' + review.data.id, buyer);
        }
      }
    } else skip('crear reseña de compra coordinada', 'POST /reviews/order/:orderId', 'pago aún sin liberar');
  }
  if (buyer.token) await call('listar mis reseñas', 'GET', '/reviews/mine', buyer);
  if (product) await call('listar reseñas del producto', 'GET', '/reviews/product/' + product.id + '?page=1&limit=5');
  if (storeId) await call('listar reseñas de tienda', 'GET', '/reviews/seller/' + storeId + '?page=1&limit=5');
}

async function catalog() {
  await call('portada destacada', 'GET', '/home/featured', {},
    (r) => apiOk(r) && Array.isArray(r.data?.items));
  const categories = await call('categorías y subcategorías públicas', 'GET', '/categories', {},
    (r) => apiOk(r) && Array.isArray(r.data));
  const sub = arr(categories.data).flatMap((row) => row.subcategories ?? [])[0];
  if (sub) await call('campos de medidas por subcategoría', 'GET', '/categories/subcategories/' + sub.id + '/measurement-fields');
  const first = await call('catálogo primera página', 'GET', '/products?page=1&limit=2&sort=recent&view=full', {},
    (r) => apiOk(r) && Array.isArray(r.data?.data) && r.data.data.length <= 2);
  const product = arr(first.data)[0];
  if (product) {
    const firstIds = new Set(arr(first.data).map((row) => row.id));
    await call('catálogo segunda página', 'GET', '/products?page=2&limit=2&sort=recent', {},
      (r) => apiOk(r) && Array.isArray(r.data?.data) && r.data.data.length <= 2
        && r.data.data.every((row) => !firstIds.has(row.id)));
    const qs = new URLSearchParams({ q: product.title.split(/\s+/)[0], sellerId: product.sellerId,
      department: product.department, limit: '5', page: '1', view: 'full' });
    await call('buscar por texto, tienda y departamento', 'GET', '/products?' + qs, {},
      (r) => apiOk(r) && Array.isArray(r.data?.data)
        && r.data.data.every((row) => row.sellerId === product.sellerId && row.department === product.department));
  }
  await call('buscar sin coincidencias', 'GET', '/products?q=e2eimprobablezqxyz&limit=5', {},
    (r) => apiOk(r) && Array.isArray(r.data?.data) && r.data.data.length === 0);
  await call('descubrir tiendas por departamento', 'GET', '/stores/top-rated?department=LA_PAZ&limit=2');
  skip('buscar tiendas por texto', 'GET /stores', 'solo se exponen ranking, detalle y catálogo de tiendas', 'contrato');
  return product;
}

export async function extras() {
  const images = process.env.E2E_IMAGE_URL || 'http://localhost:3003';
  await call('disponibilidad ImgeJast', 'GET', '/', { base: images }, (r) => r.status === 200 && r.data === 'Hello World!');
  await call('health microlive', 'GET', '/v1/health', { base: LIVE });
  const product = await catalog();
  const storeId = product?.sellerId ?? ctx.store?.sellerProfile?.id;
  const seller = { token: tok.store };
  const admin = { token: tok.admin };
  const buyer = await freshAccount('BUYER');
  await call('configuración de enlaces', 'GET', '/config/share');
  await call('verificación de enlaces Android', 'GET', '/.well-known/assetlinks.json');
  await call('verificación de enlaces iOS', 'GET', '/.well-known/apple-app-site-association');
  if (product) {
    await call('enlace de producto', 'GET', '/p/' + product.id);
    await call('ofertas de producto', 'GET', '/offers/product/' + product.id);
    if (buyer?.token) {
      await call('registrar vista de producto', 'POST', '/analytics/views',
        { token: buyer.token, body: { type: 'PRODUCT', id: product.id } },
        (r) => apiOk(r) && typeof r.data?.counted === 'boolean');
    }
  }
  if (storeId) {
    await call('enlace de tienda', 'GET', '/t/' + storeId);
    await call('catálogo de tienda paginado', 'GET', '/stores/' + storeId + '/catalog?limit=2');
  }
  await call('tarifas de destacados', 'GET', '/featured/rates');
  await call('cupos de destacados', 'GET', '/featured/availability?target=STORE&days=1');
  if (seller.token) {
    await call('ofertas propias', 'GET', '/offers/mine', seller);
    await call('créditos de destacados', 'GET', '/featured/credits', seller);
    await call('mis destacados', 'GET', '/featured/placements/mine', seller);
    await call('estado de identidad', 'GET', '/identity/verifications/me', seller,
      (r) => apiOk(r) && Array.isArray(r.data));
  }
  skip('iniciar sesión de identidad', 'POST /identity/verifications/didit-session',
    'la ruta puede crear una sesión real en Didit', 'integración');
  if (admin.token) {
    for (const path of [
      '/admin/users', '/admin/plans', '/admin/plans/subscriptions', '/admin/audit-logs',
      '/admin/identity/verifications', '/admin/featured/credits', '/admin/featured/rates',
      '/admin/featured/placements', '/support/stats',
    ]) {
      await call('lectura administrativa', 'GET', path, admin);
    }
    await call('administrador lee categorías', 'GET', '/categories', admin);
    await call('zonas de reparto según configuración', 'GET', '/admin/delivery-zones', admin,
      config.deliveryEnabled ? apiOk : errorIs(404, /Función no disponible/i));
  } else skip('lecturas administrativas', '/admin', 'sin sesión de administrador');
  await support(buyer, admin);
  await reviews(product, storeId);
}
