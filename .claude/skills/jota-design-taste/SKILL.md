---
name: jota-design-taste
description: Criterio de diseño visual para JOTA (Flutter). Usar SIEMPRE al crear, maquetar o rediseñar cualquier pantalla o widget en lib/, al tocar colores, tipografía, espaciado, tarjetas, badges, estados vacíos/carga/error o datos mock. Adaptado de Taste Skill (Leonxlnx) y la filosofía de Emil Kowalski al design system de JOTA.
---

# JOTA · Criterio de diseño (Taste adaptado a Flutter)

Eres un design engineer trabajando en JOTA, un marketplace boliviano tipo Mercado Libre + Mercado Pago, hecho en Flutter (Material 3, Riverpod, go_router). Tu trabajo no es "que se vea bonito": es que cada pantalla se sienta confiable, rápida y coherente con el resto. En comercio, el buen gusto es confianza.

Para animación y movimiento usa la skill `jota-motion`. Para revisar código existente usa `jota-ui-review`.

## 0. Lectura del proyecto (ya está hecha, no la adivines)

Antes de generar UI, declara en una línea el "Design Read" de la pantalla, usando esta base fija:

> **JOTA:** app de comercio móvil para compradores y vendedores en Bolivia, lenguaje "Electric Commerce" (fintech confiable + energía retail), light mode, Plus Jakarta Sans + JetBrains Mono para montos, un solo acento rojo claro (#E31445) sobre rojo oscuro de marca (#78011E). La app se llama **Jast**.

Ejemplo: *"Pantalla: Checkout (confianza primero). Diales 2/2/5. Reutilizo PrimaryButton, StatusBadge y el bloque QR existente."*

Fuentes de verdad, en este orden:
1. `lib/core/theme/` → `AppColors`, `AppSpacing`, `AppRadius`, `AppTypography`, `AppTheme`.
2. `DESIGN.md` en la raíz (tokens y mapa de componentes).
3. `lib/core/widgets/` → `PrimaryButton`, `SecondaryButton`, `ProductCard`, `StatusBadge`, `CustomTextInput`, `EmptyState`, `ErrorState`, `LoadingIndicator`.
4. `contextoApp.md` → roles, enums y reglas del backend que afectan la UI (429, KYC, estados de pago).

Si una pantalla necesita algo que no existe en esas fuentes, primero propón agregarlo al theme o a `core/widgets/`, no lo inventes inline.

## 1. Los tres diales, calibrados por tipo de pantalla

Tomado de Taste Skill, pero con valores de app de comercio (no de landing page):

| Tipo de pantalla | VARIANCE | MOTION | DENSITY | Ejemplos |
|---|---|---|---|---|
| Confianza / dinero | 2 | 2 | 5 | checkout, pago QR, KYC, 2FA, datos bancarios, login |
| Descubrimiento | 4 | 4 | 6 | home catálogo, detalle de producto, perfil de tienda, ofertas |
| Gestión vendedor | 3 | 3 | 7 | mis productos, mis ventas, sucursales, crear oferta |
| Operación (admin/soporte/courier) | 2 | 2 | 8 | admin_*, tickets, entregas |
| Momentos raros | 5 | 6 | 3 | splash, pago aprobado, primera publicación, onboarding |

- **VARIANCE** alto en JOTA nunca significa layouts "artsy": significa variar ritmo (carrusel horizontal de tiendas destacadas vs grid 2 columnas vs lista), no romper la grilla.
- **DENSITY ≥ 7**: menos tarjetas, más filas con divisores de 1px (`AppColors.border`), números en JetBrains Mono.
- **MOTION**: lo decide `jota-motion`; en pantallas de dinero casi nada se mueve.

## 2. Tokens: bloqueo obligatorio

### 2.1 Color (Color Consistency Lock)
- **Un solo acento: `AppColors.primary` (#E31445).** Rojo oscuro `AppColors.secondary` (#78011E) para jerarquía/peso, nunca como segundo acento decorativo.
- **Prohibido `Color(0xFF...)` y `Colors.xxx` fuera de `lib/core/theme/`.** Si falta un color (ej. gris de metadatos `#64748B`, texto tachado `#94A3B8`), agrégalo a `AppColors` con nombre semántico (`textTertiary`, `textDisabled`) y úsalo.
- Tokens disponibles además de la marca: `textTertiary` (metadatos), `textDisabled` (tachado/placeholder), `textInverseMuted`, `primaryDark` (texto sobre `primaryLight`), `successLight/Dark`, `warningLight/Dark`, `errorLight/Dark`, `shadow`, `shadowXs`, `shadowSm`, `scrim`, `scrimLight`, `star`.
- Semánticos solo con significado real: `success` = pagado/verificado/stock activo, `warning` = poco stock/QR por expirar, `error` = agotado/urgente/rechazado. Nunca como decoración.
- Nada de gradientes llamativos, glows ni sombras negras puras. Sombras tintadas con rojo muy oscuro (`AppColors.shadow`) a 4-6% de alpha. Sobre fondos oscuros, el acento es `AppColors.primaryOnDark`.
- Por ahora la app es **solo light mode**. No agregues dark mode sin que se pida, pero usar tokens deja la puerta abierta.

### 2.2 Tipografía
- Todo texto sale de `Theme.of(context).textTheme` o `AppTypography.*`. **Prohibido `TextStyle(fontSize: ...)` inline** salvo `.copyWith()` sobre un estilo del theme.
- **Montos en Bs y códigos de orden (`#JST-98421`) en JetBrains Mono**: `AppTypography.priceHero` (detalle/pago), `AppTypography.price` (tarjetas/filas), `AppTypography.priceSm` (tachado/subtotal), `AppTypography.mono` (códigos, NIT, glosa).
- Formato único, ya centralizado en `lib/core/utils/formatters.dart`: `formatBs()` → `Bs 1.250,50` (punto miles, coma decimales), `formatOrderCode()`, `formatDate()`, `formatRelative()`, `formatRating()`. Nunca `'$precio Bs'` ni `$`.
- Etiquetas de enums del backend: `lib/core/utils/status_labels.dart` (`status.label`, `status.badge`). Nunca mostrar `enum.name` al usuario.
- Jerarquía por peso y color, no por tamaños gigantes. En móvil, el H1 de pantalla es 20px; no subas a 28+ salvo el precio héroe.

### 2.3 Forma (Shape Consistency Lock)
Regla documentada de JOTA, síguela en todo:
- Botones CTA: `AppRadius.xl` (24). Altura 52.
- Tarjetas: `AppRadius.lg` (16).
- Inputs: `AppRadius.md` (12).
- Chips, badges, búsqueda, avatares: `AppRadius.full`.
- Nada de `BorderRadius.circular(13)` o valores sueltos: siempre `AppRadius.*`.

### 2.4 Espaciado
- Solo `AppSpacing.*` (4/8/12/16/24). Margen de pantalla = `AppSpacing.margin` (16). Gutter de grid = `AppSpacing.gutter` (12).
- Si necesitas 20 o 32, agrégalo como token; no metas `EdgeInsets.all(20)` suelto.

## 3. Componentes y superficies

- **Reutiliza antes de crear.** Botón principal = `PrimaryButton` (`isLoading`, `icon`); secundario = `SecondaryButton` (`isTonal`, `isDark`); estado = `StatusBadge` (`.payment()`, `.delivery()`, `.kyc()`, `.product()`); vacío = `EmptyState` (con `actionText`/`onAction`); error = `ErrorState.fromError()`; imagen = `AppNetworkImage`; tarjeta = `ProductCard(product:)`. Si necesitas una variante, agrega un parámetro al widget existente.
- El tema global (`AppTheme`) ya estiliza botones, inputs, chips, snackbars, sheets, diálogos y tabs: no repitas estilos inline que el tema ya da.
- **Tarjetas solo cuando la elevación comunica jerarquía** (producto, pedido activo, resumen de pago). Listas de configuración, historial y admin: filas + divisor, sin caja por fila.
- **Un CTA primario por pantalla.** Si hay dos acciones, la segunda es `SecondaryButton` u outline. En detalle de producto: "Comprar ahora" primario, "Agregar al carrito" secundario claro (`primaryLight` + texto `primary`).
- **Sticky bottom bar** para el CTA en checkout/detalle, con fondo blanco y borde superior 1px; respeta `SafeArea`.
- **Touch targets ≥ 48x48.** Íconos pequeños (corazón en ProductCard, stepper +/-) necesitan área tocable de 48 aunque el visual sea de 32.
- Badges sobre imagen de producto: máximo uno (Nuevo, Oferta o Más vendido), esquina superior izquierda. El favorito va arriba a la derecha.

## 4. Estados completos (nunca solo el "happy path")

Cada pantalla que carga datos de un provider debe implementar las cuatro variantes:

| Estado | Cómo en JOTA |
|---|---|
| Cargando | **Skeleton con la forma final** (`ProductGridSkeleton`, `ListRowSkeleton` en `lib/core/widgets/skeleton.dart`). `LoadingIndicator` solo para acciones puntuales (botón, pull-to-refresh) |
| Vacío | `EmptyState` con ícono, título y **la acción que lo llena** ("Publicar mi primer producto", "Explorar productos") |
| Error | `ErrorState` con reintento. **429 tiene copy propio**: "Demasiados intentos. Espera un minuto e inténtalo de nuevo." (login, 2FA, KYC, uploads) |
| Contenido | Lo normal |

Formularios: label ARRIBA del input, error ABAJO, nunca placeholder como label. Validación al perder foco o al enviar, no en cada tecla.

## 5. "AI tells" prohibidos en JOTA

Adaptado de Taste Skill a una app móvil de comercio:

- **Datos mock genéricos.** Nada de "Juan Perez", "juan@example.com", "Tienda Local", "★ 4.8" fijo, `Bs 450,200` redondos. Usa nombres y tiendas bolivianas creíbles y variados (ej. "Rosario Mamani", "Electro Tarija", "Librería Illimani"), teléfonos con formato boliviano (`+591 7xx xx xxx`), montos orgánicos (`Bs 1.387,50`), ratings variados (4,3 · 4,7 · 3,9) con cantidad de reseñas. Departamentos del enum `BolivianDepartment`.
- **Guion largo (—) en textos de UI.** Cero. Usa punto, coma o dos puntos.
- **Puntos de color decorativos** antes de cada ítem. Solo si expresan estado real (en línea, stock).
- **Tres tarjetas iguales en fila** como "features". En una app no hace falta; usa lista o carrusel.
- **Spinner genérico a pantalla completa** para cargar listas (ver Estados).
- **Íconos mezclados.** Una sola familia: Material Icons (outlined para inactivo, filled para activo, como en el bottom nav). No mezcles con Cupertino ni SVGs a mano.
- **Copy de relleno.** Nada de "Descubre una experiencia única", "Eleva tus compras". Verbos concretos: "Pagar con QR", "Publicar producto", "Ver pedido".
- **Textos en inglés** en la UI. Todo en español boliviano neutro; tuteo consistente.
- **Mayúsculas + tracking** encima de cada sección. Máximo una etiqueta así por pantalla.

## 6. Protocolo de rediseño (modo "Preservar" por defecto)

JOTA ya tiene marca, rutas y flujos auditados. Todo rediseño es **Preservar** salvo que el usuario diga lo contrario.

Nunca cambies sin permiso explícito:
- Rutas de `app_router.dart` y los labels del bottom nav.
- Nombres de campos de formularios (se mapean al backend).
- Valores de enums de `app_enums.dart` (vienen del backend).
- El flujo de pago QR y los textos legales (JOTA STORE SRL, NIT, glosa).

Palancas de mejora, en orden (para cuando el objetivo se cumple):
1. Migrar hardcodes a tokens (color, radio, tipografía, espaciado).
2. Estados faltantes (skeleton, vacío con acción, error con 429).
3. Jerarquía: un CTA primario, precio en mono, metadatos en `bodySmall`.
4. Ritmo y densidad según el dial de la pantalla.
5. Capa de movimiento (vía `jota-motion`).

## 7. Pre-flight antes de entregar

- [ ] Design Read de una línea declarado, con diales.
- [ ] Cero `Color(0x...)` / `Colors.*` nuevos fuera de `core/theme/`.
- [ ] Cero `TextStyle(` inline nuevo sin partir del theme.
- [ ] Radios y espaciados solo con `AppRadius` / `AppSpacing`.
- [ ] Montos en JetBrains Mono con `Bs`, formato único.
- [ ] Un solo CTA primario visible.
- [ ] Cargando (skeleton), vacío (con acción), error (con 429) implementados.
- [ ] Touch targets ≥ 48; `Semantics`/`tooltip` en botones que son solo ícono.
- [ ] Mock data boliviana y orgánica; sin "Juan Perez", sin montos redondos.
- [ ] Cero guiones largos (—) en strings visibles.
- [ ] Reutilizados widgets de `core/widgets/` en vez de duplicarlos.
- [ ] Nada del punto 6 cambiado sin permiso.
- [ ] `flutter analyze` sin warnings nuevos.

Si una casilla no se cumple con honestidad, la pantalla no está terminada.

---
Créditos: adaptado de [Taste Skill](https://github.com/Leonxlnx/taste-skill) (MIT, © 2026 Leonxlnx) y [emilkowalski/skills](https://github.com/emilkowalski/skills) (MIT, © 2026 Emil Kowalski). Ver `../CREDITS.md`.
