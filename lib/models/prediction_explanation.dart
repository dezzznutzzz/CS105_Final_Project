import 'feature_contribution.dart';

/// Saved, non-causal model-sensitivity explanation for one prediction.
class PredictionExplanation {
  const PredictionExplanation({
    required this.method,
    required this.baselineClass,
    required this.baselineProbability,
    required this.contributions,
    this.unavailableReason,
    this.omittedFeatures = const [],
  });

  static const methodName = 'reference_value_occlusion';

  final String method;
  final String baselineClass;
  final double baselineProbability;
  final List<FeatureContribution> contributions;
  final String? unavailableReason;
  final List<String> omittedFeatures;

  bool get isAvailable => unavailableReason == null && contributions.isNotEmpty;

  Map<String, Object?> toMap() => {
    'method': method,
    'baseline_class': baselineClass,
    'baseline_probability': baselineProbability,
    'unavailable_reason': unavailableReason,
    'omitted_features': omittedFeatures,
    'contributions': contributions.map((item) => item.toMap()).toList(),
  };

  factory PredictionExplanation.fromMap(Map<String, dynamic> map) =>
      PredictionExplanation(
        method: map['method'] as String? ?? methodName,
        baselineClass: map['baseline_class'] as String,
        baselineProbability: (map['baseline_probability'] as num).toDouble(),
        unavailableReason: map['unavailable_reason'] as String?,
        omittedFeatures: (map['omitted_features'] as List<dynamic>? ?? const [])
            .cast<String>(),
        contributions: (map['contributions'] as List<dynamic>? ?? const [])
            .map(
              (item) => FeatureContribution.fromMap(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(growable: false),
      );
}
