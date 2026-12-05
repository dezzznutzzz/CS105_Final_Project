import '../../../models/assessment_input.dart';
import '../../../models/model_metadata.dart';

/// Mirrors `assets/models/ml_utils_final.py::add_features`.
///
/// Missing resting heart rate and exercise are passed as IEEE NaN. The ONNX
/// graph contains an embedded imputer and scaler, so this service does not
/// impute values or apply scaling itself.
class FeatureEngineeringService {
  const FeatureEngineeringService();

  Map<String, double> buildFeatures(AssessmentInput input) {
    final sleep = input.sleepHours;
    final deadlines = input.deadlinesThisWeek.toDouble();
    final units = input.unitsEnrolled.toDouble();
    final sleepDeficit = (7 - sleep).clamp(0.0, double.infinity).toDouble();
    final values = <String, double>{
      'units_enrolled': units,
      'current_gwa': input.currentGwa,
      'sleep_hours': sleep,
      'resting_heart_rate': input.restingHeartRate?.toDouble() ?? double.nan,
      'daily_screen_time_hrs': input.dailyScreenTimeHours,
      'weekly_exercise_min': input.weeklyExerciseMinutes ?? double.nan,
      'deadlines_this_week': deadlines,
      'caffeine_cups_per_day': input.caffeineCupsPerDay.toDouble(),
      'social_support_1to5': input.socialSupportRating.toDouble(),
      'financial_worry_1to5': input.financialWorryRating.toDouble(),
      'sleep_deficit': sleepDeficit,
      'deadlines_per_unit': units == 0 ? double.nan : deadlines / units,
      'worry_support_gap':
          (input.financialWorryRating - input.socialSupportRating).toDouble(),
      'deadline_sleep_pressure': deadlines * sleepDeficit,
    };

    if (values.keys.toSet().length != ModelMetadata.modelFeatureOrder.length ||
        ModelMetadata.modelFeatureOrder.any(
          (feature) => !values.containsKey(feature),
        )) {
      throw StateError('Engineered feature names do not match model metadata.');
    }
    for (final feature in ModelMetadata.modelFeatureOrder) {
      final value = values[feature]!;
      if (value.isInfinite) {
        throw ArgumentError.value(value, feature, 'Must be finite or NaN.');
      }
      if (value.isNaN &&
          feature != 'resting_heart_rate' &&
          feature != 'weekly_exercise_min' &&
          feature != 'deadlines_per_unit') {
        throw ArgumentError.value(value, feature, 'Unexpected missing value.');
      }
    }

    // Age and sex intentionally remain in the original AssessmentInput for
    // review/history, but are not part of the selected model feature set.
    return {
      for (final feature in ModelMetadata.modelFeatureOrder)
        feature: values[feature]!,
    };
  }
}
