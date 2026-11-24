import { apiOk, arr, call, ctx, skip } from './core.mjs';
import { freshAccount, marker } from './registro.mjs';

async function addresses(account) {
  const path = '/users/me/addresses';
  const created = await call('crear dirección para transportadora', 'POST', path, {
    token: account.token,
    body: { label: 'E2E Casa', department: 'ORURO', city: 'Oruro', phone: account.phone, isDefault: true },
  }, (r) => apiOk(r) && !!r.data?.id && r.data.department === 'ORURO');
  const id = created.data?.id;
  if (!id) return;
  try {
    await call('listar dirección creada', 'GET', path, account,
      (r) => apiOk(r) && arr(r.data).some((item) => item.id === id));
    await call('editar etiqueta de dirección', 'PATCH', path + '/' + id,
      { ...account, body: { label: 'E2E Oficina' } }, (r) => apiOk(r) && r.data?.label === 'E2E Oficina');
  } finally {
    await call('eliminar dirección', 'DELETE', path + '/' + id, account);
  }
  await call('dirección eliminada no figura', 'GET', path, account,
    (r) => apiOk(r) && !arr(r.data).some((item) => item.id === id));
}

async function favorites(account) {
  const path = '/users/me/favorites';
  const products = await call('obtener producto para favoritos', 'GET', '/products?limit=1', account);
  const id = arr(products.data)[0]?.id;
  if (!id) return skip('agregar y quitar favorito', 'POST ' + path, 'catálogo sin productos');
  try {
    await call('agregar favorito', 'POST', path,
      { ...account, body: { productId: id } });
    await call('repetir alta de favorito de forma idempotente', 'POST', path,
      { ...account, body: { productId: id } });
    await call('sincronizar favorito', 'POST', path + '/sync',
      { ...account, body: { productIds: [id] } }, (r) => apiOk(r) && r.data?.productIds?.includes(id));
    await call('listar favorito una sola vez', 'GET', path, account,
      (r) => apiOk(r) && arr(r.data).filter((item) => (item.productId ?? item.product?.id) === id).length === 1);
  } finally {
    await call('quitar favorito', 'DELETE', path + '/' + id, account);
  }
  await call('IDs de favoritos tras eliminar', 'GET', path + '/ids', account,
    (r) => apiOk(r) && Array.isArray(r.data?.productIds) && !r.data.productIds.includes(id));
}

async function follow(account) {
  const id = ctx.store?.sellerProfile?.id;
  if (!id) return skip('seguir y dejar de seguir', '/stores/:sellerId/follow', 'sin tienda seed');
  const path = '/stores/' + id + '/follow';
  try {
    await call('seguir tienda', 'POST', path, account, (r) => apiOk(r) && r.data?.isFollowing === true);
    await call('listar tiendas seguidas', 'GET', '/stores/following/me', account,
      (r) => apiOk(r) && arr(r.data).some((item) => item.id === id));
  } finally {
    await call('dejar de seguir tienda', 'DELETE', path, account,
      (r) => apiOk(r) && r.data?.isFollowing === false);
  }
  await call('consultar seguimiento eliminado', 'GET', path, account,
    (r) => apiOk(r) && r.data?.isFollowing === false);
}

async function devices(account) {
  const path = '/users/me/devices';
  const token = marker.replace(' ', '-') + '-device';
  try {
    await call('registrar token de dispositivo E2E', 'POST', path,
      { ...account, body: { token, platform: 'ANDROID' } },
      (r) => apiOk(r) && r.data?.token === token);
    await call('listar dispositivo registrado', 'GET', path, account,
      (r) => apiOk(r) && arr(r.data).some((row) => row.token === token));
  } finally {
    await call('quitar dispositivo E2E', 'DELETE', path + '/' + encodeURIComponent(token), account);
  }
}

export async function cuenta() {
  const buyer = await freshAccount('BUYER');
  if (!buyer?.token) return skip('cuenta aislada', '/users/me', 'sin sesión del comprador E2E');
  const account = { token: buyer.token, phone: buyer.credentials.phone };
  const displayName = marker + ' Cuenta';
  await call('editar perfil y ciudad preferida', 'PATCH', '/users/me',
    { ...account, body: { displayName, preferredDepartment: 'ORURO', preferredCity: 'Oruro' } },
    (r) => apiOk(r) && r.data?.displayName === displayName);
  await call('leer perfil actualizado', 'GET', '/users/me', account,
    (r) => apiOk(r) && r.data?.displayName === displayName
      && r.data?.buyerProfile?.preferredDepartment === 'ORURO');
  await addresses(account);
  await favorites(account);
  await follow(account);
  await devices(account);
  await call('bandeja de notificaciones', 'GET', '/notifications', account);
  await call('historial de notificaciones', 'GET', '/notifications/history', account);
  await call('marcar notificaciones leídas', 'PATCH', '/notifications/read-all', account);
  skip('preferencias de notificaciones', '/notifications', 'el controlador no expone preferencias de notificación', 'contrato');
  skip('cambiar contacto con código', 'POST /users/me/contact-change/:changeId/confirm',
    'el servicio entrega el código por correo, sin código de desarrollo', 'integración');
}
