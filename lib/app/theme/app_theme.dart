import 'package:flutter/material.dart';

/// One selectable color. It works in light and in dark mode.
class ThemeOption {
  const ThemeOption({
    required this.id,
    required this.label,
    required this.seedColor,
  })  : headerLight = null,
        headerDark = null;

  /// One of the first four colors. They keep the softer look and the header
  /// they always had, so an update doesn't change anyone's app.
  const ThemeOption._original({
    required this.id,
    required this.label,
    required this.seedColor,
    required Color this.headerLight,
    required Color this.headerDark,
  });

  final String id;
  final String label;
  final Color seedColor;
  final Color? headerLight;
  final Color? headerDark;

  bool get _isOriginal => headerLight != null;
}

/// Where the gradient of the tabs' header starts; it ends in the primary
/// color.
class HeaderColor extends ThemeExtension<HeaderColor> {
  const HeaderColor(this.start);

  final Color start;

  @override
  HeaderColor copyWith({Color? start}) => HeaderColor(start ?? this.start);

  @override
  HeaderColor lerp(HeaderColor? other, double t) =>
      HeaderColor(Color.lerp(start, other?.start, t) ?? start);
}

class AppTheme {
  AppTheme._();

  /// The ids are stored on the phone and in backups, so they never change.
  static const List<ThemeOption> themes = [
    ThemeOption._original(
      id: 'ocean',
      label: 'Ocean',
      seedColor: Color(0xFF0077B6),
      headerLight: Color(0xFF0D47A1),
      headerDark: Color(0xFF162A45),
    ),
    ThemeOption._original(
      id: _midnight,
      label: 'Sky',
      seedColor: Color(0xFF2196F3),
      headerLight: Color(0xFF0D47A1),
      headerDark: Color(0xFF162A45),
    ),
    ThemeOption(id: 'royal', label: 'Royal', seedColor: Color(0xFF2F4FC4)),
    ThemeOption(id: 'aqua', label: 'Aqua', seedColor: Color(0xFF00ACC1)),
    ThemeOption(id: 'teal', label: 'Teal', seedColor: Color(0xFF00897B)),
    ThemeOption._original(
      id: 'forest',
      label: 'Forest',
      seedColor: Color(0xFF2E7D32),
      headerLight: Color(0xFF1B5E20),
      headerDark: Color(0xFF14331A),
    ),
    ThemeOption(id: 'lime', label: 'Lime', seedColor: Color(0xFF7CB342)),
    ThemeOption(id: 'olive', label: 'Olive', seedColor: Color(0xFF827717)),
    ThemeOption(id: 'amber', label: 'Amber', seedColor: Color(0xFFFFB300)),
    ThemeOption._original(
      id: 'sunset',
      label: 'Sunset',
      seedColor: Color(0xFFFF6B35),
      headerLight: Color(0xFFBF360C),
      headerDark: Color(0xFF5D1105),
    ),
    ThemeOption(id: 'crimson', label: 'Crimson', seedColor: Color(0xFFC62828)),
    ThemeOption(id: 'rose', label: 'Rose', seedColor: Color(0xFFD81B60)),
    ThemeOption(id: 'plum', label: 'Plum', seedColor: Color(0xFF8E24AA)),
    ThemeOption(id: 'violet', label: 'Violet', seedColor: Color(0xFF7B3FE4)),
    ThemeOption(id: 'coffee', label: 'Coffee', seedColor: Color(0xFF795548)),
    ThemeOption(id: 'slate', label: 'Slate', seedColor: Color(0xFF546E7A)),
  ];

  static const String defaultThemeId = 'ocean';

  /// Was the one dark theme before light/dark became a choice of its own.
  static const String _midnight = 'midnight';

  static ThemeOption optionFor(String id) {
    return themes.firstWhere((t) => t.id == id, orElse: () => themes.first);
  }

  /// The mode stored as [name]. Without one, as from an older version, the
  /// app looks as it did there: dark with Midnight, light with the others.
  static ThemeMode modeFor(String? name, String? themeId) {
    return ThemeMode.values.asNameMap()[name] ??
        (themeId == _midnight ? ThemeMode.dark : ThemeMode.light);
  }

  static ThemeData dataFor(String id, Brightness brightness) {
    final option = optionFor(id);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: option.seedColor,
      brightness: brightness,
      // Fidelity stays close to the color on the circle.
      dynamicSchemeVariant: option._isOriginal
          ? DynamicSchemeVariant.tonalSpot
          : DynamicSchemeVariant.fidelity,
    );
    final isDark = brightness == Brightness.dark;
    final primary = HSLColor.fromColor(colorScheme.primary);
    final header = (isDark ? option.headerDark : option.headerLight) ??
        primary
            .withLightness(isDark ? 0.18 : primary.lightness * 0.65)
            // Pale dark-mode colors would turn garish when made this dark.
            .withSaturation(isDark ? primary.saturation * 0.7 : primary.saturation)
            .toColor();
    return _build(colorScheme, HeaderColor(header));
  }

  static ThemeData _build(ColorScheme colorScheme, HeaderColor header) {
    final isDark = colorScheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: [header],
      scaffoldBackgroundColor: colorScheme.surface,
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          fontWeight: FontWeight.w800,
          color: isDark ? Colors.white : const Color(0xFF111827),
          letterSpacing: -0.5,
        ),
        headlineMedium: TextStyle(
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white : const Color(0xFF111827),
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(
          fontWeight: FontWeight.w700,
          color: isDark ? const Color(0xFFF3F4F6) : const Color(0xFF1F2937),
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          fontWeight: FontWeight.w600,
          color: isDark ? const Color(0xFFE5E7EB) : const Color(0xFF374151),
        ),
        bodyLarge: TextStyle(
          color: isDark ? const Color(0xFFD1D5DB) : const Color(0xFF4B5563),
        ),
        bodyMedium: TextStyle(
          color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
        ),
        labelLarge: TextStyle(
          fontWeight: FontWeight.w600,
          color: isDark ? const Color(0xFFF3F4F6) : const Color(0xFF374151),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: isDark ? 0 : 1,
        shadowColor: colorScheme.shadow.withValues(alpha: 0.15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: colorScheme.surfaceContainerHigh,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          padding: const EdgeInsets.symmetric(vertical: 14),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        indicatorColor: colorScheme.primaryContainer,
        elevation: 2,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.onSecondaryContainer
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide.none,
        backgroundColor: colorScheme.surfaceContainerHighest,
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: 0.5),
      ),
    );
  }
}
