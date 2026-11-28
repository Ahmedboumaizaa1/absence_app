import 'package:flutter/material.dart';

const _seed = Color(0xFF5146D8);

ThemeData buildTheme() => _buildTheme(Brightness.light);

ThemeData buildDarkTheme() => _buildTheme(Brightness.dark);

ThemeData _buildTheme(Brightness brightness) {
  final base = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
  final isLight = brightness == Brightness.light;
  final scheme = base.copyWith(
    primary: isLight ? const Color(0xFF5146D8) : const Color(0xFFB8B1FF),
    onPrimary: isLight ? Colors.white : const Color(0xFF211A62),
    primaryContainer:
        isLight ? const Color(0xFFE6E3FF) : const Color(0xFF302B70),
    onPrimaryContainer:
        isLight ? const Color(0xFF211A62) : const Color(0xFFEAE7FF),
    secondary: isLight ? const Color(0xFFD95669) : const Color(0xFFFFA9B7),
    onSecondary: isLight ? Colors.white : const Color(0xFF561D2A),
    tertiary: isLight ? const Color(0xFF087F88) : const Color(0xFF70DDE3),
    surface: isLight ? const Color(0xFFFFFEFF) : const Color(0xFF17182B),
    surfaceContainerLowest: isLight ? Colors.white : const Color(0xFF121321),
    surfaceContainerLow:
        isLight ? const Color(0xFFF5F3FC) : const Color(0xFF1D1E34),
    surfaceContainer:
        isLight ? const Color(0xFFEBE9F8) : const Color(0xFF242640),
    surfaceContainerHighest:
        isLight ? const Color(0xFFE2DFF3) : const Color(0xFF30314C),
    outlineVariant: isLight ? const Color(0xFFD2CFE3) : const Color(0xFF494A66),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: isLight ? const Color(0xFFF5F4FB) : scheme.surface,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: isLight ? const Color(0xFFF5F4FB) : scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 76,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      shadowColor: const Color(0x141C174F),
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.65)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primaryContainer,
      elevation: 0,
      height: 74,
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontSize: 11,
            letterSpacing: 0.1,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w500,
          )),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.48),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: scheme.outlineVariant),
      labelStyle: TextStyle(
        color: scheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      selectedColor: scheme.primary,
      backgroundColor: scheme.surface,
      secondarySelectedColor: scheme.primaryContainer,
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: 0.65),
      space: 1,
    ),
    visualDensity: VisualDensity.standard,
  );
}
