// Definisi palet warna, tipografi, helper prioritas, serta ThemeData terang dan gelap.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Pusat konfigurasi desain visual dan skema warna aplikasi Tuntasin.
class AppTheme {
  // Palet warna aksen utama Mint Sage dan warna indikator tingkat prioritas.
  static const Color mintSage = Color(0xFF4DADA0);
  static const Color mintSageLight = Color(0xFF7ECCC5);
  static const Color mintSageDark = Color(0xFF2E8278);
  static const Color mintSagePale = Color(0xFFD6F0ED);

  static const Color priorityGreen = Color(0xFF4CAF82);
  static const Color priorityYellow = Color(0xFFF0B429);
  static const Color priorityOrange = Color(0xFFE8813A);
  static const Color priorityRed = Color(0xFFE05252);

  // Konstanta warna permukaan, teks, dan border untuk mode terang dan mode gelap.
  static const Color _lightBg = Color(0xFFEDF7F6);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightSection = Color(0xFFDCF0ED);
  static const Color _lightInput = Color(0xFFF5FBFA);
  static const Color _lightText = Color(0xFF152E2B);
  static const Color _lightSubtext = Color(0xFF3F6A66); // 5.55:1 on bg, 6.06:1 on card
  static const Color _lightAccentText = Color(0xFF236B62); // 6.27:1 on white
  static const Color _lightBorder = Color(0xFFB0D5D1);

  static const Color _darkBg = Color(0xFF0D1C1B);
  static const Color _darkSurface = Color(0xFF132220);
  static const Color _darkSection = Color(0xFF192D2A);
  static const Color _darkInput = Color(0xFF1A2E2B);
  static const Color _darkText = Color(0xFFE2F4F2);
  static const Color _darkSubtext = Color(0xFF8BB8B4); // 7.53:1 on card, 8.02:1 on bg
  static const Color _darkAccentText = Color(0xFF6FD4C7); // 9.33:1 on card
  static const Color _darkBorder = Color(0xFF284642);

  // Helper penentu tema aktif dan pengambil warna adaptif sesuai brightness.
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bgColor(BuildContext context) =>
      isDark(context) ? _darkBg : _lightBg;

  static Color cardColor(BuildContext context) =>
      isDark(context) ? _darkSurface : _lightSurface;

  static Color sectionColor(BuildContext context) =>
      isDark(context) ? _darkSection : _lightSection;

  static Color inputColor(BuildContext context) =>
      isDark(context) ? _darkInput : _lightInput;

  static Color textColor(BuildContext context) =>
      isDark(context) ? _darkText : _lightText;

  static Color subtextColor(BuildContext context) =>
      isDark(context) ? _darkSubtext : _lightSubtext;

  static Color accentTextColor(BuildContext context) =>
      isDark(context) ? _darkAccentText : _lightAccentText;

  static Color borderColor(BuildContext context) =>
      isDark(context) ? _darkBorder : _lightBorder;

  /// Primary filled control background that meets >= 4.5:1 with white text.
  static Color primaryFillColor(BuildContext context) => mintSageDark;

  // Helper warna, latar kartu, teks, label, dan ikon berdasarkan tingkat prioritas tugas.
  static Color priorityColor(int priority) {
    switch (priority) {
      case 1:
        return priorityYellow;
      case 2:
        return priorityOrange;
      case 3:
        return priorityRed;
      default:
        return priorityGreen;
    }
  }

  static Color priorityCardBg(BuildContext context, int priority) {
    final dark = isDark(context);
    switch (priority) {
      case 1:
        return dark ? const Color(0xFF2E2510) : const Color(0xFFFEF7E4);
      case 2:
        return dark ? const Color(0xFF2E1D12) : const Color(0xFFFDF0E6);
      case 3:
        return dark ? const Color(0xFF2F1516) : const Color(0xFFFDEBEB);
      default:
        return dark ? const Color(0xFF132C22) : const Color(0xFFE7F7EF);
    }
  }

  /// Readable text/icon color for priority labels (>= 5.3:1 on card surfaces).
  static Color priorityTextColor(BuildContext context, int priority) {
    final dark = isDark(context);
    switch (priority) {
      case 1:
        return dark ? const Color(0xFFF5CA5C) : const Color(0xFF8A5A00);
      case 2:
        return dark ? const Color(0xFFF5A46C) : const Color(0xFFB34B0B);
      case 3:
        return dark ? const Color(0xFFF28482) : const Color(0xFFB82828);
      default:
        return dark ? const Color(0xFF74D6A8) : const Color(0xFF246B4C);
    }
  }

  static String priorityLabel(int priority) {
    switch (priority) {
      case 1:
        return 'Mendesak';
      case 2:
        return 'Penting';
      case 3:
        return 'Kritis';
      default:
        return 'Rendah';
    }
  }

  static IconData priorityIcon(int priority) {
    switch (priority) {
      case 1:
        return Icons.schedule_rounded;
      case 2:
        return Icons.priority_high_rounded;
      case 3:
        return Icons.local_fire_department_rounded;
      default:
        return Icons.low_priority_rounded;
    }
  }

  // Konstanta keluarga font tampilan judul dan gaya heading kustom.
  static const String displayFontFamily = 'FeatherBold';

  static TextStyle headingStyle(
    BuildContext context, {
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) =>
      TextStyle(
        fontFamily: displayFontFamily,
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? textColor(context),
      );

  // Membangun TextTheme kombinasi FeatherBold untuk judul dan Inter untuk isi teks.
  static TextTheme _buildTextTheme(Color text, Color subtext) {
    final base = GoogleFonts.interTextTheme();
    return base
        .copyWith(
          displayLarge: TextStyle(fontFamily: displayFontFamily, color: text, fontWeight: FontWeight.w700),
          displayMedium: TextStyle(fontFamily: displayFontFamily, color: text, fontWeight: FontWeight.w700),
          displaySmall: TextStyle(fontFamily: displayFontFamily, color: text, fontWeight: FontWeight.w700),
          headlineLarge: TextStyle(fontFamily: displayFontFamily, color: text, fontWeight: FontWeight.w700),
          headlineMedium: TextStyle(fontFamily: displayFontFamily, color: text, fontWeight: FontWeight.w700),
          headlineSmall: TextStyle(fontFamily: displayFontFamily, color: text, fontWeight: FontWeight.w600),
          titleLarge: TextStyle(fontFamily: displayFontFamily, color: text, fontWeight: FontWeight.w700),
          bodyLarge: GoogleFonts.inter(color: text),
          bodyMedium: GoogleFonts.inter(color: text),
          bodySmall: GoogleFonts.inter(color: subtext),
        )
        .apply(bodyColor: text, displayColor: text);
  }

  // Membangun gaya border dan warna kolom input standar aplikasi.
  static InputDecorationTheme _buildInputTheme({
    required Color fill,
    required Color border,
    required Color hint,
    required Color focus,
  }) {
    return InputDecorationTheme(
      filled: true,
      fillColor: fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: GoogleFonts.poppins(color: hint, fontSize: 14),
      labelStyle: GoogleFonts.poppins(color: hint, fontSize: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: focus, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: priorityRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: priorityRed, width: 1.8),
      ),
    );
  }

  // Membangun gaya default ElevatedButton dengan kontras dan ukuran aksesibel.
  static ElevatedButtonThemeData _buildElevatedButtonTheme() {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: mintSageDark, // 4.58:1 contrast with white text
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.poppins(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // Konfigurasi ThemeData lengkap untuk mode terang.
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: _lightBg,
    colorScheme: const ColorScheme.light(
      primary: mintSageDark,
      secondary: mintSage,
      surface: _lightSurface,
      onPrimary: Colors.white,
      onSurface: _lightText,
    ),
    fontFamily: GoogleFonts.poppins().fontFamily,
    textTheme: _buildTextTheme(_lightText, _lightSubtext),
    inputDecorationTheme: _buildInputTheme(
      fill: _lightInput,
      border: _lightBorder,
      hint: _lightSubtext,
      focus: mintSageDark,
    ),
    elevatedButtonTheme: _buildElevatedButtonTheme(),
  );

  // Konfigurasi ThemeData lengkap untuk mode gelap.
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: _darkBg,
    colorScheme: const ColorScheme.dark(
      primary: mintSage,
      secondary: mintSageDark,
      surface: _darkSurface,
      onPrimary: Colors.white,
      onSurface: _darkText,
    ),
    fontFamily: GoogleFonts.poppins().fontFamily,
    textTheme: _buildTextTheme(_darkText, _darkSubtext),
    inputDecorationTheme: _buildInputTheme(
      fill: _darkInput,
      border: _darkBorder,
      hint: _darkSubtext,
      focus: mintSage,
    ),
    elevatedButtonTheme: _buildElevatedButtonTheme(),
  );
}
