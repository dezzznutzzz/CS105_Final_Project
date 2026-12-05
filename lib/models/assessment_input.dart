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

  factory AssessmentInput.fromRawFeatureMap(Map<String, dynamic> map) =>
      AssessmentInput(
        age: (map['age'] as num).toInt(),
        sex: map['sex'] as String,
        unitsEnrolled: (map['units_enrolled'] as num).toInt(),
        currentGwa: (map['current_gwa'] as num).toDouble(),
        sleepHours: (map['sleep_hours'] as num).toDouble(),
        restingHeartRate: (map['resting_heart_rate'] as num?)?.toInt(),
        dailyScreenTimeHours: (map['daily_screen_time_hrs'] as num).toDouble(),
        weeklyExerciseMinutes: (map['weekly_exercise_min'] as num?)?.toDouble(),
        deadlinesThisWeek: (map['deadlines_this_week'] as num).toInt(),
        caffeineCupsPerDay: (map['caffeine_cups_per_day'] as num).toInt(),
        socialSupportRating: (map['social_support_1to5'] as num).toInt(),
        financialWorryRating: (map['financial_worry_1to5'] as num).toInt(),
      );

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
