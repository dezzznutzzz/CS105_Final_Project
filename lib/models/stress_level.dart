import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/stresslens_theme_extension.dart';

enum StressLevel {
  low('Low', Icons.spa_outlined, AppColors.lowStress),
  moderate(
    'Moderate',
    Icons.self_improvement_outlined,
    AppColors.moderateStress,
  ),
  high('High', Icons.favorite_outline_rounded, AppColors.highStress);

  const StressLevel(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  Color colorFor(BuildContext context) {
    final semantic = Theme.of(context).extension<StressLensThemeExtension>();
    return switch (this) {
      StressLevel.low => semantic?.lowStress ?? color,
      StressLevel.moderate => semantic?.moderateStress ?? color,
      StressLevel.high => semantic?.highStress ?? color,
    };
  }

  String description({required bool simulated}) {
    final source = simulated ? 'The demonstration rules' : 'The model';
    return '$source placed these submitted answers in the $label category. This is not a health diagnosis.';
  }
}
