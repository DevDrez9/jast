import { randomUUID } from 'node:crypto';
import { mkdir, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { apiOk, auth, config, tok, call, notes, rec, results, setSuite, skip } from './modules/core.mjs';
import { negativosAuth, ventas, chat, notificaciones, admin } from './modules/cuentas.mjs';
import { catalogo } from './modules/catalogo.mjs';
import { compraChat } from './modules/compra-chat.mjs';
import { entrega } from './modules/entrega.mjs';
import { lives, regalos, tienda as compraDirecta, cleanupFixtures } from './modules/lives.mjs';
import { registro } from './modules/registro.mjs';
import { cuenta } from './modules/cuenta.mjs';
import { tienda } from './modules/tienda.mjs';
import { extras } from './modules/extras.mjs';

const suites = {
  registro: { run: registro, roles: [] },
  auth: { run: negativosAuth, roles: ['admin', 'buyer', 'store', 'rider'] },
  catalogo: { run: catalogo, roles: ['buyer', 'store'] },
  'compra-chat': { run: compraChat, roles: ['buyer', 'store'], needs: ['buyer', 'store'] },
  ventas: { run: async () => { await ventas(); if (tok.buyer) await compraDirecta(); }, roles: ['store', 'buyer'], needs: ['store'] },
  entrega: { run: entrega, roles: ['buyer', 'store', 'admin', 'rider'] },
  admin: { run: admin, roles: ['admin'], needs: ['admin'] },
  chat: { run: chat, roles: ['buyer', 'store'], needs: ['buyer', 'store'] },
  lives: { run: async () => { await lives(); await regalos(); }, roles: ['store', 'buyer', 'admin'], needs: ['store', 'buyer'] },
  notificaciones: { run: notificaciones, roles: ['buyer', 'store', 'admin'] },
  cuenta: { run: cuenta, roles: ['store'] },
  tienda: { run: tienda, roles: ['store', 'admin'] },
  extras: { run: extras, roles: ['store', 'buyer', 'admin'] },
};

function parseArgs(args) {
  const options = {};
  for (const arg of args) {
    const match = /^--(solo|json)=(.+)$/.exec(arg);
    if (!match || Object.hasOwn(options, match[1])) throw new Error('Argumento inválido ' + arg);
    options[match[1]] = match[2];
  }
  const selected = options.solo ? [...new Set(options.solo.split(','))] : Object.keys(suites);
  if (selected.some((name) => !Object.hasOwn(suites, name))) throw new Error('Módulo desconocido');
  return { selected, output: options.json ? resolve(options.json) : join(tmpdir(), 'jota-e2e-' + randomUUID() + '.json') };
}

async function run({ selected, output }) {
  const validConfig = (r) => r.status === 200 && typeof r.data?.marketplaceDirectBuy === 'boolean'
    && typeof r.data?.deliveryEnabled === 'boolean' && Number.isInteger(r.data?.liveMinFollowers)
    && r.data.liveMinFollowers >= 0;
  const cfg = await call('configuración pública y flags', 'GET', '/config', {}, validConfig,
    (r) => JSON.stringify({
      marketplaceDirectBuy: r.data.marketplaceDirectBuy,
      deliveryEnabled: r.data.deliveryEnabled,
      liveMinFollowers: r.data.liveMinFollowers,
    }));
  const health = await call('health BackJast', 'GET', '/health');
  if (validConfig(cfg) && apiOk(health)) {
    const { marketplaceDirectBuy, deliveryEnabled, liveMinFollowers } = cfg.data;
    Object.assign(config, { marketplaceDirectBuy, deliveryEnabled, liveMinFollowers });
    for (const name of selected) {
      setSuite(name);
      const { roles, needs = [], run: moduleRun } = suites[name];
      try {
        for (const role of roles) await auth(role);
        if (needs.some((role) => !tok[role])) {
          skip('módulo ' + name, '-', 'falta sesión seed', 'dependencia');
          continue;
        }
        await moduleRun();
      } catch (error) {
        rec('excepción en ' + name, '-', false, null, error.message);
      } finally {
        await cleanupFixtures();
      }
    }
  } else {
    for (const name of selected) {
      setSuite(name);
      skip('módulo ' + name, '-', 'requiere configuración y health del back', 'dependencia');
    }
  }

  function summarize() {
    const sum = { OK: 0, Fallo: 0, 'N/A': 0 };
    for (const result of results) sum[result.resultado]++;
    return sum;
  }
  try {
    await mkdir(dirname(output), { recursive: true });
    await writeFile(output, JSON.stringify({ config, selected, sum: summarize(), results, notes }, null, 2) + '\n');
    console.log('JSON ' + output);
  } catch (error) {
    setSuite('salida');
    rec('guardar resultado JSON', output, false, null, error.message);
  }
  const sum = summarize();
  console.log(`\nRESUMEN ${sum.OK} OK / ${sum.Fallo} Fallo / ${sum['N/A']} N/A`);
  process.exitCode = sum.Fallo ? 1 : 0;
}

try {
  await run(parseArgs(process.argv.slice(2)));
} catch (error) {
  console.error(error.message);
  console.error('Uso: node e2e/run.mjs [--solo=' + Object.keys(suites).join(',') + '] [--json=ruta]');
  process.exitCode = 2;
}
