import 'package:flutter/material.dart';

/// Architectural Editorial Proptech color tokens for BH FINDER.
class AppColors {
  const AppColors._();

  static const Color primary = Color(0xFF0F3D3E);
  static const Color primaryDark = Color(0xFF092829);
  static const Color primaryLight = Color(0xFFE7F1F0);
  static const Color pineTint = Color(0xFF173839);

  static const Color secondary = Color(0xFFC4633E);
  static const Color secondaryDark = Color(0xFF9F4B2C);
  static const Color secondaryLight = Color(0xFFFBF0EB);

  static const Color success = Color(0xFF1B7A5A);
  static const Color successDark = Color(0xFF135D44);
  static const Color successLight = Color(0xFFE9F5F0);

  static const Color warning = Color(0xFFB87314);
  static const Color warningDark = Color(0xFF8F570B);
  static const Color warningLight = Color(0xFFFDF5E7);

  static const Color danger = Color(0xFFB83B3B);
  static const Color dangerDark = Color(0xFF922B2B);
  static const Color dangerLight = Color(0xFFFCEEEE);

  static const Color info = Color(0xFF2B5B84);
  static const Color infoDark = Color(0xFF1F4566);
  static const Color infoLight = Color(0xFFECF3F9);

  static const Color scaffoldBackground = Color(0xFFF6F4EF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFFCFBF8);
  static const Color surfaceMuted = Color(0xFFF0EDE6);

  static const Color textPrimary = Color(0xFF14191A);
  static const Color textSecondary = Color(0xFF475254);
  static const Color textMuted = Color(0xFF5D686A);
  static const Color textSubtle = Color(0xFF939D9E);

  static const Color border = Color(0xFFE5E0D6);
  static const Color borderStrong = Color(0xFFCFC8BC);
  static const Color divider = Color(0xFFEAE5DC);

  static const Color darkSurface = Color(0xFF0E2526);
  static const Color darkSurfaceDeep = Color(0xFF091819);
  static const Color darkTextMuted = Color(0xFF9FB4B5);
  static const Color darkSectionLabel = Color(0xFF839FA1);
  static const Color darkAccentWarm = Color(0xFFE39476);

  static const Color warmShadow = Color(0xFF14191A);
}

/// Editorial typography helpers pairing bundled Fraunces, Plus Jakarta Sans,
/// and JetBrains Mono (with tabular numerals for prices, KPIs, and telemetry).
class AppTypography {
  const AppTypography._();

  static const String displayFamily = 'Fraunces';
  static const String bodyFamily = 'Plus Jakarta Sans';
  static const String monoFamily = 'JetBrains Mono';

  static TextStyle display(
    double size, {
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.textPrimary,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: displayFamily,
      fontFamilyFallback: const <String>[bodyFamily],
      fontSize: size,
      fontWeight: fontWeight,
      color: color,
      height: height ?? 1.16,
      letterSpacing: letterSpacing ?? (size >= 30 ? -0.6 : -0.3),
    );
  }

  static TextStyle mono(
    double size, {
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.textPrimary,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: monoFamily,
      fontFamilyFallback: const <String>[bodyFamily],
      fontSize: size,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing ?? -0.2,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }

  static TextStyle eyebrow({
    Color color = AppColors.secondaryDark,
    double size = 11.5,
  }) {
    return TextStyle(
      fontFamily: bodyFamily,
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: color,
      letterSpacing: 1.4,
      height: 1.2,
    );
  }
}

/// Subtle, realistic warm-ink shadows for borders-first architectural depth.
class AppShadows {
  const AppShadows._();

  static const List<BoxShadow> card = <BoxShadow>[
    BoxShadow(
      color: Color(0x0A14191A),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> cardHover = <BoxShadow>[
    BoxShadow(
      color: Color(0x1414191A),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
    BoxShadow(
      color: Color(0x0814191A),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> elevated = <BoxShadow>[
    BoxShadow(
      color: Color(0x1714191A),
      blurRadius: 28,
      offset: Offset(0, 12),
    ),
    BoxShadow(
      color: Color(0x0A14191A),
      blurRadius: 8,
      offset: Offset(0, 3),
    ),
  ];

  static const List<BoxShadow> floating = <BoxShadow>[
    BoxShadow(
      color: Color(0x2414191A),
      blurRadius: 34,
      offset: Offset(0, 14),
    ),
    BoxShadow(
      color: Color(0x0D14191A),
      blurRadius: 8,
      offset: Offset(0, 3),
    ),
  ];
}

/// Reusable refined gradients across architectural pine CTAs, emerald badges,
/// terracotta focal accents, auth split panels, and dark footers.
class AppGradients {
  const AppGradients._();

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF144C4E), AppColors.primary, AppColors.primaryDark],
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[AppColors.success, AppColors.successDark],
  );

  static const LinearGradient authBackdropGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      AppColors.darkSurfaceDeep,
      AppColors.darkSurface,
      Color(0xFF133A3B),
    ],
  );

  static const LinearGradient amberGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[AppColors.secondary, AppColors.secondaryDark],
  );

  static const LinearGradient darkFooterGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[AppColors.darkSurface, AppColors.darkSurfaceDeep],
  );
}

/// Responsive layout breakpoints for Web (mobile, tablet, desktop).
class AppBreakpoints {
  const AppBreakpoints._();

  static const double mobileMax = 767.0;
  static const double tabletMax = 1099.0;
  static const double maxContentWidth = 1280.0;
}

bool isMobileWidth(double width) => width <= AppBreakpoints.mobileMax;

bool isTabletWidth(double width) =>
    width > AppBreakpoints.mobileMax && width <= AppBreakpoints.tabletMax;

bool isDesktopWidth(double width) => width > AppBreakpoints.tabletMax;

bool isMobile(BuildContext context) =>
    isMobileWidth(MediaQuery.sizeOf(context).width);

bool isTablet(BuildContext context) =>
    isTabletWidth(MediaQuery.sizeOf(context).width);

bool isDesktop(BuildContext context) =>
    isDesktopWidth(MediaQuery.sizeOf(context).width);

/// Material 3 Light Theme configured for BH FINDER Web.
class AppTheme {
  const AppTheme._();

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.secondary,
      onSecondary: Colors.white,
      error: AppColors.danger,
      onError: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      outline: AppColors.border,
      outlineVariant: AppColors.divider,
    );

    final baseTextTheme = Typography.material2021().black.apply(
      fontFamily: AppTypography.bodyFamily,
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    final textTheme = baseTextTheme.copyWith(
      displayLarge: baseTextTheme.displayLarge?.copyWith(
        fontFamily: AppTypography.displayFamily,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.9,
        height: 1.12,
        color: AppColors.textPrimary,
      ),
      displayMedium: baseTextTheme.displayMedium?.copyWith(
        fontFamily: AppTypography.displayFamily,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.65,
        height: 1.15,
        color: AppColors.textPrimary,
      ),
      headlineLarge: baseTextTheme.headlineLarge?.copyWith(
        fontFamily: AppTypography.displayFamily,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.45,
        height: 1.18,
        color: AppColors.textPrimary,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        fontFamily: AppTypography.bodyFamily,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.35,
        color: AppColors.textPrimary,
      ),
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontFamily: AppTypography.bodyFamily,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: AppColors.textPrimary,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontFamily: AppTypography.bodyFamily,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: AppColors.textPrimary,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontFamily: AppTypography.bodyFamily,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontFamily: AppTypography.bodyFamily,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        fontFamily: AppTypography.bodyFamily,
        color: AppColors.textPrimary,
        height: 1.55,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontFamily: AppTypography.bodyFamily,
        color: AppColors.textSecondary,
        height: 1.5,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        fontFamily: AppTypography.bodyFamily,
        color: AppColors.textMuted,
        height: 1.4,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontFamily: AppTypography.bodyFamily,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        fontFamily: AppTypography.bodyFamily,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        fontFamily: AppTypography.bodyFamily,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.bodyFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.scaffoldBackground,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surfaceElevated,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          color: AppColors.textMuted,
          fontSize: 14,
        ),
        labelStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          color: AppColors.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.bodyFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.bodyFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.bodyFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.bodyFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceMuted,
        selectedColor: AppColors.primaryLight,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        labelStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: AppColors.border,
        thumbColor: AppColors.primary,
        overlayColor: AppColors.primary.withValues(alpha: 0.14),
        trackHeight: 4,
        valueIndicatorColor: AppColors.darkSurface,
        valueIndicatorTextStyle: AppTypography.mono(
          12,
          fontWeight: FontWeight.w600,
          color: AppColors.scaffoldBackground,
        ),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: const WidgetStatePropertyAll<Color>(
          AppColors.surfaceMuted,
        ),
        dataRowColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return AppColors.surfaceElevated;
          }
          return AppColors.surface;
        }),
        headingTextStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: AppColors.textSecondary,
        ),
        dataTextStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
        dividerThickness: 1,
        horizontalMargin: 20,
        columnSpacing: 24,
        headingRowHeight: 46,
        dataRowMinHeight: 54,
        dataRowMaxHeight: 68,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.darkSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
        textStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          color: AppColors.scaffoldBackground,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.dragged)) {
            return AppColors.textMuted.withValues(alpha: 0.65);
          }
          return AppColors.borderStrong.withValues(alpha: 0.85);
        }),
        radius: const Radius.circular(999),
        thickness: const WidgetStatePropertyAll<double>(6),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.darkSurface,
        contentTextStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          color: AppColors.scaffoldBackground,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: const BorderSide(color: AppColors.borderStrong, width: 1.4),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return Colors.transparent;
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return AppColors.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return AppColors.border;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primary;
          }
          return AppColors.borderStrong;
        }),
      ),
    );
  }
}
