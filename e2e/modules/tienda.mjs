import { apiOk, arr, call, config, ctx, errorIs, notes, seedProducts, skip, tok } from './core.mjs';
import { credentials, freshAccount, marker } from './registro.mjs';

const subscription = '/stores/me/subscription';
const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=', 'base64');

async function availability(label, seller) {
  const sub = await call(label + ': suscripción y disponibilidad', 'GET', subscription, seller,
    (r) => apiOk(r) && typeof r.data?.terms?.canSell === 'boolean');
  const id = seller.profile?.sellerProfile?.id;
  if (id && typeof sub.data?.terms?.canSell === 'boolean') {
    const canSell = sub.data.terms.canSell;
    await call(label + ': visibilidad según plan', 'GET', '/stores/' + id, {},
      (r) => canSell ? apiOk(r) && r.data?.id === id : r.status === 404);
  }
  return sub.data?.terms;
}

async function staff(seller) {
  const path = '/stores/staff';
  const before = await call('listar encargados', 'GET', path, seller, (r) => apiOk(r) && Array.isArray(r.data));
  if (!apiOk(before)) return;
  if (arr(before.data).filter((item) => item.isActive).length >= 4) {
    return skip('agregar y quitar encargado', 'POST ' + path, 'la tienda tiene cuatro encargados activos');
  }
  const created = await call('agregar encargado E2E', 'POST', path, { ...seller, body: credentials('Staff') },
    (r) => apiOk(r) && !!r.data?.id);
  const id = created.data?.id;
  if (!id) return;
  try {
    await call('encargado asignado aparece en lista', 'GET', path, seller,
      (r) => apiOk(r) && arr(r.data).some((item) => item.id === id && item.isActive));
  } finally {
    await call('quitar encargado E2E', 'DELETE', path + '/' + id, seller);
  }
}

async function productCycle(seller, body) {
  const created = await call('crear producto con dos tallas y variantes', 'POST', '/products', { ...seller, body },
    (r) => apiOk(r) && !!r.data?.id);
  if (!created.data?.id) return;
  const path = '/products/' + created.data.id;
  let uploadedPath;
  try {
    const form = new FormData();
    form.append('context', 'products');
    form.append('file', new Blob([png], { type: 'image/png' }), 'E2E-product.png');
    const uploaded = await call('subir PNG de producto a ImgeJast', 'POST', '/storage/upload',
      { ...seller, body: form }, (r) => apiOk(r) && typeof r.data?.url === 'string');
    const title = body.title + ' editado';
    const imageUrls = uploaded.data?.url ? [uploaded.data.url] : [];
    const edited = await call('editar producto y asociar imagen', 'PATCH', path,
      { ...seller, body: { title, price: 102, imageUrls } },
      (r) => apiOk(r) && r.data?.title === title && Number(r.data.price) === 102
        && (imageUrls.length === 0 || r.data.imageUrls?.includes(imageUrls[0])));
    if (imageUrls.length) {
      const image = new URL(imageUrls[0]);
      if (image.pathname.startsWith('/uploads/')) uploadedPath = image.pathname;
      if (image.hostname === 'localhost' && errorIs(400, /imageUrls/i)(edited)) {
        notes.imagenLocal = 'POST /storage/upload devolvió una URL localhost. PATCH /products/:id debería aceptarla, pero devolvió HTTP 400. products/dto/create-product.dto.ts:74 (IsUrl exige TLD) y storage/storage.service.ts (toPublicUrl).';
        image.hostname = '127.0.0.1';
        await call('asociar imagen por IP para permitir su limpieza', 'PATCH', path,
          { ...seller, body: { title, price: 102, imageUrls: [image.href] } });
      }
    }
    await call('detalle público conserva tallas y stock', 'GET', path, {},
      (r) => apiOk(r) && ['S', 'M'].every((size) => r.data?.sizes?.includes(size))
        && Number(r.data?.stockAvailable) === 5);
    for (const status of ['PAUSED', 'ACTIVE']) {
      await call('cambiar estado de producto a ' + status, 'PATCH', path + '/status',
        { ...seller, body: { status } }, (r) => apiOk(r) && r.data?.status === status);
      await call('visibilidad pública tras ' + status, 'GET', path, {},
        (r) => status === 'PAUSED' ? r.status === 404 : apiOk(r) && r.data?.id === created.data.id);
    }
  } finally {
    await call('eliminar producto e imagen E2E', 'DELETE', path, seller);
  }
  await call('producto eliminado sale del catálogo', 'GET', path, {}, (r) => r.status === 404);
  if (uploadedPath) {
    const base = process.env.E2E_IMAGE_URL || 'http://localhost:3003';
    const removed = await call('imagen eliminada de ImgeJast', 'GET', uploadedPath, { base }, (r) => r.status === 404);
    if (apiOk(removed)) {
      notes.limpiezaImagen = 'Se esperaba HTTP 404 tras borrar el producto, pero ImgeJast aún sirve el archivo. Revisar products/products.service.ts:597 y storage/storage.service.ts (deleteFile captura errores).';
    }
  }
}

async function freshSellerProducts(seller, body) {
  const blocked = await call('tienda nueva sin KYC no puede publicar', 'POST', '/products',
    { ...seller, body }, errorIs(400, /KYC aprobado/i));
  if (blocked.data?.id) await call('eliminar producto inesperado', 'DELETE', '/products/' + blocked.data.id, seller);
  const profile = seller.profile.sellerProfile;
  if (!tok.admin || !profile?.id) {
    return skip('ciclo de producto de tienda nueva', 'POST /products', 'requiere administrador seed para aprobar KYC de la cuenta E2E');
  }
  const admin = { token: tok.admin };
  const path = '/admin/kyc/' + profile.id;
  try {
    const approved = await call('aprobar KYC de tienda E2E por vía administrativa', 'PATCH', path,
      { ...admin, body: { status: 'APPROVED' } }, (r) => apiOk(r) && r.data?.kycStatus === 'APPROVED');
    if (!apiOk(approved)) return;
    const bank = await call('guardar datos bancarios sintéticos de tienda E2E', 'PATCH', '/stores/bank-details', {
      ...seller, body: { bankName: 'E2E', bankAccount: 'E2E', bankCode: 'E2E', accountNumber: 'E2E' },
    });
    if (apiOk(bank)) await productCycle(seller, { ...body, title: body.title + ' Tienda nueva' });
  } finally {
    await call('restaurar KYC de la tienda E2E', 'PATCH', path,
      { ...admin, body: { status: profile.kycStatus } }, (r) => apiOk(r) && r.data?.kycStatus === profile.kycStatus);
  }
}

async function pausedStore() {
  const path = '/admin/plans/sellers/:sellerId/assign';
  if (!tok.admin) return skip('pausar tienda E2E por plan', 'POST ' + path, 'requiere administrador seed');
  const admin = { token: tok.admin };
  const plans = await call('consultar plan sin derecho a vender', 'GET', '/admin/plans', admin,
    (r) => apiOk(r) && Array.isArray(r.data));
  const option = arr(plans.data).filter((plan) => plan.canSell === false)
    .flatMap((plan) => plan.options ?? []).find((row) => row.isActive && row.billingPeriod === 'NONE');
  if (!option) return skip('pausar tienda E2E por plan', 'POST ' + path, 'sin opción activa NONE en un plan canSell=false');
  const seller = await freshAccount('SELLER', { label: 'Pausa', verifyLogin: false });
  const id = seller?.profile.sellerProfile?.id;
  if (!id) return skip('pausar tienda E2E por plan', 'POST ' + path, 'sin tienda E2E aislada');
  try {
    const changed = await call('asignar plan sin ventas y sin cobro', 'POST', '/admin/plans/sellers/' + id + '/assign',
      { ...admin, body: { planOptionId: option.id, charge: false } },
      (r) => apiOk(r) && r.data?.payment === null);
    if (!apiOk(changed)) return;
    await call('plan sin ventas pausa la tienda', 'GET', subscription, seller,
      (r) => apiOk(r) && r.data?.terms?.canSell === false && r.data?.current === null);
    await call('tienda pausada por plan desaparece públicamente', 'GET', '/stores/' + id, {},
      (r) => r.status === 404 && r.data?.code === 'STORE_PAUSED');
  } finally {
    await call('retirar cuenta E2E usada para comprobar pausa', 'POST', '/users/delete-account', seller);
  }
}

export async function tienda() {
  await call('listar planes públicos', 'GET', '/plans', {}, (r) => apiOk(r) && Array.isArray(r.data));
  await call('listar planes de tienda', 'GET', '/stores/subscription/plans');
  const fresh = await freshAccount('SELLER');
  if (fresh) {
    await availability('tienda nueva', fresh);
    await staff(fresh);
  } else skip('plan y encargados de tienda nueva', subscription, 'sin sesión de tienda nueva');
  await pausedStore();
  if (!tok.store) return skip('tienda seed', '/products/mine', 'sin sesión de tienda seed');
  const seller = { token: tok.store, profile: ctx.store };
  const terms = await availability('tienda seed', seller);
  await call('listar encargados de tienda seed', 'GET', '/stores/staff', seller);
  await call('métricas de encargados', 'GET', '/stores/staff/metrics', seller);
  const description = seller.profile?.sellerProfile?.description;
  if (typeof description === 'string') {
    try {
      await call('editar descripción de tienda seed', 'PATCH', '/stores/profile',
        { ...seller, body: { description: marker } }, (r) => apiOk(r) && r.data?.description === marker);
    } finally {
      await call('restaurar descripción de tienda seed', 'PATCH', '/stores/profile',
        { ...seller, body: { description } });
    }
  } else skip('editar perfil seed', 'PATCH /stores/profile', 'descripción original nula, sin restauración exacta por DTO');

  const template = (await seedProducts()).find((p) => (p.subcategoryId ?? p.subcategory?.id) && p.measurements?.sizes);
  if (!template) return skip('ciclo de publicación', 'POST /products', 'sin subcategoría seed de producto activo');
  const [small, medium = small] = Object.values(template.measurements.sizes);
  const body = {
    title: marker + ' Producto', description: 'E2E Control de variantes', price: 100, stockAvailable: 5,
    department: template.department, city: template.city,
    subcategoryId: template.subcategoryId ?? template.subcategory.id,
    measurements: { unit: template.measurements.unit, sizes: { S: small, M: medium } },
    variants: [
      { size: 'S', color: 'Negro', stockAvailable: 2 },
      { size: 'M', color: 'Negro', stockAvailable: 3 },
    ],
  };
  if (fresh) await freshSellerProducts(fresh, body);
  if (terms?.canSell === false) skip('publicar como tienda seed', 'POST /products', 'plan de tienda seed pausado', 'config');
  else await productCycle(seller, body);
  if (tok.admin) {
    const admin = { token: tok.admin };
    if (config.deliveryEnabled) await call('listar almacenes logísticos', 'GET', '/admin/warehouses', admin);
    else await call('almacenes ocultos con delivery deshabilitado', 'GET', '/admin/warehouses', admin,
      errorIs(404, /Función no disponible/i));
  }
  skip('inventario de almacén', 'GET /warehouse/inventory', config.deliveryEnabled
    ? 'requiere cuenta de operador de almacén seed' : 'deliveryEnabled=false', config.deliveryEnabled ? 'datos' : 'config');
}
