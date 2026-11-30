import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum UserRole {
  student,
  teacher,
  director;

  static UserRole fromString(String? role) {
    switch (role?.toLowerCase()) {
      case 'teacher':
      case 'enseignant':
        return UserRole.teacher;
      case 'director':
      case 'directeur':
        return UserRole.director;
      case 'student':
      case 'eleve':
      case 'élève':
      default:
        return UserRole.student;
    }
  }

  String get keyName => name;

  String get labelFr {
    switch (this) {
      case UserRole.student:
        return 'Élève';
      case UserRole.teacher:
        return 'Enseignant';
      case UserRole.director:
        return 'Directeur';
    }
  }
}

class AppTheme {
  // Pastel seeds
  static const Color seedDefault = Color(0xFFC9C6F2); // Lavender
  static const Color seedStudent = Color(0xFFA8DDD3); // Mint / Teal
  static const Color seedTeacher = Color(0xFFA9CBF0); // Sky blue
  static const Color seedDirector = Color(0xFFC7B3E8); // Soft purple

  // Base Neutrals
  static const Color background = Color(0xFFFAFAFC);
  static const Color textCharcoal = Color(0xFF2B2D36);
  static const Color textMuted = Color(0xFF5A5E6D);
  static const Color cardSurface = Colors.white;
  static const Color dividerColor = Color(0xFFECEEF2);

  // Status Colors (Fixed across all roles)
  static const Color statusPresentBg = Color(0xFFC8EBCB);
  static const Color statusPresentText = Color(0xFF2E6B3A);

  static const Color statusAbsentBg = Color(0xFFF6C9CC);
  static const Color statusAbsentText = Color(0xFF8F2D35);

  static const Color statusLateBg = Color(0xFFFBDDB7);
  static const Color statusLateText = Color(0xFF8A5200);

  static const Color statusPendingBg = Color(0xFFE3E5EA);
  static const Color statusPendingText = Color(0xFF4A4F5C);

  static const Color statusExcusedBg = Color(0xFFD2E3FC);
  static const Color statusExcusedText = Color(0xFF1A4B8C);

  static Color getSeedForRole(UserRole? role) {
    if (role == null) return seedDefault;
    switch (role) {
      case UserRole.student:
        return seedStudent;
      case UserRole.teacher:
        return seedTeacher;
      case UserRole.director:
        return seedDirector;
    }
  }

  static ThemeData buildTheme(UserRole? role) {
    final seedColor = getSeedForRole(role);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
      surface: cardSurface,
    ).copyWith(
      surface: background,
      onSurface: textCharcoal,
    );

    final textTheme = GoogleFonts.interTextTheme().copyWith(
      bodyLarge: GoogleFonts.inter(color: textCharcoal, fontSize: 16),
      bodyMedium: GoogleFonts.inter(color: textCharcoal, fontSize: 14),
      bodySmall: GoogleFonts.inter(color: textMuted, fontSize: 12),
      titleLarge: GoogleFonts.inter(color: textCharcoal, fontWeight: FontWeight.w600, fontSize: 20),
      titleMedium: GoogleFonts.inter(color: textCharcoal, fontWeight: FontWeight.w600, fontSize: 16),
      titleSmall: GoogleFonts.inter(color: textCharcoal, fontWeight: FontWeight.w600, fontSize: 14),
      headlineSmall: GoogleFonts.inter(color: textCharcoal, fontWeight: FontWeight.bold, fontSize: 24),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 0.5,
        shadowColor: Colors.black.withOpacity(0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFEEF0F4)),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          color: textCharcoal,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: const IconThemeData(color: textCharcoal),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCDFE6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDCDFE6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: statusAbsentText, width: 1.2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: seedColor,
          foregroundColor: textCharcoal,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: seedColor,
        foregroundColor: textCharcoal,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: seedColor.withOpacity(0.4),
        labelTextStyle: MaterialStateProperty.all(
          GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: textCharcoal),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.white,
        indicatorColor: seedColor.withOpacity(0.4),
        selectedIconTheme: const IconThemeData(color: textCharcoal),
        unselectedIconTheme: const IconThemeData(color: textMuted),
        selectedLabelTextStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: textCharcoal),
        unselectedLabelTextStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: textMuted),
      ),
    );
  }
}
