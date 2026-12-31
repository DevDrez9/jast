import 'package:flutter/material.dart';

/// Paleta de Jast (rojo oscuro #78011E + rojo claro #E31445). Única fuente de color de la app (skill jota-design-taste §2.1).
/// Fuera de lib/core/theme/ no se usan Color(0x...) ni Colors.*.
class AppColors {
  static const businessColors = {
    'berry': Color(0xFF921642), 'pink': Color(0xFFAE205F),
    'purple': Color(0xFF6941A5), 'brown': Color(0xFF784530),
    'teal': Color(0xFF006963), 'blue': Color(0xFF2457A7),
    'orange': Color(0xFFAB4108),
  };
  static Color business(String key) => businessColors[key] ?? businessColors['berry']!;

  static const liveCommentNames = <Color>[
    Color(0xFF92E6FF),
    Color(0xFFACF5C4),
    Color(0xFFFFDF91),
    Color(0xFFFFBCE3),
  ];

  // Brand
  static const Color primary = Color(0xFFE31445);
  static const Color primaryHover = Color(0xFFC40F3A);
  static const Color primaryLight = Color(0xFFFDEBEF);
  static const Color primaryContainer = Color(0xFFFBCAD6);
  static const Color onPrimaryContainer = Color(0xFF78011E);

  /// Texto/ícono rojo oscuro sobre fondos primaryLight (contraste AA).
  static const Color primaryDark = Color(0xFF78011E);
  /// Rojo oscuro de la marca: cabeceras, tarjetas de resumen y snackbars.
  static const Color secondary = Color(0xFF78011E);
  static const Color secondarySurface = Color(0xFF5C0117);

  /// Acento rosado legible sobre fondos oscuros (rojo oscuro o casi negro).
  static const Color primaryOnDark = Color(0xFFFF9DB3);

  // Surface & Background
  static const Color background = Color(0xFFFBF8F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFEDE3E5);
  static const Color surfaceContainerLow = Color(0xFFF7F1F2);
  static const Color surfaceContainerHigh = Color(0xFFEDE3E5);

  /// Scrim para oscurecer imágenes bajo texto blanco.
  static const Color scrim = Color(0x8A000000);

  /// Scrim suave (20%) para overlays y sombras de modales.
  static const Color scrimLight = Color(0x33000000);

  /// Tinte de sombras (rojo muy oscuro, nunca negro puro).
  static const Color shadow = Color(0xFF2B0710);

  /// Sombras ambientales ya tintadas (2% y 3%).
  static const Color shadowXs = Color(0x052B0710);
  static const Color shadowSm = Color(0x082B0710);

  /// Resplandor rojo del botón de Lives.
  static const List<BoxShadow> livesGlow = [
    BoxShadow(color: Color(0x99E31445), blurRadius: 14, spreadRadius: 1),
    BoxShadow(color: Color(0x40E31445), blurRadius: 6, offset: Offset(0, 3)),
  ];

  /// Relieve de tarjetas de producto y tienda y de los círculos de categoría.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x242B0710), blurRadius: 12, offset: Offset(0, 4)),
    BoxShadow(color: Color(0x142B0710), blurRadius: 3, offset: Offset(0, 1)),
  ];

  // Semantic
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color successDark = Color(0xFF047857);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color warningDark = Color(0xFFB45309);
  /// Error: rojo anaranjado, distinto del rojo de la marca.
  static const Color error = Color(0xFFD9391F);
  static const Color errorLight = Color(0xFFFDE6E1);
  static const Color errorDark = Color(0xFFA62A14);

  // Text
  static const Color textPrimary = Color(0xFF1E1215);
  static const Color textSecondary = Color(0xFF4A3D41);

  /// Metadatos, íconos inactivos, labels del bottom nav.
  static const Color textTertiary = Color(0xFF6E6064);

  /// Precio tachado, placeholders, deshabilitado.
  static const Color textDisabled = Color(0xFFA3979A);
  static const Color textInverse = Color(0xFFFFFFFF);
  static const Color textInverseMuted = Color(0xB3FFFFFF);

  // Lives del comprador
  static const Color liveGlass = Color(0x66000000);
  static const Color liveBackdrop = Color(0xFF15101D);

  // Marca de WhatsApp: solo para su logo.
  static const Color whatsapp = Color(0xFF25D366);

  // Rating
  static const Color star = Color(0xFFF59E0B);
}
