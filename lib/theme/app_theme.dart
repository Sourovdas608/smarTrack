import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color brand = Color(0xFF0F766E);
  static const Color brandDark = Color(0xFF0B4F4A);
  static const Color brandBright = Color(0xFF2DD4BF);
  static const Color onPrimaryLight = Color(0xFFFFFFFF);
  static const Color onPrimaryDark = Color(0xFF062723);

  static const Color secondaryLight = Color(0xFF1E5F5A);
  static const Color secondaryDark = Color(0xFF5EEAD4);

  static const Color warning = Color(0xFFD97706);
  static const Color dangerLight = Color(0xFFDC2626);
  static const Color dangerDark = Color(0xFFF87171);

  static const Color scaffoldLight = Color(0xFFF4F6F5);
  static const Color scaffoldDark = Color(0xFF0C1211);

  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF141E1C);

  static const Color subtleLight = Color(0xFFEDF2F0);
  static const Color subtleDark = Color(0xFF1C2926);

  static const Color borderLight = Color(0xFFE0E7E4);
  static const Color borderDark = Color(0xFF243430);

  static const Color textPrimaryLight = Color(0xFF10201C);
  static const Color textPrimaryDark = Color(0xFFEBF2F0);

  static const Color textSecondaryLight = Color(0xFF566863);
  static const Color textSecondaryDark = Color(0xFF93A8A2);

  static const List<Color> heroGradientLight = [
    Color(0xFF0B4F4A),
    Color(0xFF0F766E),
    Color(0xFF14616C),
  ];

  static const List<Color> heroGradientDark = [
    Color(0xFF0F3B36),
    Color(0xFF0D554E),
    Color(0xFF0D3E47),
  ];

  static const Color barNormal = Color(0xFF5EEAD4);
  static const Color barWarning = Color(0xFFFCD34D);
  static const Color barDanger = Color(0xFFFCA5A5);

  static Color subtle(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? subtleDark
          : subtleLight;

  static Color border(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? borderDark
          : borderLight;

  static Color textSecondary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textSecondaryDark
          : textSecondaryLight;

  static Color card(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? cardDark : cardLight;

  static Color danger(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? dangerDark
          : dangerLight;
}

class AppBreakpoints {
  AppBreakpoints._();

  static const double tablet = 700.0;
  static const double wide = 820.0;
  static const double splitView = 900.0;
  static const double expanded = 1000.0;
  static const double insightsRow = 660.0;

  static bool isTablet(double width) => width >= tablet;
  static bool isWide(double width) => width >= wide;
  static bool isSplitView(double width) => width >= splitView;
  static bool isExpanded(double width) => width >= expanded;
  static bool isInsightsRow(double width) => width >= insightsRow;

  static double horizontalPadding(double width) {
    if (width >= expanded) return 28;
    if (width >= tablet) return 24;
    return 16;
  }
}

class AppTheme {
  AppTheme._();

  static TextStyle amountStyle({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: fontSize >= 28 ? -0.8 : -0.2,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark ? AppColors.brandBright : AppColors.brand;
    final onPrimary =
        isDark ? AppColors.onPrimaryDark : AppColors.onPrimaryLight;
    final secondary =
        isDark ? AppColors.secondaryDark : AppColors.secondaryLight;
    final error = isDark ? AppColors.dangerDark : AppColors.dangerLight;
    final scaffold =
        isDark ? AppColors.scaffoldDark : AppColors.scaffoldLight;
    final card = isDark ? AppColors.cardDark : AppColors.cardLight;
    final subtle = isDark ? AppColors.subtleDark : AppColors.subtleLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: primary.withValues(alpha: isDark ? 0.2 : 0.12),
      onPrimaryContainer: isDark ? AppColors.brandBright : AppColors.brandDark,
      secondary: secondary,
      onSecondary: onPrimary,
      secondaryContainer: subtle,
      onSecondaryContainer: textPrimary,
      error: error,
      onError: isDark ? const Color(0xFF2B0A0A) : Colors.white,
      surface: card,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      surfaceContainerHighest: subtle,
      outline: border,
      outlineVariant: border,
    );

    final baseText =
        (isDark ? Typography.material2021().white : Typography.material2021().black)
            .apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    final textTheme = baseText.copyWith(
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.7,
        color: textPrimary,
      ),
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: textPrimary,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: textPrimary,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: textPrimary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffold,
      textTheme: textTheme,
      dividerTheme: DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        elevation: 0,
        modalBackgroundColor: card,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: subtle,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: error, width: 1.5),
        ),
        hintStyle: TextStyle(color: textSecondary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: subtle,
        selectedColor: primary.withValues(alpha: isDark ? 0.24 : 0.14),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        labelStyle: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        secondaryLabelStyle: TextStyle(
          color: primary,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: BorderSide(color: border),
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        elevation: 0,
        indicatorColor: primary.withValues(alpha: isDark ? 0.24 : 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? primary : textSecondary,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: card,
        indicatorColor: primary.withValues(alpha: isDark ? 0.24 : 0.14),
        selectedIconTheme: IconThemeData(color: primary),
        unselectedIconTheme: IconThemeData(color: textSecondary),
        selectedLabelTextStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: primary,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: textSecondary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF1F302C) : const Color(0xFF10201C),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
