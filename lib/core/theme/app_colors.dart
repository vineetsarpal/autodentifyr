import 'package:flutter/material.dart';

/// The approved light palette.
abstract final class AppColors {
  static const surface = Color(0xFFFFFFFF);
  static const tint = Color(0xFFE9F1F4);
  static const ink = Color(0xFF0D263D);
  static const mutedInk = Color(0xFF50606E);
  static const action = Color(0xFF00607F);

  /// The logo's cyan. Too faint on white, so it is only a fill behind [ink].
  static const highlight = Color(0xFF25E4E5);
  static const damage = Color(0xFFC2301A);
  static const damageTint = Color(0xFFFBE9E5);
  static const divider = Color(0xFFD5DCE2);

  /// Behind white text and icons on a photo or the live camera. Dark enough
  /// to keep them readable over a white car in full sun.
  static const photoScrim = Color(0xB3000000);
  static const photoBackground = Color(0xFF000000);
}

/// Color roles that Material's [ColorScheme] does not name.
@immutable
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.damage,
    required this.onDamage,
    required this.tint,
    required this.mutedInk,
    required this.highlight,
    required this.onHighlight,
  });

  static const light = AppThemeColors(
    damage: AppColors.damage,
    onDamage: AppColors.surface,
    tint: AppColors.tint,
    mutedInk: AppColors.mutedInk,
    highlight: AppColors.highlight,
    onHighlight: AppColors.ink,
  );

  final Color damage;
  final Color onDamage;
  final Color tint;
  final Color mutedInk;
  final Color highlight;
  final Color onHighlight;

  static AppThemeColors of(BuildContext context) =>
      Theme.of(context).extension<AppThemeColors>() ?? light;

  @override
  AppThemeColors copyWith({
    Color? damage,
    Color? onDamage,
    Color? tint,
    Color? mutedInk,
    Color? highlight,
    Color? onHighlight,
  }) => AppThemeColors(
    damage: damage ?? this.damage,
    onDamage: onDamage ?? this.onDamage,
    tint: tint ?? this.tint,
    mutedInk: mutedInk ?? this.mutedInk,
    highlight: highlight ?? this.highlight,
    onHighlight: onHighlight ?? this.onHighlight,
  );

  @override
  AppThemeColors lerp(AppThemeColors? other, double t) => other == null
      ? this
      : AppThemeColors(
          damage: Color.lerp(damage, other.damage, t)!,
          onDamage: Color.lerp(onDamage, other.onDamage, t)!,
          tint: Color.lerp(tint, other.tint, t)!,
          mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
          highlight: Color.lerp(highlight, other.highlight, t)!,
          onHighlight: Color.lerp(onHighlight, other.onHighlight, t)!,
        );
}
