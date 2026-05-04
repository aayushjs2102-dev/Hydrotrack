import 'package:flutter/material.dart';

/// Color tokens from the "Fluid Sanctuary" Stitch design system.
class AppColors {
  AppColors._();

  // ── Primary Palette ──
  static const Color primary = Color(0xFF006195);
  static const Color primaryContainer = Color(0xFF007ABA);
  static const Color onPrimary = Colors.white;
  static const Color primaryFixed = Color(0xFFCDE5FF);

  // ── Secondary Palette ──
  static const Color secondary = Color(0xFF00687B);
  static const Color onSecondary = Colors.white;

  // ── Tertiary Palette ──
  static const Color tertiary = Color(0xFF006A43);
  static const Color tertiaryFixedDim = Color(0xFF6CD8A0);
  static const Color onTertiary = Colors.white;

  // ── Surface Hierarchy (frosted glass layers) ──
  static const Color surface = Color(0xFFF7F9FF);
  static const Color surfaceContainerLow = Color(0xFFECF4FF);
  static const Color surfaceContainerHigh = Color(0xFFDFEAF5);
  static const Color surfaceContainerHighest = Color(0xFFD5E4F6);
  static const Color surfaceContainerLowest = Color(0xFFF0F7FF);
  static const Color surfaceTint = Color(0xFF006195);

  // ── On-Surface (text) ──
  static const Color onSurface = Color(0xFF0E1D29);
  static const Color onSurfaceVariant = Color(0xFF3F4F5C);

  // ── Outlines ──
  static const Color outlineVariant = Color(0xFFBFC7D2);

  // ── Semantic Colors ──
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Colors.white;
  static const Color errorContainer = Color(0xFFFFDAD6);

  static const Color success = Color(0xFF006A43);
  static const Color successLight = Color(0xFF6CD8A0);
  static const Color warning = Color(0xFFE8A317);
  static const Color warningContainer = Color(0xFFFFF0C7);

  // ── Chart / Heat map tiers ──
  static const Color primaryDark = Color(0xFF004A73);
  static const Color primaryLight = Color(0xFF8FC7E8);
  static const Color neutral200 = Color(0xFFE0E3E8);

  // ── Gradient ──
  static const LinearGradient primaryFlow = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryContainer],
  );

  // ── Dark Theme ──
  static const Color darkSurface = Color(0xFF0E1D29);
  static const Color darkSurfaceContainer = Color(0xFF1A2C3A);
  static const Color darkSurfaceContainerHigh = Color(0xFF243848);
  static const Color darkOnSurface = Color(0xFFD5E4F6);
}
