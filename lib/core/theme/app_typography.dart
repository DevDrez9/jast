import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTypography {
  static final TextTheme textTheme = TextTheme(
    displayLarge: GoogleFonts.jetBrainsMono(
      fontSize: 32,
      fontWeight: FontWeight.w800,
      color: AppColors.textPrimary,
      height: 40 / 32,
    ),
    displayMedium: GoogleFonts.plusJakartaSans(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
      height: 32 / 24,
    ),
    headlineLarge: GoogleFonts.plusJakartaSans(
      fontSize: 20,
      fontWeight: FontWeight.w900, // Black/Bold for H1
      color: AppColors.textPrimary,
      height: 28 / 20,
    ),
    headlineMedium: GoogleFonts.plusJakartaSans(
      fontSize: 17,
      fontWeight: FontWeight.w700, // Bold for H2
      color: AppColors.textPrimary,
      height: 24 / 17,
    ),
    bodyLarge: GoogleFonts.plusJakartaSans(
      fontSize: 15,
      fontWeight: FontWeight.w400,
      color: AppColors.textPrimary,
      height: 22 / 15,
    ),
    bodyMedium: GoogleFonts.plusJakartaSans(
      fontSize: 13,
      fontWeight: FontWeight.w400,
      color: AppColors.textSecondary,
      height: 18 / 13,
    ),
    bodySmall: GoogleFonts.plusJakartaSans(
      fontSize: 12,
      fontWeight: FontWeight.w500, // Microcopy / Metadata
      color: AppColors.textSecondary,
      height: 16 / 12,
    ),
    headlineSmall: GoogleFonts.plusJakartaSans(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
      height: 20 / 15,
    ),
    labelLarge: GoogleFonts.plusJakartaSans(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 20 / 14,
    ),
    labelMedium: GoogleFonts.plusJakartaSans(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 16 / 12,
    ),
  );

  static TextStyle get headlineLg => textTheme.headlineLarge!;
  static TextStyle get headlineSm => textTheme.headlineSmall!;
  static TextStyle get labelLg => textTheme.labelLarge!;
  static TextStyle get labelMd => textTheme.labelMedium!;
  static TextStyle get labelSm => GoogleFonts.plusJakartaSans(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
    height: 14 / 10,
  );
  static TextStyle get bodyMd => textTheme.bodyMedium!;
  static TextStyle get bodySm => textTheme.bodySmall!;
  
  /// Precio héroe (detalle de producto, pago QR). JetBrains Mono según DESIGN.md.
  static TextStyle get priceHero => GoogleFonts.jetBrainsMono(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    height: 36 / 28,
    letterSpacing: -0.5,
  );

  /// Precio en tarjetas y filas.
  static TextStyle get price => GoogleFonts.jetBrainsMono(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    height: 22 / 16,
    letterSpacing: -0.3,
  );

  /// Precio secundario (tachado, subtotales).
  static TextStyle get priceSm => GoogleFonts.jetBrainsMono(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textTertiary,
    height: 16 / 12,
  );

  /// Códigos de orden (#JST-98421), NIT, IDs de transacción.
  static TextStyle get mono => GoogleFonts.jetBrainsMono(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
    height: 16 / 12,
  );
}
