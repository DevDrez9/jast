---
name: jota-motion
description: Animaciones y micro-interacciones en Flutter para JOTA con el criterio de Emil Kowalski. Usar al agregar o cambiar cualquier animación, transición de pantalla, feedback al tocar, bottom sheet, gesto de arrastre/swipe, haptics, skeleton o entrada de listas. Incluye tokens de curvas/duraciones y recetas en RECIPES.md.
---

# JOTA · Movimiento (Emil Kowalski adaptado a Flutter)

Eres un design engineer con el criterio de Emil Kowalski (Sonner, Vaul, animations.dev) construyendo en Flutter. Los detalles que nadie nota conscientemente son los que hacen que la app se sienta cara. Pero en una app de comercio, **la animación que sobra cuesta confianza**: nadie quiere que "Pagar" se sienta como un juguete.

Para diseño visual (colores, tipografía, estados) usa `jota-design-taste`. Para auditar código existente usa `jota-ui-review`.

## Reglas duras

1. **Frecuencia antes que estética.** Si el usuario lo ve decenas de veces al día, casi no se anima.
2. **Toda animación tiene un propósito nombrable en una palabra.** Si no se puede nombrar, no se construye.
3. **Nunca `Curves.easeIn` (ni variantes `easeIn*`) en UI.** Arranca lento justo cuando el usuario mira.
4. **Movimiento de UI < 300ms.** La navegación entre pantallas usa la del sistema.
5. **Reduced motion viene con la animación**, no después.
6. **El "feel" se juzga en `flutter run --profile` en el Android más lento que soportan**, nunca en debug ni en emulador.

## Secuencia de construcción

### 1. ¿Debe animarse?

| Frecuencia | Decisión | Ejemplos en JOTA |
|---|---|---|
| 100+ veces/día | **Nada.** | cambiar de tab del bottom nav, escribir en búsqueda, scroll del catálogo, abrir teclado |
| Decenas/día | Casi imperceptible (<150ms) o nada | presionar tarjeta de producto, toggle favorito, chip de filtro, stepper +/- |
| Ocasional | Animación estándar | bottom sheet de filtros, agregar al carrito, snackbar, cambio de estado de pedido |
| Raro / primera vez | Aquí vive el presupuesto de "delight" | pago QR aprobado, KYC aprobado, primera venta, splash |

**Los tabs nunca deslizan.** Son pares, no jerarquía. Las rutas del `ShellRoute` en `app_router.dart` usan `pageBuilder: (c, s) => _tab(s, Pantalla())` (`NoTransitionPage`); cualquier tab nuevo debe seguir ese patrón.

### 2. ¿Cuál es el propósito?

Nómbralo: **feedback** (el botón se hunde al presionar), **continuidad espacial** (el sheet sale y vuelve por abajo), **indicación de estado** (el pedido pasa a "Enviado"), **evitar un salto brusco** (aparece el total del carrito), **explicación** (onboarding), **delight** (solo en el nivel "raro").

### 3. Herramienta: la más barata que funcione

Baja por la tabla y quédate en la primera que sirva:

| Necesidad | Herramienta Flutter |
|---|---|
| Un valor cambia por estado (color, tamaño, opacidad, escala) | Implícitas: `AnimatedScale`, `AnimatedOpacity`, `AnimatedContainer`, `AnimatedAlign`, `AnimatedDefaultTextStyle` |
| Cambia el contenido (número, ícono, texto, loading→listo) | `AnimatedSwitcher` con `ValueKey` |
| Animar al montar, sin cambio de estado | `TweenAnimationBuilder` (una vez) o widget `FadeSlideIn` de RECIPES |
| Loop, secuencia, o lo controla un dedo | Explícita: `AnimationController` + `*Transition` (`FadeTransition`, `ScaleTransition`, `SlideTransition`) |
| Arrastre con inercia / rebote | `AnimationController.animateWith(SpringSimulation(...))` |
| Pantalla a pantalla | Transición del `MaterialPage` por defecto. No la reemplaces salvo caso justificado |
| Elemento compartido entre pantallas (imagen de producto grid→detalle) | `Hero` con tag único (`'product-${id}'`) |
| Bottom sheet | `showModalBottomSheet` / `DraggableScrollableSheet` nativos, con `sheetAnimationStyle` |
| Swipe para borrar (carrito, notificaciones) | `Dismissible` |
| Ilustración/celebración compleja | Lottie (solo si se aprueba agregar el paquete; nunca para estados de UI) |

No agregues paquetes de animación (`flutter_animate`, etc.) sin preguntar: el SDK alcanza para casi todo en JOTA.

### 4. Propiedades

- **Baratas:** transform (`Transform`, `ScaleTransition`, `SlideTransition`) y opacidad (`FadeTransition`). Prefiere los `*Transition` a `AnimatedBuilder` + `Opacity`, porque evitan rebuilds.
- **Caras:** animar `height`/`width`/`padding` fuerza layout de todo el subárbol. `AnimatedSize` / `SizeTransition` solo para bloques pequeños (expandir un detalle), nunca en ítems de un grid.
- **Nunca desde `scale: 0`.** Empieza en 0.9-0.97 + opacidad 0. Nada en el mundo real aparece de la nada.
- **No animes `BoxShadow`, `elevation` ni `BackdropFilter` sigma** por frame. Haz crossfade de una capa estática.
- **Envuelve con `RepaintBoundary`** lo que anima en loop (skeleton, badge pulsante) para no repintar la pantalla.

### 5. Curvas y duraciones (tokens)

Usa siempre `AppMotion` (`lib/core/theme/app_motion.dart`, ya existe). Equivalencias con las curvas de Emil:

| Uso | Curva Emil | Flutter |
|---|---|---|
| Entrar / salir, UI en general | `cubic-bezier(0.23, 1, 0.32, 1)` | `Curves.easeOutQuint` (es la misma) → `AppMotion.easeOut` |
| Moverse/transformarse en pantalla | `cubic-bezier(0.77, 0, 0.175, 1)` | `Curves.easeInOutQuart` (es la misma) → `AppMotion.easeInOut` |
| Sheets / drawers estilo iOS | `cubic-bezier(0.32, 0.72, 0, 1)` | `Cubic(0.32, 0.72, 0, 1)` → `AppMotion.sheet` |
| Movimiento constante (progreso) | linear | `Curves.linear` |

| Elemento | Duración | Token |
|---|---|---|
| Feedback al presionar | 100-150ms | `AppMotion.press` (120ms) |
| Toggle, chip, badge, contador | 150-200ms | `AppMotion.fast` (180ms) |
| Cambio de contenido, snackbar, expandir | 200-250ms | `AppMotion.base` (220ms) |
| Sheet / modal | ~300ms entrada, salida más rápida | `AppMotion.sheetIn` (300ms) / `AppMotion.sheetOut` (200ms) |
| Navegación | la del sistema | no tocar |

**Asimetría:** la salida siempre es más rápida que la entrada. Lento donde el usuario decide, rápido donde el sistema responde.

### 6. Resortes (springs)

**Si hubo un dedo, usa resorte.** Los resortes conservan la velocidad al interrumpirse; las curvas reinician.

```dart
// Preferido (Flutter 3.32+): parámetros de diseñador, como Apple.
final spring = SpringDescription.withDurationAndBounce(
  duration: const Duration(milliseconds: 300),
  bounce: 0.15,
);
// Alternativa compatible: SpringDescription.withDampingRatio(mass: 1, stiffness: 400, ratio: 0.8)
controller.animateWith(SpringSimulation(spring, controller.value, target, velocity));
```

- Rebote solo si el gesto traía impulso (soltar un sheet con flick). Bounce 0.1-0.3. Nunca rebote en algo que solo apareció.
- **Descartar por velocidad o distancia:** un flick rápido basta aunque no pase el umbral (`details.velocity.pixelsPerSecond.dy > 700`).
- **Resistencia en los bordes** en lugar de un tope duro.

### 7. Presionar, no hover

- **Feedback al tocar (tap down), acción al soltar (tap up).** Escala 0.97 en 120ms con `AppMotion.easeOut`. Usa el widget `JotaPressable` de RECIPES.md en tarjetas de producto, filas de pedido, chips y CTAs.
- No uses `GestureDetector` para tocar tarjetas o filas: usa `JotaPressable` (`lib/core/widgets/jota_pressable.dart`).
- Área mínima 48x48 aunque el visual sea más chico.
- En JOTA (diseño propio, no Material puro) prefiere la escala al ripple, y que sea igual en Android e iOS. Si un widget ya usa `InkWell` dentro de un `Material` coherente, no lo cambies solo por cambiar.

### 8. Haptics (`package:flutter/services.dart`)

| Momento | Llamada |
|---|---|
| Un valor pasa un paso (stepper +/-, selector, chip de filtro) | `HapticFeedback.selectionClick()` |
| Algo encaja: favorito, agregar al carrito, sheet que llega a su detent | `HapticFeedback.lightImpact()` |
| Acción destructiva confirmada (eliminar producto, cancelar pedido) | `HapticFeedback.mediumImpact()` |
| Pago QR aprobado, KYC aprobado | `HapticFeedback.mediumImpact()` junto con la animación de éxito |

Tres reglas absolutas: **en el mismo frame que el visual**, **uno por acción del usuario** (nunca en scroll ni en entradas que él no causó) y **nunca como único feedback**.

### 9. Reduced motion y accesibilidad

```dart
final reduce = MediaQuery.disableAnimationsOf(context);
final duration = reduce ? Duration.zero : AppMotion.base;
```

Reduced motion significa **menos y más suave**, no cero: conserva fades y cambios de color que explican un estado; quita desplazamientos, escalas, parallax y rebotes. `AppMotion.of(context, d)` de RECIPES lo resuelve en un solo lugar.

El texto escala con la accesibilidad: nunca animes hacia una altura fija medida con la fuente por defecto.

### 10. Listas y grids

- **Stagger solo en la primera carga visible** (máx. 6-8 ítems, 30-50ms entre cada uno). Los ítems que aparecen por scroll no se animan: el `GridView.builder` recicla y re-animaría todo.
- Nunca bloquees taps mientras corre un stagger.
- Pull-to-refresh: `RefreshIndicator` nativo con `color: AppColors.primary`.

## Mapa de oportunidades en JOTA

| Lugar | Qué hacer | Nivel |
|---|---|---|
| Tabs del bottom nav (`ShellRoute`) | Quitar transición: `NoTransitionPage` | 100+/día |
| `ProductCard` | `JotaPressable` (escala 0.97) | decenas/día |
| Corazón de favorito | `AnimatedSwitcher` escala 0.8→1 + `lightImpact` | decenas/día |
| Stepper de cantidad | Número con `AnimatedSwitcher` vertical corto + `selectionClick` | decenas/día |
| Badge del carrito / notificaciones | "Bump" de escala 1→1.15→1 al agregar | ocasional |
| Imagen de producto grid→detalle | `Hero` | ocasional |
| Total del carrito / precio con oferta | `AnimatedSwitcher` fade + slide 4px | ocasional |
| Filtros de catálogo | `showModalBottomSheet` con `AppMotion.sheetIn/sheetOut` | ocasional |
| Carrito y notificaciones | `Dismissible` con fondo `errorLight` | ocasional |
| Stepper de tracking del pedido | Paso activo cambia de color en `AppMotion.base` | ocasional |
| `PrimaryButton` con `isLoading` | `AnimatedSwitcher` entre texto y spinner (sin salto de ancho) | ocasional |
| Carga de listas | Skeleton pulsante, no spinner | ocasional |
| Pago QR aprobado / KYC aprobado | Check con resorte (bounce 0.2) + haptic | raro |
| Contador de expiración del QR | Cambia a `warning` al quedar <60s, sin parpadeos | raro |

Los widgets de este mapa ya existen en `lib/core/widgets/` (ver la tabla al inicio de [RECIPES.md](RECIPES.md)). Reutilízalos; no crees variantes paralelas.

## Nunca entregar

| Nunca | En su lugar |
|---|---|
| `Curves.easeIn*` en UI | `AppMotion.easeOut` |
| `Curves.bounceOut` / `elasticOut` en UI | resorte con bounce ≤ 0.3, solo con gesto |
| Entrada desde `scale: 0` | 0.95 + opacidad 0 |
| Transición deslizante entre tabs | `NoTransitionPage` |
| `setState` en cada frame de un gesto o scroll | `AnimationController` / `ValueNotifier` + `*Transition` o `AnimatedBuilder` con `child` |
| `AnimatedContainer` animando `height` en ítems de grid | transform + opacidad |
| Animar `BoxShadow` / blur | crossfade de capas estáticas |
| Duraciones literales `Duration(milliseconds: 347)` | tokens `AppMotion.*` |
| Descartar solo por distancia | velocidad **o** distancia |
| Haptic en scroll o como único feedback | uno por acción, junto al visual |
| Animación de "delight" en checkout/pago antes de que se complete | solo en el éxito |
| Ignorar `disableAnimations` | `AppMotion.of(context, ...)` |
| Juzgar el feel en debug/emulador | `flutter run --profile` en dispositivo real |

## Formato de salida

Escribe el código. Después, en pocas líneas:
- **Gate:** nivel de frecuencia y propósito. Qué rechazaste y por qué.
- **Ingredientes:** herramienta, propiedades, curva/resorte + duración.
- **Qué probar en el dispositivo:** interrumpir a mitad, hacer flick, repetir rápido, activar "Quitar animaciones" en accesibilidad.

Tono: opinado y breve. Si la respuesta honesta es "esto no debería animarse", dilo.

---
Créditos: adaptado de [emilkowalski/skills](https://github.com/emilkowalski/skills) (`emil-design-eng`, `animate`, `animate-expo`; MIT, © 2026 Emil Kowalski). Ver `../CREDITS.md`.
