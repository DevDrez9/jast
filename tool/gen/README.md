# Generador de la capa de red (JOTA v3)

Genera `lib/core/network/dto/*`, `lib/core/network/api_endpoints.dart` y
`lib/core/network/api/*` desde el Swagger del backend.

1. Descarga el JSON del Swagger (en NestJS suele ser `<backend>/api/docs-json`)
   o copia `docs/openapi.json` del backend, y guárdalo como `openapi.json`.
2. v3 declara las 158 respuestas, así que `inferred.py` está vacío. Si una
   versión futura deja un endpoint sin esquema, se agrega ahí.
3. `inferred.patch(spec)` agrega lo que el backend ya tiene pero el
   `openapi.json` todavía no trae. Hoy: delivery prioritario y ganancias
   (2026-10-06): `deliveryType`, `deliveryOptions`, `priorityFee`, `costPrice`,
   ganancia en ventas, `byDeliveryType` y `GET /stores/me/earnings`. Cuando
   llegue el openapi con esos cambios, dejar `patch()` vacío y regenerar.
4. `python generate.py` (Python 4.10+, sin dependencias).

Reglas de tipos que aplica (ver `MONEY_NAMES`, `DOUBLE_NUM`, `ENUM_BY_VALUES`):
- `Decimal` (montos y coordenadas) llegan como string → `double`; `toJson` los
  vuelve a escribir como string.
- Fechas `format: date-time` o con nombre `*At` → `DateTime`.
- Enums SCREAMING_SNAKE con equivalente en `app_enums.dart` → ese enum (por
  ejemplo `DevicePlatform`); los demás quedan como `String`.

No toca `lib/core/network/mappers` ni `lib/core/mock`.

## 2026-10-15: lo nuevo del back (233 operaciones)

`inferred._patch_2026_10_15` agrega al `openapi.json` v4 los endpoints y campos
de la guía «lo nuevo del back (pedidos del 15-10-2026)»: cambio de correo/celular,
recuperar con código, soporte GENERAL (`topic`), chat con `orderId`, ganancias
del repartidor, buscador y detalle de órdenes del admin, moderación de
productos y `GET /config/share`. Cuando llegue el `docs/openapi.json` del back
con esos cambios, copiarlo aquí, vaciar `patch()` y regenerar.

## 2026-10-22: openapi.json real del back

`openapi.json` es ahora el del back (234 operaciones, bajado de
`<servidor>/api/docs-json`). `inferred.patch()` quedó vacío: la guía del 15-10 y
el pago fallido a la tienda ya vienen en el archivo. Clientes nuevos con los
nombres del back: `AdminOrdersApi` (search, detail, retryPayout,
moderateProduct), `ContactChangeApi` (request, confirm), `ShareApi.config` y
`DeliveryApi.myEarnings`. Para actualizar: bajar de nuevo `/api/docs-json`,
guardarlo aquí y correr `python generate.py`.
