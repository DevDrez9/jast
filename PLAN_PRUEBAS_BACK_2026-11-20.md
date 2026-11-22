# Jast: plan de pruebas del back por módulos (BackJast + microlive)

**Armado:** 20-11-2026 · **Base:** E2E del 20-11 (`PRUEBA_E2E_BACK_2026-11-20.md`): 101 OK, 0 fallos, 2 sin probar · **Script:** `e2e/e2e-back-2026-11-20.mjs`

---

## 0. Cómo se trabaja (para gastar pocos tokens)

- **Un módulo por sesión.** Cada sesión empieza diciendo «módulo Mx del `PLAN_PRUEBAS_BACK_2026-11-20.md`» y no lee nada fuera de la fila «Leer» de ese módulo.
- **Codex** (sin red y sin escritura en `C:\Proyectos\Jast`):
  - Trabaja en las copias `jota_store\.jast-verify-BackJast` y `.jast-verify-microlive`. Claude las refresca antes con solo las carpetas del módulo.
  - Corre `tsc` y `jest` **solo de esas carpetas**.
  - Entrega un bloque corto al final de `PARCHES_CODEX.md`: archivos, cambio en una línea y resultado de los tests.
- **Claude**:
  - Refresca la copia, revisa el diff de Codex, lo aplica, compila y levanta los servicios.
  - Corre **solo la parte del script de ese módulo**.
  - Actualiza una fila de la tabla §3 (sin informes largos nuevos).
  - La corrida E2E la puede hacer un agente Sonnet.
- **Nunca:**
  - Pasarela real: solo `PAYMENT_PROVIDER=fake`.
  - `db:seed:large:fresh`, `--reset`, `migrate reset`, DROP o TRUNCATE.
  - Commit o push sin pedirlo.
  - Tocar los cambios ajenos sin commit de BackJast (`escrow`, `orders`, `payments`, `support`, `products/product-cache*`).
- **Infra:**
  - Postgres `localhost:5432/market_db`
  - Redis `192.168.1.203:6379`
  - Meilisearch `192.168.1.203:7700`
  - BackJast :4000
  - microlive :4100
- **Al empezar:** comprobar que no quede un `node` viejo en :4000 o :4100. **Al terminar:** cerrar lo que se levantó.
- **Cuentas:** Admin `70000001`, compradora `70000002`, tienda `70000003`, repartidor `70000007`. La contraseña es la del seed y no se escribe en los informes.

```powershell
cd C:\Proyectos\Jast\BackJast; npm run build; node --enable-source-maps dist/main
```

```powershell
cd C:\Proyectos\Jast\microlive; npm run build; node dist/main.js
```

```powershell
node C:\Proyectos\Flutter\jota_store\e2e\e2e-back-2026-11-20.mjs --solo=<modulo>
```

---

## 1. Orden sugerido

M0 → M8/M9 (lo último que cambió) → M5 (lo que más falla) → M3 → M2 → M1, M4, M6, M7 → M10 → M11

---

## 2. Módulos

### M0 · Base y script (una vez)
| | |
|---|---|
| **Leer** | `e2e/e2e-back-2026-11-20.mjs` |
| **Codex** | Agregar `--solo=auth,catalogo,compra,tienda,reparto,admin,chat,lives,microlive` al script. Cada bloque es una función, el login es compartido y al final hay un resumen de una línea por caso. Arreglar los 2 tests rotos de antes: `src/products/products.service.spec.ts` (falta el mock para `coverage.util.ts:27`) y el timeout de `microlive/src/media/media.spec.ts:118` |
| **Claude** | `node e2e… --solo=auth` funciona; `jest` completo en verde en los dos repos |
| **Listo** | Script con filtro y 0 tests rotos |

### M1 · Auth y usuarios
| | |
|---|---|
| **Leer** | `src/auth`, `src/users`, `lib/core/network/auth_interceptor.dart` |
| **Casos** | Login de las 4 cuentas · `/users/me` · 401 sin token y con token vencido · 2FA · recuperar contraseña (sin correo real: ver que se crea el código) · cambio de contacto · límite de intentos (429) |
| **Codex** | Specs que falten. Decidir con el usuario si hace falta refresh token (hoy no existe: el front pide login al vencer) |
| **Listo** | Todos OK y la decisión del refresh tomada |

### M2 · Catálogo y búsqueda
| | |
|---|---|
| **Leer** | `src/products`, `src/search`, `src/home`, `src/categories`, `src/stores` |
| **Casos** | `GET /products` con filtros y paginación · `?q=` 20 veces seguidas (sin 500) · `/home/featured` con `purchasable` · detalle con tallas · tienda pública |
| **Casos (resiliencia)** | Meili apagado: la búsqueda sigue por Postgres y `/health` da `degraded` (200) · Meili vuelve: `search:reindex` deja `inSync: true` |
| **Listo** | p95 < 1 s en el catálogo y 0 respuestas 5xx |

### M3 · Carrito, checkout, pagos y stock
| | |
|---|---|
| **Leer** | `src/cart`, `src/orders` (checkout, quote, settlement), `src/payments`, `src/payment-intents`, `src/dev`, `src/escrow` |
| **Casos** | Carrito con talla · cotización estándar · orden → QR → pago simulado → `paymentConfirmed` · el stock baja · compra con stock 0 rechazada · QR vencido · pago tardío · disputa y reembolso · liberación de custodia y payout (`PAYOUT_COMPLETED` / `FAILED` con `/dev/payouts/:id/accept\|reject`) |
| **Listo** | Todos OK; el stock nunca queda negativo |

### M4 · Tienda
| | |
|---|---|
| **Leer** | `src/orders` (my-sales), `src/payments` (my-payouts), `src/plans`, `src/stores` |
| **Casos** | `my-sales` y `my-sales/summary` cuadran con `my-payouts` (sin duplicar lo «liberado») · marcar listo · etiqueta QR · límite del plan: los productos salen con `purchasable: false` |
| **Listo** | Los totales coinciden entre los tres endpoints |

### M5 · Reparto (delivery, turnos, rutas, prioritario)
| | |
|---|---|
| **Leer** | `src/delivery`, `src/shipments`, `src/warehouse`, `src/handoffs` |
| **Preparar** | Claude crea por API envíos de prueba para que Jorge tenga 2 o más rutas y 1 prioritario vencido |
| **Casos** | `canStart` y `queuePosition` en orden · las rutas vacías o pasadas se cierran solas · prioritario vencido: **un** aviso agrupado (N1) · prioritario con moto libre: `canCheckout: true` (N3) · envío atascado: se reprograma y llega «Envíos atrasados» · reinicio del back a media mañana: las rutas del día se generan igual · avisos «No se generaron las rutas» agrupados en uno solo |
| **Codex** | Agrupar los avisos de turnos (`shifts.service.ts:420/550/579`) y revisar la regla de 3 h del prioritario si N3 sigue fallando |
| **Listo** | Todos OK; `GET /admin/delivery/shipments` y `GET /delivery/runs` < 1 s |

### M6 · Admin y notificaciones
| | |
|---|---|
| **Leer** | `src/admin`, `src/notifications`, `src/analytics` |
| **Casos** | Panel · envíos con `?status=&deliveryType=&city=` · rutas · notificaciones paginadas · registro de dispositivo (`/users/me/devices`) · push FCM (solo si hay `FCM_SERVICE_ACCOUNT_JSON`) |
| **Listo** | Todos OK |

### M7 · Chat y soporte (socket del back)
| | |
|---|---|
| **Leer** | `src/chat`, `src/support`, el gateway socket.io del back |
| **Casos** | `joinChat` → `newMessage` / `inboxMessage` / `storeMessage` · reconexión y reingreso a las salas · envío por HTTP de respaldo · ticket de soporte |
| **Listo** | Todos OK |

### M8 · Lives en BackJast (monedas, regalos, ganancias)
| | |
|---|---|
| **Leer** | `src/lives`, `docs/lives-microservicio.md` |
| **Casos** | Crear, catálogo, start, feed y join · regalo con saldo, sin saldo y duplicado (`duplicate: true`) · compra con `liveId` · fin y estadísticas · `/lives/me/earnings` con `nextPayoutAt` y `sales.byLive` coherentes con las órdenes · recarga de monedas (QR simulado) → `coins.credited` · admin: terminar un live, CRUD de regalos y ajuste de monedas |
| **Front** | «Mis lives» todavía no muestra `sales` de earnings: agregarlo (Codex, en `lib/`) |
| **Listo** | Todos OK y el front muestra las ventas por live |

### M9 · microlive
| | |
|---|---|
| **Leer** | `microlive/src/realtime`, `microlive/src/media` |
| **Casos** | Mute y unmute (`muted: true/false` y `live.state.muted` al reconectar) · kick · reporte, borrado y fijado de comentarios · token de sala vencido: rechazo y renovación con un nuevo `join` · 10 espectadores a la vez (presencia y `like.burst`) · fin del live con espectadores · Redis caído: microlive **no** se cae (hoy termina por `MaxRetriesPerRequestError`) |
| **Codex** | Reconexión a Redis con backoff sin matar el proceso |
| **Listo** | Todos OK y microlive sobrevive al corte de Redis |

### M10 · Resiliencia y carga (transversal)
| | |
|---|---|
| **Casos** | Postgres reiniciado con el back arriba: reconecta solo (el 20-11 quedó colgado sin conexiones) · `/health` nunca da 500, solo 200 o 503 · 50 usuarios en catálogo y 20 en checkout (k6 o autocannon) |
| **Codex** | Corregir lo que salga: pool de Prisma, timeouts de `/health`, índices |
| **Listo** | 0 respuestas 5xx; p95 < 1 s en el catálogo y < 3 s en el checkout |

### M11 · Front ↔ back (cierre)
| | |
|---|---|
| **Leer** | `AUDITORIA_FRONT_BACK_2026-11-20.md` (solo «Pedidos al back») |
| **Casos** | `flutter analyze lib` y `flutter test` · app en el celular contra :4000 (compradora, tienda, repartidor y live) |
| **Listo** | Analyze limpio, tests en verde y flujo completo en el celular |

---

## 3. Estado (una fila por módulo; actualizar al cerrarlo)

| Módulo | Estado | Último resultado / pendiente |
|---|---|---|
| M0 Base | Pendiente | Script sin filtro; 2 tests rotos de antes |
| M1 Auth | ✅ Básico OK 20-11 | Falta 2FA, recuperación, 429 y la decisión del refresh |
| M2 Catálogo | ✅ Básico OK 20-11 | Meili en .203 con `inSync`; falta la resiliencia |
| M3 Compra | ✅ Básico OK 20-11 | El stock baja; falta QR vencido, disputa y payouts |
| M4 Tienda | ✅ Básico OK 20-11 | Falta cuadrar los totales y el límite del plan |
| M5 Reparto | ⚠️ | `canStart` / `queuePosition` y N1 sin probar (sin datos); N3 «motos ocupadas» abierto; avisos de turnos sin agrupar |
| M6 Admin | ✅ Básico OK 20-11 | Falta push |
| M7 Chat | ✅ Básico OK 20-11 | Falta la reconexión |
| M8 Lives back | ✅ Corregido 20-11 | `nextPayoutAt` y `sales` OK; el front aún no muestra `sales` |
| M9 microlive | ✅ Corregido 20-11 | Unmute OK; falta kick, token vencido, carga y corte de Redis |
| M10 Resiliencia | Pendiente | El 20-11 el back de :4000 quedó colgado sin conexiones a Postgres |
| M11 Front | ✅ analyze y test OK 20-11 | Falta la prueba en el celular |

Los pendientes para producción (pasarela real, dominio, PM2, secretos, FCM, correo) siguen en `FALLOS_BACK_2026-11-19.md` §5.
