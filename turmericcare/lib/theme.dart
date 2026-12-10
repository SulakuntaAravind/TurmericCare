import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ---------------- Brand colours ----------------
const kForest = Color(0xFF0E3B2B); // deep green (splash, headers)
const kLeaf = Color(0xFF1B7F4B); // primary green
const kLeafLight = Color(0xFF3FAE6F);
const kTurmeric = Color(0xFFF0A30A); // turmeric gold (accent)
const kDanger = Color(0xFFD9443C);
const kWarn = Color(0xFFE8862A);
const kInfo = Color(0xFF3D6FA8);
const kBg = Color(0xFFF4F6F1); // app background
const kInk = Color(0xFF14231B); // main text
const kMuted = Color(0xFF6B7A70); // secondary text
const kLine = Color(0xFFE3E8E1); // borders

const kBrandGradient = LinearGradient(
  colors: [kForest, kLeaf],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);
const kGoldGradient = LinearGradient(
  colors: [Color(0xFFF7C04A), kTurmeric],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

List<BoxShadow> softShadow([Color c = Colors.black]) => [
      BoxShadow(color: c.withValues(alpha: 0.06), blurRadius: 18, offset: const Offset(0, 6)),
    ];

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kLeaf,
    primary: kLeaf,
    secondary: kTurmeric,
    surface: Colors.white,
    error: kDanger,
  );
  // Only the font family name is taken from google_fonts (its TextTheme type can differ from Flutter's own in new SDKs).
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: GoogleFonts.poppins().fontFamily);
  final text = base.textTheme.apply(bodyColor: kInk, displayColor: kInk);
  final shape14 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: kBg,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: kBg,
      foregroundColor: kInk,
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: kInk),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: kLine)),
      margin: const EdgeInsets.symmetric(vertical: 6),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: shape14,
        textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: shape14,
        side: const BorderSide(color: kLine, width: 1.4),
        textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: kLeaf)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kLine)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kLine)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kLeaf, width: 1.6)),
      prefixIconColor: kMuted,
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      side: const BorderSide(color: kLine),
      backgroundColor: Colors.white,
      selectedColor: kLeaf.withValues(alpha: 0.12),
      labelStyle: text.labelMedium,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: kInk,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: const DividerThemeData(color: kLine, thickness: 1),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}
