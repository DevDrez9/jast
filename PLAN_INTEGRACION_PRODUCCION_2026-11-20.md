# Jast: plan de integración front ↔ back ↔ microlive hasta producción

**Armado:** 20-11-2026 · **Objetivo:** descartar cualquier fallo de comunicación entre la app Flutter, BackJast y microlive, y dejar una versión completa lista para subir. · **Fuera de alcance por ahora:** la pasarela de pago real. Todo se prueba con `PAYMENT_PROVIDER=fake` y «Simular pago (dev)»; la pasarela es el último paso (§4). · **Reemplaza a:** `PLAN_PRUEBAS_BACK_2026-11-20.md`

---

## 0. Reglas comunes (se leen una vez)

### Cómo se reparte el trabajo
| Quién | Hace | No puede |
|---|---|---|
| **Codex** | Cambios de código, specs de Jest, tests de contrato en Dart, los `integration_test` de cada módulo que corren en el celular, revisión estática de DTOs contra controllers, corrección de lo que falle en el celular a partir del log que le pasa Claude | Usar la red ni escribir en `C:\Proyectos\Jast`: trabaja en las copias `jota_store\.jast-verify-BackJast` y `.jast-verify-microlive` y en `jota_store\lib` / `test` |
| **Claude** | Refrescar las copias, revisar y aplicar los diffs, compilar, levantar los servicios, correr el E2E, instalar y correr la app y los `integration_test` en el celular, manejar el celular por scrcpy, leer `adb logcat`, actualizar la tabla de estado | — |
| **Usuario** | Conectar el celular por USB y abrir scrcpy al empezar cada sesión · las acciones físicas: apuntar la cámara a una etiqueta, moverse para el GPS, sostener un segundo celular en el live | — |

### Para gastar pocos tokens
- **Una sesión por módulo.** Cada sesión empieza con «módulo Mx de `PLAN_INTEGRACION_PRODUCCION_2026-11-20.md`» y solo lee las rutas de la fila **Leer** de ese módulo.
- **Resultados cortos.**
  - Codex agrega un bloque al final de `PARCHES_CODEX.md`: archivos, cambio en una línea y resultado de los tests.
  - Claude actualiza la fila del módulo en §3.
  - No se escriben informes largos nuevos.
- **Las corridas de E2E** las puede hacer un agente Sonnet, que es más barato.
- **En el celular, primero lo automático y después scrcpy:**
  - Los flujos de cada módulo los corre `integration_test` en el celular (Codex los escribe y Claude solo lee si pasaron o fallaron).
  - Los fallos de red se leen de `adb logcat`, no de capturas.
  - Scrcpy con capturas (a escala 0,5) se usa solo para lo que se tiene que ver: diseño, animaciones, cámara, live y push.

### Nunca
- **Pasarela real:** no se toca.
- **Base de datos:** nada de `db:seed:large:fresh`, `--reset`, `migrate reset`, DROP ni TRUNCATE.
- **Git:** commit o push solo si se pide.
- **Cambios ajenos:** no tocar los cambios sin commit que ya hay en BackJast (`escrow`, `orders`, `payments`, `support`, `products/product-cache*`).

### Entorno
- **Postgres:** `localhost:5432/market_db`.
- **Redis:** `192.168.1.203:6379`.
- **Meilisearch:** `192.168.1.203:7700`.
- **BackJast:** :4000.
- **microlive:** :4100.
- **Celular:** Android por USB con depuración USB activa, y scrcpy abierto. Con `adb reverse`, el `localhost` del celular apunta a la PC: así `API_URL=http://localhost:4000` y `LIVES_PUBLIC_WS_URL=ws://localhost:4100` sirven igual en la PC y en el celular, sin cambiar IPs ni el `.env`.
- **Build:** se prueba con un build de depuración (`flutter run`), porque el de release bloquea `http://` (`usesCleartextTraffic=false`). El release se prueba recién en M12, contra https.
- **Cuentas:** Admin `70000001`, compradora `70000002`, tienda `70000003`, repartidor `70000007`. La contraseña es la del seed y no se escribe en ningún informe.
- **Al empezar:** comprobar que no quede un `node` viejo en :4000 o :4100. **Al terminar:** cerrar todo lo que se levantó.

```powershell
cd C:\Proyectos\Jast\BackJast; npm run build; node --enable-source-maps dist/main
```

```powershell
cd C:\Proyectos\Jast\microlive; npm run build; node dist/main.js
```

```powershell
node C:\Proyectos\Flutter\jota_store\e2e\e2e-back-2026-11-20.mjs --solo=<modulo>
```

Celular (una vez por sesión, con el celular conectado):

```powershell
adb devices
```

```powershell
adb reverse tcp:4000 tcp:4000; adb reverse tcp:4100 tcp:4100
```

```powershell
flutter run -d <id-del-celular> --dart-define=USE_MOCK=false --dart-define=ALLOW_DEMO=false --dart-define=API_URL=http://localhost:4000
```

Flujos automáticos de un módulo en el celular:

```powershell
flutter test integration_test/<modulo>_test.dart -d <id-del-celular> --dart-define=USE_MOCK=false --dart-define=API_URL=http://localhost:4000
```

Errores de red mientras se usa la app:

```powershell
adb logcat -s flutter | Select-String "DioException|statusCode: [45]|Unhandled|SocketException"
```

### Las 4 capas de prueba de cada módulo
1. **Back (E2E):** `--solo=<modulo>` del script. Prueba el contrato real por API y socket.
2. **Contrato del front (test de Dart, sin red):** con el back arriba, Claude guarda las respuestas reales del E2E en `test/contract/fixtures/<modulo>/*.json`. Codex escribe `test/contract/<modulo>_contract_test.dart`, que pasa cada JSON por el DTO y el mapper del front y comprueba que no falte ningún campo que la pantalla usa. **Esta capa detecta los fallos de comunicación** sin abrir la app y queda como regresión para siempre.
3. **Flujos automáticos en el celular:** Codex escribe `integration_test/<modulo>_test.dart`. La app nativa en el celular, contra el back real, entra con la cuenta del rol, recorre las pantallas del módulo y falla si aparece un error de red, un texto «null» o un mensaje de error. Claude lo corre y solo lee el resultado.
4. **Celular por scrcpy:** Claude maneja la app en el celular viendo la ventana de scrcpy, solo para lo que la capa 3 no puede juzgar: que se vea bien, animaciones, cámara, video del live, push, permisos, girar la pantalla y segundo plano. Lo que necesita una mano física va marcado con 🖐 y lo hace el usuario cuando Claude lo pide.

**Un módulo está listo** cuando las 4 capas pasan, `flutter analyze lib` está limpio, `flutter test` e `integration_test` en verde y `jest` del módulo en verde.

### Varios roles a la vez
- Hay un solo celular, así que los flujos de dos roles (compradora y tienda en el chat o en un live) se hacen así: **el celular con un rol y el otro rol por API desde el script**. Por ejemplo, la tienda manda un mensaje por API y se mira que llegue en vivo al celular.
- Para el live con video real (M9) hace falta un segundo celular o un emulador.

---

## 1. Orden

M0 → M1 → M2 → M3 → M4 → M5 → M6 → M7 → M8 → M9 → M10 → M11 → M12

Cada módulo usa los datos que dejó el anterior: M3 crea las órdenes que usan M4 y M5, y M8 usa la tienda de M4.

---

## 2. Módulos

### M0 · Base de pruebas (una vez, antes de todo)
| Capa | Qué |
|---|---|
| **Leer** | `e2e/e2e-back-2026-11-20.mjs`, `test/`, `lib/core/network/api_client.dart`, `lib/core/config/app_env.dart` |
| **Codex** | Filtro `--solo=auth,catalogo,compra,tienda,reparto,admin,chat,soporte,lives,microlive` en el script, con una función por bloque y el login compartido · opción `--guardar-fixtures` que escribe cada respuesta en `test/contract/fixtures/<modulo>/<caso>.json` (sin tokens ni contraseñas) · plantilla `test/contract/contract_helpers.dart` · `integration_test` en `dev_dependencies` y `integration_test/helpers.dart`: login por rol, un observador que falla ante cualquier `DioException` o 5xx, buscar textos «null» o «Error» en pantalla, y opción para correr con el back real · un primer `integration_test/m1_sesion_test.dart` de ejemplo · arreglar los 2 tests rotos de antes (`products.service.spec.ts`, por el mock de `coverage.util.ts:27`, y el timeout de `media.spec.ts:118`) |
| **Claude** | Correr `--solo=auth --guardar-fixtures` y comprobar que la carpeta se llena · `jest` completo en verde en los dos repos · con el celular conectado: `adb devices`, `adb reverse`, correr el test de ejemplo en el celular y confirmar que scrcpy se ve y responde |
| **Listo** | El script filtra y guarda fixtures; el `integration_test` de ejemplo pasa en el celular; 0 tests rotos |

### M1 · Arranque, sesión y errores
| Capa | Qué |
|---|---|
| **Leer** | Back: `src/auth`, `src/users`, `src/config`, `src/health` · Front: `core/network/*`, `core/auth`, `core/storage`, `features/auth`, `features/splash` |
| **Back** | Login de las 4 cuentas · `/users/me` · 401 sin token y con token vencido · 403 · 429 · 2FA · recuperar contraseña (se crea el código, sin correo real) · registro · `GET /config` si existe |
| **Contrato** | `login`, `me`, el error de validación (`message` como lista) y el error 500 |
| **Celular · flujos** | Splash → login con cada rol → cada rol cae en su inicio · cerrar sesión · token vencido: vuelve al login sin quedarse colgada · servidor apagado: mensaje claro y «Probar conexión» · 2FA · olvidé mi contraseña |
| **Celular · scrcpy** | Sesión guardada al cerrar y abrir la app |
| **Decidir** | ¿Refresh token? Hoy no existe y el front pide login al vencer. Si se quiere sesión larga, definir primero el contrato en el back |

### M2 · Catálogo, búsqueda y tiendas
| Capa | Qué |
|---|---|
| **Leer** | Back: `src/products`, `src/search`, `src/home`, `src/categories`, `src/stores`, `src/featured`, `src/reviews` · Front: `features/catalog`, `features/featured`, `features/saved`, `features/reviews` |
| **Back** | `/products` con filtros y paginación · `?q=` 20 veces seguidas (sin 500) · `/home/featured` con `purchasable` · detalle con tallas y medidas · tienda pública · reseñas · favoritos · Meili apagado: búsqueda por Postgres y `/health` en `degraded` |
| **Contrato** | Tarjeta de producto, detalle, destacados, tienda pública, reseña |
| **Celular · flujos** | Inicio sin sesión · búsqueda · categorías · «En La Paz / Resto de Bolivia» · detalle con «Elige tu talla» · producto «No disponible» (límite del plan) · tienda pública · guardar en favoritos · dejar una reseña · Atrás en los resultados vuelve a la portada |
| **Celular · flujos (tienda)** | Mis productos · crear y editar un producto con fotos (`/storage`) · categorías |
| **Celular · scrcpy** | Subir una foto desde la cámara o la galería |

### M3 · Carrito, checkout y pago simulado
| Capa | Qué |
|---|---|
| **Leer** | Back: `src/cart`, `src/orders` (quote, checkout, settlement), `src/payment-intents`, `src/dev`, `src/escrow`, `src/delivery-zones` · Front: `features/cart_checkout` (cart, checkout, payment, order_success, my_purchases, order_detail) |
| **Back** | Carrito con talla · cotización estándar e interprovincial · dirección y zona · orden → QR → `/dev/payments/:id/confirm` → `paymentConfirmed` · baja el stock · stock 0 rechazado · QR vencido · orden abandonada que se limpia · disputa automática |
| **Contrato** | Carrito, cotización, checkout, intento de pago, orden, detalle con PIN, línea de tiempo |
| **Celular · flujos** | Agregar al carrito → cotizar → pagar con «Simular pago (dev)» → «¡Pago recibido!» → Mis compras → detalle con PIN, «Sale a reparto …» y la ventana de recepción · el total de la app coincide con la cotización del back · QR vencido: la app lo dice y deja reintentar |
| **Celular · scrcpy** | — |

### M4 · Tienda: ventas, cobros y planes
| Capa | Qué |
|---|---|
| **Leer** | Back: `src/orders` (my-sales, ready, label), `src/payments` (my-payouts), `src/plans`, `src/subscriptions`, `src/stores` · Front: `my_sales`, `my_payments`, `store_earnings`, `features/subscriptions`, `bank_details`, `features/store_staff` |
| **Back** | `my-sales`, `my-sales/summary` y `my-payouts` cuadran (sin duplicar lo «liberado») · marcar listo · etiqueta QR · payout aceptado o rechazado con `/dev/payouts/:id/accept\|reject` · plan y límite · datos bancarios · personal de la tienda |
| **Contrato** | Venta, resumen, payout, plan, etiqueta |
| **Celular · flujos** | Cambiar a «Mi tienda» · Mis ventas → detalle → «Listo para recoger» → etiqueta · Ingresos y Mis cobros muestran el mismo total · cuenta bancaria · Mi plan, cambio de plan y límite · invitar a alguien del personal |
| **Celular · scrcpy** | Imprimir o compartir la etiqueta |

### M5 · Reparto, depósito y seguimiento
| Capa | Qué |
|---|---|
| **Leer** | Back: `src/delivery`, `src/shipments`, `src/warehouse`, `src/handoffs` · Front: `features/logistics`, `features/warehouse`, `admin_shipments`, `admin_shifts`, `admin_riders`, `admin_logistics_v4_screens.dart` |
| **Preparar** | Claude crea por API envíos para que Jorge tenga 2 o más rutas y 1 prioritario vencido |
| **Back** | `canStart` y `queuePosition` · las rutas vacías o pasadas se cierran solas · prioritario vencido: un aviso agrupado (N1) · prioritario con moto libre (N3) · envío atascado: se reprograma con aviso · recojo → depósito → entrega con PIN · reinicio del back a media mañana: las rutas se generan igual · los avisos «No se generaron las rutas» llegan agrupados |
| **Contrato** | Ruta (con `canStart` y `queuePosition`), parada, envío, seguimiento (`estimatedDispatchLabel` y `receptionWindow`), turno, mapa |
| **Celular · flujos** | Repartidor: Mis rutas en orden, «Iniciar antes (n.º N)», detalle de la parada, Mi turno, ganancias · Depósito: recepción · Admin: Envíos con filtros, Rutas, Turnos (vista semanal) · Compradora: Seguimiento |
| **Celular · scrcpy** | Permisos de ubicación y cámara · entregar con PIN · 🖐 escanear la etiqueta impresa o mostrada en la PC · 🖐 GPS en segundo plano: caminar con el celular y ver la posición en el mapa en vivo del admin (por API) |
| **Codex** | Agrupar los avisos de turnos (`shifts.service.ts:420/550/579`) · revisar la regla de 3 h del prioritario si N3 sigue |

### M6 · Notificaciones y push
| Capa | Qué |
|---|---|
| **Leer** | Back: `src/notifications`, `src/users` (devices) · Front: `features/notifications`, `core/push`, `core/realtime` |
| **Back** | Lista paginada, marcar como leída, badge · registro de dispositivo · envío FCM (con `FCM_SERVICE_ACCOUNT_JSON`) |
| **Contrato** | Notificación de cada tipo que existe en el back (un fixture por `type`) y los links internos de cada una |
| **Celular · flujos** | Historial · tocar cada tipo abre la pantalla correcta (`/admin/delivery/shipments?status=…`, `/orders`, rutas, live…) · el badge baja al leerlas |
| **Celular · scrcpy** | Llega el push con la app cerrada y abre la pantalla correcta · requiere `google-services.json` |

### M7 · Chat y tiempo real del back
| Capa | Qué |
|---|---|
| **Leer** | Back: `src/chat` y el gateway socket.io del back · Front: `features/chat`, `core/realtime` |
| **Back** | `joinChat` → `newMessage`, `inboxMessage`, `storeMessage`, `newChatSession` · respaldo por HTTP · reconexión |
| **Contrato** | Sesión de chat, mensaje y payloads del socket |
| **Celular · flujos** | Compradora en el celular y tienda por API: los mensajes llegan en vivo en los dos sentidos · cortar el back 10 s y volver: se reconecta y vuelve a entrar a la sala · indicador «En línea» |
| **Celular · scrcpy** | Chat con la app en segundo plano → push |

### M8 · Soporte, identidad, ofertas y admin
| Capa | Qué |
|---|---|
| **Leer** | Back: `src/support`, `src/identity`, `src/offers`, `src/admin`, `src/analytics` · Front: `features/support`, `features/identity`, `features/offers_ranking`, `features/admin` (excepto logística y lives) |
| **Back** | Ticket de soporte de punta a punta · verificación de identidad manual (KYC) · ofertas y ranking · panel, usuarios, disputas, órdenes, reporte de pagos, auditoría, tarifas de envío, destacados |
| **Contrato** | Ticket, KYC, oferta, panel y una fila de cada lista del admin |
| **Celular · flujos** | Reportar un problema → el admin lo ve y responde → el usuario ve la respuesta · KYC: enviar y aprobar · crear una oferta y verla en el ranking · todas las pantallas del admin cargan sin errores de red |
| **Celular · scrcpy** | Foto del documento para el KYC |

### M9 · Lives: back y microlive
| Capa | Qué |
|---|---|
| **Leer** | Back: `src/lives`, `docs/lives-microservicio.md` · microlive: `src/realtime`, `src/media` · Front: `features/lives`, `features/admin/.../lives`, `core/realtime` |
| **Back** | Crear, catálogo, start, feed y join · socket: comentario, like, presencia, fijar y borrar · regalo con saldo, sin saldo y duplicado · compra con `liveId` · mute y unmute (`muted`), kick · token de sala vencido y renovación · fin y estadísticas · `/lives/me/earnings` (`nextPayoutAt`, `sales.byLive`) · recarga de monedas con QR simulado → `coins.credited` · admin: terminar un live, regalos, paquetes y ajuste de monedas · 10 espectadores a la vez · Redis caído: microlive no se cae |
| **Contrato** | Live, feed, join (`wsUrl` y token), `live.state` (con `media` y `muted`), cada evento del socket, regalo, billetera, earnings |
| **Celular · flujos** | Compradora en el celular y tienda por API (y al revés: la tienda transmite en el celular y la compradora comenta por API) · feed horizontal · comentarios y likes en vivo en los dos sentidos · regalo con animación y saldo actualizado · producto fijado → comprar → la tienda ve el aviso · silenciar y quitar el silencio (el espectador ve el cambio) · finalizar y ver el resumen · «Mis lives» muestra las ventas por live (**falta en el front**) · Mis monedas: recarga simulada |
| **Celular · scrcpy** | Pantalla horizontal al entrar y vertical al salir · animaciones de regalos y corazones · transmitir con cámara y micrófono (LiveKit real, `MEDIA_PROVIDER` real), cambiar de cámara · perder el wifi y volver · requiere el LiveKit de `livekit.yaml` levantado · 🖐 ver el video en un segundo celular o en un emulador |
| **Codex** | Mostrar `sales` en «Mis lives» · reconexión de microlive a Redis con backoff |

### M10 · Resiliencia y rendimiento
| Capa | Qué |
|---|---|
| **Leer** | Back: `src/health`, `src/prisma`, `src/common/redis`, `ecosystem.config.js` · microlive: conexión a Redis |
| **Back** | Postgres reiniciado con el back arriba: reconecta solo (el 20-11 el back quedó colgado sin conexiones) · `/health` solo da 200 o 503, nunca 500 · Redis y Meili caídos y de vuelta · back bajo PM2 (`ecosystem.config.js`): si se mata el proceso, vuelve solo y los cron siguen · 50 usuarios en catálogo y 20 en checkout (autocannon) |
| **Celular · flujos** | Con cada corte, la app muestra un error claro y se recupera sola cuando vuelve el servicio · Mis rutas, Envíos y el mapa en vivo cargan en menos de 2 s con la base grande |
| **Listo** | 0 respuestas 5xx; p95 < 1 s en el catálogo y < 3 s en el checkout |

### M11 · Regresión completa en el celular
| Capa | Qué |
|---|---|
| **Leer** | Solo §3 de este plan |
| **Claude** | E2E completo (todas las `--solo`) · `flutter test` (con todos los contratos) · `flutter analyze lib` · todos los `integration_test/*` seguidos en el celular |
| **Celular · scrcpy** | Con la app recién instalada (sin datos): los 4 roles con el flujo completo, cambiando de cuenta en el mismo celular (comprar → preparar → recoger → depósito → entregar → cobrar) · un live · notificaciones push · 🖐 lo que se marcó con 🖐 en los módulos y quedó pendiente |
| **Listo** | Todo en verde. Esta es la versión candidata |

### M12 · Preparación para producción (sin pasarela)
| Capa | Qué |
|---|---|
| **Back** | Dominio propio con https (no devtunnels) · `NODE_ENV=production`, `SEED_TEST_ACCOUNTS=false` · secretos nuevos: JWT, `QR_ENCRYPTION_KEYS` / `KID`, `IDENTITY_HASH_SECRET`, `ENCRYPTION_SECRET`, `LIVES_SERVICE_SECRET`, `LIVES_TOKEN_SECRET` · PM2 para back y microlive · respaldo automático de la base · Redis y Meili con contraseña y sin acceso público · LiveKit en el servidor con TURN · CORS solo para el dominio · `FCM_SERVICE_ACCOUNT_JSON` · correo con dominio (Resend) · rutas `/dev/*` apagadas en producción (verificar que den 404) · logs y alertas sobre `/health` |
| **Front** | Keystore propio (`crear_keystore.bat`, `android/key.properties`) guardado fuera del proyecto · `applicationId` definitivo **antes** de la primera subida · `google-services.json` · `compilar_produccion.bat` con `USE_MOCK=false`, `ALLOW_DEMO=false` y `API_URL=<dominio>` → `flutter build appbundle` · subir la versión desde `0.3.0+3` · «Simular pago (dev)» y las herramientas de prueba no salen en release · reporte de errores (Crashlytics o Sentry) · política de privacidad y términos publicados · declaración de ubicación en segundo plano en Play Console |
| **Prueba** | Instalar el `.aab` (por pista interna) contra el servidor de producción con datos limpios: registro real, una compra con pago simulado **solo en staging** y un live |
| **Listo** | Versión lista para subir; solo falta la pasarela (§4) |

---

## 3. Estado (una fila por módulo; se actualiza al cerrarlo)

| Módulo | Back | Contrato | Celular · flujos | Celular · scrcpy | Notas |
|---|---|---|---|---|---|
| M0 Base | — | — | — | — | Pendiente: filtro del script, fixtures y 2 tests rotos |
| M1 Sesión | Básico OK 20-11 | — | — | — | Falta 2FA, recuperación y 429; decidir el refresh token |
| M2 Catálogo | Básico OK 20-11 | — | — | — | Meili en .203 con `inSync` |
| M3 Compra | Básico OK 20-11 | — | — | — | El stock baja; falta el QR vencido |
| M4 Tienda | Básico OK 20-11 | — | — | — | Falta cuadrar los totales y el límite del plan |
| M5 Reparto | ⚠️ | — | — | — | `canStart` y N1 sin datos; N3 «motos ocupadas» abierto |
| M6 Notificaciones | Parcial | — | — | — | Falta `google-services.json` para el push |
| M7 Chat | Básico OK 20-11 | — | — | — | — |
| M8 Soporte y admin | — | — | — | — | — |
| M9 Lives | Corregido 20-11 | — | Demo OK | — | El front no muestra `sales`; LiveKit real sin probar |
| M10 Resiliencia | — | — | — | — | El 20-11 el back quedó colgado sin conexiones a Postgres |
| M11 Regresión | — | — | — | — | — |
| M12 Producción | — | — | — | — | Ver la lista del módulo |

Front al 20-11: `flutter analyze lib` limpio y `flutter test` 10/10.

---

## 4. Al final: pasarela de pago real

Cuando M12 esté listo:
1. QR del banco y webhook firmado (`POST /orders/webhook/payment`) en sandbox: pago, QR vencido, pago tardío, reembolso de una disputa, `PAYOUT_COMPLETED` y `PAYOUT_FAILED`.
2. Repetir M3, M4 y M9 (la recarga de monedas) con la pasarela en sandbox.
3. Pasar a producción y publicar.
