import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Quiet luxury champagne & velvet wine palette (matching reference)
  static const Color champagneCream = Color(0xFFF5EBE1); // Warm luxury champagne cream
  static const Color softChampagne = Color(0xFFEFE8E1);  // Soft champagne ivory
  static const Color palePine = Color(0xFFF7F1EB);       // Background champagne ivory
  static const Color deepBurgundy = Color(0xFF4A0A18);   // Velvet wine / maroon
  static const Color butterYellow = champagneCream;      // Replaced bright yellow with champagne cream

  static const Color ivoryBackground = palePine;
  static const Color surfaceWhite = champagneCream;
  static const Color crimsonMaroon = deepBurgundy;
  static const Color deepCrimson = deepBurgundy;
  static const Color royalGold = champagneCream;
  static const Color primaryGold = champagneCream;
  static const Color lightGold = champagneCream;
  static const Color deepGold = deepBurgundy;
  static const Color goldBorder = softChampagne;
  static const Color goldCardFill = champagneCream;
  static const Color marigoldOrange = softChampagne;
  static const Color marigoldYellow = champagneCream;
  static const Color textDark = deepBurgundy;
  static const Color textLight = champagneCream;
  static const Color textMuted = deepBurgundy;
  static const Color greenVerified = deepBurgundy;
  static const Color accentEmerald = softChampagne;
  static const Color accentRose = deepBurgundy;
  static const Color surfaceCard = champagneCream;
  static const Color surfaceCardElevated = champagneCream;
  static const Color darkSurface = deepBurgundy;
  static const Color darkBackground = deepBurgundy;

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFFFF9F2), Color(0xFFF5EBE1), Color(0xFFDFCDBD)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient maroonGradient = LinearGradient(
    colors: [
      Color(0xFF6B0E23),
      Color(0xFF420815),
      Color(0xFF26040C),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static ThemeData get festiveLightTheme {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: deepBurgundy,
      onPrimary: palePine,
      secondary: butterYellow,
      onSecondary: deepBurgundy,
      error: deepBurgundy,
      onError: palePine,
      surface: palePine,
      onSurface: deepBurgundy,
    );
    final text = GoogleFonts.outfit(color: deepBurgundy);
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: palePine,
      primaryColor: deepBurgundy,
      colorScheme: scheme,
      dividerColor: deepBurgundy,
      splashColor: butterYellow.withValues(alpha: 0.2),
      highlightColor: butterYellow.withValues(alpha: 0.15),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.cinzel(fontSize: 28, fontWeight: FontWeight.bold, color: deepBurgundy, letterSpacing: 1.0),
        displayMedium: GoogleFonts.playfairDisplay(fontSize: 24, fontWeight: FontWeight.w700, color: deepBurgundy),
        displaySmall: GoogleFonts.cinzel(fontSize: 20, fontWeight: FontWeight.w600, color: deepBurgundy),
        headlineMedium: text.copyWith(fontSize: 18, fontWeight: FontWeight.w600),
        titleLarge: text.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
        titleMedium: text.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
        bodyLarge: text.copyWith(fontSize: 15, height: 1.4),
        bodyMedium: text.copyWith(fontSize: 13, height: 1.4),
        bodySmall: text.copyWith(fontSize: 11),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: palePine,
        foregroundColor: deepBurgundy,
        surfaceTintColor: palePine,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: palePine,
        elevation: 0,
        shadowColor: deepBurgundy.withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: deepBurgundy),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: deepBurgundy.withValues(alpha: 0.22))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: deepBurgundy.withValues(alpha: 0.22))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: deepBurgundy, width: 1.5)),
        hintStyle: GoogleFonts.outfit(color: deepBurgundy.withValues(alpha: 0.50), fontSize: 13.5),
        labelStyle: GoogleFonts.outfit(color: deepBurgundy.withValues(alpha: 0.72), fontSize: 13.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(backgroundColor: deepBurgundy, foregroundColor: palePine),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: deepBurgundy)),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(foregroundColor: deepBurgundy, side: const BorderSide(color: deepBurgundy)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: deepBurgundy),
      dividerTheme: const DividerThemeData(color: deepBurgundy),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? palePine : deepBurgundy),
        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? deepBurgundy : champagneCream),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? deepBurgundy : palePine),
        checkColor: const WidgetStatePropertyAll(palePine),
        side: const BorderSide(color: deepBurgundy),
      ),
      radioTheme: RadioThemeData(fillColor: WidgetStateProperty.all(deepBurgundy)),
      chipTheme: ChipThemeData(
        backgroundColor: palePine,
        selectedColor: butterYellow,
        labelStyle: GoogleFonts.outfit(color: deepBurgundy),
        side: const BorderSide(color: deepBurgundy),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: palePine,
        selectedItemColor: deepBurgundy,
        unselectedItemColor: deepBurgundy,
      ),
    );
  }
}
