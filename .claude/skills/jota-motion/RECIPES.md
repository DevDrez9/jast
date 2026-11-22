# Recetas de movimiento para JOTA (Flutter)

Código de referencia. **Las piezas base ya están implementadas en el proyecto; úsalas en lugar de copiar las recetas:**

| Receta | Archivo en el proyecto |
|---|---|
| 0. Tokens | `lib/core/theme/app_motion.dart` (`AppMotion`, incluye `AppMotion.sheetStyle`) |
| 2. Presionar | `lib/core/widgets/jota_pressable.dart` |
| 3. Entrada con stagger | `lib/core/widgets/fade_slide_in.dart` |
| 4. Valor que cambia | `lib/core/widgets/animated_value_text.dart`, `quantity_stepper.dart` |
| 5. Favorito | `lib/core/widgets/favorite_button.dart` |
| 6. Bump de badge | `lib/core/widgets/bump_on_increase.dart` |
| 10. Skeleton | `lib/core/widgets/skeleton.dart` (`ProductGridSkeleton`, `ListRowSkeleton`) |
| 11. Botón con carga | `lib/core/widgets/primary_button.dart` (`isLoading`) |
| 12. Éxito | `lib/core/widgets/success_check.dart` |

Importa `package:flutter/material.dart`; para haptics `package:flutter/services.dart`; para `SpringSimulation`/`SpringDescription` `package:flutter/physics.dart` (material NO los exporta); para `kTouchSlop` `package:flutter/gestures.dart`.

---

## 0. Tokens: `lib/core/theme/app_motion.dart`

Crear este archivo una sola vez y usarlo en todo el proyecto (igual que `AppColors`).

```dart
import 'package:flutter/widgets.dart';

/// Curvas y duraciones de JOTA. Criterio: Emil Kowalski (skill jota-motion).
abstract final class AppMotion {
  // Curvas (equivalentes exactas a las de Emil).
  static const Curve easeOut = Curves.easeOutQuint;     // cubic-bezier(0.23, 1, 0.32, 1)
  static const Curve easeInOut = Curves.easeInOutQuart; // cubic-bezier(0.77, 0, 0.175, 1)
  static const Curve sheet = Cubic(0.32, 0.72, 0, 1);   // curva de sheet estilo iOS

  // Duraciones.
  static const Duration press = Duration(milliseconds: 120);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration base = Duration(milliseconds: 220);
  static const Duration sheetIn = Duration(milliseconds: 300);
  static const Duration sheetOut = Duration(milliseconds: 200);
  static const Duration stagger = Duration(milliseconds: 40);

  /// true si el usuario activó "Quitar animaciones" en accesibilidad.
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// Para MOVIMIENTO (desplazar, escalar, rebotar): se anula con reduced motion.
  /// Los fades y cambios de color usan el token directo, no este helper.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}
```

---

## 1. Tabs sin transición (`app_router.dart`)

Las rutas hijas del `ShellRoute` hoy usan `builder:`, así que cambiar de tab reproduce la transición de página. Tabs = pares, no jerarquía:

```dart
GoRoute(
  path: '/home',
  pageBuilder: (context, state) => NoTransitionPage(
    key: state.pageKey,
    child: const HomeCatalogScreen(),
  ),
),
// Igual para /chat, /offers, /purchases, /saved, y demás raíces de tab.
// Las sub-rutas con parentNavigatorKey: _rootNavigatorKey mantienen su builder (push normal).
```

---

## 2. `JotaPressable`: feedback al presionar

Para `ProductCard`, filas de pedidos, chips, tarjetas del admin. Reemplaza `GestureDetector` sin feedback. Usa `Listener` para que la escala aparezca al instante al tocar (el `onTapDown` de `GestureDetector` puede llegar hasta 100ms tarde) y se suelta si el dedo empieza a hacer scroll.

```dart
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../theme/app_motion.dart';

class JotaPressable extends StatefulWidget {
  const JotaPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.97,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final String? semanticLabel;

  @override
  State<JotaPressable> createState() => _JotaPressableState();
}

class _JotaPressableState extends State<JotaPressable> {
  bool _pressed = false;
  Offset? _downPosition;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduced(context);

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: Listener(
        onPointerDown: _enabled
            ? (e) {
                _downPosition = e.position;
                _setPressed(true);
              }
            : null,
        onPointerMove: _enabled
            ? (e) {
                final start = _downPosition;
                if (start != null && (e.position - start).distance > kTouchSlop) {
                  _setPressed(false); // empezó un scroll: soltar
                }
              }
            : null,
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          child: AnimatedScale(
            scale: _pressed && !reduce ? widget.scale : 1.0,
            duration: AppMotion.press,
            curve: AppMotion.easeOut,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
```

Uso en `ProductCard`: cambiar `GestureDetector(onTap: onTap, child: ...)` por `JotaPressable(onTap: onTap, semanticLabel: title, child: ...)`.

---

## 3. `FadeSlideIn`: entrada única con stagger

Para la primera carga de un grid/lista. Nunca en ítems que aparecen por scroll.

```dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_motion.dart';

class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offsetY = 8,
    this.enabled = true,
  });

  final Widget child;
  final Duration delay;
  final double offsetY;
  final bool enabled;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppMotion.base);
  late final Animation<double> _curve =
      CurvedAnimation(parent: _controller, curve: AppMotion.easeOut);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) {
      _controller.value = 1;
      return;
    }
    _timer = Timer(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduced(context);
    return FadeTransition(
      opacity: _curve,
      child: reduce
          ? widget.child
          : AnimatedBuilder(
              animation: _curve,
              child: widget.child,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, (1 - _curve.value) * widget.offsetY),
                child: child,
              ),
            ),
    );
  }
}
```

Uso en el grid del catálogo (en el `State` de la pantalla):

```dart
final _alreadyAnimated = <int>{};

// dentro de itemBuilder:
FadeSlideIn(
  // Set.add devuelve true solo la primera vez: los ítems reciclados por scroll no re-animan.
  enabled: index < 8 && _alreadyAnimated.add(index),
  delay: AppMotion.stagger * index,
  child: ProductCard(/* ... */),
)
```

---

## 4. Valor que cambia (total del carrito, precio, cantidad del stepper)

```dart
AnimatedSwitcher(
  duration: AppMotion.fast,
  switchInCurve: AppMotion.easeOut,
  switchOutCurve: AppMotion.easeOut,
  // Alinear a la izquierda si el texto no está centrado:
  layoutBuilder: (current, previous) => Stack(
    alignment: Alignment.centerLeft,
    children: [...previous, if (current != null) current],
  ),
  transitionBuilder: (child, animation) => FadeTransition(
    opacity: animation,
    child: SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero)
          .animate(animation),
      child: child,
    ),
  ),
  child: Text(
    formatBs(total),               // helper único de moneda
    key: ValueKey<num>(total),     // la key dispara la transición
    style: AppTypography.priceHero, // JetBrains Mono según DESIGN.md
  ),
)
```

En el stepper, llama `HapticFeedback.selectionClick()` en cada +/-.

---

## 5. Favorito (corazón)

El corazón activo usa el acento (`AppColors.primary`), no rojo: rojo es semántico de error/agotado en JOTA.

```dart
JotaPressable(
  semanticLabel: isFavorite ? 'Quitar de guardados' : 'Guardar',
  onTap: () {
    HapticFeedback.lightImpact();
    // ref.read(favoritesProvider.notifier).toggle(product.id);
  },
  child: SizedBox.square(
    dimension: 48, // área táctil; el visual es más chico
    child: Center(
      child: AnimatedSwitcher(
        duration: AppMotion.fast,
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: AppMotion.easeOut),
          ),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Icon(
          isFavorite ? Icons.favorite : Icons.favorite_border,
          key: ValueKey<bool>(isFavorite),
          size: 18,
          color: isFavorite ? AppColors.primary : AppColors.textSecondary,
        ),
      ),
    ),
  ),
)
```

---

## 6. "Bump" del badge del carrito / notificaciones

Solo cuando el número SUBE (algo se agregó). Nunca en loop.

```dart
class BumpOnIncrease extends StatefulWidget {
  const BumpOnIncrease({super.key, required this.value, required this.child});
  final int value;
  final Widget child;

  @override
  State<BumpOnIncrease> createState() => _BumpOnIncreaseState();
}

class _BumpOnIncreaseState extends State<BumpOnIncrease>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppMotion.fast);
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 1.15).chain(CurveTween(curve: AppMotion.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.15, end: 1.0).chain(CurveTween(curve: AppMotion.easeInOut)),
      weight: 60,
    ),
  ]).animate(_controller);

  @override
  void didUpdateWidget(BumpOnIncrease oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value > oldWidget.value && !AppMotion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}
```

---

## 7. Imagen de producto grid → detalle (`Hero`)

```dart
// En ProductCard y en ProductDetailScreen, mismo tag:
Hero(
  tag: 'product-image-${product.id}',
  child: ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.lg),
    child: Image.network(product.imageUrl, fit: BoxFit.cover),
  ),
)
```

El tag debe ser único por pantalla. Si el mismo producto aparece dos veces (ej. "Tiendas destacadas" + grid), antepón el origen: `'featured-product-image-${id}'`.

---

## 8. Bottom sheet (filtros, opciones de entrega, confirmaciones)

```dart
showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  backgroundColor: AppColors.surface,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
  ),
  // Entrada 300ms, salida 200ms: la salida siempre más rápida.
  sheetAnimationStyle: AnimationStyle(
    duration: AppMotion.sheetIn,
    reverseDuration: AppMotion.sheetOut,
  ),
  builder: (context) => const CatalogFiltersSheet(),
);
```

El sheet nativo ya se descarta por velocidad (flick) y arrastre. No lo reconstruyas a mano.

---

## 9. Swipe para eliminar (carrito, notificaciones)

```dart
Dismissible(
  key: ValueKey(item.id),
  direction: DismissDirection.endToStart,
  dismissThresholds: const {DismissDirection.endToStart: 0.35},
  movementDuration: AppMotion.base,
  resizeDuration: AppMotion.base,
  background: Container(
    alignment: Alignment.centerRight,
    padding: const EdgeInsets.only(right: AppSpacing.xl),
    color: AppColors.errorLight,
    child: const Icon(Icons.delete_outline, color: AppColors.error),
  ),
  onDismissed: (_) {
    HapticFeedback.mediumImpact();
    // ref.read(cartProvider.notifier).remove(item.id);
    // Mostrar SnackBar con "Deshacer": borrar sin deshacer es hostil.
  },
  child: CartItemRow(item: item),
)
```

`Dismissible` ya descarta por velocidad o distancia.

---

## 10. Skeleton pulsante (en lugar de spinner para listas)

Un solo pulso envuelve todo el bloque de skeletons (no un controller por ítem).

```dart
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({super.key, required this.child});
  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) {
      return Opacity(opacity: 0.7, child: widget.child);
    }
    return RepaintBoundary(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.55, end: 1.0).animate(
          CurvedAnimation(parent: _controller, curve: AppMotion.easeInOut),
        ),
        child: widget.child,
      ),
    );
  }
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, required this.height, this.radius = AppRadius.normal});
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}

/// Misma forma que ProductCard.
class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          AspectRatio(aspectRatio: 1, child: SkeletonBox(height: double.infinity, radius: AppRadius.lg)),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 14),
          SizedBox(height: AppSpacing.xs),
          SkeletonBox(width: 72, height: 16),
        ],
      );
}
```

---

## 11. `PrimaryButton` con carga sin salto

Cambiar el `child:` del botón por:

```dart
child: AnimatedSwitcher(
  duration: AppMotion.fast,
  switchInCurve: AppMotion.easeOut,
  switchOutCurve: AppMotion.easeOut,
  child: isLoading
      ? const SizedBox.square(
          key: ValueKey('loading'),
          dimension: 22,
          child: CircularProgressIndicator(color: AppColors.textInverse, strokeWidth: 2.5),
        )
      : Row(
          key: const ValueKey('label'),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [/* texto + ícono actuales */],
        ),
),
```

Mientras carga, conservar el color primario (no pasar a `disabledBackgroundColor` gris): el usuario debe ver que su acción está en curso, no que el botón "se rompió". Usar `onPressed: isLoading ? () {} : onPressed` o un `IgnorePointer`.

---

## 12. Éxito de pago QR / KYC aprobado (nivel "raro": delight permitido)

Resorte con rebote leve + haptic en el mismo frame que empieza el visual.

```dart
class SuccessCheck extends StatefulWidget {
  const SuccessCheck({super.key, this.size = 72});
  final double size;

  @override
  State<SuccessCheck> createState() => _SuccessCheckState();
}

class _SuccessCheckState extends State<SuccessCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController.unbounded(vsync: this);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (AppMotion.reduced(context)) {
        _controller.value = 1;
        return;
      }
      HapticFeedback.mediumImpact();
      _controller.animateWith(SpringSimulation(
        // Flutter 3.32+. Alternativa: SpringDescription.withDampingRatio(mass: 1, stiffness: 300, ratio: 0.6)
        SpringDescription.withDurationAndBounce(
          duration: const Duration(milliseconds: 450),
          bounce: 0.2,
        ),
        0, // desde
        1, // hasta
        0, // velocidad inicial
      ));
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final v = _controller.value;
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.8 + 0.2 * v, child: child), // nunca desde 0
        );
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.check_rounded, color: AppColors.success, size: widget.size * 0.5),
      ),
    );
  }
}
```

`SpringSimulation` y `SpringDescription` vienen de `package:flutter/physics.dart`, que hay que importar explícitamente (material no los exporta).

---

## 13. Paso del tracking de pedido que cambia de estado

```dart
AnimatedContainer(
  duration: AppMotion.base,
  curve: AppMotion.easeOut,
  width: 12,
  height: 12,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    color: isDone ? AppColors.primary : AppColors.border,
  ),
)
```

Color y forma: sí. No desplaces ni hagas "pop" del paso: es una pantalla de confianza (diales 2/2).
