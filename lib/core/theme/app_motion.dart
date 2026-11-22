import 'package:flutter/widgets.dart';

/// Curvas y duraciones de JOTA. Criterio: Emil Kowalski (skill jota-motion).
abstract final class AppMotion {
  // Curvas (equivalentes exactas a las de Emil).
  static const Curve easeOut = Curves.easeOutQuint; // cubic-bezier(0.23, 1, 0.32, 1)
  static const Curve easeInOut = Curves.easeInOutQuart; // cubic-bezier(0.77, 0, 0.175, 1)
  static const Curve sheet = Cubic(0.32, 0.72, 0, 1); // sheet estilo iOS

  // Duraciones.
  static const Duration press = Duration(milliseconds: 120);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration base = Duration(milliseconds: 220);
  static const Duration sheetIn = Duration(milliseconds: 300);
  static const Duration sheetOut = Duration(milliseconds: 200);
  static const Duration stagger = Duration(milliseconds: 40);

  /// Estilo para showModalBottomSheet: entra en 300ms, sale en 200ms.
  static const AnimationStyle sheetStyle = AnimationStyle(
    duration: sheetIn,
    reverseDuration: sheetOut,
  );

  /// true si el usuario activó "Quitar animaciones" en accesibilidad.
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// Para MOVIMIENTO (desplazar, escalar, rebotar): se anula con reduced motion.
  /// Los fades y cambios de color usan el token directo.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}
