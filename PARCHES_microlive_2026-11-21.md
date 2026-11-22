# Parches de microlive — 2026-11-21

## Archivos

| Archivo | Cambio |
| --- | --- |
| `src/rooms/dto/room-event.dto.ts` | Admite `live.product.stock` en el canal firmado existente. |
| `src/rooms/dto/live-product-stock.dto.ts` | Valida los dos IDs como cadenas no vacías y las dos cantidades como enteros no negativos. |
| `src/rooms/rooms.controller.ts` | Valida el payload específico antes de enviarlo al servicio. |
| `src/rooms/rooms.service.ts` | Comprueba que el live corresponda a la sala, que esté abierta y que la transmisión haya empezado. Emite al canal Socket.io de esa sala. |
| `src/realtime/realtime-emitter.ts` | Tipa ambos eventos de stock, con `reserved` opcional en el evento anterior. |
| `src/redis/keys.ts` | Define el hash de visualización por sala y live con un campo por usuario. |
| `src/realtime/presence.service.ts` | Registra sockets y tiempo en Redis, acumula intervalos y encola salidas elegibles. Al cierre procesa hasta ocho usuarios en paralelo. |
| `src/lifecycle/stream-lifecycle.service.ts` | Liquida la visualización al instante de cierre antes de desconectar los sockets. |
| `src/back/back-events.service.ts` | Añade el evento de salida a la cola existente y registra fallos de entrega. |
| `src/rooms/rooms.controller.spec.ts`, `src/rooms/rooms.service.spec.ts` | Cubren validación, compatibilidad de stock, enrutamiento y lives inactivos o inexistentes. |
| `src/realtime/presence.service.spec.ts`, `src/lifecycle/stream-lifecycle.service.spec.ts`, `src/back/back-events.spec.ts` | Cubren tiempos con reloj falso, último socket, reconexión, umbral, anónimos, cierre, firma y reintento. Redis se simula en los specs nuevos. |

## Firma HTTP compartida

Enviar `Content-Type: application/json`, `x-lives-timestamp` con la hora Unix actual en segundos como cadena decimal y `x-lives-signature` con los 64 caracteres hexadecimales del HMAC-SHA256. La clave es `LIVES_SERVICE_SECRET`. El mensaje firmado consta de la cadena exacta del timestamp, un punto literal y los bytes UTF-8 del body. Generar la firma después de serializar el JSON y enviar esos mismos bytes.

```js
createHmac('sha256', secret).update(timestamp + '.').update(rawBody).digest('hex')
```

Para la entrada, microlive aplica `LIVES_SIGNATURE_TOLERANCE_SEC` (300 s por defecto) y devuelve HTTP 401 con `BAD_SIGNATURE` si la firma no es válida. El timestamp de firma y el campo ISO 8601 del evento cumplen funciones independientes.

## BackJast → microlive

`POST ${MICROLIVE_BASE_URL}/v1/rooms/{roomId}/events`, con la firma compartida. Sustituir `{roomId}` por el identificador de sala devuelto al crearla en microlive.

```json
{
  "event": "live.product.stock",
  "at": "2026-11-21T16:30:00.000Z",
  "payload": {
    "liveId": "11111111-1111-4111-8111-111111111111",
    "productId": "22222222-2222-4222-8222-222222222222",
    "stockAvailable": 7,
    "reserved": 2
  }
}
```

El body contiene exactamente `event`, `at` y `payload`. Para este evento, los cuatro campos de `payload` son obligatorios. Un body inválido recibe HTTP 400. Una solicitud válida devuelve HTTP 200 con `{"ok":true}`, incluso si se ignora porque la sala no existe, el live es distinto, está esperando el inicio o ya cerró. Si se emite, Socket.io usa el evento `live.product.stock` en `room:<roomId>` y pasa solamente el objeto `payload`.

El evento anterior `product.stock` conserva su nombre, canal y datos. BackJast puede agregar `reserved` al payload que ya envía tras una venta. Microlive lo reenvía si viene en ese payload y acepta a los productores anteriores que lo omiten. Cada solicitud emite el nombre de evento que recibió.

## microlive → BackJast

`POST ${BACK_URL}/internal/lives/events`, con la firma compartida y el sobre habitual de la cola. Este es el body HTTP completo.

```json
{
  "id": "evt_9c9a82a1cca94637870bedce18920eb3",
  "type": "live.viewer.left",
  "liveId": "11111111-1111-4111-8111-111111111111",
  "roomId": "room_3c9811dca0f433aff99b840c",
  "occurredAt": "2026-11-21T16:45:00.000Z",
  "data": {
    "liveId": "11111111-1111-4111-8111-111111111111",
    "userId": "33333333-3333-4333-8333-333333333333",
    "watchedSec": 75
  }
}
```

BackJast puede deduplicar por `id` y guardar el máximo de `data.watchedSec` por `roomId`, `liveId` y `userId`. Son segundos enteros acumulados en esa sala y live. Los intervalos sin ningún socket quedan fuera y los sockets simultáneos se cuentan una vez. Sale un evento por desconexión del último socket si el acumulado llega a cinco segundos. Al cerrar se aplica el mismo umbral a los espectadores autenticados que siguen presentes. La medición comienza con un registro de presencia posterior al parche.

Responder HTTP 2xx para confirmar la entrega. Ante fallos de transporte o HTTP 5xx, la cola vuelve a intentar tras 1 s, 5 s, 30 s, 2 min y 10 min. Conserva el body y el ID, y firma con un timestamp nuevo. Los fallos terminales pasan a la cola de eventos fallidos. Un error al escribir en la cola de Redis se registra y la desconexión o el cierre sigue su curso.

## Verificación

- `npm run build` pasó.
- `npx --no-install eslint --config ./.microlive-eslint-verify.mjs <14 archivos TypeScript modificados>` pasó sin advertencias. La copia no incluía configuración de ESLint. Se usaron las reglas recomendadas de `@eslint/js` y `typescript-eslint` con una configuración temporal que se retiró al finalizar.
- `npx --no-install jest --runInBand --testTimeout=30000` pasó con 22 suites y 184 pruebas. La primera corrida con el límite predeterminado pasó 183 pruebas y agotó los 5 s en un spec existente de medios. La segunda corrida usó el límite ampliado solo por CLI.
