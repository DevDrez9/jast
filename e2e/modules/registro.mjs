import { randomInt, randomUUID } from 'node:crypto';
import { apiOk, call, notes, skip } from './core.mjs';

export const marker = 'E2E ' + randomUUID();
const password = 'E2e-' + randomUUID() + '!';
const nextPassword = password + 'A';
const registerPath = '/auth/register';
const subscriptionPath = '/stores/me/subscription';
const accounts = {};

export function credentials(label) {
  return {
    displayName: marker + ' ' + label,
    email: 'e2e-' + randomUUID() + '@example.invalid',
    phone: '+5917' + randomInt(1000000, 10000000).toString().slice(-7),
    password,
  };
}

function registrationBody(label) {
  return {
    ...credentials(label),
    acceptTerms: true,
    acceptPrivacy: true,
  };
}

export async function freshAccount(role, { label = role, verifyLogin = true } = {}) {
  if (Object.hasOwn(accounts, label)) return accounts[label];
  accounts[label] = null;
  const body = registrationBody(label);
  const storeName = label === 'SELLER' ? marker : marker + ' ' + label;
  if (role === 'SELLER') body.ci = String(randomInt(10000000, 99000000));
  const created = await call('registrar ' + label, 'POST', registerPath, { body },
    (r) => apiOk(r) && typeof r.data?.accessToken === 'string');
  if (!apiOk(created)) return null;
  if (role === 'SELLER' && created.data?.accessToken) {
    await nameStore(created.data.accessToken, storeName);
  }
  let token = created.data?.accessToken;
  if (verifyLogin) {
    const session = await login(label, body.phone, body.password);
    if (session.status !== 429) token = session.data?.accessToken;
  }
  if (!token) return null;
  const profile = await call('perfil nuevo ' + label, 'GET', '/users/me', { token },
    (r) => apiOk(r) && !!r.data?.id && r.data.email === body.email
      && r.data.roles?.includes('BUYER') && !!r.data.sellerProfile === (role === 'SELLER')
      && (role !== 'SELLER' || r.data.roles.includes('SELLER')));
  if (!apiOk(profile)) return null;
  accounts[label] = { token, credentials: body, profile: profile.data };
  if (role === 'SELLER' && profile.data?.sellerProfile
      && profile.data.sellerProfile.storeName !== storeName) await nameStore(token, storeName);
  return accounts[label];
}

async function login(label, phone, password) {
  const result = await call('login ' + label, 'POST', '/auth/login', { body: { phone, password } },
    (r) => r.status === 200 && typeof r.data?.accessToken === 'string');
  return result;
}

async function nameStore(token, storeName) {
  await call('guardar nombre de tienda nueva', 'PATCH', '/stores/profile',
    { token, body: { storeName, department: 'LA_PAZ', city: 'La Paz' } },
    (r) => apiOk(r) && r.data?.storeName === storeName);
}

function monthEnd(value) {
  const date = new Date(value);
  const day = date.getUTCDate();
  date.setUTCDate(1);
  date.setUTCMonth(date.getUTCMonth() + 1);
  const last = new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth() + 1, 0)).getUTCDate();
  date.setUTCDate(Math.min(day, last));
  return date.getTime();
}

export async function registro() {
  const buyer = await freshAccount('BUYER');
  const seller = await freshAccount('SELLER');
  if (seller?.profile.sellerProfile?.id) {
    await call('vendedor nuevo genera 2FA sin habilitarlo', 'POST', '/auth/2fa/generate', seller,
      (r) => apiOk(r) && typeof r.data?.secret === 'string' && r.data?.qrCode?.startsWith('data:image/'));
    const sub = await call('alta de tienda otorga un mes activo gratis', 'GET', subscriptionPath, seller, (r) => {
      const current = r.data?.current;
      return apiOk(r) && current?.status === 'ACTIVE' && current.billingPeriod === 'MONTHLY'
        && Number(current.priceSnapshot) === 0 && r.data.terms?.canSell === true
        && Date.parse(current.currentPeriodEnd) === monthEnd(current.currentPeriodStart)
        && Date.parse(current.currentPeriodEnd) > Date.now();
    });
    if (apiOk(sub) && !sub.data?.current) {
      notes.trial = 'Se esperaba la prueba activa de un mes. GET /stores/me/subscription no devolvió current. Revisar UsersService.grantSellerTrial y las condiciones de plans/launch-trial.util.ts:39.';
    }
    const id = seller.profile.sellerProfile.id;
    await call('tienda nueva visible', 'GET', '/stores/' + id, {},
      (r) => apiOk(r) && r.data?.id === id && r.data?.storeName === marker);
  } else skip('prueba y visibilidad de tienda nueva', 'GET ' + subscriptionPath, 'sin perfil vendedor nuevo');

  skip('solicitar y restablecer contraseña', 'POST /auth/forgot-password + /auth/reset-password',
    'auth.service.ts solo entrega el código o enlace por correo', 'integración');
  if (!buyer) return skip('2FA, contraseña y duplicados', registerPath, 'sin comprador nuevo');
  await call('generar 2FA requiere rol vendedor', 'POST', '/auth/2fa/generate', buyer, (r) => r.status === 403);
  for (const key of ['phone', 'email']) {
    await call('rechazar duplicado de ' + key, 'POST', registerPath,
      { body: { ...registrationBody('duplicado'), [key]: buyer.credentials[key] } }, (r) => r.status === 409);
  }
  await call('rechazar contraseña débil', 'POST', registerPath,
    { body: { ...registrationBody('débil'), password: 'abcdefgh' } }, (r) => r.status === 400);
  await call('rechazar DTO inválido', 'POST', registerPath,
    { body: { ...registrationBody('inválido'), email: 'correo-invalido', phone: '1' } }, (r) => r.status === 400);
  const changed = await call('cambiar contraseña', 'POST', '/auth/change-password',
    { token: buyer.token, body: { currentPassword: buyer.credentials.password, newPassword: nextPassword } });
  if (!apiOk(changed)) return;
  await call('contraseña anterior rechazada', 'POST', '/auth/login',
    { body: { phone: buyer.credentials.phone, password: buyer.credentials.password } }, (r) => r.status === 401);
  buyer.token = (await login('con contraseña nueva', buyer.credentials.phone, nextPassword)).data?.accessToken;
}
