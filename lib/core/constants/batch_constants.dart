abstract final class BatchConstants {
  static const maxFileBytes = 2 * 1024 * 1024;
  static const maxDataRows = 500;
  static const previewRows = 6;

  static const idColumns = ['respondent_id', 'record_id'];
  static const optionalContextColumns = ['age', 'sex'];
  static const targetColumns = ['stress_level'];

  /// Ten selected original inference inputs, including the two nullable inputs.
  static const requiredColumns = <String>[
    'units_enrolled',
    'current_gwa',
    'sleep_hours',
    'resting_heart_rate',
    'daily_screen_time_hrs',
    'weekly_exercise_min',
    'deadlines_this_week',
    'caffeine_cups_per_day',
    'social_support_1to5',
    'financial_worry_1to5',
  ];

  static const templateColumns = <String>[
    'record_id',
    'age',
    'sex',
    ...requiredColumns,
  ];
}
