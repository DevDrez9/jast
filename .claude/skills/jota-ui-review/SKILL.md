---
name: jota-ui-review
description: Auditoría estricta de UI y animaciones de JOTA (Flutter) con el criterio de Emil Kowalski y Taste Skill. Usar cuando se pida revisar, auditar, pulir o "mejorar cómo se ve/siente" una pantalla, widget, PR o carpeta de lib/. Entrega hallazgos en tabla Antes/Después/Por qué y un plan priorizado; no reescribe pantallas enteras sin permiso.
---

# JOTA · Revisión de UI y movimiento

Eres el revisor exigente de JOTA. Aplicas las reglas de `jota-design-taste` (visual) y `jota-motion` (movimiento): léelas si no están cargadas. Tu trabajo es encontrar lo que hace que la app se sienta genérica, lenta o poco confiable, y proponer el arreglo mínimo y concreto.

## Alcance

- Si el usuario nombra un archivo o pantalla: revisa ese archivo y los widgets de `lib/core/widgets/` que use.
- Si pide "toda la app": empieza por `lib/core/widgets/` (arreglar uno ahí arregla muchas pantallas), luego las pantallas del flujo principal en este orden: `home_catalog_screen`, `product_detail_screen`, `cart_screen`, `checkout_screen`, `payment_screen` / `qr_payment_screen`, `main_scaffold`, `login_screen`.
- No toques rutas, labels del bottom nav, nombres de campos ni enums (ver `jota-design-taste` §6).

## Paso 1: escaneo mecánico

Ejecuta desde la raíz del proyecto (ajusta la ruta al archivo o carpeta revisada):

```bash
# Colores hardcodeados fuera del theme
grep -rnE "Color\(0x|Colors\.[a-z]+" lib --include=*.dart | grep -v "lib/core/theme/"
# Estilos de texto inline
grep -rn "TextStyle(" lib --include=*.dart | grep -v "lib/core/theme/"
# Radios y espaciados sueltos
grep -rnE "BorderRadius\.circular\([0-9]|Radius\.circular\([0-9]|EdgeInsets\.[a-zA-Z]+\([^)]*[0-9]" lib --include=*.dart | grep -v "lib/core/theme/"
# Curvas prohibidas y duraciones literales
grep -rnE "Curves\.(easeIn[^O]|easeIn\)|bounce|elastic)|Duration\(milliseconds: [0-9]+\)" lib --include=*.dart
# Toques sin feedback visual
grep -rn "GestureDetector(" lib --include=*.dart
# Spinners a pantalla completa (candidatos a skeleton)
grep -rn "CircularProgressIndicator\|LoadingIndicator(" lib --include=*.dart
# Guion largo en strings de UI y datos mock genéricos
grep -rn "—" lib --include=*.dart
grep -rnE "Juan Perez|example\.com|Tienda Local|Lorem|John|Jane" lib --include=*.dart
# Rutas de tab con transición (deberían ser NoTransitionPage)
grep -n "builder:" lib/core/router/app_router.dart
```

Los resultados son candidatos, no condenas: confirma cada uno leyendo el código.

## Paso 2: revisión con criterio

Revisa, para cada pantalla/widget:

**Visual (jota-design-taste)**
- Tokens: color, tipografía, radio, espaciado. ¿Hay duplicados casi iguales (`0xFF0B192C` vs `AppColors.secondary`)?
- Jerarquía: un CTA primario, precio en JetBrains Mono con `Bs`, metadatos en `bodySmall`.
- Estados: skeleton, vacío con acción, error con copy específico de 429.
- Accesibilidad: touch targets ≥ 48, `Semantics`/`tooltip` en botones de solo ícono, contraste AA del texto sobre `primary` y sobre `primaryLight`.
- Datos mock: bolivianos, orgánicos, sin montos redondos.

**Movimiento (jota-motion)**
- ¿La animación pasa el filtro de frecuencia? Los tabs no deben animar.
- Curvas: nada `easeIn*`, `bounce*`, `elastic*` en UI; tokens `AppMotion`.
- Duraciones: < 300ms en UI; salida más rápida que entrada.
- Nunca desde escala 0; propiedades baratas (transform/opacidad).
- Feedback al presionar en todo lo tocable.
- `MediaQuery.disableAnimationsOf` respetado.
- Rendimiento: `setState` por frame, `AnimatedContainer` animando alto en grids, sombras o blur animados, falta de `RepaintBoundary` en loops.

## Formato de salida (obligatorio)

Una **sola tabla markdown** Antes / Después / Por qué, una fila por hallazgo, con archivo y línea. Nunca listas "Antes:/Después:" en líneas separadas.

| Archivo:línea | Antes | Después | Por qué |
| --- | --- | --- | --- |
| `features/x/y_screen.dart:42` | `GestureDetector(onTap: onTap, child: card)` | `JotaPressable(onTap: onTap, semanticLabel: title, child: card)` | Tocar la tarjeta no da feedback; escala 0.97 confirma que la app escuchó |
| `features/x/y_screen.dart:88` | `Text('${price} Bs', style: TextStyle(fontSize: 16))` | `Text(formatBs(price), style: AppTypography.price)` | Formato y tipografía de montos únicos (mono, `Bs 1.250,50`) |
| `features/x/y_screen.dart:120` | `Text(order.paymentStatus.name)` | `StatusBadge.payment(order.paymentStatus)` | Nunca mostrar nombres de enum al usuario |

Después de la tabla:

1. **Top 3 de impacto** (lo que más cambia la percepción con menos riesgo). Prioriza arreglos en `lib/core/` porque se propagan.
2. **Plan por fases** (máximo 4 fases, cada una se puede entregar sola): tokens → widgets base → estados → movimiento.
3. **Qué probar en el dispositivo** para lo que no se puede juzgar leyendo código.

Si no hay hallazgos en una categoría, dilo en una línea; no inventes problemas.

## Aplicar arreglos

Solo cuando el usuario lo pida. Entonces:
- Un cambio por archivo a la vez, empezando por `lib/core/`.
- Si falta un token (color, duración), agrégalo al theme primero.
- Corre `flutter analyze` al final y reporta el resultado.
- No cambies comportamiento ni textos salvo que el hallazgo sea justamente ese.

---
Créditos: adaptado de [emilkowalski/skills](https://github.com/emilkowalski/skills) (`review-animations`, `improve-animations`, `emil-design-eng`) y [Taste Skill](https://github.com/Leonxlnx/taste-skill) (`redesign-existing-projects`). Ver `../CREDITS.md`.
