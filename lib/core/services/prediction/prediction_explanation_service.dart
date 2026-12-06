import '../../../models/assessment_input.dart';
import '../../../models/feature_contribution.dart';
import '../../../models/prediction_explanation.dart';
import 'feature_engineering_service.dart';
import 'onnx_model_service.dart';

/// Runs sequential reference-value occlusion on the same initialized session.
class PredictionExplanationService {
  PredictionExplanationService({
    required this._modelService,
    this._featureEngineering = const FeatureEngineeringService(),
  });

  final OnnxModelService _modelService;
  final FeatureEngineeringService _featureEngineering;

  static const _features = <String, (String, String)>{
    'units_enrolled': ('Course units', ' units'),
    'current_gwa': ('Current GWA', ''),
    'sleep_hours': ('Sleep per night', ' hours'),
    'resting_heart_rate': ('Resting heart rate', ' bpm'),
    'daily_screen_time_hrs': ('Daily screen time', ' hours'),
    'weekly_exercise_min': ('Weekly exercise', ' minutes'),
    'deadlines_this_week': ('Deadlines this week', ''),
    'caffeine_cups_per_day': ('Caffeine per day', ' cups'),
    'social_support_1to5': ('Social support', ' / 5'),
    'financial_worry_1to5': ('Financial worry', ' / 5'),
  };

  Future<PredictionExplanation> explain({
    required AssessmentInput input,
    required String predictedClass,
    required double baselineProbability,
  }) async {
    final metadata = await _modelService.metadata;
    final references = metadata.referenceValues;
    final contributions = <FeatureContribution>[];
    final omitted = <String>[];
    final original = input.toRawFeatureMap();

    for (final entry in _features.entries) {
      final rawValue = original[entry.key];
      final reference = references[entry.key];
      if (rawValue == null) {
        omitted.add('${entry.value.$1}: no value was provided.');
        continue;
      }
      if (reference is! num || !reference.toDouble().isFinite) {
        omitted.add('${entry.value.$1}: no verified reference is available.');
        continue;
      }

      final changed = Map<String, Object?>.from(original)
        ..[entry.key] = reference;
      final alternative = AssessmentInput.fromRawFeatureMap(changed);
      final output = await _modelService.run(
        _featureEngineering.buildFeatures(alternative),
      );
      final classIndex = metadata.outputClassOrder.indexOf(predictedClass);
      final values = output.probabilities;
      if (classIndex < 0 ||
          !metadata.outputClassOrder.contains(output.label) ||
          values.length != metadata.outputClassOrder.length ||
          values.any((value) => !value.isFinite || value < 0 || value > 1) ||
          (values.fold<double>(0, (sum, value) => sum + value) - 1).abs() >
              .001) {
        throw const FormatException(
          'The model explanation output was invalid.',
        );
      }
      final difference = baselineProbability - values[classIndex];
      if (!difference.isFinite) {
        throw const FormatException('The model explanation was not finite.');
      }
      contributions.add(
        FeatureContribution(
          feature: entry.key,
          label: entry.value.$1,
          observedValue: _format(entry.key, rawValue, entry.value.$2),
          referenceValue: _format(entry.key, reference, entry.value.$2),
          probabilityDifference: difference,
          predictedClass: predictedClass,
        ),
      );
    }

    contributions.sort(
      (a, b) => b.probabilityDifference.abs().compareTo(
        a.probabilityDifference.abs(),
      ),
    );
    return PredictionExplanation(
      method: PredictionExplanation.methodName,
      baselineClass: predictedClass,
      baselineProbability: baselineProbability,
      contributions: List.unmodifiable(contributions),
      omittedFeatures: List.unmodifiable(omitted),
      unavailableReason: contributions.isEmpty
          ? 'No individual feature comparisons could be generated.'
          : null,
    );
  }

  String _format(String feature, Object value, String suffix) {
    if (value is num && value.toDouble() == value.toInt().toDouble()) {
      return '${value.toInt()}$suffix';
    }
    if (value is num) return '${value.toStringAsFixed(2)}$suffix';
    return value.toString();
  }
}
