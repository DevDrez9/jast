# Jast: fallos y faltantes del FRONT (19-11-2026)

**App:** `jota_store` 0.3.0+3 · **Probado en:** Galaxy S10 por scrcpy, build de depuración, contra `https://82xmdjxm-4000.brs.devtunnels.ms` · **Analizador (VS Code):** 0 errores, 0 avisos (solo el TODO de `commerce_models.dart`) · **Respaldos de `lib`:** `_tmp_claude/lib_antes_fix_2026-11-19.tgz` (antes de los arreglos) y `_tmp_claude/lib_antes_back_2026-11-19.tgz` (antes de adaptar la guía del back). La app se reinstaló desde VS Code a las 15:17 con todos los cambios

Detalle de las pruebas: `PRUEBA_PRODUCCION_2026-11-19.md` y `PRUEBA_BACK_CORREGIDO_2026-11-19.md`.

---

## 1. Fallos: corregidos (15:12–15:45)

No quedan fallos abiertos del front.

| # | Fallo | Arreglo | Archivos | Comprobado |
|---|---|---|---|---|
| F1 | Los productos de una tienda en el límite de su plan se veían disponibles en las tarjetas; recién el detalle decía «No disponible por ahora» | El back ya manda `purchasable` en la tarjeta y el front lo guardaba, pero no lo mostraba. Ahora la tarjeta del catálogo y la de «Destacados» apagan la foto y muestran «No disponible» cuando `purchasable` es `false` | `product_card.dart`, `home_featured_widget.dart` | Pendiente: después del seed ya no había un producto en el límite para verlo (el de Fit Sajama no aparece) |
| F2 | «Ver carrito» del aviso «Agregado al carrito» no abría el carrito | No era un fallo del botón: el aviso duraba 4 s y en la prueba se tocó cuando ya se había cerrado. Ahora dura 6 s | `product_detail_screen.dart` | ✅ «Al carrito» → «Ver carrito» abre «Mi carrito» |
| F3 | La tienda veía «sale a reparto el 20 nov» y la compradora «mañana» | Ya lo resolvía el cambio de `estimatedDispatchLabel` (A7): la tienda abre el detalle con `GET /orders/:id`, que trae el texto. No hacía falta tocar `my-sales` | — | ✅ Marco: «En el depósito · sale a reparto mañana» |

## 2. Sin probar todavía

| # | Qué | Cómo probarlo |
|---|---|---|
| T1 | «Mis rutas» con `canStart` / `queuePosition`: botón «Iniciar antes (n.º N en la cola)» y aviso «Orden sugerido…» en el detalle | Repartidor con 2 o más rutas asignadas |
| T2 | Admin › Rutas abierto desde «Rutas vencidas cerradas» (`?status=CANCELLED`) | Tocar ese aviso como admin |
| T3 | «Tu pedido cambió de fecha» → abre «Mis compras» | Tocar ese aviso como compradora |
| T4 | Notificaciones push con la app cerrada | Requiere Firebase (sección 4) |
| T5 | Recuperar contraseña y cambiar correo/celular con código | Requiere el correo del back |

## 3. Arreglado hoy (ya comprobado salvo donde se indica)

| # | Arreglo | Archivos |
|---|---|---|
| A1 | «Liberado» contaba dos veces cada pago (Bs 1.680,60 → Bs 840,30): solo suma `PAYOUT_COMPLETED`, una vez por orden | `store_provider.dart`, `my_sales_screen.dart`, `my_payments_screen.dart` |
| A2 | Atrás de Android en una búsqueda cerraba la app: ahora limpia la búsqueda | `home_catalog_screen.dart` |
| A3 | Lista de turnos: el aviso «Rutas de hoy sin generar» va debajo y el nombre ya no se corta | `admin_shifts_screen.dart` |
| A4 | Rutas vacías (0 paradas, 0 paquetes): «Ruta vacía…», al final y sin bloquear la cola | `rider_runs_screen.dart` |
| A5 | El admin y el resto del personal ya no ven «Quiero vender en Jast» | `account_screen.dart` |
| A6 | Fechas sin año cuando es el año actual («5 nov») | `formatters.dart` |
| A7 | Fechas de solo día sin corrimiento (`asDay`) y `estimatedDispatchLabel` («Sale a reparto mañana») en el detalle de la compra, la línea de tiempo y el seguimiento; `receptionWindow` en el seguimiento | `json_utils.dart`, DTOs, `commerce_models.dart`, `commerce_dto_mappers.dart`, `order_detail_screen.dart`, `shipment_timeline.dart`, `tracking_screen.dart` |
| A8 | `canStart` y `queuePosition` en «Mis rutas» (sin probar, T1) | `dto/logistics.dart`, `rider_runs_screen.dart` |
| A9 | Links de los avisos nuevos con sus filtros (`?status=`, `?deliveryType=`), Admin › Rutas con filtro y `/orders` → «Mis compras» | `notification_history_screen.dart`, `app_router.dart`, `admin_logistics_v4_screens.dart` |
| A10 | Admin › Envíos pide el filtro al back (antes filtraba solo los 100 más recientes) y muestra «cargando» en vez de «Sin envíos» | `orders_provider.dart`, `admin_shipments_screen.dart` |

## 4. Faltantes para producción

### Bloqueantes
1. **Firma de release:** no existe `android/key.properties`; el APK de release sale firmado con la clave de depuración. Correr `crear_keystore.bat` y guardar el `.jks` y sus contraseñas fuera del proyecto (sin ellos no se puede actualizar la app en Play Store).
2. **`applicationId` definitivo:** hoy es `devdrez.jota_store`. Elegirlo (por ejemplo `bo.jast.app`) antes de la primera subida a Play Store; después no se puede cambiar.
3. **Compilación de producción:** `USE_MOCK` vale `true` por defecto. Crear `compilar_produccion.bat` con `--dart-define=USE_MOCK=false --dart-define=ALLOW_DEMO=false --dart-define=API_URL=<dominio de producción>` y `flutter build appbundle` (Play Store pide `.aab`).
4. **Firebase:** falta `android/app/google-services.json`; sin él no hay push.
5. **Versión y APK de testers:** subir de `0.3.0+3`; `Jast-testers.apk` es del 22-10 y `compilar_testers.bat` apunta a devtunnels.

### Recomendados
6. Reporte de errores (Crashlytics o Sentry).
7. Play Store: política de privacidad publicada, ficha de la app y la declaración de **ubicación en segundo plano** del repartidor (Google la pide con un video).

### Ya está bien
- Logs de red, «Simular pago (dev)», herramientas de prueba y la lista de cuentas de prueba solo salen en depuración o demo.
- `usesCleartextTraffic` en `false` para release.
