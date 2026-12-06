import 'dart:convert';

import 'assessment_input.dart';
import 'prediction_factor.dart';
import 'prediction_explanation.dart';
import 'stress_level.dart';

enum PredictionSource { mock, onnx }

/// A prediction record suitable for future persistence, with demonstration
/// distributions kept separate from real model probability distributions.
class PredictionResult {
  PredictionResult({
    required this.stressLevel,
    required this.input,
    required this.completedAt,
    required this.source,
    required this.modelIdentifier,
    required this.isSimulated,
    this.probabilityDistribution,
    this.simulatedClassDistribution,
    this.confidence,
    this.explanations = const [],
    this.modelExplanation,
  }) {
    if (isSimulated != (source == PredictionSource.mock)) {
      throw ArgumentError('Prediction source and simulation flag must agree.');
    }
    if (isSimulated && probabilityDistribution != null) {
      throw ArgumentError(
        'Simulated results cannot contain real probabilities.',
      );
    }
    if (isSimulated && confidence != null) {
      throw ArgumentError('Simulated results cannot contain model confidence.');
    }
    if (!isSimulated && simulatedClassDistribution != null) {
      throw ArgumentError(
        'Real results cannot contain simulated distributions.',
      );
    }
    if (confidence != null &&
        (!confidence!.isFinite || confidence! < 0 || confidence! > 1)) {
      throw ArgumentError.value(confidence, 'confidence');
    }
    if (probabilityDistribution != null &&
        !_isValidDistribution(probabilityDistribution!, stressLevel)) {
      throw ArgumentError('Probability distribution is invalid.');
    }
    if (simulatedClassDistribution != null &&
        !_isValidDistribution(simulatedClassDistribution!, stressLevel)) {
      throw ArgumentError('Simulated class distribution is invalid.');
    }
  }

  final StressLevel stressLevel;
  final Map<StressLevel, double>? probabilityDistribution;
  final Map<StressLevel, double>? simulatedClassDistribution;
  final double? confidence;
  final List<PredictionFactor> explanations;
  final PredictionExplanation? modelExplanation;
  final AssessmentInput input;
  final DateTime completedAt;
  final PredictionSource source;
  final String modelIdentifier;
  final bool isSimulated;

  PredictionResult copyWith({PredictionExplanation? modelExplanation}) =>
      PredictionResult(
        stressLevel: stressLevel,
        probabilityDistribution: probabilityDistribution,
        simulatedClassDistribution: simulatedClassDistribution,
        confidence: confidence,
        explanations: explanations,
        modelExplanation: modelExplanation ?? this.modelExplanation,
        input: input,
        completedAt: completedAt,
        source: source,
        modelIdentifier: modelIdentifier,
        isSimulated: isSimulated,
      );

  factory PredictionResult.fromRecordMap(Map<String, dynamic> map) {
    final inputMap = Map<String, dynamic>.from(map['input'] as Map);
    final factors = (map['explanations'] as List<dynamic>? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .map(
          (item) => PredictionFactor(
            title: item['title'] as String,
            observation: item['observation'] as String,
            explanation: item['explanation'] as String?,
          ),
        )
        .toList(growable: false);
    return PredictionResult(
      stressLevel: StressLevel.values.byName(map['stress_level'] as String),
      input: AssessmentInput.fromRawFeatureMap(inputMap),
      completedAt: DateTime.parse(map['completed_at'] as String).toUtc(),
      source: PredictionSource.values.byName(map['source'] as String),
      modelIdentifier: map['model_identifier'] as String,
      isSimulated: map['is_simulated'] as bool,
      probabilityDistribution: _parseDistribution(
        map['probability_distribution'],
      ),
      simulatedClassDistribution: _parseDistribution(
        map['simulated_class_distribution'],
      ),
      confidence: (map['confidence'] as num?)?.toDouble(),
      explanations: factors,
      modelExplanation: map['model_explanation'] == null
          ? null
          : PredictionExplanation.fromMap(
              Map<String, dynamic>.from(map['model_explanation'] as Map),
            ),
    );
  }

  Map<StressLevel, double>? get displayDistribution =>
      isSimulated ? simulatedClassDistribution : probabilityDistribution;

  /// Storage-neutral serialization shared by the local history store and
  /// Firestore repository for both mock and actual model results.
  Map<String, Object?> toRecordMap() => {
    'stress_level': stressLevel.name,
    'input': input.toRawFeatureMap(),
    'completed_at': completedAt.toUtc().toIso8601String(),
    'source': source.name,
    'model_identifier': modelIdentifier,
    'is_simulated': isSimulated,
    'probability_distribution': _serializeDistribution(probabilityDistribution),
    'simulated_class_distribution': _serializeDistribution(
      simulatedClassDistribution,
    ),
    'confidence': confidence,
    'explanations': [
      for (final factor in explanations)
        {
          'title': factor.title,
          'observation': factor.observation,
          'explanation': factor.explanation,
        },
    ],
    'model_explanation': modelExplanation?.toMap(),
  };

  bool hasSamePredictionExceptExplanation(PredictionResult other) {
    final left = toRecordMap()..['model_explanation'] = null;
    final right = other.toRecordMap()..['model_explanation'] = null;
    return jsonEncode(left) == jsonEncode(right);
  }

  Map<String, double>? _serializeDistribution(
    Map<StressLevel, double>? distribution,
  ) => distribution == null
      ? null
      : {for (final entry in distribution.entries) entry.key.name: entry.value};

  static Map<StressLevel, double>? _parseDistribution(Object? value) {
    if (value == null) return null;
    final map = Map<String, dynamic>.from(value as Map);
    return {
      for (final entry in map.entries)
        StressLevel.values.byName(entry.key): (entry.value as num).toDouble(),
    };
  }

  static bool _isValidDistribution(
    Map<StressLevel, double> distribution,
    StressLevel predicted,
  ) {
    if (StressLevel.values.any((level) => !distribution.containsKey(level))) {
      return false;
    }
    if (distribution.values.any((value) => !value.isFinite || value < 0)) {
      return false;
    }
    final total = distribution.values.fold<double>(
      0,
      (sum, value) => sum + value,
    );
    if ((total - 1).abs() > .001) return false;
    final maximum = distribution.values.reduce((a, b) => a > b ? a : b);
    return distribution[predicted] == maximum;
  }
}
