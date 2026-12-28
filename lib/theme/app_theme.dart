import 'package:material_ui/material_ui.dart';
import '../models/health_models.dart';

/// Oura-inspired warm-paper wellness palette for Catat Sehat.
/// Preserves all semantic constant names used across classifiers and widgets.
class AppColors {
  // Primary CTA (reserved for decisive actions only: 1 blue moment per screen)
  static const Color primary = Color(0xFF2A72DE);
  static const Color primaryDark = Color(0xFF1E57B0);

  // Earth-tone secondary / data-viz accents
  static const Color teal = Color(0xFF5C6F5D); // Olive accent
  static const Color stone = Color(0xFF4A4741); // Warm taupe-brown workhorse
  static const Color clay = Color(0xFF6B443D);
  static const Color forest = Color(0xFF224228);
  static const Color sage = Color(0xFF849671);
  static const Color ochre = Color(0xFFBC924C);

  // Warm paper surfaces
  static const Color bgTop = Color(0xFFF7F1E8);
  static const Color bgBottom = Color(0xFFF7F1E8);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1C1B1A);
  static const Color textSecondary = Color(0xFF4A4741);
  static const Color textMuted = Color(0xFF66625C);
  static const Color border = Color(0xFFE1DCD3);

  // Clinical status palette (earth-toned, WCAG AA verified)
  static const Color lowYellow = Color(0xFF946805);
  static const Color lowYellowBg = Color(0xFFFBF4DF);

  static const Color normalGreen = Color(0xFF1F6E43);
  static const Color normalGreenBar = Color(0xFF4E8D5E);
  static const Color normalGreenBg = Color(0xFFEBF5EE);
  static const Color normalZoneBand = Color(0xFFDCEBE0);

  static const Color riskOrange = Color(0xFFB3620C);
  static const Color riskOrangeBar = Color(0xFFD18A2A);
  static const Color riskOrangeBg = Color(0xFFFCEFE0);

  static const Color highRed = Color(0xFFC43429);
  static const Color highRedBar = Color(0xFFD95348);
  static const Color highRedBg = Color(0xFFFDECEB);

  static const Color heartRed = Color(0xFFB82E4A);
}

/// Centralized motion tokens that automatically respect reduced-motion preferences.
class AppMotion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration gentle = Duration(milliseconds: 320);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve spring = Curves.easeOutBack;

  static bool reduce(BuildContext context) {
    final mq = MediaQuery.maybeOf(context);
    return mq?.disableAnimations ?? false;
  }

  static Duration duration(BuildContext context, [Duration base = standard]) {
    return reduce(context) ? Duration.zero : base;
  }

  static Curve curve(BuildContext context, [Curve base = easeOut]) {
    return reduce(context) ? Curves.linear : base;
  }
}

/// Editorial typography helpers (offline zero-bloat: system serif + tabular sans).
class AppText {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle editorialTitle(
    AppPalette cs, {
    double size = 24,
    FontWeight weight = FontWeight.w500,
    double height = 1.18,
  }) {
    return TextStyle(
      fontFamily: 'serif',
      fontSize: size,
      fontWeight: weight,
      color: cs.textPrimary,
      height: height,
      letterSpacing: -0.3,
    );
  }

  static TextStyle eyebrow(AppPalette cs) {
    return TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.9,
      color: cs.textMuted,
    );
  }

  static TextStyle metricValue(
    Color color, {
    double size = 22,
    FontWeight weight = FontWeight.w700,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      fontFeatures: tabular,
      letterSpacing: -0.4,
    );
  }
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
  final Color stone;
  final Color onPrimary;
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
    required this.stone,
    required this.onPrimary,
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
          primary: Color(0xFF7CB2FF),
          stone: Color(0xFFE5DFD5),
          onPrimary: Color(0xFF0A0D12),
          bgTop: Color(0xFF000000),
          bgBottom: Color(0xFF000000),
          pageBg: Color(0xFF000000),
          cardBg: Color(0xFF121214),
          surfaceAlt: Color(0xFF1D1D21),
          sheetBg: Color(0xFF121214),
          inputFill: Color(0xFF1A1A1E),
          textPrimary: Color(0xFFFFFFFF),
          textSecondary: Color(0xFFE5DFD5),
          textMuted: Color(0xFFC4BDB2),
          border: Color(0xFF7A756D),
          borderWidth: 1.5,
          infoBannerBg: Color(0xFF172233),
          dragHandle: Color(0xFF7A756D),
          segmentTrack: Color(0xFF1C1C20),
          cardShadow: [],
        );
      }
      // Oura Ink World (Dark)
      return const AppPalette(
        isDark: true,
        isHighContrast: false,
        primary: Color(0xFF6AA3FF),
        stone: Color(0xFFC9C3B8),
        onPrimary: Color(0xFF0B1220),
        bgTop: Color(0xFF101012),
        bgBottom: Color(0xFF101012),
        pageBg: Color(0xFF101012),
        cardBg: Color(0xFF19191C),
        surfaceAlt: Color(0xFF232327),
        sheetBg: Color(0xFF19191C),
        inputFill: Color(0xFF222226),
        textPrimary: Color(0xFFF7F1E8),
        textSecondary: Color(0xFFC9C3B8),
        textMuted: Color(0xFF9A948A),
        border: Color(0xFF2E2D32),
        borderWidth: 1.0,
        infoBannerBg: Color(0xFF1A2230),
        dragHandle: Color(0xFF4A484F),
        segmentTrack: Color(0xFF232327),
        cardShadow: [],
      );
    }

    if (hc) {
      return const AppPalette(
        isDark: false,
        isHighContrast: true,
        primary: Color(0xFF164EA6),
        stone: Color(0xFF2B2925),
        onPrimary: Color(0xFFFFFFFF),
        bgTop: Color(0xFFFAF7F2),
        bgBottom: Color(0xFFFAF7F2),
        pageBg: Color(0xFFFAF7F2),
        cardBg: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFEAE2D4),
        sheetBg: Color(0xFFFFFFFF),
        inputFill: Color(0xFFFFFFFF),
        textPrimary: Color(0xFF0E0D0C),
        textSecondary: Color(0xFF2B2925),
        textMuted: Color(0xFF4E4B45),
        border: Color(0xFF5E5A53),
        borderWidth: 1.5,
        infoBannerBg: Color(0xFFE3ECFA),
        dragHandle: Color(0xFF6B665E),
        segmentTrack: Color(0xFFE4DDD0),
        cardShadow: [],
      );
    }

    // Oura Warm Paper World (Light)
    return AppPalette(
      isDark: false,
      isHighContrast: false,
      primary: AppColors.primary,
      stone: AppColors.stone,
      onPrimary: Colors.white,
      bgTop: AppColors.bgTop,
      bgBottom: AppColors.bgBottom,
      pageBg: AppColors.bgBottom,
      cardBg: AppColors.cardBg,
      surfaceAlt: const Color(0xFFEFE8DC),
      sheetBg: Colors.white,
      inputFill: Colors.white,
      textPrimary: AppColors.textPrimary,
      textSecondary: AppColors.textSecondary,
      textMuted: AppColors.textMuted,
      border: AppColors.border,
      borderWidth: 1.0,
      infoBannerBg: const Color(0xFFEBF2FC),
      dragHandle: const Color(0xFFCCC6BC),
      segmentTrack: const Color(0xFFEBE4D8),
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
      if (base == AppColors.lowYellow) return const Color(0xFFF0C44D);
      if (base == AppColors.normalGreen) return const Color(0xFF52C783);
      if (base == AppColors.riskOrange) return const Color(0xFFF0A24B);
      if (base == AppColors.highRed) return const Color(0xFFF26B63);
      if (base == AppColors.heartRed) return const Color(0xFFF4718B);
    } else if (isHighContrast) {
      if (base == AppColors.lowYellow) return const Color(0xFF7A5300);
      if (base == AppColors.normalGreen) return const Color(0xFF125430);
      if (base == AppColors.riskOrange) return const Color(0xFF914C00);
      if (base == AppColors.highRed) return const Color(0xFFA11E14);
      if (base == AppColors.heartRed) return const Color(0xFF961433);
    }
    return base;
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get cs => AppPalette.of(this);
}

class AppTheme {
  static ThemeData light({bool highContrast = false}) {
    final primary = highContrast ? const Color(0xFF164EA6) : AppColors.primary;
    final stone = highContrast ? const Color(0xFF2B2925) : AppColors.stone;
    final canvas = highContrast ? const Color(0xFFFAF7F2) : AppColors.bgBottom;
    final textPrimary =
        highContrast ? const Color(0xFF0E0D0C) : AppColors.textPrimary;
    final textSecondary =
        highContrast ? const Color(0xFF2B2925) : AppColors.textSecondary;
    final textMuted =
        highContrast ? const Color(0xFF4E4B45) : AppColors.textMuted;
    final border = highContrast ? const Color(0xFF5E5A53) : AppColors.border;
    final bw = highContrast ? 1.5 : 1.0;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        onPrimary: Colors.white,
        secondary: stone,
        onSecondary: Colors.white,
        surface: Colors.white,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: canvas,
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'serif',
          color: textPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border, width: bw),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Color(0x661C1B1A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dividerColor: border,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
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
          borderSide: BorderSide(color: stone, width: highContrast ? 2.2 : 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.highRed, width: bw),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.highRed, width: 1.8),
        ),
        labelStyle: TextStyle(color: textSecondary, fontSize: 14),
        hintStyle: TextStyle(color: textMuted, fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: stone,
          side: BorderSide(color: border, width: bw),
          minimumSize: const Size(48, 48),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: stone,
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: const TextStyle(
          color: Color(0xFFF7F1E8),
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  static ThemeData dark({bool highContrast = false}) {
    final primary =
        highContrast ? const Color(0xFF7CB2FF) : const Color(0xFF6AA3FF);
    final stone =
        highContrast ? const Color(0xFFE5DFD5) : const Color(0xFFC9C3B8);
    final scaffoldBg =
        highContrast ? const Color(0xFF000000) : const Color(0xFF101012);
    final surface =
        highContrast ? const Color(0xFF121214) : const Color(0xFF19191C);
    final inputFill =
        highContrast ? const Color(0xFF1A1A1E) : const Color(0xFF222226);
    final textPrimary =
        highContrast ? const Color(0xFFFFFFFF) : const Color(0xFFF7F1E8);
    final textSecondary =
        highContrast ? const Color(0xFFE5DFD5) : const Color(0xFFC9C3B8);
    final textMuted =
        highContrast ? const Color(0xFFC4BDB2) : const Color(0xFF9A948A);
    final border =
        highContrast ? const Color(0xFF7A756D) : const Color(0xFF2E2D32);
    final bw = highContrast ? 1.5 : 1.0;

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        onPrimary: const Color(0xFF0B1220),
        secondary: stone,
        onSecondary: const Color(0xFF101012),
        surface: surface,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: scaffoldBg,
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'serif',
          color: textPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border, width: bw),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: const Color(0x99000000),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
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
          borderSide: BorderSide(color: stone, width: highContrast ? 2.2 : 1.6),
        ),
        labelStyle: TextStyle(color: textSecondary, fontSize: 14),
        hintStyle: TextStyle(color: textMuted, fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: const Color(0xFF0B1220),
          minimumSize: const Size.fromHeight(50),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: stone,
          side: BorderSide(color: border, width: bw),
          minimumSize: const Size(48, 48),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: stone,
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF28282D),
        contentTextStyle: const TextStyle(
          color: Color(0xFFF7F1E8),
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  /// Subtle warm shadow: Oura relies mostly on surface shifts and hairlines.
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF1C1B1A).withValues(alpha: 0.035),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ];
}
