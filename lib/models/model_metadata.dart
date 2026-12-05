import 'dart:convert';

/// Validated metadata embedded with the converted model artifact.
class ModelMetadata {
  const ModelMetadata({
    required this.modelName,
    required this.modelAsset,
    this.modelVersion,
    required this.classes,
    required this.inputFeatures,
    required this.engineeredFeatures,
    required this.selectedNumericFeatures,
    required this.onnxInputs,
    required this.outputClassOrder,
    required this.accuracy,
    required this.macroF1,
    required this.disclaimer,
  });

  static const assetPath = 'assets/models/model_metadata_final.json';
  static const modelFeatureOrder = <String>[
    'units_enrolled',
    'current_gwa',
    'sleep_hours',
    'resting_heart_rate',
    'daily_screen_time_hrs',
    'weekly_exercise_min',
    'deadlines_this_week',
    'caffeine_cups_per_day',
    'social_support_1to5',
    'financial_worry_1to5',
    'sleep_deficit',
    'deadlines_per_unit',
    'worry_support_gap',
    'deadline_sleep_pressure',
  ];
  static const expectedClassOrder = <String>['High', 'Low', 'Moderate'];
  static const expectedOriginalFeatures = <String>[
    'age',
    'sex',
    'units_enrolled',
    'current_gwa',
    'sleep_hours',
    'resting_heart_rate',
    'daily_screen_time_hrs',
    'weekly_exercise_min',
    'deadlines_this_week',
    'caffeine_cups_per_day',
    'social_support_1to5',
    'financial_worry_1to5',
  ];
  static const expectedEngineeredFeatures = <String>[
    'sleep_deficit',
    'deadlines_per_unit',
    'worry_support_gap',
    'deadline_sleep_pressure',
  ];
  static const expectedOnnxInputs = <String>[
    'units_enrolled',
    'current_gwa',
    'sleep_hours',
    'resting_heart_rate',
    'daily_screen_time_hrs',
    'weekly_exercise_min',
    'deadlines_this_week',
    'caffeine_cups_per_day',
    'social_support_1to5',
    'financial_worry_1to5',
    'sleep_deficit',
    'deadlines_per_unit',
    'worry_support_gap',
    'deadline_sleep_pressure',
  ];

  final String modelName;
  final String modelAsset;
  final String? modelVersion;
  final List<String> classes;
  final List<String> inputFeatures;
  final List<String> engineeredFeatures;
  final List<String> selectedNumericFeatures;
  final List<Map<String, String>> onnxInputs;
  final List<String> outputClassOrder;
  final double accuracy;
  final double macroF1;
  final String disclaimer;

  String get modelIdentifier =>
      '$modelName · ${modelAsset.split('/').last} · ${modelVersion ?? 'version not specified'}';

  factory ModelMetadata.fromJson(String source) {
    final root = Map<String, dynamic>.from(jsonDecode(source) as Map);
    final onnx = Map<String, dynamic>.from(root['onnx'] as Map);
    final metrics = Map<String, dynamic>.from(root['test_metrics'] as Map);
    final inputs = (onnx['inputs'] as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .map(
          (item) => <String, String>{
            'name': item['name'] as String,
            'type': item['type'] as String,
          },
        )
        .toList(growable: false);
    final metadata = ModelMetadata(
      modelName: root['model_name'] as String,
      modelAsset: 'assets/models/${onnx['file'] as String}',
      modelVersion: root['model_version'] as String?,
      classes: _stringList(root['classes']),
      inputFeatures: _stringList(root['input_features']),
      engineeredFeatures: _stringList(root['engineered_features']),
      selectedNumericFeatures: _stringList(root['selected_numeric_features']),
      onnxInputs: inputs,
      outputClassOrder: _stringList(onnx['output_class_order']),
      accuracy: (metrics['accuracy'] as num).toDouble(),
      macroF1: (metrics['macro_f1'] as num).toDouble(),
      disclaimer: root['disclaimer'] as String,
    );
    metadata.validateContract();
    return metadata;
  }

  void validateContract() {
    if (classes.join('|') != expectedClassOrder.join('|') ||
        outputClassOrder.join('|') != expectedClassOrder.join('|')) {
      throw const FormatException('Model class order does not match the app.');
    }
    if (selectedNumericFeatures.join('|') != modelFeatureOrder.join('|')) {
      throw const FormatException(
        'Model selected-feature order does not match the inference contract.',
      );
    }
    if (inputFeatures.join('|') != expectedOriginalFeatures.join('|') ||
        engineeredFeatures.join('|') != expectedEngineeredFeatures.join('|')) {
      throw const FormatException(
        'Original or engineered feature metadata is unexpected.',
      );
    }
    if (onnxInputs.map((item) => item['name']).join('|') !=
        expectedOnnxInputs.join('|')) {
      throw const FormatException('ONNX input names/order are unexpected.');
    }
    if (onnxInputs.any((item) => item['type'] != 'float')) {
      throw const FormatException('ONNX inputs must all be float tensors.');
    }
    if (modelAsset != 'assets/models/stress_model_final.onnx') {
      throw const FormatException('Unexpected ONNX model asset path.');
    }
    if (!accuracy.isFinite ||
        accuracy < 0 ||
        accuracy > 1 ||
        !macroF1.isFinite ||
        macroF1 < 0 ||
        macroF1 > 1) {
      throw const FormatException('Model metrics are invalid.');
    }
  }

  static List<String> _stringList(Object? value) =>
      (value as List<dynamic>).cast<String>().toList(growable: false);
}
