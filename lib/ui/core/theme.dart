import 'package:flutter/cupertino.dart'
    show CupertinoTextThemeData, NoDefaultCupertinoThemeData;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// The app's colours, light or dark to match the device. Read them with
/// `context.colors`.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.card,
    required this.onFill,
    required this.green,
    required this.greenTint,
    required this.coral,
    required this.coralText,
    required this.coralTint,
    required this.text,
    required this.textSecondary,
    required this.border,
    required this.divider,
    required this.track,
    required this.thumb,
    required this.line,
    required this.pressed,
    required this.tints,
  });

  /// Court green on off-white.
  static const light = AppColors(
    background: Color(0xFFF2F3F0),
    card: Color(0xFFFFFFFF),
    onFill: Color(0xFFFFFFFF),
    green: Color(0xFF1F6F4A),
    greenTint: Color(0xFFDCEFE3),
    coral: Color(0xFFE5674B),
    coralText: Color(0xFFB23A21),
    coralTint: Color(0xFFFCE9E4),
    text: Color(0xFF1C1F1D),
    textSecondary: Color(0xFF5A605C),
    border: Color(0xFF858C86),
    divider: Color(0xFFE3E6E1),
    track: Color(0xFFE4E7E2),
    thumb: Color(0xFFFFFFFF),
    line: Color(0xFFC9CDC7),
    pressed: Color(0xFFE4E7E2),
    tints: [
      (background: Color(0xFFFBEFC8), foreground: Color(0xFF8A6200)),
      (background: Color(0xFFF9E1E3), foreground: Color(0xFFA3283A)),
      (background: Color(0xFFECE3F7), foreground: Color(0xFF6240A0)),
      (background: Color(0xFFDCEFE3), foreground: Color(0xFF1F6F4A)),
      (background: Color(0xFFE0EAF8), foreground: Color(0xFF2B5797)),
      (background: Color(0xFFDDF0EE), foreground: Color(0xFF1E6B66)),
      (background: Color(0xFFE8EAEC), foreground: Color(0xFF4A5560)),
      (background: Color(0xFFF1E4DA), foreground: Color(0xFF7A4A2E)),
    ],
  );

  /// Bright green on black.
  static const dark = AppColors(
    background: Color(0xFF000000),
    card: Color(0xFF1C1C1E),
    onFill: Color(0xFF07120C),
    green: Color(0xFF3DD68C),
    greenTint: Color(0xFF12372A),
    coral: Color(0xFFFF7A5F),
    coralText: Color(0xFFFF8A73),
    coralTint: Color(0xFF3D1D17),
    text: Color(0xFFF5F5F7),
    textSecondary: Color(0xFFA6A6AD),
    border: Color(0xFF7C7C84),
    divider: Color(0xFF303033),
    track: Color(0xFF2C2C2E),
    thumb: Color(0xFF636366),
    line: Color(0xFF38383A),
    pressed: Color(0xFF2C2C2E),
    tints: [
      (background: Color(0xFF3A2F0C), foreground: Color(0xFFF2CE66)),
      (background: Color(0xFF42191F), foreground: Color(0xFFFF9AA8)),
      (background: Color(0xFF2E2147), foreground: Color(0xFFC7AEFF)),
      (background: Color(0xFF12372A), foreground: Color(0xFF5FE0A2)),
      (background: Color(0xFF172C4A), foreground: Color(0xFF8FBCFF)),
      (background: Color(0xFF11352F), foreground: Color(0xFF6FDCD0)),
      (background: Color(0xFF303236), foreground: Color(0xFFC3CAD2)),
      (background: Color(0xFF3B281C), foreground: Color(0xFFE7B48E)),
    ],
  );

  final Color background;
  final Color card;

  /// Text and icons on a green, coral or [text] fill.
  final Color onFill;
  final Color green;
  final Color greenTint;
  final Color coral;
  final Color coralText;
  final Color coralTint;
  final Color text;
  final Color textSecondary;
  final Color border;
  final Color divider;
  final Color track;

  /// The sliding part of a switch between choices.
  final Color thumb;

  /// The thin line along a bar.
  final Color line;

  /// A row while it is pressed.
  final Color pressed;

  /// Background and text colour pairs, from gold to bronze. Rank badges use
  /// them in rank order and avatars pick one from the player's name.
  final List<({Color background, Color foreground})> tints;

  /// The same colours with another page and card behind them.
  @override
  AppColors copyWith({Color? background, Color? card}) => AppColors(
    background: background ?? this.background,
    card: card ?? this.card,
    onFill: onFill,
    green: green,
    greenTint: greenTint,
    coral: coral,
    coralText: coralText,
    coralTint: coralTint,
    text: text,
    textSecondary: textSecondary,
    border: border,
    divider: divider,
    track: track,
    thumb: thumb,
    line: line,
    pressed: pressed,
    tints: tints,
  );

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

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
ButtonStyle destructiveButton(BuildContext context) => OutlinedButton.styleFrom(
  foregroundColor: context.colors.coralText,
  backgroundColor: context.colors.coralTint,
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

final lightTheme = _theme(AppColors.light, Brightness.light);
final darkTheme = _theme(AppColors.dark, Brightness.dark);

/// In the dark, a sheet is a step lighter than the page it covers.
final darkSheetTheme = _theme(
  AppColors.dark.copyWith(
    background: const Color(0xFF1C1C1E),
    card: const Color(0xFF2C2C2E),
  ),
  Brightness.dark,
);

ThemeData _theme(AppColors colors, Brightness brightness) => ThemeData(
  brightness: brightness,
  extensions: [colors],
  useMaterial3: true,
  fontFamily: appFont,
  // Phones scroll and select text the iOS way, whatever they run.
  platform: defaultTargetPlatform == TargetPlatform.android
      ? TargetPlatform.iOS
      : null,
  visualDensity: VisualDensity.standard,
  splashFactory: NoSplash.splashFactory,
  splashColor: Colors.transparent,
  highlightColor: colors.pressed,
  hoverColor: colors.text.withValues(alpha: 0.03),
  scaffoldBackgroundColor: colors.background,
  cupertinoOverrideTheme: NoDefaultCupertinoThemeData(
    primaryColor: colors.green,
    textTheme: CupertinoTextThemeData(
      primaryColor: colors.green,
      tabLabelTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: colors.textSecondary,
      ),
    ),
  ),
  colorScheme: ColorScheme.fromSeed(
    seedColor: colors.green,
    brightness: brightness,
    primary: colors.green,
    onPrimary: colors.onFill,
    primaryContainer: colors.greenTint,
    onPrimaryContainer: colors.green,
    secondary: colors.green,
    error: colors.coralText,
    errorContainer: colors.coralTint,
    // Fields with an error use this while the mouse is over them.
    onErrorContainer: colors.coralText,
    surface: colors.card,
    onSurface: colors.text,
    onSurfaceVariant: colors.textSecondary,
    outline: colors.border,
    outlineVariant: colors.divider,
    surfaceContainerHighest: colors.track,
  ),
  // The iOS sizes: 11, 12, 13, 15, 17, 20, 28 and 34, and 40 for a profile's
  // rating.
  textTheme: TextTheme(
    headlineLarge: const TextStyle(
      fontSize: 34,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.8,
    ),
    headlineSmall: const TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
    ),
    titleLarge: const TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
    ),
    titleMedium: const TextStyle(
      fontSize: 17,
      height: 1.3,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
    ),
    bodyLarge: const TextStyle(fontSize: 17, height: 1.3, letterSpacing: -0.3),
    bodyMedium: const TextStyle(
      fontSize: 15,
      height: 1.33,
      letterSpacing: -0.15,
    ),
    bodySmall: TextStyle(
      fontSize: 15,
      height: 1.33,
      letterSpacing: -0.15,
      color: colors.textSecondary,
    ),
    labelLarge: const TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
    ),
    labelSmall: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: colors.textSecondary,
    ),
  ),
  cardTheme: CardThemeData(
    color: colors.card,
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
    ).copyWith(overlayColor: _dims(colors.background)),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(64, 50),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      foregroundColor: colors.green,
      backgroundColor: colors.greenTint,
      disabledBackgroundColor: colors.track,
      side: BorderSide.none,
      shape: _buttonShape,
      textStyle: const TextStyle(
        fontFamily: appFont,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
    ).copyWith(overlayColor: _dims(colors.background)),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: colors.green,
      textStyle: const TextStyle(
        fontFamily: appFont,
        fontSize: 17,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.3,
      ),
    ).copyWith(overlayColor: _dims(colors.background)),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      foregroundColor: colors.green,
      minimumSize: const Size(44, 44),
    ).copyWith(overlayColor: _dims(colors.background)),
  ),
  // Filled, with a placeholder instead of a label, like an iOS form.
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: colors.card,
    hintStyle: TextStyle(color: colors.textSecondary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    border: _fieldBorder,
    enabledBorder: _fieldBorder,
    focusedBorder: _fieldBorder.copyWith(
      borderSide: BorderSide(color: colors.green, width: 1.5),
    ),
    errorBorder: _fieldBorder.copyWith(
      borderSide: BorderSide(color: colors.coralText),
    ),
    focusedErrorBorder: _fieldBorder.copyWith(
      borderSide: BorderSide(color: colors.coralText, width: 1.5),
    ),
  ),
  dividerTheme: DividerThemeData(color: colors.divider, thickness: 1, space: 1),
  listTileTheme: const ListTileThemeData(minTileHeight: 60),
  bottomSheetTheme: BottomSheetThemeData(
    backgroundColor: colors.background,
    surfaceTintColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 560),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
);
