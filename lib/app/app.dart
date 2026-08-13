part of "../main.dart";

abstract final class AppColors {
  static const ink = Color(0xFF17201F);
  static const field = Color(0xFFE8ECE7);
  static const teal = Color(0xFF08766C);
  static const tealDark = Color(0xFF075B54);
  static const coral = Color(0xFFC94835);
  static const canvas = Color(0xFFF8F7F2);
  static const muted = Color(0xFF56625F);
  static const border = Color(0xFFD8DDD7);
  static const darkCanvas = Color(0xFF101615);
  static const darkSurface = Color(0xFF1A2321);
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GhslCollectorApp());
}

class GhslCollectorApp extends StatelessWidget {
  const GhslCollectorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'GhSL Collector',
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        // Pinned to light: a field data-collection tool should look the same
        // regardless of a device's system dark-mode schedule, so researchers
        // and participants always see the same, predictable interface.
        themeMode: ThemeMode.light,
        home: const LandingScreen(),
      ),
    );
  }

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      brightness: brightness,
      primary: dark ? const Color(0xFF71D6C9) : AppColors.teal,
      secondary: dark ? const Color(0xFFFF9B88) : AppColors.coral,
      surface: dark ? AppColors.darkSurface : Colors.white,
      error: dark ? const Color(0xFFFFB4A9) : AppColors.coral,
    );
    final textTheme = ThemeData(brightness: brightness).textTheme.apply(
      fontFamily: 'Outfit',
      bodyColor: dark ? const Color(0xFFE8EFEC) : AppColors.ink,
      displayColor: dark ? const Color(0xFFF3F7F5) : AppColors.ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? AppColors.darkCanvas : AppColors.canvas,
      fontFamily: 'Outfit',
      textTheme: textTheme.copyWith(
        displaySmall: textTheme.displaySmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
          height: 1.08,
        ),
        headlineMedium: textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
        titleMedium: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: textTheme.bodyLarge?.copyWith(height: 1.45),
        bodyMedium: textTheme.bodyMedium?.copyWith(height: 1.4),
        labelLarge: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 54),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 54),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? scheme.surfaceContainerHighest : Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    );
  }
}
