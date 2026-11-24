# Prueba integral, carga y checklist de producción (24-11-2026)

**Cómo:** Samsung SM-G973F por USB (`adb reverse` :4000 / :4100 / :3003), APK debug en modo servidor contra BackJast, ImgeJast y microlive locales. Codex programó los arreglos y las baterías nuevas; Claude probó en el teléfono, diagnosticó y verificó cada entrega. Pasarela de pagos fuera de alcance: los pagos se confirmaron con `/dev/payments/:id/confirm`.

## 1. Resultado final

| Prueba | Antes | Después |
|---|---|---|
| E2E API (`node e2e/run.mjs`, 13 suites) | 126 OK / 1 fallo / 6 N/A (9 suites) | **266 OK / 0 fallos / 13 N/A** |
| E2E Lives con mínimo de seguidores en 1 (restaurado a 50) | N/A | **50 OK / 0 fallos / 2 N/A** |
| BackJast `jest` | 1251/1251 | **1272/1272**, build OK |
| microlive `jest` | 184/184 | 184/184 |
| ImgeJast `jest` | 2 de 3 suites no compilaban | **3/3 suites, 6/6**, build OK |
| Flutter `analyze lib` / `test` | 0 issues / 112 | 0 issues / **128/128** |

Los 13 N/A son flujos apagados por configuración (`deliveryEnabled=false`, `marketplaceDirectBuy=false`), los que mandan un código por correo (recuperar contraseña, cambio de contacto) o los que abrirían una sesión real en Didit.

Suites nuevas del runner: `registro` (comprador y vendedor nuevos, duplicados, contraseña débil, 2FA), `cuenta` (direcciones, favoritos, seguir tienda, perfil), `tienda` (producto con tallas, imagen PNG a ImgeJast, pausar, borrar, encargados, planes sin pagar) y `extras` (home, búsqueda, categorías, destacados, ofertas, reseñas, enlaces, tickets de soporte, admin, health de los 3 servicios). Script de carga nuevo: `node e2e/carga.mjs`.

## 2. Pruebas en el teléfono

| Flujo | Estado |
|---|---|
| Registro de comprador nuevo | OK, entra directo al inicio |
| Detalle de producto, favorito, chat con respuesta automática | OK |
| Tarjeta de venta con talla en tiempo real, pago, chat pasa a "Pagado" solo | OK |
| Confirmar recibido (comprador) y marcar entregado (tienda) | OK, saldos y stock se actualizan (stock 33 → 32) |
| Mis compras y detalle del pedido con desglose | OK |
| Registro de vendedor, perfil de tienda, onboarding | Arreglado (ver 3) |
| Publicar producto con foto | Arreglado (ver 3) |
| Chats por etapa (Nuevo / Negociando / Concretado) | OK |

## 3. Fallas encontradas y arregladas

| # | Gravedad | Falla | Arreglo | Verificado |
|---|---|---|---|---|
| 1 | Alta | Publicar con foto fallaba en local/staging: `@IsUrl` rechaza `http://localhost:3003/uploads/...` (sin TLD) | Opciones de URL compartidas: TLD exigido solo en producción, mensajes en español | Teléfono + spec |
| 2 | Alta | `/health` daba 503 bajo carga (197 de cada ~200) aunque las peticiones respondían: pool de pg de 10 conexiones y ping de 1 s | Pool configurable (`DB_POOL_MAX`=20…), ping de 3 s, nuevo `GET /health/live` | Carga repetida: 0 errores |
| 3 | Alta | Con reparto apagado, una tienda nueva nunca completaba "Activa tu tienda": exigía dirección de recojo que el formulario no muestra | Recojo solo se exige con reparto encendido; paso 1 = "Perfil de la tienda" | Teléfono (1/3) |
| 4 | Alta | "Verifica tu identidad" tras el registro de vendedor no tenía salida: atrás cerraba la app | Flecha atrás | Teléfono |
| 5 | Media | El detalle de la venta no se refrescaba tras "Marcar como entregado" | Recarga del pedido tras la acción | Test |
| 6 | Media | "Confirmar que recibí" liberaba el dinero sin confirmación | Diálogo de confirmación | Test |
| 7 | Media | "Revisa los campos marcados en rojo" sin llevar al campo | Desplaza al primer campo inválido | Teléfono |
| 8 | Media | Errores del back en inglés al usuario ("each value in imageUrls…") | Traducción de mensajes de class-validator | Test |
| 9 | Media | El formulario no valida lo que el back exige (descripción, medidas por talla en ropa) y muestra nombres de campo en inglés ("description", "measurements") | El formulario replica las validaciones del back (campos "(obligatorio)", tallas con medidas, descripción) y traduce los nombres de campo | Teléfono: publicado "Polera QA final" con foto |
| 10 | Baja | Ayuda del "Mensaje automático" pisada por el contador 0/500 | Layout corregido | Teléfono |
| 11 | Baja | Tests de ImgeJast no compilaban (ESM de `@nestjs/config`) | Config de jest | `jest` 6/6 |
| 12 | Baja | Falso fallo del e2e del saludo (el filtro del chat oculta números) | Marcador sin dígitos | E2E |

**Sigue abierto:** F1 "teclado fantasma" (el foco salta a otro campo y reabre el teclado; Flutter 3.35.6 + Gboard), ya documentado el 23-11.

## 4. Carga y capacidad

Un solo proceso Node de BackJast en esta PC, con Postgres, Redis y Meilisearch locales.

| Usuarios concurrentes (catálogo público) | Peticiones/s | p50 | p95 | Errores |
|---|---|---|---|---|
| 25 | 199 | 111 ms | 252 ms | 0 |
| 50 | 288 | 171 ms | 350 ms | 0 |
| 100 | 318 | 311 ms | 685 ms | 0 |
| 200 | 267 | 755 ms | 1,6 s | 0 |
| 400 | 318 | 1,3 s | 2,6 s | 0 |

- El back **no se cayó** en ninguna etapa (health 200) y no hubo errores de red.
- Satura en ~300 peticiones/s: a partir de 100 usuarios simultáneos solo sube la latencia.
- ImgeJast sirvió ~3.300–4.200 peticiones/s sin errores.
- Escrituras (carrito, chat) sin errores.
- Con una sola IP, el throttle (100/min global, 5/min login) frena casi todo: funciona como protección.
- No medido: microlive con 200 sockets (no había un live activo para pedir token de espectador) y `/uploads` real (`E2E_CARGA_UPLOAD`).

## 5. Qué necesitas para lanzar una versión a producción

### Bloqueantes

1. **Pasarela de pagos real**: `PAYMENT_GATEWAY_URL` y `PAYMENT_GATEWAY_API_KEY`, webhook con `WEBHOOK_SECRET`, prueba de punta a punta con dinero real pequeño, y **no definir `PAYMENT_PROVIDER=fake`**. Ya verificado: `/dev/payments` solo responde con ese modo, y el back se niega a arrancar si se combina con `NODE_ENV=production`.
2. **Servidor y dominio con HTTPS**: dominio propio, certificado TLS, proxy inverso (nginx/Caddy) delante de los tres servicios.
   - Nunca exponer el puerto 4000 directo: con `TRUST_PROXY=true`, un cliente que llega sin proxy puede falsear `X-Forwarded-For` y saltarse el throttle (comprobado en local).
   - El proxy debe sobrescribir `X-Forwarded-For`.
3. **Secretos de producción nuevos** (no reutilizar los locales): `JWT_SECRET`, `ENCRYPTION_SECRET`, `WEBHOOK_SECRET`, `QR_ENCRYPTION_KEYS`/`QR_ENCRYPTION_KID`, `IDENTITY_HASH_SECRET`, `VERIFICATION_CODE_SECRET`, `LIVES_SERVICE_SECRET`, `LIVES_TOKEN_SECRET`, `STORAGE_SERVICE_API_KEY` = `API_KEY` de ImgeJast, `REDIS_PASSWORD`.
4. **Base de datos**: Postgres administrado con backups automáticos y prueba de restauración; `npx prisma migrate deploy` (no `db push`); no correr los seeds de prueba (`SEED_TEST_ACCOUNTS`); crear el admin real.
5. **Variables de entorno de BackJast**:
   - `NODE_ENV=production`, `SWAGGER_ENABLED=false`, `FRONTEND_URL`, `PUBLIC_WEB_URL`.
   - `STORAGE_SERVICE_URL` y `STORAGE_PUBLIC_URL` (https).
   - `LIVES_SERVICE_URL` y `LIVES_PUBLIC_WS_URL` (wss://).
   - `DB_POOL_MAX` según el `max_connections` de Postgres.
   - El back avisa al arrancar lo que falta (`production-readiness.ts`): revisar que no queden bloqueantes en el log.
6. **Correo** (Resend): `RESEND_API_KEY` y `EMAIL_FROM` con dominio verificado. Sin esto no funcionan "Olvidé mi contraseña" ni el cambio de contacto.
7. **Push** (FCM): proyecto Firebase, `android/app/google-services.json` (hoy no existe) y `FCM_SERVICE_ACCOUNT_JSON` en el back.
8. **Didit en producción**: `DIDIT_API_KEY` live, workflow "Basic KYC", `DIDIT_WEBHOOK_SECRET`, `DIDIT_CALLBACK_URL` público.
9. **Firma de Android**: hoy no hay `android/key.properties` ni `.jks`, y `build.gradle.kts` firma el release con la clave **debug** si falta. Crear el keystore (`crear_keystore.bat`), guardarlo con respaldo fuera del repo y activar Play App Signing.
10. **Build de la app de producción**:

    ```powershell
    flutter build appbundle --release --dart-define=USE_MOCK=false --dart-define=ALLOW_DEMO=false --dart-define=API_URL=https://api.tu-dominio
    ```

    `USE_MOCK` es `true` por defecto, así que compilar sin esos defines publica la app en modo demo. Subir `version:` en `pubspec.yaml` (hoy `0.3.0+3`) en cada versión.

### Recomendados antes de abrir al público

- **Throttle y CGNAT**: el límite global de 100 peticiones/min por IP puede bloquear a usuarios reales que comparten IP en redes móviles. Medir y subirlo para endpoints de lectura, o limitar por usuario autenticado.
- **Capacidad**: un proceso aguanta ~300 peticiones/s. El back corre una sola instancia por los crons (`ecosystem.config.js`). Para escalar, separar los crons en un worker y correr varias instancias de la API detrás del balanceador.
- **Monitoreo**: `GET /health/live` (liveness) y `GET /health` (readiness) en el balanceador o el monitor de uptime; logs centralizados y alertas de errores (p. ej. Sentry) en back y app.
- **ImgeJast**: `STORAGE_DRIVER` en S3 o similar (`AWS_*`) en vez de disco local, `APP_URL` público con https y backups del bucket.
- **microlive**: LiveKit en modo producción, no `--dev` como en `docker-compose.yml`. Necesita TURN/UDP abiertos, `LIVEKIT_PUBLIC_URL` wss, `CORS_ORIGINS` con el dominio real y Redis con contraseña. El compose publica `lives-api` en el puerto 4000, que choca con BackJast si van en la misma máquina.
- **Pendientes de producto**:
  - F1 teclado fantasma.
  - Prueba de carga de microlive con un live real.
  - Mapbox y reparto si se activa `deliveryEnabled`.
- **Legal y tiendas**: política de privacidad y términos publicados en URL pública, ficha de Play Store (capturas, clasificación de contenido, formulario de seguridad de datos que declare cámara, ubicación y KYC), cuenta de desarrollador.
- **Prueba final en staging**: correr `node e2e/run.mjs` y `node e2e/carga.mjs` contra el servidor de staging con los mismos flags que producción, más una compra real de extremo a extremo en el teléfono.
- **Git**: los arreglos de hoy están sin commitear en los tres repos. Revisar, commitear y etiquetar la versión antes de construir.
