---
name: Jast - Electric Commerce Modern
colors:
  surface: '#f7f9fb'
  surface-dim: '#d8dadc'
  surface-bright: '#f7f9fb'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f2f4f6'
  surface-container: '#eceef0'
  surface-container-high: '#e6e8ea'
  surface-container-highest: '#e0e3e5'
  on-surface: '#191c1e'
  on-surface-variant: '#3e4850'
  inverse-surface: '#2d3133'
  inverse-on-surface: '#eff1f3'
  outline: '#6e7881'
  outline-variant: '#bdc8d1'
  surface-tint: '#c40f3a'
  primary: '#e31445'
  on-primary: '#ffffff'
  primary-container: '#fdebef'
  on-primary-container: '#78011e'
  inverse-primary: '#ff9db3'
  secondary: '#78011e'
  on-secondary: '#ffffff'
  secondary-container: '#5c0117'
  on-secondary-container: '#ffffff'
  error: '#ef4444'
  on-error: '#ffffff'
  error-container: '#fee2e2'
  on-error-container: '#93000a'
  background: '#f8fafc'
  on-background: '#78011e'
  surface-variant: '#e2e8f0'
  success: '#10b981'
  warning: '#f59e0b'
typography:
  fontFamily: 'Plus Jakarta Sans', 'Inter', sans-serif
  monoFont: 'JetBrains Mono', monospace
  headline-xl:
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
  headline-lg:
    fontSize: 20px
    fontWeight: '700'
    lineHeight: 28px
  headline-md:
    fontSize: 17px
    fontWeight: '700'
    lineHeight: 24px
  body-lg:
    fontSize: 15px
    fontWeight: '400'
    lineHeight: 22px
  body-md:
    fontSize: 13px
    fontWeight: '400'
    lineHeight: 18px
  body-sm:
    fontSize: 12px
    fontWeight: '400'
    lineHeight: 16px
  price-hero:
    fontFamily: 'JetBrains Mono'
    fontSize: 32px
    fontWeight: '800'
    lineHeight: 40px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 0.75rem
  margin: 1rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 0.75rem
  space-lg: 1rem
  space-xl: 1.5rem
---

# JAST STORE - Design System & UI Components Map

## Brand & Style

The design system establishes a high-trust, dynamic, and commercial atmosphere tailored specifically for high-velocity multi-vendor commerce in Bolivia. The experience combines the crisp reliability of contemporary consumer fintech with the vibrant energy of retail discovery.

**Key brand tenets:**
- **Agile & Accessible:** Interfaces feel immediate, tactile, and clear, removing friction across browsing, price evaluations, and instant vendor communications.
- **Electric Precision:** The contrast between deep brand red (#78011E) and vibrant light red (#E31445) communicates technological modernity, speed, and digital integrity.
- **Dual-Perspective Ergonomics:** Effortless context switching between Buyer Mode (discovery, wishlists, and order tracking) and Seller Mode (catalog performance, inventory control, and customer inquiries).

Visual movement: Modern Commercial Tech con gradientes sutiles, tarjetas táctiles y elevaciones suaves que separan las densas listas de productos sin fatiga visual.

## 1. Tokens de Color y Jerarquía Semántica

La paleta equilibra la claridad visual con acentos contextuales fuertes:

- **Primary Rojo claro (`#E31445`):** Botón de compra principal ("Comprar ahora", "Pagar con QR"), enlaces activos, switch toggles y badges promocionales.
  - *Hover:* `#C40F3A`
  - *Light/Subtle:* `#FDEBEF`
- **Rojo oscuro de marca (`#78011E`):** Títulos h1/h2, cabeceras de recibos fiscales, banners promocionales y tarjetas de resumen financiero.
  - *Surface:* `#15324E`
- **Surface Background & Cards:** Fondo global de pantallas móviles (`#F8FAFC`) y contenedores modulares en blanco puro (`#FFFFFF`) con bordes `#E2E8F0`.
- **Estados & Alertas (Semantic):**
  - *Success (Verde):* `#10B981` (Pagos aprobados, stock activo, verificación oficial).
  - *Warning (Amarillo):* `#F59E0B` (Poco stock, temporizadores de QR).
  - *Urgent/Danger (Rojo):* `#EF4444` (Agotados, urgencias).

## 2. Tipografía y Escala Visual

Fuente base: **Plus Jakarta Sans** (o **Inter**) con **JetBrains Mono** para montos monetarios y códigos de pedido.

- **Display / Monto Principal:** 32px - 36px | Bold / Extrabold. Usado para el precio principal, acompañado de la moneda `Bs`.
- **Título Pantalla (H1):** 20px - 22px | Bold / Black. Usado en cabeceras de pantallas y nombres de productos.
- **Título de Sección (H2):** 16px - 18px | Semibold / Bold.
- **Cuerpo de Texto / Body:** 13px - 14px | Regular / Medium.
- **Microcopy & Metadatos:** 10px - 12px | Medium / Bold. Usado para metadatos como NIT, códigos de orden (ej. `#JST-98432`) o tiempo válido.

## 3. Botones y Componentes de Acción (CTAs)

- **Botón Primario (Full CTA):** Fondo `#E31445`, texto `#FFFFFF`, bordes redondeados `rounded-xl`. Altura fija recomendada: 48px - 52px. Acción definitiva (Pagar con QR, Comprar Ahora, Publicar producto).
- **Secundario & Outline:** Acciones secundarias, cancelación, descarga de comprobantes.
  - *Claro:* Fondo `#FFFFFF`, texto `#78011E` o `#E31445`, borde `#E2E8F0`.
  - *Oscuro:* Fondo `#78011E`, texto `#FFFFFF`.
- **Acciones de Tarjeta / Split:** Botón de carrito ligero (Fondo `#FDEBEF`, texto `#E31445`), o Botón compacto de compra directa (Fondo `#E31445`).
- **Botón con Icono Flotante:** Fondo `#E31445` con sombra fuerte, usado por el vendedor (+ Publicar).

## 4. Inputs, Barra de Búsqueda y Switches

- **Barra de Búsqueda Universal:** Totalmente redondeada (`rounded-full`), altura 42px - 44px. Iconos de lupa a la izquierda, filtros y escáner QR a la derecha. Fondo gris claro (`#F1F5F9` o `#F8FAFC`).
- **Inputs de Formulario:** Altura cómoda para mobile (`rounded-xl`). Bordes `#E2E8F0` que cambian a rojo en focus con sombra (`focus:ring-[#E31445]/20`).
- **Contador de Stock (Stepper):** Botones compactos (`-` y `+`) con padding reducido y contador interno.

## 5. Chips, Badges y Etiquetas de Estado

Identificadores visuales:
- **Filtros (Pills):** "Todos" (Fondo `#E31445`, texto `#FFFFFF`), "Activos" / "Agotados" (Fondo `#F1F5F9`, texto gris con indicador semafórico a la izquierda).
- **Badges de Producto:**
  - *Nuevo:* Fondo `#E31445`, texto `#FFFFFF`.
  - *Más vendido:* Fondo `#78011E`, texto `#FFFFFF`.
  - *Oferta / Descuento:* Fondo `#FEE2E2` (rojo claro), texto `#EF4444`.
- **Logística & Confianza:** Oficial Partner (Rojo pálido), En camino (Azul pálido), Urgente (Rojo puro).

## 6. Navegación Global (Bottom Nav Bars)

Dos esqueletos de navegación (5 tabs) con fondo blanco, bordes superiores ligeros e icono activo en `#E31445`.
- **Modo Comprador:** Inicio (Home), Chats (Mensajes con burbuja de badge rojo), Mis compras (Bolsa), Guardados (Corazón/Bookmark), Mi perfil (Usuario).
- **Modo Vendedor:** Chats, Compras, Guardados, **Ventas (Gráfico)**, **Mi Tienda (Store)**. Reemplaza el perfil principal con herramientas comerciales directas.

## 7. Tarjetas de Producto, Listados y Resúmenes

- **Tarjeta de Catálogo (Grid 2 Columnas):** Fondo `#FFFFFF`, bordes `16px`. Imagen ratio cuadrado o rectángulo vertical sobre fondo gris claro `#F8FAFC`. Título a 1 línea truncada. Precio en tipografía gruesa.
- **Tarjeta de Inventario del Vendedor:** Listado en filas horizontales. Imagen a la izquierda, detalles al medio con SKU, precio y botones de estado (Toggle activo/inactivo).
- **Tarjeta de Tracking / Pedido Activo:** Encabezado con código de orden (`#JST-98421`) y estado. Componente visual tipo Stepper para el rastreo del pedido. Botón final CTA (Rastrear envío).

## 8. Módulos Específicos para Bolivia (Fintech & Confianza)

- **QR Simple ASOBAN:** Módulo de alta legibilidad para pagos rápidos.
  - Presenta monto exacto de forma prominente en `Bs`.
  - Marco cuadrado para el código QR con un indicador interno (como un check).
  - Datos asociados: Nombre legal (JAST STORE SRL), NIT, Glosa (Orden).
  - Acciones secundarias rápidas bajo el QR: Guardar, Compartir, Copiar.

## Elevation & Depth

- **Surface Level 0 (Canvas):** Fondo `#F8FAFC`.
- **Surface Level 1 (Tarjetas):** Fondo `#FFFFFF` con borde `1px #E2E8F0` y una sutil sombra ambiental (`box-shadow: 0 1px 3px 0 rgba(0, 0, 0, 0.05)`). En hover aumenta.
- **Surface Level 2 (Floating/Drawers):** Sombra más difusa para separarlo claramente del mapa o feed subyacente.
- **Surface Level 3 (Sticky Bottom Bars):** Filtro blur (`backdrop-filter: blur(12px)`) sobre blanco semitransparente.

## Movimiento (motion)

Criterio completo en la skill `.claude/skills/jota-motion`. Tokens en `lib/core/theme/app_motion.dart`:

- **Curvas:** `AppMotion.easeOut` (= `Curves.easeOutQuint`) para entrar/salir; `AppMotion.easeInOut` (= `Curves.easeInOutQuart`) para mover en pantalla; `AppMotion.sheet` para sheets. Nunca `easeIn`, `bounce` ni `elastic` en UI.
- **Duraciones:** presionar 120ms, toggles/chips 180ms, cambios de contenido 220ms, sheets 300ms entrada / 200ms salida. La navegación usa la transición del sistema; los tabs no se animan.
- **Presionar:** todo lo tocable usa `JotaPressable` (escala 0.97).
- **Carga:** skeletons (`lib/core/widgets/skeleton.dart`), no spinners a pantalla completa.
- **Pantallas de dinero** (checkout, pago QR, KYC): casi sin movimiento. El "delight" (check con resorte + haptic) solo en el éxito del pago o del KYC.
- **Accesibilidad:** respetar "Quitar animaciones" (`AppMotion.reduced(context)`): se mantienen fades, se quitan desplazamientos y escalas.
