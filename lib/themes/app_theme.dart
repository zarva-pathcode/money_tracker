import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:money_tracker/themes/app_motion.dart';

/// Tema utama aplikasi Monera v2:
/// Sistem warna 60-30-10 (Ivory Fog · Deep Ink · Electric Cobalt)
/// dengan tipografi Plus Jakarta Sans dan tabular numerals untuk angka rupiah.
class AppTheme {
  // 60% Main (Ruang lega & kaca)
  static const Color white = Color(0xFFFFFFFF);
  static const Color scaffoldBg = Color(0xFFF6F7FA);
  static const Color glassSurface = Color(0xD9FFFFFF);
  static const Color glassBorder = Color(0xF0FFFFFF);
  static const Color sheetSurface = scaffoldBg;
  static const Color sheetBorder = Color(0xFFE2E8F0);
  static const Color sheetBarrier = Color(0x73141824);
  static const RoundedRectangleBorder sheetShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  );
  static const Color meshSky = Color(0xFFE1EAFF);
  static const Color meshLavender = Color(0xFFECEAF7);
  static const Color meshIce = Color(0xFFDCF0FF);

  // 30% Secondary (Struktur, teks & kartu gelap)
  static const Color deepInk = Color(0xFF141824);
  static const Color slateText = Color(0xFF586074);
  static const Color mutedText = Color(0xFF8B92A9);
  static const Color trackNeutral = Color(0xFFE0E4EE);

  // 10% Loud (Aksen fokus utama: Hero FAB, titik grafik, CTA)
  static const Color electricCobalt = Color(0xFF2563FF);
  static const Color cobaltTint = Color(0xFFE8F0FF);
  static const Color skyAccent = Color(0xFF38BDF8);

  // Semantik terkontrol
  static const Color emeraldPositive = Color(0xFF10B981);
  static const Color emeraldTint = Color(0xFFD1FAE5);
  static const Color amberWarning = Color(0xFFF59E0B);
  static const Color amberTint = Color(0xFFFEF3C7);
  static const Color redDanger = Color(0xFFEF4444);
  static const Color redTint = Color(0xFFFEE2E2);

  // Palet grafik harmonis 60-30-10
  static const List<Color> chartPalette = [
    electricCobalt,
    deepInk,
    Color(0xFF64748B),
    Color(0xFFCBD5E1),
    skyAccent,
  ];

  // Alias kompatibilitas kode lama
  static const Color primaryNavy = deepInk;
  static const Color accentOrange = electricCobalt;
  static const Color brightYellow = amberWarning;

  /// Fitur tabular-nums agar kolom nominal rupiah selalu sejajar presisi.
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: electricCobalt,
      primary: electricCobalt,
      secondary: deepInk,
      tertiary: skyAccent,
      surface: white,
      onPrimary: white,
      onSecondary: white,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: scaffoldBg,
    textTheme: GoogleFonts.plusJakartaSansTextTheme().copyWith(
      bodyLarge: GoogleFonts.plusJakartaSans(fontSize: 15, color: deepInk),
      bodyMedium: GoogleFonts.plusJakartaSans(fontSize: 14, color: deepInk),
      titleLarge: GoogleFonts.plusJakartaSans(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: deepInk,
      ),
      labelLarge: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: electricCobalt,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: GoogleFonts.plusJakartaSans(
        color: deepInk,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
      iconTheme: const IconThemeData(color: deepInk),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: electricCobalt,
      foregroundColor: white,
      elevation: 4,
      shape: CircleBorder(),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: electricCobalt,
        foregroundColor: white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        textStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: deepInk,
        side: const BorderSide(color: trackNeutral, width: 1.2),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        textStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: glassSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: glassBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: trackNeutral),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: electricCobalt, width: 1.5),
      ),
      labelStyle: GoogleFonts.plusJakartaSans(color: slateText),
      hintStyle: GoogleFonts.plusJakartaSans(color: mutedText),
    ),
    cardTheme: const CardThemeData(
      color: glassSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      margin: EdgeInsets.all(8),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: sheetSurface,
      modalBackgroundColor: sheetSurface,
      modalBarrierColor: sheetBarrier,
      surfaceTintColor: Colors.transparent,
      shape: sheetShape,
      clipBehavior: Clip.antiAlias,
    ),
    pageTransitionsTheme: AppMotion.pageTransitionsTheme,
  );
}
