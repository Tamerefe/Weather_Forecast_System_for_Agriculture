import 'package:material_ui/material_ui.dart';

/// Brand colours from the app logo; the same in both themes.
abstract final class FarmColors {
  static const forest = Color(0xFF1D4F3D);
  static const forestLight = Color(0xFF2F7A55);
  static const sun = Color(0xFFF2B53A);
}

/// Colours that change with the theme: white-green (light) or brown (dark).
class FarmPalette extends ThemeExtension<FarmPalette> {
  const FarmPalette({
    required this.leaf,
    required this.background,
    required this.surface,
    required this.field,
    required this.line,
    required this.accent,
    required this.soft,
    required this.ink,
    required this.muted,
    required this.good,
    required this.caution,
    required this.bad,
    required this.water,
    required this.button,
    required this.onButton,
  });

  static const light = FarmPalette(
    leaf: Color(0xFF6FA83A),
    background: Color(0xFFF3F6F1),
    surface: Colors.white,
    field: Color(0xFFEAF0E7),
    line: Color(0xFFE1E8DE),
    accent: FarmColors.forest,
    soft: Color(0xFFDCEBCF),
    ink: Color(0xFF1B2A22),
    muted: Color(0xFF66766C),
    good: Color(0xFF3E9B4F),
    caution: Color(0xFFE09A00),
    bad: Color(0xFFD64545),
    water: Color(0xFF3B82C4),
    button: FarmColors.forest,
    onButton: Colors.white,
  );

  static const dark = FarmPalette(
    leaf: Color(0xFF8DC153),
    background: Color(0xFF2A1D16),
    surface: Color(0xFF3A2A20),
    field: Color(0xFF4A3628),
    line: Color(0xFF55402F),
    accent: Color(0xFFA9D47A),
    soft: Color(0xFF4B5A2E),
    ink: Color(0xFFF6ECDF),
    muted: Color(0xFFC7B29E),
    good: Color(0xFF7CC36B),
    caution: Color(0xFFF2B53A),
    bad: Color(0xFFF07167),
    water: Color(0xFF6CB4EE),
    button: Color(0xFF8DC153),
    onButton: Color(0xFF2A1D16),
  );

  /// Leaf green of the logo.
  final Color leaf;

  /// Page, cards, inputs/chips and borders.
  final Color background, surface, field, line;

  /// Text and icons in the brand colour.
  final Color accent;

  /// Tint for selected chips, tonal buttons and the nav indicator.
  final Color soft;

  /// Main and secondary text.
  final Color ink, muted;

  /// Advice levels and water/frost icons.
  final Color good, caution, bad, water;

  /// Filled buttons and selected days.
  final Color button, onButton;

  @override
  FarmPalette copyWith() => this;

  @override
  FarmPalette lerp(FarmPalette? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

extension FarmPaletteOf on BuildContext {
  FarmPalette get farm =>
      Theme.of(this).extension<FarmPalette>() ?? FarmPalette.light;
}

ThemeData farmTheme(Brightness brightness) {
  final p = brightness == Brightness.dark
      ? FarmPalette.dark
      : FarmPalette.light;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: FarmColors.forest,
        brightness: brightness,
      ).copyWith(
        primary: p.button,
        onPrimary: p.onButton,
        secondary: p.leaf,
        tertiary: FarmColors.sun,
        surface: p.surface,
        onSurface: p.ink,
        onSurfaceVariant: p.muted,
        secondaryContainer: p.soft,
        onSecondaryContainer: p.accent,
      );
  final base = ThemeData(colorScheme: scheme, extensions: [p]);
  final rounded = BorderRadius.circular(20);
  return base.copyWith(
    scaffoldBackgroundColor: p.background,
    textTheme: base.textTheme
        .apply(bodyColor: p.ink, displayColor: p.ink)
        .copyWith(
          titleLarge: base.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 19,
            color: p.ink,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: p.ink,
          ),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.symmetric(vertical: 6),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: rounded,
        side: BorderSide(color: p.line),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: p.soft,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? p.accent : p.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? p.accent : p.muted,
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: p.button,
        foregroundColor: p.onButton,
        elevation: 0,
        shape: StadiumBorder(),
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: base.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.accent,
        textStyle: base.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: StadiumBorder(),
      side: BorderSide(color: p.line),
      backgroundColor: p.surface,
      selectedColor: p.soft,
      labelStyle: base.textTheme.labelLarge?.copyWith(
        color: p.ink,
        fontWeight: FontWeight.w500,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.field,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.leaf, width: 1.5),
      ),
    ),
    listTileTheme: ListTileThemeData(iconColor: p.accent),
    expansionTileTheme: ExpansionTileThemeData(
      shape: Border(),
      collapsedShape: Border(),
      iconColor: p.accent,
      collapsedIconColor: p.muted,
    ),
    dividerTheme: DividerThemeData(color: p.line, space: 1),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? p.leaf : p.field,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? Colors.white : p.muted,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: FarmColors.forest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.leaf,
      linearTrackColor: p.field,
    ),
  );
}

/// Small heading above a group of cards.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        letterSpacing: 0.3,
        fontWeight: FontWeight.w700,
        color: context.farm.muted,
      ),
    ),
  );
}

/// Rounded square icon badge used in lists.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color});
  final IconData icon;

  /// Defaults to the theme's accent colour.
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.farm.accent;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}
