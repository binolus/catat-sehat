import 'package:material_ui/material_ui.dart';
import '../models/health_models.dart';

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

class AppSettingsController extends ChangeNotifier {
  static final AppSettingsController instance = AppSettingsController._();
  AppSettingsController._();

  AppThemeMode _themeMode = AppThemeMode.system;
  bool _largeTextEnabled = false;
  bool _highContrastEnabled = false;

  AppThemeMode get themeMode => _themeMode;
  bool get largeTextEnabled => _largeTextEnabled;
  bool get highContrastEnabled => _highContrastEnabled;

  ThemeMode get flutterThemeMode => switch (_themeMode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      };

  void applyProfile(UserProfile profile) {
    final changed = _themeMode != profile.themeMode ||
        _largeTextEnabled != profile.largeTextEnabled ||
        _highContrastEnabled != profile.highContrastEnabled;
    _themeMode = profile.themeMode;
    _largeTextEnabled = profile.largeTextEnabled;
    _highContrastEnabled = profile.highContrastEnabled;
    if (changed) notifyListeners();
  }
}

class AppPalette {
  final bool isDark;
  final bool isHighContrast;
  final Color primary;
  final Color bgTop;
  final Color bgBottom;
  final Color pageBg;
  final Color cardBg;
  final Color surfaceAlt;
  final Color sheetBg;
  final Color inputFill;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final double borderWidth;
  final Color infoBannerBg;
  final Color dragHandle;
  final Color segmentTrack;
  final List<BoxShadow> cardShadow;

  const AppPalette({
    required this.isDark,
    required this.isHighContrast,
    required this.primary,
    required this.bgTop,
    required this.bgBottom,
    required this.pageBg,
    required this.cardBg,
    required this.surfaceAlt,
    required this.sheetBg,
    required this.inputFill,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.borderWidth,
    required this.infoBannerBg,
    required this.dragHandle,
    required this.segmentTrack,
    required this.cardShadow,
  });

  static AppPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hc = AppSettingsController.instance.highContrastEnabled;

    if (isDark) {
      if (hc) {
        return const AppPalette(
          isDark: true,
          isHighContrast: true,
          primary: Color(0xFF7CC4FF),
          bgTop: Color(0xFF000000),
          bgBottom: Color(0xFF06090F),
          pageBg: Color(0xFF000000),
          cardBg: Color(0xFF10151F),
          surfaceAlt: Color(0xFF17202E),
          sheetBg: Color(0xFF0F141E),
          inputFill: Color(0xFF161E2B),
          textPrimary: Color(0xFFFFFFFF),
          textSecondary: Color(0xFFD8E3F0),
          textMuted: Color(0xFFB3C3D6),
          border: Color(0xFF607896),
          borderWidth: 1.5,
          infoBannerBg: Color(0xFF13263E),
          dragHandle: Color(0xFF6A7D96),
          segmentTrack: Color(0xFF182231),
          cardShadow: [],
        );
      }
      return const AppPalette(
        isDark: true,
        isHighContrast: false,
        primary: Color(0xFF5FA8F5),
        bgTop: Color(0xFF0E1726),
        bgBottom: Color(0xFF10151F),
        pageBg: Color(0xFF0F141D),
        cardBg: Color(0xFF171F2D),
        surfaceAlt: Color(0xFF1E2839),
        sheetBg: Color(0xFF171F2D),
        inputFill: Color(0xFF1E2838),
        textPrimary: Color(0xFFF1F5FA),
        textSecondary: Color(0xFFB2C0D2),
        textMuted: Color(0xFF8393AA),
        border: Color(0xFF2B384E),
        borderWidth: 1.0,
        infoBannerBg: Color(0xFF162840),
        dragHandle: Color(0xFF42526B),
        segmentTrack: Color(0xFF1E2839),
        cardShadow: [],
      );
    }

    if (hc) {
      return const AppPalette(
        isDark: false,
        isHighContrast: true,
        primary: Color(0xFF0B4F9C),
        bgTop: Color(0xFFE4EFFA),
        bgBottom: Color(0xFFF4F7FB),
        pageBg: Colors.white,
        cardBg: Colors.white,
        surfaceAlt: Color(0xFFEDF3FA),
        sheetBg: Colors.white,
        inputFill: Color(0xFFF3F7FC),
        textPrimary: Color(0xFF070C14),
        textSecondary: Color(0xFF283546),
        textMuted: Color(0xFF475569),
        border: Color(0xFF647892),
        borderWidth: 1.5,
        infoBannerBg: Color(0xFFDCEBFF),
        dragHandle: Color(0xFF8A99AE),
        segmentTrack: Color(0xFFE0E9F5),
        cardShadow: [],
      );
    }

    return AppPalette(
      isDark: false,
      isHighContrast: false,
      primary: AppColors.primary,
      bgTop: AppColors.bgTop,
      bgBottom: AppColors.bgBottom,
      pageBg: Colors.white,
      cardBg: AppColors.cardBg,
      surfaceAlt: const Color(0xFFF6F9FD),
      sheetBg: Colors.white,
      inputFill: const Color(0xFFF7FAFD),
      textPrimary: AppColors.textPrimary,
      textSecondary: AppColors.textSecondary,
      textMuted: AppColors.textMuted,
      border: AppColors.border,
      borderWidth: 1.0,
      infoBannerBg: const Color(0xFFEAF3FF),
      dragHandle: const Color(0xFFD6DEE8),
      segmentTrack: const Color(0xFFEEF3F9),
      cardShadow: AppTheme.cardShadow,
    );
  }

  Color statusBg(Color fg, Color lightBg) {
    if (isDark) {
      return fg.withValues(alpha: isHighContrast ? 0.24 : 0.16);
    }
    if (isHighContrast) {
      return fg.withValues(alpha: 0.14);
    }
    return lightBg;
  }

  Color statusFg(Color base) {
    if (isDark) {
      if (base == AppColors.lowYellow) return const Color(0xFFFFD54F);
      if (base == AppColors.normalGreen) return const Color(0xFF4ADE80);
      if (base == AppColors.riskOrange) return const Color(0xFFFFB04D);
      if (base == AppColors.highRed) return const Color(0xFFFF6B78);
      if (base == AppColors.heartRed) return const Color(0xFFFF6B8A);
    } else if (isHighContrast) {
      if (base == AppColors.lowYellow) return const Color(0xFF8A5D00);
      if (base == AppColors.normalGreen) return const Color(0xFF0E6E3B);
      if (base == AppColors.riskOrange) return const Color(0xFFA84D00);
      if (base == AppColors.highRed) return const Color(0xFFAC1624);
      if (base == AppColors.heartRed) return const Color(0xFFAD0F35);
    }
    return base;
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get cs => AppPalette.of(this);
}

class AppTheme {
  static ThemeData light({bool highContrast = false}) {
    final primary = highContrast ? const Color(0xFF0B4F9C) : AppColors.primary;
    final textPrimary =
        highContrast ? const Color(0xFF070C14) : AppColors.textPrimary;
    final textSecondary =
        highContrast ? const Color(0xFF283546) : AppColors.textSecondary;
    final textMuted =
        highContrast ? const Color(0xFF475569) : AppColors.textMuted;
    final border = highContrast ? const Color(0xFF647892) : AppColors.border;
    final bw = highContrast ? 1.5 : 1.0;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: AppColors.teal,
        surface: Colors.white,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: AppColors.bgBottom,
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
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
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: highContrast ? const Color(0xFFF3F7FC) : const Color(0xFFF7FAFD),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border, width: bw),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border, width: bw),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: highContrast ? 2.2 : 1.6),
        ),
        labelStyle: TextStyle(color: textSecondary, fontSize: 14),
        hintStyle: TextStyle(color: textMuted, fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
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

  static ThemeData dark({bool highContrast = false}) {
    final primary =
        highContrast ? const Color(0xFF7CC4FF) : const Color(0xFF5FA8F5);
    final scaffoldBg =
        highContrast ? const Color(0xFF000000) : const Color(0xFF0F141D);
    final surface =
        highContrast ? const Color(0xFF10151F) : const Color(0xFF171F2D);
    final inputFill =
        highContrast ? const Color(0xFF161E2B) : const Color(0xFF1E2838);
    final textPrimary =
        highContrast ? const Color(0xFFFFFFFF) : const Color(0xFFF1F5FA);
    final textSecondary =
        highContrast ? const Color(0xFFD8E3F0) : const Color(0xFFB2C0D2);
    final textMuted =
        highContrast ? const Color(0xFFB3C3D6) : const Color(0xFF8393AA);
    final border =
        highContrast ? const Color(0xFF607896) : const Color(0xFF2B384E);
    final bw = highContrast ? 1.5 : 1.0;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        onPrimary: const Color(0xFF061526),
        secondary: AppColors.teal,
        surface: surface,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: scaffoldBg,
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
      ),
      dividerColor: border,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border, width: bw),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border, width: bw),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: highContrast ? 2.2 : 1.6),
        ),
        labelStyle: TextStyle(color: textSecondary, fontSize: 14),
        hintStyle: TextStyle(color: textMuted, fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: const Color(0xFF061526),
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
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
