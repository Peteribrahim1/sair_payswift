import 'package:flutter/material.dart';

class AppColors {
  static const Color primaryDark = Color(0xFF14213d);
  static const Color secondaryDark = Color(0xFF1f3050);
  
  static const Color background = Color(0xFFF4F6F9);
  static const Color white = Colors.white;
  static const Color cardShadow = Color(0x15000000);
  
  static const Color textPrimary = Color(0xFF1C1C1C);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textLight = Colors.white;

  static const Color buttonColor = Color(0xFF2F4F4F);
  static const Color accentGreen = Color(0xFF4CAF50);
  
  static const Color mtnYellow = Color(0xFFFFCC00);
  static const Color airtelRed = Color(0xFFFF0000);
  static const Color gloGreen = Color(0xFF009933);
  static const Color nineMobileGreen = Color(0xFF006600);

  // ─── Theme-aware helpers ────────────────────────────────────────────────
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Accent for text, icons and outlines on normal surfaces: navy in light
  /// mode, soft teal in dark mode so it stays visible on slate backgrounds.
  static Color accent(BuildContext context) =>
      isDark(context) ? const Color(0xFF5EEAD4) : primaryDark;

  /// Low-emphasis tinted box fill (light grey box in light mode).
  static Color softFill(BuildContext context) => isDark(context)
      ? Colors.white.withOpacity(0.06)
      : const Color(0xFFF1F5F9);

  /// Subtle 1px border matching [softFill].
  static Color softBorder(BuildContext context) => isDark(context)
      ? Colors.white.withOpacity(0.14)
      : const Color(0xFFE2E8F0);

  /// Success surfaces (green tint boxes, "verified" badges).
  static Color successFill(BuildContext context) =>
      isDark(context) ? const Color(0xFF052E16) : const Color(0xFFE8F5E9);

  static Color successBorder(BuildContext context) =>
      isDark(context) ? const Color(0xFF166534) : const Color(0xFFA5D6A7);

  static Color successText(BuildContext context) =>
      isDark(context) ? const Color(0xFF86EFAC) : const Color(0xFF388E3C);
}
