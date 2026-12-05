import '../../../models/assessment_input.dart';
import '../../../models/prediction_factor.dart';
import '../../../models/prediction_result.dart';
import '../../../models/stress_level.dart';
import 'prediction_service.dart';

/// Deterministic, local demonstration rules. Not a trained model, calibrated
/// probability, diagnostic tool, or dataset-fitted algorithm.
class MockPredictionService implements PredictionService {
  const MockPredictionService();

  @override
  Future<PredictionResult> predict(AssessmentInput input) async {
    final level = _demonstrationLevel(input);
    return PredictionResult(
      stressLevel: level,
      simulatedClassDistribution: _distributionFor(level),
      explanations: _observations(input),
      input: input,
      completedAt: DateTime.now(),
      source: PredictionSource.mock,
      modelIdentifier: 'stresslens-demo-rules-v1',
      isSimulated: true,
    );
  }

  StressLevel _demonstrationLevel(AssessmentInput input) {
    var points = 0;
    if (input.sleepHours < 5) {
      points += 2;
    } else if (input.sleepHours < 6.5) {
      points++;
    }
    if (input.deadlinesThisWeek >= 8) {
      points += 2;
    } else if (input.deadlinesThisWeek >= 5) {
      points++;
    }
    if (input.dailyScreenTimeHours >= 10) points++;
    if (input.weeklyExerciseMinutes != null &&
        input.weeklyExerciseMinutes! < 90) {
      points++;
    }
    if (input.socialSupportRating <= 2) points++;
    if (input.financialWorryRating >= 4) points++;
    if (input.caffeineCupsPerDay >= 5) points++;
    if (input.unitsEnrolled >= 22) points++;

    if (points >= 7) return StressLevel.high;
    if (points >= 4) return StressLevel.moderate;
    return StressLevel.low;
  }

  Map<StressLevel, double> _distributionFor(StressLevel level) =>
      switch (level) {
        StressLevel.low => const {
          StressLevel.low: .72,
          StressLevel.moderate: .20,
          StressLevel.high: .08,
        },
        StressLevel.moderate => const {
          StressLevel.low: .18,
          StressLevel.moderate: .64,
          StressLevel.high: .18,
        },
        StressLevel.high => const {
          StressLevel.low: .08,
          StressLevel.moderate: .22,
          StressLevel.high: .70,
        },
      };

  List<PredictionFactor> _observations(AssessmentInput input) => [
    PredictionFactor(
      title: 'Sleep habits',
      observation: '${input.sleepHours} hours per night',
    ),
    PredictionFactor(
      title: 'Academic workload',
      observation:
          '${input.unitsEnrolled} units · ${input.deadlinesThisWeek} deadlines this week',
    ),
    PredictionFactor(
      title: 'Daily screen time',
      observation: '${input.dailyScreenTimeHours} hours per day',
    ),
    PredictionFactor(
      title: 'Weekly exercise',
      observation: input.weeklyExerciseMinutes == null
          ? 'Unknown'
          : '${input.weeklyExerciseMinutes} minutes per week',
    ),
    PredictionFactor(
      title: 'Social support',
      observation: '${input.socialSupportRating} out of 5',
    ),
    PredictionFactor(
      title: 'Financial worry',
      observation: '${input.financialWorryRating} out of 5',
    ),
  ];
}
