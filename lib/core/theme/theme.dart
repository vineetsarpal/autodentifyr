import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  static const _textFont = 'Barlow';
  static const _headingFont = 'Barlow Semi Condensed';

  static final ThemeData light = _buildLight();

  static ThemeData _buildLight() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.action,
      onPrimary: AppColors.surface,
      primaryContainer: AppColors.tint,
      onPrimaryContainer: AppColors.ink,
      secondary: AppColors.ink,
      onSecondary: AppColors.surface,
      secondaryContainer: AppColors.tint,
      onSecondaryContainer: AppColors.ink,
      tertiary: AppColors.mutedInk,
      onTertiary: AppColors.surface,
      tertiaryContainer: AppColors.tint,
      onTertiaryContainer: AppColors.ink,
      error: AppColors.damage,
      onError: AppColors.surface,
      errorContainer: AppColors.damageTint,
      onErrorContainer: AppColors.ink,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.mutedInk,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.tint,
      surfaceContainerHigh: AppColors.tint,
      surfaceContainerHighest: AppColors.tint,
      outline: AppColors.mutedInk,
      outlineVariant: AppColors.divider,
      inverseSurface: AppColors.ink,
      onInverseSurface: AppColors.surface,
      surfaceTint: Colors.transparent,
    );
    final textTheme = _textTheme();
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    const buttonSize = Size(64, 48);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 18, vertical: 12);
    final buttonText = textTheme.labelLarge;

    return ThemeData(
      colorScheme: scheme,
      fontFamily: _textFont,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.surface,
      dividerColor: AppColors.divider,
      dividerTheme: const DividerThemeData(color: AppColors.divider),
      extensions: const [AppThemeColors.light],
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleMedium,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarBrightness: Brightness.light,
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        // No side margin, so cards line up with the text and buttons.
        margin: const EdgeInsets.symmetric(vertical: 4),
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.divider),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: shape,
          textStyle: buttonText,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: shape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: shape,
          textStyle: buttonText,
          side: const BorderSide(color: AppColors.mutedInk),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: buttonSize,
          shape: shape,
          textStyle: buttonText,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.action,
        foregroundColor: AppColors.surface,
        elevation: 2,
        shape: shape,
        extendedTextStyle: buttonText,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.tint,
        labelStyle: textTheme.bodyMedium,
        side: const BorderSide(color: AppColors.mutedInk),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.surface,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        enabledBorder: _inputBorder(AppColors.mutedInk),
        focusedBorder: _inputBorder(AppColors.action, width: 2),
        errorBorder: _inputBorder(AppColors.damage),
        focusedErrorBorder: _inputBorder(AppColors.damage, width: 2),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: width),
      );

  static TextTheme _textTheme() {
    TextStyle heading(double size) => TextStyle(
      fontFamily: _headingFont,
      fontSize: size,
      height: 1.1,
      letterSpacing: 0,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    );
    TextStyle text(
      double size, {
      FontWeight weight = FontWeight.w400,
      Color color = AppColors.ink,
    }) => TextStyle(
      fontFamily: _textFont,
      fontSize: size,
      height: 1.35,
      letterSpacing: 0,
      fontWeight: weight,
      color: color,
    );
    return TextTheme(
      displayLarge: heading(48),
      displayMedium: heading(44),
      displaySmall: heading(42),
      headlineLarge: heading(38),
      headlineMedium: heading(34),
      headlineSmall: heading(28),
      titleLarge: heading(23),
      titleMedium: text(18, weight: FontWeight.w600),
      titleSmall: text(16, weight: FontWeight.w600),
      bodyLarge: text(17),
      bodyMedium: text(16),
      bodySmall: text(14, color: AppColors.mutedInk),
      labelLarge: text(16, weight: FontWeight.w600),
      labelMedium: text(14, weight: FontWeight.w500),
      labelSmall: text(13, weight: FontWeight.w500),
    );
  }
}
