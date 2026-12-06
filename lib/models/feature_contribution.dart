/// One reference-value occlusion estimate for an original model input.
class FeatureContribution {
  const FeatureContribution({
    required this.feature,
    required this.label,
    required this.observedValue,
    required this.referenceValue,
    required this.probabilityDifference,
    required this.predictedClass,
  });

  final String feature;
  final String label;
  final String observedValue;
  final String referenceValue;

  /// Baseline predicted-class probability minus the occluded probability.
  final double probabilityDifference;
  final String predictedClass;

  Map<String, Object?> toMap() => {
    'feature': feature,
    'label': label,
    'observed_value': observedValue,
    'reference_value': referenceValue,
    'probability_difference': probabilityDifference,
    'predicted_class': predictedClass,
  };

  factory FeatureContribution.fromMap(Map<String, dynamic> map) =>
      FeatureContribution(
        feature: map['feature'] as String,
        label: map['label'] as String,
        observedValue: map['observed_value'] as String,
        referenceValue: map['reference_value'] as String,
        probabilityDifference: (map['probability_difference'] as num)
            .toDouble(),
        predictedClass: map['predicted_class'] as String,
      );
}
