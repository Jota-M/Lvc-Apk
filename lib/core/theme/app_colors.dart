import 'package:flutter/material.dart';

/// Paleta de marca LVC-Proyect, extraída 1:1 de tu tema MUI actual.
class AppColors {
  AppColors._();

  // ── Modo claro — cyan/blue ──
  static const Color lightPrimary = Color(0xFF0288D1);
  static const Color lightPrimaryVariant = Color(0xFF01579B);
  static const Color lightBackground = Color(0xFFF0F4F8);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightOnSurface = Color(0xFF1A202C);
  static const Color lightTextSecondary = Color(0x99000000); // rgba(0,0,0,0.6)
  static const Color lightInputBg = Color(0xCCFFFFFF); // rgba(255,255,255,0.8)
  static const Color lightInputBorder = Color(0x33000000); // rgba(0,0,0,0.2)

  // ── Modo oscuro — amber ──
  static const Color darkPrimary = Color(0xFFFACC15);
  static const Color darkPrimaryVariant = Color(0xFFF59E0B);
  static const Color darkAccentBlue = Color(0xFF0277BD);
  static const Color darkBackground = Color(0xFF0A0A0A);
  static const Color darkSurface = Color(0xE6141414); // rgba(20,20,20,0.9)
  static const Color darkOnSurface = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xB3FFFFFF); // rgba(255,255,255,0.7)
  static const Color darkInputBg = Color(0x801E1E1E); // rgba(30,30,30,0.5)
  static const Color darkInputBorder = Color(0x1AFFFFFF); // rgba(255,255,255,0.1)

  // ── Gradientes de marca (usados en botones, títulos, headers) ──
  static const List<Color> lightGradient = [lightPrimary, lightPrimaryVariant];
  static const List<Color> darkGradient = [darkPrimary, darkAccentBlue];
}