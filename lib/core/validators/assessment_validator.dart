import '../constants/assessment_constants.dart';

/// Validation helpers for raw assessment answers.
abstract final class AssessmentValidator {
  static Map<String, String> validateStep({
    required int step,
    required Map<String, String> values,
    required String? sex,
    required bool heartRateUnknown,
    required bool exerciseUnknown,
  }) {
    final errors = <String, String>{};
    switch (step) {
      case 0:
        _integer(errors, values, 'age', 'Age');
        if (sex == null) {
          errors['sex'] = 'Choose a dataset category to continue.';
        } else if (!AssessmentConstants.sexCategories.contains(sex)) {
          errors['sex'] = 'Choose one of the available dataset categories.';
        }
      case 1:
        _integer(errors, values, 'units_enrolled', 'Units enrolled');
        _decimal(errors, values, 'current_gwa', 'Current GWA');
        _integer(errors, values, 'deadlines_this_week', 'Deadlines this week');
      case 2:
        _decimal(errors, values, 'sleep_hours', 'Average sleep');
        if (!heartRateUnknown) {
          _integer(errors, values, 'resting_heart_rate', 'Resting heart rate');
        }
        _decimal(errors, values, 'daily_screen_time_hrs', 'Daily screen time');
        if (!exerciseUnknown) {
          _decimal(errors, values, 'weekly_exercise_min', 'Weekly exercise');
        }
        _integer(errors, values, 'caffeine_cups_per_day', 'Caffeine');
      case 3:
        _integer(errors, values, 'social_support_1to5', 'Social support');
        _integer(errors, values, 'financial_worry_1to5', 'Financial worry');
    }
    return errors;
  }

  static Map<String, String> validateAll({
    required Map<String, String> values,
    required String? sex,
    required bool heartRateUnknown,
    required bool exerciseUnknown,
  }) {
    final errors = <String, String>{};
    for (var step = 0; step < 4; step++) {
      errors.addAll(
        validateStep(
          step: step,
          values: values,
          sex: sex,
          heartRateUnknown: heartRateUnknown,
          exerciseUnknown: exerciseUnknown,
        ),
      );
    }
    return errors;
  }

  static void _integer(
    Map<String, String> errors,
    Map<String, String> values,
    String key,
    String label,
  ) {
    final raw = values[key]?.trim() ?? '';
    if (raw.isEmpty) {
      errors[key] = '$label is required.';
      return;
    }
    final value = int.tryParse(raw);
    if (value == null) {
      errors[key] = 'Enter a whole number for $label.';
      return;
    }
    _range(errors, key, label, value.toDouble());
  }

  static void _decimal(
    Map<String, String> errors,
    Map<String, String> values,
    String key,
    String label,
  ) {
    final raw = values[key]?.trim() ?? '';
    if (raw.isEmpty) {
      errors[key] = '$label is required.';
      return;
    }
    final value = double.tryParse(raw);
    if (value == null || !value.isFinite) {
      errors[key] = 'Enter a valid number for $label.';
      return;
    }
    _range(errors, key, label, value);
  }

  static void _range(
    Map<String, String> errors,
    String key,
    String label,
    double value,
  ) {
    final plausible = AssessmentConstants.plausibleRanges[key]!;
    if (value < plausible.$1 || value > plausible.$2) {
      errors[key] =
          '$label must be between ${plausible.$1} and ${plausible.$2}.';
      return;
    }
    final observed = AssessmentConstants.observedRanges[key];
    if (observed != null && (value < observed.$1 || value > observed.$2)) {
      errors[key] =
          '$label is outside this dataset’s observed range (${observed.$1}–${observed.$2}). Model coverage is not established for this answer.';
    }
  }
}
