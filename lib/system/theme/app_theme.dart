import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const primaryColor = Color(0xFF455A64); // Steel/Silver
  static const accentColor = Color(0xFF78909C); // Silver Gray
  static const backgroundColor = Color(0xFFF5F5F7);
  static const cardColor = Color(0xFFECEFF1); // Silver / Blue Grey 50
  static const textColor = Color(0xFF212121);
  static const greyColor = Color(0xFF757575);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        secondary: accentColor,
        surface: backgroundColor,
      ).copyWith(
        surfaceContainerHigh: const Color(0xFFECEFF1), // Silver / Blue Grey 50
      ),
      scaffoldBackgroundColor: backgroundColor,
      textTheme: GoogleFonts.outfitTextTheme().copyWith(
        displayLarge:
            GoogleFonts.outfit(fontWeight: FontWeight.bold, color: textColor),
        displayMedium:
            GoogleFonts.outfit(fontWeight: FontWeight.bold, color: textColor),
        bodyLarge: GoogleFonts.outfit(color: textColor),
        bodyMedium: GoogleFonts.outfit(color: textColor),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: primaryColor,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
            color: primaryColor, fontSize: 20, fontWeight: FontWeight.bold),
        iconTheme: IconThemeData(color: primaryColor),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0.5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 54),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
      ),
    );
  }

  // Wallet Style Theme (Vibrant, rounded, red/gradient vibes)
  static ThemeData get walletStyleTheme {
    const walletPrimary = Color(0xFF455A64);
    const walletAccent = Color(0xFF78909C);
    const walletBg = Color(0xFFF0F2F5);

    return ThemeData(
      useMaterial3: true,
      primaryColor: walletPrimary,
      colorScheme: ColorScheme.fromSeed(
        seedColor: walletPrimary,
        primary: walletPrimary,
        secondary: walletAccent,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: walletBg,
      textTheme: GoogleFonts.poppinsTextTheme(),
      appBarTheme: const AppBarTheme(
        backgroundColor: walletPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
            color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
      ),
      cardTheme: CardThemeData(
        elevation: 4,
        shadowColor: walletPrimary.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: walletPrimary,
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
