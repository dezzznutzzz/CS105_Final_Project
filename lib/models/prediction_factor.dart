/// A submitted answer displayed as context, not as causal evidence or feature
/// importance. [observation] contains only the user's provided value.
class PredictionFactor {
  const PredictionFactor({
    required this.title,
    required this.observation,
    this.explanation,
  });

  final String title;
  final String observation;

  /// Optional future model-provided explanation, not assumed importance.
  final String? explanation;
}
