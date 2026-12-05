abstract final class AssessmentConstants {
  static const steps = [
    'About you',
    'Academic life',
    'Daily habits',
    'Personal well-being',
    'Review',
  ];

  static const sexCategories = ['Male', 'Female'];

  /// Observed candidate ranges in S5_student_stress_level.csv. These are
  /// provisional model-coverage bounds, not medical or healthy-value ranges.
  static const observedRanges = <String, (double, double)>{
    'age': (17, 25),
    'units_enrolled': (15, 26),
    'current_gwa': (1, 3),
    'sleep_hours': (2.5, 10),
    'resting_heart_rate': (52, 113),
    'daily_screen_time_hrs': (.5, 18),
    'weekly_exercise_min': (0, 600),
    'deadlines_this_week': (0, 12),
    'caffeine_cups_per_day': (0, 7),
    'social_support_1to5': (1, 5),
    'financial_worry_1to5': (1, 5),
  };

  /// Broad plausibility bounds prevent impossible entries before applying the
  /// narrower, provisional observed-data coverage limits.
  static const plausibleRanges = <String, (double, double)>{
    'age': (1, 120),
    'units_enrolled': (0, 100),
    'current_gwa': (1, 5),
    'sleep_hours': (0, 24),
    'resting_heart_rate': (20, 250),
    'daily_screen_time_hrs': (0, 24),
    'weekly_exercise_min': (0, 10080),
    'deadlines_this_week': (0, 100),
    'caffeine_cups_per_day': (0, 100),
    'social_support_1to5': (1, 5),
    'financial_worry_1to5': (1, 5),
  };
}
