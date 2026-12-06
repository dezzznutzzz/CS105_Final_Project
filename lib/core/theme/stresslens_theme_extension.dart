import 'package:flutter/material.dart';

@immutable
class StressLensThemeExtension
    extends ThemeExtension<StressLensThemeExtension> {
  const StressLensThemeExtension({
    required this.elevatedSurface,
    required this.mutedSurface,
    required this.border,
    required this.secondaryText,
    required this.success,
    required this.warning,
    required this.lowStress,
    required this.moderateStress,
    required this.highStress,
    required this.chartGrid,
    required this.positiveContribution,
    required this.negativeContribution,
  });

  final Color elevatedSurface;
  final Color mutedSurface;
  final Color border;
  final Color secondaryText;
  final Color success;
  final Color warning;
  final Color lowStress;
  final Color moderateStress;
  final Color highStress;
  final Color chartGrid;
  final Color positiveContribution;
  final Color negativeContribution;

  @override
  StressLensThemeExtension copyWith({
    Color? elevatedSurface,
    Color? mutedSurface,
    Color? border,
    Color? secondaryText,
    Color? success,
    Color? warning,
    Color? lowStress,
    Color? moderateStress,
    Color? highStress,
    Color? chartGrid,
    Color? positiveContribution,
    Color? negativeContribution,
  }) => StressLensThemeExtension(
    elevatedSurface: elevatedSurface ?? this.elevatedSurface,
    mutedSurface: mutedSurface ?? this.mutedSurface,
    border: border ?? this.border,
    secondaryText: secondaryText ?? this.secondaryText,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    lowStress: lowStress ?? this.lowStress,
    moderateStress: moderateStress ?? this.moderateStress,
    highStress: highStress ?? this.highStress,
    chartGrid: chartGrid ?? this.chartGrid,
    positiveContribution: positiveContribution ?? this.positiveContribution,
    negativeContribution: negativeContribution ?? this.negativeContribution,
  );

  @override
  StressLensThemeExtension lerp(
    covariant StressLensThemeExtension? other,
    double t,
  ) {
    if (other == null) return this;
    return StressLensThemeExtension(
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      mutedSurface: Color.lerp(mutedSurface, other.mutedSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      lowStress: Color.lerp(lowStress, other.lowStress, t)!,
      moderateStress: Color.lerp(moderateStress, other.moderateStress, t)!,
      highStress: Color.lerp(highStress, other.highStress, t)!,
      chartGrid: Color.lerp(chartGrid, other.chartGrid, t)!,
      positiveContribution: Color.lerp(
        positiveContribution,
        other.positiveContribution,
        t,
      )!,
      negativeContribution: Color.lerp(
        negativeContribution,
        other.negativeContribution,
        t,
      )!,
    );
  }
}
