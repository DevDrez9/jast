# Despliegue a producción: DigitalOcean + ReliableSite

Guía de orden general. El detalle de cada servidor está en:

- Back + imágenes: `C:\Proyectos\Jast\BackJast\deploy\digitalocean\README.md`
- Lives: `C:\Proyectos\Jast\microlive\deploy\reliablesite\README.md`

## Arquitectura

```
                     App (Android)
          ┌──────────────┼──────────────────────┐
          ▼              ▼                      ▼
 api.tu-dominio.com   CDN de Spaces    lives-api / livekit / turn .tu-dominio.com
 ┌─ DigitalOcean (NYC) ─────────────┐   ┌─ ReliableSite (Miami) ─────────────┐
 │ Caddy (HTTPS, 80/443)            │   │ Caddy L4 (HTTPS, 443)              │
 │ BackJast (1 instancia, crons)    │◄─►│ lives-api (microlive)              │
 │ ImgeJast (interno, sin puerto)   │   │ LiveKit (UDP 50000-60000, 7881)    │
 │ Meilisearch, Redis (internos)    │   │ TURN/TLS, Redis (interno)          │
 └───────┬──────────────┬───────────┘   └────────────────────────────────────┘
         ▼              ▼
  PostgreSQL         Spaces (fotos públicas
  administrado       + carnets privados)
```

## Dominios (registros DNS tipo A)

| Subdominio | Apunta a | Para qué |
|---|---|---|
| `api.tu-dominio.com` | IP del Droplet | API del back (la app usa esta URL) |
| `lives-api.tu-dominio.com` | IP de ReliableSite | API y WebSocket de lives |
| `livekit.tu-dominio.com` | IP de ReliableSite | Señalización de video |
| `turn.tu-dominio.com` | IP de ReliableSite | Relay para redes que bloquean UDP |

Las fotos públicas salen del CDN de Spaces (`https://<bucket>.nyc3.cdn.digitaloceanspaces.com`). Puedes ponerle un subdominio propio (`archivos.tu-dominio.com`) desde el panel de Spaces.

## Orden de despliegue

1. **Cuentas y compras:** dominio; DigitalOcean (Droplet de 2 vCPU y 4 GB con Ubuntu 24.04, PostgreSQL administrado en la misma región y Spaces con CDN); ReliableSite (dedicado en Miami con Ubuntu 24.04).
2. **DNS:** crear los 4 registros de la tabla y esperar a que propaguen. Caddy necesita que resuelvan para sacar los certificados.
3. **Secretos compartidos:** generarlos una vez con `openssl rand -hex 32` y copiarlos en ambos servidores:

   | Variable | Back (DigitalOcean) | Lives (ReliableSite) |
   |---|---|---|
   | `LIVES_SERVICE_SECRET` | `.env.production` | `.env.production` |
   | `LIVES_TOKEN_SECRET` | `.env.production` | `.env.production` |
   | URL del otro | `LIVES_SERVICE_URL=https://lives-api…` y `LIVES_PUBLIC_WS_URL=wss://lives-api…` | `BACK_URL=https://api…` |

   Dentro del Droplet, `STORAGE_SERVICE_API_KEY` del back debe ser igual a `API_KEY` de ImgeJast.
4. **Servidor de lives primero:** `setup-server.sh` y luego `deploy.sh` (ver su README). Verificar `https://lives-api.tu-dominio.com/v1/health`.
5. **Droplet:** `setup-droplet.sh`, completar `.env.production` e `imgejast.env`, y luego `deploy.sh`. El script aplica las migraciones (`prisma migrate deploy`) y verifica `https://api.tu-dominio.com/health`.
6. **Datos iniciales:** crear el usuario admin real. No cargar las cuentas de prueba (`SEED_TEST_ACCOUNTS`).
7. **App:** compilar el AAB de producción (abajo) y probar en el teléfono contra producción antes de publicarla.

## Compilar la app de producción

```powershell
flutter build appbundle --release --dart-define=USE_MOCK=false --dart-define=ALLOW_DEMO=false --dart-define=API_URL=https://api.tu-dominio.com
```

- Sin `USE_MOCK=false` y `ALLOW_DEMO=false` la app sale en modo demo.
- Antes hace falta el keystore de firma (`crear_keystore.bat`) y `android/key.properties`. Si faltan, el release se firma con la clave debug y Play Store lo rechaza.
- Sube `version:` en `pubspec.yaml` en cada versión.

## Fotos privadas (carnet y selfie)

- ImgeJast guarda `kyc`, `identity` y `documents` como privadas (ACL privado en Spaces) y devuelve una referencia `private://…`, no una URL pública.
- El back pide un enlace firmado de pocos minutos (`POST /storage/signed-url`) solo para el panel admin y para enviar las fotos a Didit.
- Las fotos públicas (productos, perfiles, chat) se suben con `public-read` y caché de un año en el CDN.
- Verificado en local el 24-11: la foto de identidad devuelve 404 por `/uploads`, 403 sin firma o con firma alterada, y 200 con el enlace firmado.

## Verificación después de desplegar

```powershell
curl.exe https://api.tu-dominio.com/health
curl.exe https://lives-api.tu-dominio.com/v1/health
```

En un entorno de staging con los datos del seed:

```powershell
$env:E2E_BACK_URL = 'https://api.tu-dominio.com'
$env:E2E_LIVE_URL = 'https://lives-api.tu-dominio.com'
node e2e/run.mjs
node e2e/carga.mjs --escenarios=a,b,c,d --etapas=10,50 --duracion=20
```

El e2e y la carga usan las cuentas del seed (70000001–70000007), así que solo sirven en un entorno de staging con esos datos, no en producción real. La carga solo debe correrse antes de abrir al público. ImgeJast no tiene URL pública con Spaces, por eso se omite el escenario `e`.

Además: una compra real de punta a punta en el teléfono, un live de prueba con 2–3 celulares en Entel, Tigo y Viva, y una verificación de identidad con Didit en modo live.

## Pendientes fuera de estos archivos

- Pasarela de pagos real (`PAYMENT_GATEWAY_URL`, `PAYMENT_GATEWAY_API_KEY`, `WEBHOOK_SECRET`).
- Resend (correo), Firebase (`google-services.json` y `FCM_SERVICE_ACCOUNT_JSON`) y Didit en modo live.
- Monitoreo de uptime sobre `/health/live` y `/health`, y alertas de errores.
- No se construyeron las imágenes Docker en esta PC (no tiene Docker): la primera construcción real será en el servidor. Revisar la salida de `deploy.sh` la primera vez.
