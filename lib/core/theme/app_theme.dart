import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'stresslens_theme_extension.dart';

abstract final class AppTheme {
  static const cardRadius = 24.0;
  static const fieldRadius = 18.0;
  static const buttonRadius = 18.0;
  static const pagePadding = 22.0;

  static ThemeData get light => _build(
    brightness: Brightness.light,
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    background: AppColors.background,
    surface: Colors.white,
    elevated: Colors.white,
    text: AppColors.primaryText,
    secondaryText: const Color(0xFF53696A),
    border: AppColors.mistBlue,
    field: AppColors.fieldBackground,
    indicator: AppColors.mistBlue,
    low: AppColors.lowStress,
    moderate: AppColors.moderateStress,
    high: AppColors.highStress,
  );

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    primary: AppColors.darkPrimary,
    secondary: AppColors.secondary,
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    elevated: AppColors.darkElevatedSurface,
    text: AppColors.darkText,
    secondaryText: AppColors.darkSecondaryText,
    border: AppColors.darkBorder,
    field: AppColors.darkElevatedSurface,
    indicator: const Color(0xFF34514F),
    low: AppColors.darkLowStress,
    moderate: AppColors.darkModerateStress,
    high: AppColors.darkHighStress,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color primary,
    required Color secondary,
    required Color background,
    required Color surface,
    required Color elevated,
    required Color text,
    required Color secondaryText,
    required Color border,
    required Color field,
    required Color indicator,
    required Color low,
    required Color moderate,
    required Color high,
  }) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      primary: primary,
      onPrimary: dark ? const Color(0xFF102321) : Colors.white,
      secondary: secondary,
      onSecondary: dark ? const Color(0xFF203D40) : AppColors.primaryText,
      surface: surface,
      onSurface: text,
      error: dark ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A),
      onError: dark ? const Color(0xFF690005) : Colors.white,
    );
    final extension = StressLensThemeExtension(
      elevatedSurface: elevated,
      mutedSurface: dark ? const Color(0xFF203235) : const Color(0xFFEAF2EF),
      border: border,
      secondaryText: secondaryText,
      success: dark ? const Color(0xFF91D9AE) : const Color(0xFF28754D),
      warning: dark ? const Color(0xFFF0C475) : const Color(0xFF825A12),
      lowStress: low,
      moderateStress: moderate,
      highStress: high,
      chartGrid: dark ? const Color(0xFF40585A) : const Color(0xFFD4E0DE),
      positiveContribution: dark
          ? const Color(0xFF81D6A5)
          : const Color(0xFF32865B),
      negativeContribution: dark
          ? const Color(0xFFF0C475)
          : const Color(0xFF9B6E27),
    );

    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(fieldRadius),
      borderSide: BorderSide(color: border),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [extension],
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: border,
      disabledColor: secondaryText.withValues(alpha: .55),
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: dark
            ? const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                systemNavigationBarColor: AppColors.darkBackground,
                systemNavigationBarIconBrightness: Brightness.light,
              )
            : const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.dark,
                systemNavigationBarColor: AppColors.background,
                systemNavigationBarIconBrightness: Brightness.dark,
              ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: indicator,
        elevation: 0,
        height: 70,
        indicatorShape: const StadiumBorder(),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : text,
          );
        }),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: text,
          fontWeight: FontWeight.w700,
          letterSpacing: -.5,
        ),
        titleMedium: TextStyle(color: text, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: text, height: 1.5),
        bodyMedium: TextStyle(color: text, height: 1.45),
        bodySmall: TextStyle(color: secondaryText, height: 1.4),
        labelMedium: TextStyle(color: secondaryText),
        headlineSmall: TextStyle(
          color: text,
          fontWeight: FontWeight.w700,
          letterSpacing: -.25,
        ),
        titleLarge: TextStyle(
          color: text,
          fontWeight: FontWeight.w700,
          letterSpacing: -.2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: field,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: outline,
        enabledBorder: outline,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(fieldRadius),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
        hintStyle: TextStyle(color: secondaryText),
        labelStyle: TextStyle(color: secondaryText),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: elevated,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: elevated,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: elevated,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: elevated,
        contentTextStyle: TextStyle(color: text),
        behavior: SnackBarBehavior.floating,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: elevated,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: TextStyle(color: text),
      ),
      popupMenuTheme: PopupMenuThemeData(color: elevated),
      listTileTheme: ListTileThemeData(iconColor: secondaryText),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
    );
  }
}
