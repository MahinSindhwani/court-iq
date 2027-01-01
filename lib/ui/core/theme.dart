import 'package:flutter/cupertino.dart'
    show CupertinoTextThemeData, NoDefaultCupertinoThemeData;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFFF2F3F0);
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
  static const divider = Color(0xFFE3E6E1);
  static const track = Color(0xFFE4E7E2);

  /// The thin line along a bar.
  static const line = Color(0xFFC9CDC7);

  /// A row while it is pressed.
  static const pressed = Color(0xFFE4E7E2);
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

/// iPhone apps use Apple's own font, which a website can't include, so the
/// web version uses Inter, a close match. Null means the device's font.
const appFont = kIsWeb ? 'Inter' : null;

/// Presses dim the button, as on iOS, instead of rippling.
WidgetStateProperty<Color?> _dims(Color color) =>
    WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.pressed)
          ? color.withValues(alpha: 0.6)
          : null,
    );

final _buttonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(14),
);

/// A light coral button, for leaving and deleting.
final destructiveButton = OutlinedButton.styleFrom(
  foregroundColor: AppColors.coralText,
  backgroundColor: AppColors.coralTint,
);

/// A small round-ended button inside a row.
final smallButton = FilledButton.styleFrom(
  minimumSize: const Size(0, 34),
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
  shape: const StadiumBorder(),
  textStyle: const TextStyle(
    fontFamily: appFont,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  ),
);

final _fieldBorder = OutlineInputBorder(
  borderRadius: BorderRadius.circular(12),
  borderSide: BorderSide.none,
);

final appTheme = ThemeData(
  useMaterial3: true,
  fontFamily: appFont,
  // Phones scroll and select text the iOS way, whatever they run.
  platform: defaultTargetPlatform == TargetPlatform.android
      ? TargetPlatform.iOS
      : null,
  visualDensity: VisualDensity.standard,
  splashFactory: NoSplash.splashFactory,
  splashColor: Colors.transparent,
  highlightColor: AppColors.pressed,
  hoverColor: AppColors.text.withValues(alpha: 0.03),
  scaffoldBackgroundColor: AppColors.background,
  cupertinoOverrideTheme: const NoDefaultCupertinoThemeData(
    primaryColor: AppColors.green,
    textTheme: CupertinoTextThemeData(
      primaryColor: AppColors.green,
      tabLabelTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
    ),
  ),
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
  // The iOS sizes: 11, 12, 13, 15, 17, 20, 28 and 34, and 40 for a profile's
  // rating.
  textTheme: const TextTheme(
    headlineLarge: TextStyle(
      fontSize: 34,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.8,
    ),
    headlineSmall: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
    ),
    titleMedium: TextStyle(
      fontSize: 17,
      height: 1.3,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
    ),
    bodyLarge: TextStyle(fontSize: 17, height: 1.3, letterSpacing: -0.3),
    bodyMedium: TextStyle(fontSize: 15, height: 1.33, letterSpacing: -0.15),
    bodySmall: TextStyle(
      fontSize: 15,
      height: 1.33,
      letterSpacing: -0.15,
      color: AppColors.textSecondary,
    ),
    labelLarge: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
    ),
    labelSmall: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: AppColors.textSecondary,
    ),
  ),
  cardTheme: CardThemeData(
    color: AppColors.card,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    margin: EdgeInsets.zero,
    // Keeps row highlights inside the rounded corners.
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(64, 50),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shape: _buttonShape,
      textStyle: const TextStyle(
        fontFamily: appFont,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
    ).copyWith(overlayColor: _dims(AppColors.background)),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(64, 50),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      foregroundColor: AppColors.green,
      backgroundColor: AppColors.greenTint,
      disabledBackgroundColor: AppColors.track,
      side: BorderSide.none,
      shape: _buttonShape,
      textStyle: const TextStyle(
        fontFamily: appFont,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
    ).copyWith(overlayColor: _dims(AppColors.background)),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.green,
      textStyle: const TextStyle(
        fontFamily: appFont,
        fontSize: 17,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.3,
      ),
    ).copyWith(overlayColor: _dims(AppColors.background)),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      foregroundColor: AppColors.green,
      minimumSize: const Size(44, 44),
    ).copyWith(overlayColor: _dims(AppColors.background)),
  ),
  // Filled, with a placeholder instead of a label, like an iOS form.
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.card,
    hintStyle: const TextStyle(color: AppColors.textSecondary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    border: _fieldBorder,
    enabledBorder: _fieldBorder,
    focusedBorder: _fieldBorder.copyWith(
      borderSide: const BorderSide(color: AppColors.green, width: 1.5),
    ),
    errorBorder: _fieldBorder.copyWith(
      borderSide: const BorderSide(color: AppColors.coralText),
    ),
    focusedErrorBorder: _fieldBorder.copyWith(
      borderSide: const BorderSide(color: AppColors.coralText, width: 1.5),
    ),
  ),
  dividerTheme: const DividerThemeData(
    color: AppColors.divider,
    thickness: 1,
    space: 1,
  ),
  listTileTheme: const ListTileThemeData(minTileHeight: 60),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: AppColors.background,
    surfaceTintColor: Colors.transparent,
    constraints: BoxConstraints(maxWidth: 560),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
);
