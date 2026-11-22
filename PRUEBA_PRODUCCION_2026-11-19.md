# Jast: prueba front + back y qué falta para producción

**Fecha:** 19-11-2026, 13:28–13:58 · **App:** `jota_store` 0.3.0+3, build de depuración en el Galaxy S10 por scrcpy · **Servidor:** `https://82xmdjxm-4000.brs.devtunnels.ms` (pago simulado) · **Cuentas:** Daniela `70000002` (compradora), Marco `70000003` (tienda), Admin `70000001`, Jorge `70000007` (repartidor estándar)

**Respaldo de `lib` antes del arreglo de hoy:** `_tmp_claude/lib_antes_fix_2026-11-19.tgz` · **Analizador (VS Code):** 0 errores, 0 avisos (solo el TODO de `commerce_models.dart`)

---

## 1. Resultado de la prueba

| Área | Estado | Detalle |
|---|---|---|
| Conexión | ✅ | «Probar conexión»: en línea, 810 ms. Tiempo real «En línea» |
| Catálogo sin sesión | ✅ | Portada, destacados, tiendas, «En La Paz» / «Del resto de Bolivia», búsqueda «falda», detalle con «Elige tu talla» y «Medidas por talla», «Elige tu talla primero» |
| Compradora | ✅ | Carrito con talla → cotización (Bs 170 + 15 + 1 = **Bs 186**) → QR → «Simular pago (dev)» → «¡Pago recibido!» con la tarifa de servicio (PT7 ✅) → Mis compras → detalle con PIN. Chat con la tienda en vivo. Notificaciones «Orden creada», «Pago exitoso», «Disputa automática abierta» |
| Tienda | ✅ con 1 fallo (arreglado) | Cambio a «Mi tienda», Mis ventas («Sin costo cargado», PT8 ✅), detalle «Listo para recoger», etiqueta QR, Ingresos, Mis cobros, tienda pública |
| Admin | ✅ | Panel (490 usuarios, 6081 órdenes), Envíos, Turnos (vista semanal abre en jueves, PT3 ✅; aviso «Rutas de hoy sin generar») |
| Repartidor | ⚠️ | «Mis rutas» y «Mi turno» cargan, pero la cola está bloqueada por rutas viejas vacías (ver B2) |

Compra creada en la prueba: **#JST-9CECA448** (Daniela → Estilo Total, Falda midi azul artesanal talla M, Bs 186, pagada, «La tienda prepara tu pedido»).

---

## 2. Arreglado hoy en el front

| # | Fallo | Arreglo | Archivos | Comprobado |
|---|---|---|---|---|
| F1 | **«Liberado» duplicado.** Mis ventas y Mis cobros decían Bs 1.680,60; lo cobrado era Bs 840,30. `GET /payments/my-payouts` manda un evento por paso (`PAYOUT_INITIATED` y `PAYOUT_COMPLETED`) y el front los sumaba todos | Solo se suman los `PAYOUT_COMPLETED`, una vez por orden (`releasedFromPayouts`) | `store_provider.dart`, `my_sales_screen.dart`, `my_payments_screen.dart` | ✅ Mis cobros: Bs 840,30 (igual que Ingresos) |

---

## 3. Fallos del BACK

| # | Prioridad | Fallo | Qué pasó |
|---|---|---|---|
| B1 | **Alta** | **No se generaron las rutas de recojo de hoy** | Todos los turnos de recojo de La Paz dicen «Rutas de hoy sin generar» (`generationToday: MISSED`). El cron de las 08:45 no corrió o el servidor no estaba arriba. En producción esto deja a las tiendas sin recojo: hace falta que el cron corra siempre (proceso supervisado) y un aviso al admin cuando falla |
| B2 | **Alta** | **Rutas viejas vacías bloquean las de hoy** | Jorge tiene 9 rutas de entrega del **5 nov** en «Asignada» con **0 paradas · 0 paquetes**. Las 2 rutas de hoy (19 nov, con paquetes) quedan «En cola: inicia primero la anterior». Pedido: cerrar solas las rutas sin paradas y las de días pasados, y no contarlas en la cola |
| B3 | **Alta** | **Envíos atascados sin aviso** | #JST-D3CC692A está «Listo para recoger» desde el 5 nov (14 días) con la ruta de recojo asignada y nunca hecha. Sigue diciendo «sale a reparto el 5 nov». #3F818BB2 (prioritario) sigue «En camino» desde el 4 nov. Pedido: reprogramar al siguiente turno, recalcular la fecha y avisar al admin pasado un plazo |
| B4 | Media | **Fecha estimada distinta** entre checkout y pedido (sigue BT5) | El checkout dijo «Llega mañana entre 15:00–19:00»; el pedido dice «sale a reparto el 19 nov» (hoy), cuando la tienda todavía no lo marcó listo |
| B5 | Media | **Stock que no baja** (verificar) | «Jean recto azul» y «Polera oversize negra» de Tienda Demo Jast siguen con stock 50 después de varias ventas pagadas (por ejemplo #JST-D3CC692A, 5 nov). Si el stock no se descuenta al pagar, en producción se venderá lo que no hay |
| B6 | Media | **Prioritario «todas las motos ocupadas»** a las 13:37 (verificar BT1) | Hay 29 repartidores activos y turnos de motos de 08:00 a 22:00. Puede que las motos sigan «ocupadas» por envíos viejos que nunca se cerraron (B3) |
| B7 | Baja | Seed: fotos que no corresponden | «Paleta de sombras» con esmalte, «Arenero» con Whiskas, «Falda de jean verde» con vestido rojo; «Jean recto azul/vino» sin foto (B5 anterior). No afecta a producción, sí a las demos de la beta |

---

## 4. Fallos menores del FRONT: corregidos (14:00–14:10)

Respaldo de `lib` antes de estos cambios: `_tmp_claude/lib_antes_fix_2026-11-19.tgz`. Analizador de VS Code: 0 errores, 0 avisos (solo el TODO). Hot reload sin errores.

| # | Fallo | Arreglo | Archivos | Comprobado |
|---|---|---|---|---|
| P1 | Atrás de Android en los resultados de búsqueda cerraba la app | Con una búsqueda o categoría activa, Atrás limpia los filtros y vuelve a la portada (`PopScope`). Sin filtros, Atrás funciona como antes | `home_catalog_screen.dart` | ✅ (Marco, «falda» → Atrás → portada) |
| P2 | Lista de turnos: el nombre quedaba angosto («Recojo Sopoc / achi») | El aviso «Rutas de hoy sin generar» pasó debajo del turno; a la derecha solo quedan «En curso» y los repartidores | `admin_shifts_screen.dart` | Pendiente (admin) |
| P3 | Rutas vacías (0 paradas, 0 paquetes) bloqueaban la cola | `isEmptyRun`: van al final, dicen «Ruta vacía: no tiene paquetes, no hace falta iniciarla», no tienen «Iniciar» y no cuentan en la cola (lista y detalle). El back igual debe cerrarlas (B2) | `rider_runs_screen.dart` | ✅ (Jorge: la ruta de recojo con paquete tiene «Iniciar ruta»; las 9 vacías quedan abajo) |
| P4 | El admin veía «Quiero vender en Jast» | Se oculta para admin, soporte, encargado, repartidor y depósito | `account_screen.dart` | Pendiente (admin) |
| P5 | Fechas con año («19 nov 2026») | `formatDate` muestra el año solo si no es el actual (`withYear: true` para forzarlo). Aplica en toda la app | `formatters.dart` | ✅ («Depósito LPZ · 5 nov · sale 14:20») |
| P6 | Marco entraba en «Comprar» | El código ya guardaba el modo por usuario (05-11). Esta vez se eligió «Mi tienda», se cerró sesión y se volvió a entrar | — | ✅ (Marco entró directo en «Mi tienda») |

---

## 5. Qué falta para pasar a producción

### Back (bloqueantes)
1. **Pasarela de pago real**: hoy el pago es simulado. Falta el QR del banco con el webhook firmado (`POST /orders/webhook/payment`), probado primero en sandbox: pago, QR vencido, pago tardío, reembolso de disputa y pago a la tienda (`PAYOUT_COMPLETED` / `FAILED`).
2. **Servidor estable**: dominio propio con https (no devtunnels), `NODE_ENV=production`, `SEED_TEST_ACCOUNTS=false`, base con respaldos automáticos y monitoreo (`/health`, logs, alertas).
3. **Secretos de producción**: `QR_ENCRYPTION_KEYS` / `QR_ENCRYPTION_KID`, `IDENTITY_HASH_SECRET`, `ENCRYPTION_SECRET` y JWT nuevos (no los de desarrollo).
4. **Crons confiables** (B1): generación de rutas, liberación de custodia, reintento del prioritario y vencimiento de QR, con aviso cuando no corren.
5. **Limpieza del ciclo de reparto** (B2, B3, B4, B6).
6. **Stock** (B5).
7. **Push**: credenciales de FCM (`FCM_SERVICE_ACCOUNT_JSON`).
8. **Correo** con dominio (Resend): recuperar contraseña y cambio de contacto. No se probó hoy.
9. **Rendimiento**: «Mis rutas» y el mapa en vivo con 45 s de espera (BT4/B7 anteriores) aguantan con pocos datos; con datos reales hay que paginar o cachear.

### Front (bloqueantes)
1. **Firma de release**: no existe `android/key.properties`, así que el APK de release se firma con la clave de depuración. Correr `crear_keystore.bat`, guardar el `.jks` y sus contraseñas fuera del proyecto (si se pierden, no se puede actualizar la app en Play Store).
2. **`applicationId`**: hoy es `devdrez.jota_store`. Decidir el definitivo (por ejemplo `bo.jast.app`) **antes** de subir a Play Store: después no se puede cambiar.
3. **Build de producción**: `USE_MOCK` vale `true` por defecto. Hace falta un `compilar_produccion.bat` con `--dart-define=USE_MOCK=false --dart-define=ALLOW_DEMO=false --dart-define=API_URL=<dominio de producción>` y `flutter build appbundle` (Play Store pide `.aab`). `compilar_testers.bat` todavía apunta a devtunnels.
4. **Firebase**: falta `android/app/google-services.json` (sin él el push queda apagado).
5. **Versión**: subir de `0.3.0+3`. El `Jast-testers.apk` es del 22-10: recompilar para la beta.

### Front (recomendado)
- Reporte de errores (Crashlytics o Sentry): hoy no hay forma de ver los fallos de los usuarios.
- Play Store: política de privacidad publicada, ficha de la app y la declaración de **ubicación en segundo plano** del repartidor (Google pide justificarla con un video).

### Ya está bien para producción
- Logs de red (`LogInterceptor`), «Simular pago (dev)», las herramientas de prueba y la lista de cuentas de prueba del menú solo salen en depuración o en demo.
- `usesCleartextTraffic` en `false` para release (solo https).
- Analizador sin errores.

---

## 6. Orden sugerido
1. Back: B1, B2, B3 y B5 (sin esto el reparto se traba con pedidos reales).
2. Back: pasarela en sandbox + dominio estable. Front: keystore, `applicationId`, Firebase y `compilar_produccion.bat`.
3. Beta cerrada con el APK nuevo y pagos de sandbox, con este plan: `PLAN_PRUEBAS_REALES_2026-10-29.md`.
4. Pasarela en producción y publicación.
