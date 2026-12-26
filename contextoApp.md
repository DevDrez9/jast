# Contexto General de la Aplicación (JOTA)

JOTA es una plataforma de compra/venta estilo Mercado Libre + Mercado Pago, enfocada en Bolivia. El backend (NestJS + Prisma + PostgreSQL) ya está construido, auditado y verificado como listo para producción - no hay que programarlo, solo consumirlo.

## Arquitectura
- **Monolito modular NestJS**: Una carpeta por dominio (`auth`, `products`, `orders`, `chat`, etc.)
- **Base de Datos**: PostgreSQL vía Prisma ORM.
- **Background Tasks**: Redis + Bull para tareas en segundo plano (emails, OCR de KYC, crons de expiración de escrow/ofertas/suscripciones).
- **Sockets**: Socket.io (con adapter de Redis) - **solo** para el módulo de Chat en tiempo real.
- **Búsqueda**: MeiliSearch opcional para búsqueda, con fallback automático a Postgres.
- **Storage (Disco Local)**: Subida en dos pasos siempre. `POST /storage/upload` o `/storage/upload-multiple` (context: `products`, `profiles`, `chat`, `documents` o `categories`) devuelve la(s) URL(s), y esa URL se manda como campo normal al crear/editar la entidad.
- **Autenticación**. El servidor fija la duración del JWT (90 días), sin refresh token. Al cerrar sesión se borra el token local. Cada petición revalida el estado de la cuenta contra la base de datos.

## Roles del Sistema
Un usuario tiene un arreglo de roles (`roles: Role[]`), puede tener varios a la vez. El frontend debe leer roles del usuario logueado y mostrar/ocultar navegación según corresponda (un mismo usuario puede necesitar un selector Comprar/Vender).

| Rol | Significado | Cómo se obtiene |
| :--- | :--- | :--- |
| **BUYER** | Comprador | Por defecto en todo registro |
| **SELLER** | Vendedor | En el registro (si manda ci) o vía `POST /users/upgrade-to-seller` |
| **PAQUETERIA** | Courier | Vía `POST /users/upgrade-to-courier`, pendiente de verificación admin |
| **ADMIN** | Administrador | Asignado manualmente en BD |
| **SUPPORT** | Agente de soporte | Existe en el enum pero hoy no tiene permisos propios |

## Autenticación (Resumen Operativo)
- **Login**: Es por **phone + password** (no email). Si el usuario (solo puede ser `SELLER`) tiene 2FA activo, el login devuelve `{ message, tempToken }` en vez de token final; hay que pedir el código de 6 dígitos y llamar `POST /auth/2fa/verify` con `Authorization: Bearer <tempToken>`.
- **KYC (Obligatorio para publicar productos, solo SELLER)**: Sube foto de carnet, queda `PENDING`, un worker hace OCR en segundo plano, el estado final llega por notificación. Estados: `UNVERIFIED` -> `PENDING` -> `APPROVED` / `REJECTED` / `MANUAL_REVIEW`.
- **Recuperar contraseña**: `POST /auth/forgot-password` envía un email con link (15 min) que lleva a `POST /auth/reset-password`.

## Convenciones de API
- **Errores**: En formato estándar Nest: `{ statusCode, message, error }` (`message` puede ser string o array de errores de validación).
- **Paginación**: `page` + `limit` en la mayoría; búsqueda de productos también soporta `cursor` (mejor para scroll infinito).
- **Throttling a reflejar en UX**: Login 5/min, 2FA 5/min, KYC 3/hora, uploads 10/min - mostrar mensaje claro en 429, no error genérico.
- **WebSocket (solo chat)**: JWT en `handshake.auth.token`, nunca como query param.

## Enums de Referencia (Para selects y badges)

| Enum | Valores |
| :--- | :--- |
| **BolivianDepartment** | `LA_PAZ`, `COCHABAMBA`, `SANTA_CRUZ`, `ORURO`, `POTOSI`, `TARIJA`, `CHUQUISACA`, `BENI`, `PANDO` |
| **AccountStatus** | `PENDING_VERIFICATION`, `ACTIVE`, `SUSPENDED`, `BANNED` |
| **KycStatus** | `UNVERIFIED`, `PENDING`, `APPROVED`, `REJECTED`, `MANUAL_REVIEW` |
| **ProductStatus** | `ACTIVE`, `PAUSED`, `BANNED` |
| **DeliveryType** | `LUGAR`, `TIENDA`, `DELIVERY`, `DEPARTAMENTAL`, `PAQUETERIA` |
| **DeliveryStatus** | `PENDING`, `PREPARING`, `VERIFIED_BY_COURIER`, `READY_FOR_PICKUP`, `SHIPPED`, `DELIVERED` |
| **PaymentStatus** | `AWAITING_QR`, `HELD_IN_ESCROW`, `PROCESSING_PAYOUT`, `RELEASED_TO_SELLER`, `REFUNDED`, `DISPUTED` |
| **ChatStage** | `CONSULTA_NUEVA`, `POR_CONCRETAR`, `VENTA_CONCLUIDA`, `CERRADO_DISPUTA` |
| **SupportTicketStatus** | `OPEN`, `IN_PROGRESS`, `RESOLVED`, `CLOSED` |
| **OfferDiscountType** | `PERCENTAGE`, `FIXED_AMOUNT` |
| **OfferStatus** | `ACTIVE`, `EXPIRED`, `SOLD_OUT`, `CANCELLED` |
| **SubscriptionTier** | `PARTICULAR`, `SEGUNDA_MANO`, `OFICIAL` |
| **BuyerTier** | `FRECUENTE`, `ACTIVO`, `DESTACADO`, `PREMIUM` *(calculado por backend)* |

## Gaps de Backend a Tener en Cuenta al Diseñar Pantallas
1. No existe endpoint para editar el perfil público de tienda después de la creación inicial.
2. La búsqueda pública de productos no filtra por `sellerId` - afecta "Mis productos" y perfil de tienda.
3. El checkout de carrito solo admite un `deliveryType`/dirección para todas las órdenes generadas.
4. No hay endpoint público para listar planes de suscripción (nombre/costo/límites) - usar datos estáticos mientras tanto.
5. `GET /support/tickets` no tiene paginación ni filtros de servidor todavía.
