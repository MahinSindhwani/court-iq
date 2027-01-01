import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFFF6F7F4);
  static const card = Color(0xFFFFFFFF);

  /// Text and icons on a green, coral or dark fill.
  static const onFill = Color(0xFFFFFFFF);
  static const green = Color(0xFF1F6F4A);
  static const greenTint = Color(0xFFDCEFE3);
  static const coral = Color(0xFFE5674B);
  static const coralText = Color(0xFFB23A21);
  static const coralTint = Color(0xFFFCE9E4);
  static const text = Color(0xFF1C1F1D);
  static const textSecondary = Color(0xFF5A605C);
  static const border = Color(0xFF858C86);
  static const divider = Color(0xFFEEF0EC);
  static const track = Color(0xFFE9ECE7);
}

/// Background and text colour pairs, from gold to bronze. Rank badges use them
/// in rank order and avatars pick one from the player's name.
const tints = [
  (background: Color(0xFFFBEFC8), foreground: Color(0xFF8A6200)),
  (background: Color(0xFFF9E1E3), foreground: Color(0xFFA3283A)),
  (background: Color(0xFFECE3F7), foreground: Color(0xFF6240A0)),
  (background: Color(0xFFDCEFE3), foreground: Color(0xFF1F6F4A)),
  (background: Color(0xFFE0EAF8), foreground: Color(0xFF2B5797)),
  (background: Color(0xFFDDF0EE), foreground: Color(0xFF1E6B66)),
  (background: Color(0xFFE8EAEC), foreground: Color(0xFF4A5560)),
  (background: Color(0xFFF1E4DA), foreground: Color(0xFF7A4A2E)),
];

/// Digits of equal width, so ratings and scores line up in columns.
const tabularFigures = [FontFeature.tabularFigures()];

final appTheme = ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: AppColors.background,
  colorScheme: const ColorScheme.light(
    primary: AppColors.green,
    onPrimary: AppColors.onFill,
    primaryContainer: AppColors.greenTint,
    onPrimaryContainer: AppColors.green,
    secondary: AppColors.green,
    error: AppColors.coralText,
    errorContainer: AppColors.coralTint,
    // Fields with an error use this while the mouse is over them.
    onErrorContainer: AppColors.coralText,
    surface: AppColors.card,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.border,
    outlineVariant: AppColors.divider,
    surfaceContainerHighest: AppColors.track,
  ),
  // Six sizes in all: 12, 14, 16, 20, 26 and 40 (the rating on a profile).
  textTheme: const TextTheme(
    headlineSmall: TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      letterSpacing: 0,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
    bodyLarge: TextStyle(fontSize: 16, letterSpacing: 0),
    bodyMedium: TextStyle(fontSize: 14, letterSpacing: 0),
    bodySmall: TextStyle(
      fontSize: 14,
      letterSpacing: 0,
      color: AppColors.textSecondary,
    ),
    labelLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
    ),
    labelSmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.7,
      color: AppColors.textSecondary,
    ),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.background,
    foregroundColor: AppColors.text,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    titleTextStyle: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      color: AppColors.text,
    ),
  ),
  cardTheme: CardThemeData(
    color: AppColors.card,
    surfaceTintColor: Colors.transparent,
    elevation: 2,
    shadowColor: AppColors.text.withValues(alpha: 0.12),
    margin: EdgeInsets.zero,
    // Keeps row highlights and ripples inside the rounded corners.
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(64, 52),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(64, 52),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      foregroundColor: AppColors.text,
      backgroundColor: AppColors.card,
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.green,
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    ),
  ),
  segmentedButtonTheme: SegmentedButtonThemeData(
    style: ButtonStyle(
      // Keeps its padding on a computer and with large text.
      visualDensity: VisualDensity.standard,
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.card
            : AppColors.track,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.text
            : AppColors.textSecondary,
      ),
      side: const WidgetStatePropertyAll(
        BorderSide(color: AppColors.track, width: 2),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: AppColors.card,
    surfaceTintColor: Colors.transparent,
    indicatorColor: AppColors.greenTint,
    height: 72,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.green,
            )
          : const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
    ),
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        color: states.contains(WidgetState.selected)
            ? AppColors.green
            : AppColors.textSecondary,
      ),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.card,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.green, width: 2),
    ),
  ),
  dividerTheme: const DividerThemeData(
    color: AppColors.divider,
    thickness: 1,
    space: 1,
  ),
  listTileTheme: const ListTileThemeData(minTileHeight: 64),
  dialogTheme: const DialogThemeData(
    titleTextStyle: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      color: AppColors.text,
    ),
  ),
  snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
);
