/// Raw assessment answers using Dart-friendly names and dataset-key serialization.
/// This model deliberately contains no prediction output or preprocessing.
class AssessmentInput {
  const AssessmentInput({
    required this.age,
    required this.sex,
    required this.unitsEnrolled,
    required this.currentGwa,
    required this.sleepHours,
    required this.restingHeartRate,
    required this.dailyScreenTimeHours,
    required this.weeklyExerciseMinutes,
    required this.deadlinesThisWeek,
    required this.caffeineCupsPerDay,
    required this.socialSupportRating,
    required this.financialWorryRating,
  });

  final int age;
  final String sex;
  final int unitsEnrolled;
  final double currentGwa;
  final double sleepHours;
  final int? restingHeartRate;
  final double dailyScreenTimeHours;
  final double? weeklyExerciseMinutes;
  final int deadlinesThisWeek;
  final int caffeineCupsPerDay;
  final int socialSupportRating;
  final int financialWorryRating;

  Map<String, Object?> toRawFeatureMap() => {
    'age': age,
    'sex': sex,
    'units_enrolled': unitsEnrolled,
    'current_gwa': currentGwa,
    'sleep_hours': sleepHours,
    'resting_heart_rate': restingHeartRate,
    'daily_screen_time_hrs': dailyScreenTimeHours,
    'weekly_exercise_min': weeklyExerciseMinutes,
    'deadlines_this_week': deadlinesThisWeek,
    'caffeine_cups_per_day': caffeineCupsPerDay,
    'social_support_1to5': socialSupportRating,
    'financial_worry_1to5': financialWorryRating,
  };
}
