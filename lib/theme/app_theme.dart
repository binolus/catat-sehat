import 'package:material_ui/material_ui.dart';

class AppColors {
  static const Color primary = Color(0xFF1976D2);
  static const Color primaryDark = Color(0xFF1259A3);
  static const Color teal = Color(0xFF04B4AC);
  static const Color bgTop = Color(0xFFEAF3FC);
  static const Color bgBottom = Color(0xFFF6F9FC);
  static const Color cardBg = Colors.white;
  static const Color textPrimary = Color(0xFF1A2433);
  static const Color textSecondary = Color(0xFF5F6D7E);
  static const Color textMuted = Color(0xFF8C97A8);
  static const Color border = Color(0xFFE4ECF5);

  // Clinical status palette
  static const Color lowYellow = Color(0xFFF2B705);
  static const Color lowYellowBg = Color(0xFFFFF8E1);

  static const Color normalGreen = Color(0xFF1E9E5A);
  static const Color normalGreenBar = Color(0xFF52B755);
  static const Color normalGreenBg = Color(0xFFE6F7EE);
  static const Color normalZoneBand = Color(0xFFD9F3E7);

  static const Color riskOrange = Color(0xFFE87A14);
  static const Color riskOrangeBar = Color(0xFFF39C12);
  static const Color riskOrangeBg = Color(0xFFFFF3DF);

  static const Color highRed = Color(0xFFD9303E);
  static const Color highRedBar = Color(0xFFE53946);
  static const Color highRedBg = Color(0xFFFDE8EA);

  static const Color heartRed = Color(0xFFE11D48);
}

class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.teal,
        surface: Colors.white,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: AppColors.bgBottom,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF7FAFD),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF1A3B6B).withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];
}
