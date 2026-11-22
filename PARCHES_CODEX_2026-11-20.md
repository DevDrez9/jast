# Parches E2E del 20 de noviembre de 2026

## Microlive

Rutas relativas a `src/` de `.jast-verify-microlive`.

| Archivo | Cambio |
| --- | --- |
| `realtime/moderation.service.ts` | Emite `moderation.muted` al usuario afectado después de actualizar Redis, con `muted: true` para MUTE y `muted: false` para UNMUTE. |
| `realtime/realtime-emitter.ts` | Vincula el tipo de cada evento dirigido a un usuario con su payload y exige el booleano en `moderation.muted`. |
| `realtime/live.gateway.ts` | Lee el silencio del espectador autenticado desde Redis al conectarse y lo incluye en su `live.state`. |
| `realtime/moderation.service.spec.ts` | Verifica los payloads y destinatarios de MUTE y UNMUTE. |
| `realtime/live.gateway.spec.ts` (nuevo) | Verifica que `live.state` restaure ambos valores de silencio al abrir el socket. |

### Ejemplos de eventos

```json
[
  {"event":"moderation.muted","payload":{"liveId":"live-1","muted":true}},
  {"event":"moderation.muted","payload":{"liveId":"live-1","muted":false}}
]
```

El primer ejemplo corresponde a MUTE y el segundo a UNMUTE. Los dos se envían a los sockets del usuario afectado en esa sala. Al conectar o reconectar, cada socket recibe su propio estado.

```json
{
  "event": "live.state",
  "payload": {
    "liveId": "live-1",
    "status": "LIVE",
    "viewerCount": 7,
    "likesCount": 12,
    "pinnedComment": null,
    "lastComments": [],
    "media": {"url": "wss://media.example", "token": "token-de-ejemplo"},
    "muted": true
  }
}
```

## BackJast

Rutas relativas a `src/` de `.jast-verify-BackJast`.

| Archivo | Cambio |
| --- | --- |
| `lives/gift-payouts.service.ts` | Calcula `nextPayoutAt` para los regalos sin depósito asignado con el mínimo, la retención y los parámetros del cron semanal. Agrupa ventas por live con `OrderTicket.totalAmount`, los estados pagados de checkout y los filtros de tienda y eliminación lógica. |
| `lives/lives.controller.ts` | Actualiza la descripción Swagger de `GET /lives/me/earnings`. |
| `lives/gift-payouts-earnings.spec.ts` (nuevo) | Cubre el corte inclusivo de retención, el salto al lunes siguiente, el saldo insuficiente, las ventas vacías y la suma y los títulos por live. |
| `../package.json` | Declara `cron@4.4.0` como dependencia directa para calcular las fechas con la misma biblioteca y versión que usa `@nestjs/schedule` en la copia. Esta es la única ruta fuera de `src/` modificada en BackJast. |

### Respuesta de `GET /lives/me/earnings`

```json
{
  "pending": {"amount": "25.5", "coins": 300, "gifts": 2},
  "processing": "20",
  "failed": "0",
  "paid": "40",
  "holdHours": 72,
  "minimumBs": 20,
  "nextPayoutAt": "2026-11-23T13:00:00.000Z",
  "sales": {
    "totalBs": "50.3",
    "orders": 3,
    "byLive": [
      {"liveId": "live-1", "title": "Primer live", "orders": 2, "totalBs": "35.1"},
      {"liveId": "live-2", "title": "Segundo live", "orders": 1, "totalBs": "15.2"}
    ]
  },
  "payouts": [
    {
      "id": "payout-1",
      "amount": "40",
      "status": "PAID",
      "failureReason": null,
      "paidAt": "2026-11-16T13:05:00.000Z",
      "createdAt": "2026-11-16T13:00:00.000Z"
    }
  ]
}
```

`nextPayoutAt` indica la primera ejecución futura del cron, lunes a las 09:00 en `America/La_Paz`, en que los regalos pendientes conocidos que hayan cumplido la retención alcancen el mínimo. Si el saldo actual nunca alcanza el mínimo, devuelve `null`.

`sales` suma el importe de productos en Bs, sin envío. Cada orden es un registro `OrderTicket`. Los importes decimales se serializan como strings. Sin ventas pagadas se devuelve `{"totalBs":"0","orders":0,"byLive":[]}`. Si el live deja de estar disponible entre la agrupación y la lectura de títulos, se conserva su fila con `title: null`.

## Verificación ejecutada

Cada comando se ejecutó desde su copia. npm se configuró en modo offline.

| Copia | Comando | Resultado |
| --- | --- | --- |
| Microlive | `npx tsc -p tsconfig.json --noEmit --incremental false` | Código 0, sin diagnósticos. |
| Microlive | `npx jest --runInBand src/realtime` | Código 0, 7 suites y 45 pruebas aprobadas. |
| BackJast | `npx tsc -p tsconfig.json --noEmit --incremental false` | Código 0, sin diagnósticos. |
| BackJast | `npx jest --runInBand --no-cache src/lives` | Código 0, 4 suites y 28 pruebas aprobadas. |

La verificación se limitó a los ámbitos indicados. El timeout conocido en `src/media/media.spec.ts` y el fallo conocido en `src/products/products.service.spec.ts` quedaron fuera de esta ejecución, al igual que la prueba E2E completa.
