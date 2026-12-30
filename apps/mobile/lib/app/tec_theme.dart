import 'package:flutter/material.dart';

/// The app's colour roles.
///
/// Every surface in the app is one of four neutral steps, and every accent has
/// one meaning. A colour that is not here needs a reason to exist: the map's own
/// palette (`RideMapPalette`, `RouteTrailStyle`) is the one deliberate exception,
/// because those values are measured against the basemap rather than chosen.
abstract final class TecColors {
  /// Behind everything.
  static const background = Color(0xFF0B0E12);

  /// Sheets, dialogs, the ride dock and the turn card.
  static const surface1 = Color(0xFF161B22);

  /// Cards and fields that sit on [surface1].
  static const surface2 = Color(0xFF1F262F);

  /// Selected things and secondary buttons.
  static const surface3 = Color(0xFF2B343F);

  static const hairline = Color(0xFF36414E);

  static const text = Color(0xFFF5F7FA);
  static const textMuted = Color(0xFFA7B1BE);

  /// The one primary action on a screen.
  static const brand = Color(0xFFFF7A1A);
  static const onBrand = Color(0xFF17110B);

  /// The manoeuvre glyph, and nothing else.
  static const navigation = Color(0xFF5AA9FF);

  /// Reporting a hazard, and warnings.
  static const caution = Color(0xFFFFC247);
  static const onCaution = Color(0xFF1A1200);

  /// SOS and ending a ride. A fill: use [dangerText] for words on a surface,
  /// where this red is too dark to read.
  static const danger = Color(0xFFD92D45);
  static const onDanger = Color(0xFFFFFFFF);
  static const dangerText = Color(0xFFFF8593);

  /// Live, sent, done.
  static const ok = Color(0xFF4CD08A);
}

/// Corner radii, smallest to largest.
///
/// A [control] sits [TecSize.gap] inside a [card], and the two radii differ by
/// exactly that, so the corners of a button run parallel to its panel's.
abstract final class TecRadius {
  static const chip = 8.0;
  static const control = 16.0;
  static const card = 24.0;
  static const sheet = 28.0;
}

/// The few sizes everything is built from.
abstract final class TecSize {
  /// Between any two things in a row or a column, and inside a panel's edge.
  static const gap = 8.0;

  /// Between a panel and the edge of the screen.
  static const margin = 12.0;

  /// Every button and row that is used at a standstill.
  static const control = 56.0;

  /// The buttons that are used at speed.
  static const riding = 72.0;
}

/// The one shadow that lifts a control off the map.
///
/// Controls over the map are opaque and carry this instead of an outline: an
/// outline drawn round every panel is what made the riding screen look busy.
const tecHudShadow = <BoxShadow>[
  BoxShadow(color: Color(0x59000000), blurRadius: 12, offset: Offset(0, 4)),
];

/// A panel standing on the map: the turn card, the speed tile, the dock.
const tecHudPanel = BoxDecoration(
  color: TecColors.surface1,
  borderRadius: BorderRadius.all(Radius.circular(TecRadius.card)),
  boxShadow: tecHudShadow,
);

/// The app's single theme.
///
/// `ColorScheme.fromSeed` derives every role that is not named, and Material
/// draws sheets, dialogs, menus and the navigation bar from
/// `surfaceContainer*` rather than from `surface`. Naming only `surface` left
/// those four tinted by the orange seed, which is why they came out brown. All
/// of the surface roles are named here so none of them can be.
ThemeData tecTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: TecColors.brand,
    brightness: Brightness.dark,
    primary: TecColors.brand,
    onPrimary: TecColors.onBrand,
    primaryContainer: TecColors.surface3,
    onPrimaryContainer: TecColors.text,
    secondary: TecColors.textMuted,
    onSecondary: TecColors.background,
    secondaryContainer: TecColors.surface3,
    onSecondaryContainer: TecColors.text,
    tertiary: TecColors.navigation,
    onTertiary: TecColors.background,
    tertiaryContainer: TecColors.surface3,
    onTertiaryContainer: TecColors.text,
    error: TecColors.dangerText,
    onError: TecColors.background,
    errorContainer: TecColors.danger,
    onErrorContainer: TecColors.onDanger,
    surface: TecColors.surface1,
    onSurface: TecColors.text,
    onSurfaceVariant: TecColors.textMuted,
    surfaceDim: TecColors.background,
    surfaceBright: TecColors.surface3,
    surfaceContainerLowest: TecColors.background,
    surfaceContainerLow: TecColors.surface1,
    surfaceContainer: TecColors.surface1,
    surfaceContainerHigh: TecColors.surface1,
    surfaceContainerHighest: TecColors.surface2,
    surfaceTint: Colors.transparent,
    outline: TecColors.textMuted,
    outlineVariant: TecColors.hairline,
    inverseSurface: TecColors.surface3,
    onInverseSurface: TecColors.text,
    inversePrimary: TecColors.brand,
  );

  final control = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(TecRadius.control),
  );
  // A field is a filled box like the buttons beside it, with its name inside.
  // Only one being typed in, or one that is wrong, gets a line.
  UnderlineInputBorder field([Color? color]) => UnderlineInputBorder(
    borderRadius: BorderRadius.circular(TecRadius.control),
    borderSide: color == null
        ? BorderSide.none
        : BorderSide(color: color, width: 2),
  );
  final chipText = TextStyle(
    color: WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? TecColors.background
          : states.contains(WidgetState.disabled)
          ? TecColors.textMuted
          : TecColors.text,
    ),
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );
  const buttonText = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: 18);

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: TecColors.background,
    colorScheme: scheme,
    dividerTheme: const DividerThemeData(
      color: TecColors.hairline,
      space: 1,
      thickness: 1,
    ),
    textTheme: const TextTheme(
      displaySmall: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -1.2),
      headlineMedium: TextStyle(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      // Sheet and section titles. Unstyled, this was the one heading in the app
      // set in regular weight, and it is the one sheets use.
      headlineSmall: TextStyle(
        fontSize: 22,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      titleLarge: TextStyle(fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0),
      titleSmall: TextStyle(letterSpacing: 0),
      bodyLarge: TextStyle(letterSpacing: 0),
      bodyMedium: TextStyle(letterSpacing: 0),
      bodySmall: TextStyle(letterSpacing: 0),
      labelLarge: TextStyle(letterSpacing: 0),
      labelMedium: TextStyle(letterSpacing: 0),
      labelSmall: TextStyle(letterSpacing: 0),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: TecColors.background,
      foregroundColor: TecColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: TecColors.surface1,
      modalBackgroundColor: TecColors.surface1,
      dragHandleColor: TecColors.hairline,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TecRadius.sheet),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: TecColors.surface1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TecRadius.sheet),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: TecColors.surface2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TecRadius.control),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: TecColors.surface1,
      indicatorColor: TecColors.surface3,
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: TecColors.surface1,
      indicatorColor: TecColors.surface3,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: TecColors.surface3,
      contentTextStyle: const TextStyle(color: TecColors.text, fontSize: 16),
      actionTextColor: TecColors.brand,
      shape: control,
      behavior: SnackBarBehavior.floating,
      insetPadding: const EdgeInsets.all(TecSize.margin),
    ),
    // A chip is a small button that stays down: neutral, and white when it is
    // on, like one half of a segmented button.
    chipTheme: ChipThemeData(
      color: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? TecColors.text
            : TecColors.surface3,
      ),
      labelStyle: chipText,
      secondaryLabelStyle: chipText,
      iconTheme: const IconThemeData(color: TecColors.text, size: 18),
      showCheckmark: false,
      padding: const EdgeInsets.all(8),
      side: BorderSide.none,
      shape: control,
    ),
    cardTheme: CardThemeData(
      color: TecColors.surface2,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TecRadius.card),
      ),
    ),
    // A switch that is on is brand; one that is off is a neutral outline. The
    // adaptive switches used the platform green on iOS, so the same setting was
    // two colours on two phones.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? TecColors.onBrand
            : TecColors.textMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? TecColors.brand
            : TecColors.surface3,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: TecColors.surface3,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      border: field(),
      enabledBorder: field(),
      disabledBorder: field(),
      focusedBorder: field(TecColors.brand),
      errorBorder: field(TecColors.dangerText),
      focusedErrorBorder: field(TecColors.dangerText),
    ),
    // One button, in two fills: brand for the one thing a screen is for, neutral
    // for everything else. An "outlined" button is the neutral one. Outlines,
    // orange words and grey boxes used to sit side by side meaning the same.
    // The chosen row is the brighter one, with its icon filled in. Orange is for
    // something to press.
    listTileTheme: const ListTileThemeData(
      selectedColor: TecColors.text,
      selectedTileColor: TecColors.surface2,
    ),
    // The same fills as a pair of buttons, sharing one box.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        side: const WidgetStatePropertyAll(BorderSide.none),
        shape: WidgetStatePropertyAll(control),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? TecColors.text
              : TecColors.surface3,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? TecColors.textMuted
              : states.contains(WidgetState.selected)
              ? TecColors.background
              : TecColors.text,
        ),
        iconColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? TecColors.background
              : TecColors.text,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, TecSize.control),
        padding: buttonPadding,
        shape: control,
        textStyle: buttonText,
        iconSize: 24,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, TecSize.control),
        padding: buttonPadding,
        foregroundColor: TecColors.text,
        backgroundColor: TecColors.surface3,
        shape: control,
        textStyle: buttonText,
        iconSize: 24,
      ).copyWith(side: const WidgetStatePropertyAll(BorderSide.none)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 48),
        foregroundColor: TecColors.text,
        shape: control,
        textStyle: buttonText,
        iconSize: 22,
      ),
    ),
    // Controls that stand on the map by themselves.
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: TecColors.surface1,
      foregroundColor: TecColors.text,
      elevation: 4,
      focusElevation: 4,
      hoverElevation: 4,
      highlightElevation: 4,
      shape: control,
      extendedSizeConstraints: const BoxConstraints.tightFor(
        height: TecSize.control,
      ),
      extendedPadding: buttonPadding,
      extendedIconLabelSpacing: 10,
      extendedTextStyle: buttonText,
    ),
  );
}
