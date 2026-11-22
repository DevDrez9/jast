# Plan: lives en la app (front) — 20-11-2026

Coordina: Claude. Programa: Codex. Respaldo previo: `_backup_lib_2026-11-20_lives/`.

## Fuentes de verdad
- Contrato: `C:\Proyectos\Jast\BackJast\docs\lives-microservicio.md` (§5 socket, §7 flujos, §8 endpoints).
- Back: `C:\Proyectos\Jast\BackJast\src\lives\` (`lives.controller.ts`, `lives.service.ts`, `coins.service.ts`, `gifts.service.ts`, `dto/lives.dto.ts`). Las lives **no** están en `docs/openapi.json`: las APIs se escriben a mano (sin cabecera «GENERADO»).
- Microservicio: `C:\Proyectos\Jast\microlive\` (`src/realtime/live.gateway.ts`, `src/media/media.controller.ts` → `POST /v1/media/token`; `live.state` trae `media: { url, token }`).
- Diseño: `.claude/skills/jota-design-taste`, `jota-motion`, `DESIGN.md` y las 3 imágenes de referencia (vidrio oscuro, acento violeta, rojo solo para «En vivo» y «Finalizar live»).

## Reglas de la app
- Lives en **horizontal** (forzar landscape al entrar, restaurar retrato al salir).
- Feed tipo TikTok **horizontal**: `PageView` con `scrollDirection: Axis.horizontal`; solo la página visible conecta socket y video; precargar la siguiente (detalle + join), soltar la anterior.
- Doble modo: `AppEnv.useMock` → fixtures + simulador; `AppEnv.useApi` → back + microlive. Mismo patrón que `offers_provider.dart`.
- Plata y stock **solo por el back** (regalos `POST /lives/:id/gifts`, compras `POST /orders` con `liveId`). El socket del microservicio solo comentarios, likes, presencia y eventos reenviados.

## Fases (una entrega de Codex por fase; Claude revisa diff vs respaldo y corre `flutter analyze`)

| # | Fase | Entregable | Verificación |
|---|---|---|---|
| 1 | Datos | `livekit_client` en pubspec + permisos Android/iOS; DTOs `dto/lives.dart`; `LivesApi`, `CoinsApi`, `AdminLivesApi`; endpoints | `flutter pub get`, `flutter analyze` |
| 2 | Mock | `fixtures/lives_fixtures.dart` (lives LIVE/SCHEDULED/ENDED, regalos Rosa 10…Chispa 500, paquetes de monedas, saldo 1250, catálogo en Bs) + simulador de sala | analyze |
| 3 | Tiempo real y estado | `LiveRoomClient` (socket microlive + mock), controlador de sala Riverpod, monedas (`coins.credited/updated` del socket del back), video LiveKit (ver y publicar) con placeholder en mock | analyze |
| 4 | Comprador | Feed horizontal, overlay del live (imágenes 1 y 3): chat, likes con corazones, panel Regalos/Catálogo, animación de regalo, producto fijado, aviso de compra, fin del live, invitado; entrada desde Inicio y rutas `/lives`, `/lives/:id` | analyze + correr en mock |
| 5 | Monedas | Recarga (paquetes → QR), billetera e historial | analyze |
| 6 | Tienda | Mis lives + ganancias, crear/editar live y catálogo con precio de live, pantalla de transmisión (imagen 2): chat, cronómetro, Micrófono/Cambiar cámara/Producto/Efectos, Gestionar live (Productos/Regalos, Fijar/Cambiar), moderación, Finalizar + resumen | analyze + correr en mock |
| 7 | Admin | Lives (terminar), regalos CRUD, paquetes y valor de moneda, ajuste de monedas, pagos de regalos | analyze |
| 8 | Cierre | Rutas y accesos finales, revisión UI (`jota-ui-review`), `flutter analyze` limpio, build debug | analyze + build |

## Estado (cierre)
Fases 1–8 hechas. `flutter analyze lib` limpio; pruebas en `test/lives_smoke_test.dart`, `test/lives_seller_test.dart`, `test/lives_admin_test.dart`. Probado en web modo demo (comprador 932×430 y 640×360, transmisión de tienda, Mis lives, Mis monedas).

Correcciones de Claude al revisar: Ken Burns con `CurveTween.chain` invertido (congelaba la app en release), desborde de tarjetas de regalo a 640×360, `intl` como dependencia directa, contraste del chat de la tienda, «−» deshabilitado invisible, subtítulo duplicado en el header.

Pendiente (no verificable sin dispositivo + back + microlive): cámara y micrófono reales con LiveKit, reconexión por token vencido, moderación de punta a punta, recarga de monedas con QR real.
Pendiente del back: ventas por live en el resumen y `nextPayoutAt` en ganancias; microlive no avisa al espectador al quitarle el silencio (UNMUTE).

## Prueba con back real (20-11-2026)
Back local (instancia temporal en :4001) + microlive (:4100, medios fake) + Redis 192.168.1.203 + base local con `2026-11-19-lanzamiento-lives.sql`. E2E por API/socket y app web contra el back: crear/catálogo/start, feed, join, socket, comentario, likes, regalo (saldo real), producto fijado, filtro, fin y estadísticas: OK.
Fallos encontrados y corregidos (parches de Codex aplicados por Claude, tests en verde):
- microlive: el filtro solo bloqueaba teléfonos de exactamente 7 dígitos (los celulares de 8 pasaban). `live-content-filter.ts` + spec.
- BackJast: `stream.ended` descartaba las estadísticas finales si la tienda ya había terminado el live. `lives.service.ts` + `lives-stats.spec.ts`.
Sin probar: transmisión real con cámara (LiveKit) y la pantalla de la tienda contra el back.

## Fuera de alcance
Coanfitrión, subastas, ranking público, seguir tienda (el botón «Seguir» queda local hasta que exista en el back).
