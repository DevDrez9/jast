const back = 'http://127.0.0.1:4000';
const micro = 'http://127.0.0.1:4100';

async function caso(nombre, origen, ruta, { method = 'GET', token, body, validar } = {}) {
  const inicio = performance.now();
  try {
    const respuesta = await fetch(origen + ruta, {
      method,
      headers: {
        ...(token && { authorization: `Bearer ${token}` }),
        ...(body && { 'content-type': 'application/json' }),
      },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(5000),
    });
    const datos = await respuesta.json().catch(() => null);
    if (!respuesta.ok) throw new Error(`HTTP ${respuesta.status}`);
    validar?.(datos);
    console.log(`OK | ${nombre} | ${method} ${ruta} | HTTP ${respuesta.status} | ${Math.round(performance.now() - inicio)} ms`);
    return datos;
  } catch (error) {
    const motivo = error.cause?.code ?? (error.name === 'TimeoutError' ? 'tiempo agotado' : error.message);
    console.log(`Fallo | ${nombre} | ${method} ${ruta} | ${motivo} | ${Math.round(performance.now() - inicio)} ms`);
    process.exitCode = 1;
  }
}

await Promise.all([
  caso('BackJast', back, '/health'),
  caso('microlive', micro, '/v1/health'),
  caso('Meilisearch', 'http://192.168.1.202:7700', '/health'),
  caso('Catálogo', back, '/products'),
  caso('Búsqueda N7', back, '/products?q=celular'),
  caso('Destacados N2', back, '/home/featured'),
  caso('Feed de lives', back, '/lives'),
]);

if (process.env.JAST_E2E_SEED_PASSWORD) {
  for (const [rol, phone] of Object.entries({
    admin: '70000001',
    compradora: '70000002',
    tienda: '70000003',
    repartidor: '70000007',
  })) {
    const sesion = await caso(`Login ${rol}`, back, '/auth/login', {
      method: 'POST',
      body: { phone, password: process.env.JAST_E2E_SEED_PASSWORD },
    });
    const token = sesion?.accessToken ?? sesion?.access_token;
    if (token) await caso(`Perfil ${rol}`, back, '/users/me', { token });
  }
}
