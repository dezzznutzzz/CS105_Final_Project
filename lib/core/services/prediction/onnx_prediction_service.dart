import '../../../models/assessment_input.dart';
import '../../../models/prediction_factor.dart';
import '../../../models/prediction_explanation.dart';
import '../../../models/model_metadata.dart';
import '../../../models/prediction_result.dart';
import '../../../models/stress_level.dart';
import 'feature_engineering_service.dart';
import 'prediction_explanation_service.dart';
import 'onnx_model_service.dart';
import 'prediction_service.dart';

/// Runs the bundled voting ensemble entirely on-device through ONNX Runtime.
class OnnxPredictionService implements PredictionService {
  OnnxPredictionService({
    OnnxModelService? modelService,
    this._featureEngineering = const FeatureEngineeringService(),
  }) : _modelService = modelService ?? OnnxModelService.instance;

  static final instance = OnnxPredictionService();

  final OnnxModelService _modelService;
  final FeatureEngineeringService _featureEngineering;
  late final PredictionExplanationService _explanationService =
      PredictionExplanationService(
        modelService: _modelService,
        featureEngineering: _featureEngineering,
      );
  bool _predicting = false;
  Object? _batchJobToken;

  Future<ModelMetadata> get modelMetadata => _modelService.metadata;

  Object beginBatchJob() {
    if (_predicting) {
      throw const PredictionServiceException(
        'The model is busy. Wait for the current prediction and retry.',
      );
    }
    final token = Object();
    _predicting = true;
    _batchJobToken = token;
    return token;
  }

  Future<void> prepareBatchJob(Object token) async {
    _verifyBatchToken(token);
    await _modelService.prepare();
  }

  /// Baseline-only inference for a leased batch job; no explanation calls run.
  Future<PredictionResult> predictBatchBaseline({
    required Object token,
    required AssessmentInput input,
  }) async {
    _verifyBatchToken(token);
    return _predictBaselineUnlocked(input);
  }

  void endBatchJob(Object token) {
    _verifyBatchToken(token);
    _batchJobToken = null;
    _predicting = false;
  }

  void _verifyBatchToken(Object token) {
    if (!_predicting || !identical(_batchJobToken, token)) {
      throw const PredictionServiceException(
        'The batch inference session is no longer active.',
      );
    }
  }

  Future<PredictionResult> _predictBaselineUnlocked(
    AssessmentInput input,
  ) async {
    try {
      final features = _featureEngineering.buildFeatures(input);
      final output = await _modelService.run(features);
      final metadata = await _modelService.metadata;
      final predictedIndex = metadata.outputClassOrder.indexOf(output.label);
      final probabilities = output.probabilities;
      if (predictedIndex < 0 || probabilities.length != 3) {
        throw const PredictionServiceException(
          'The model returned an unknown stress category.',
        );
      }
      if (probabilities.any(
            (probability) =>
                !probability.isFinite || probability < 0 || probability > 1,
          ) ||
          (probabilities.reduce((a, b) => a + b) - 1).abs() > .001) {
        throw const PredictionServiceException(
          'The model returned invalid class probabilities.',
        );
      }
      final largest = probabilities.reduce((a, b) => a > b ? a : b);
      if ((probabilities[predictedIndex] - largest).abs() > 1e-5) {
        throw const PredictionServiceException(
          'The model label does not match its probability output.',
        );
      }
      final distribution = <StressLevel, double>{};
      for (var index = 0; index < metadata.outputClassOrder.length; index++) {
        distribution[_levelFor(metadata.outputClassOrder[index])] =
            probabilities[index];
      }
      return PredictionResult(
        stressLevel: _levelFor(output.label),
        probabilityDistribution: distribution,
        explanations: _observations(input),
        input: input,
        completedAt: DateTime.now().toUtc(),
        source: PredictionSource.onnx,
        modelIdentifier: metadata.modelIdentifier,
        isSimulated: false,
      );
    } on PredictionServiceException {
      rethrow;
    } on OnnxModelException catch (error) {
      throw PredictionServiceException(error.message);
    } catch (_) {
      throw const PredictionServiceException(
        'This record could not be evaluated by the on-device model.',
      );
    }
  }

  @override
  Future<PredictionResult> predict(AssessmentInput input) async {
    if (_predicting) {
      throw const PredictionServiceException(
        'A prediction is already being prepared. Please wait and try again.',
      );
    }
    _predicting = true;
    try {
      final features = _featureEngineering.buildFeatures(input);
      final output = await _modelService.run(features);
      final metadata = await _modelService.metadata;
      final predictedIndex = metadata.outputClassOrder.indexOf(output.label);
      if (predictedIndex < 0 || output.probabilities.length != 3) {
        throw const PredictionServiceException(
          'The model returned an unknown stress category.',
        );
      }
      final probabilities = output.probabilities;
      if (probabilities.any(
            (probability) =>
                !probability.isFinite || probability < 0 || probability > 1,
          ) ||
          (probabilities.reduce((a, b) => a + b) - 1).abs() > .001) {
        throw const PredictionServiceException(
          'The model returned invalid class probabilities. Your answers were not changed.',
        );
      }
      final largest = probabilities.reduce((a, b) => a > b ? a : b);
      if ((probabilities[predictedIndex] - largest).abs() > 1e-5) {
        throw const PredictionServiceException(
          'The model label does not match its probability output. Your answers were not changed.',
        );
      }

      final distribution = <StressLevel, double>{};
      for (var index = 0; index < metadata.outputClassOrder.length; index++) {
        final level = _levelFor(metadata.outputClassOrder[index]);
        distribution[level] = probabilities[index];
      }
      final level = _levelFor(output.label);
      PredictionExplanation? modelExplanation;
      try {
        modelExplanation = await _explanationService.explain(
          input: input,
          predictedClass: output.label,
          baselineProbability: probabilities[predictedIndex],
        );
      } catch (_) {
        // Keep the validated baseline prediction available if an optional
        // sensitivity run fails; never substitute a fabricated explanation.
        modelExplanation = PredictionExplanation(
          method: PredictionExplanation.methodName,
          baselineClass: output.label,
          baselineProbability: probabilities[predictedIndex],
          contributions: const [],
          unavailableReason: 'Individual explanation could not be generated.',
        );
      }
      return PredictionResult(
        stressLevel: level,
        probabilityDistribution: distribution,
        explanations: _observations(input),
        modelExplanation: modelExplanation,
        input: input,
        completedAt: DateTime.now().toUtc(),
        source: PredictionSource.onnx,
        modelIdentifier: metadata.modelIdentifier,
        isSimulated: false,
      );
    } on PredictionServiceException {
      rethrow;
    } on OnnxModelException catch (error) {
      throw PredictionServiceException(error.message);
    } catch (_) {
      throw const PredictionServiceException(
        'We could not prepare an on-device result. Your answers are preserved; please retry.',
      );
    } finally {
      _predicting = false;
    }
  }

  Future<PredictionExplanation> explainExisting(PredictionResult result) async {
    if (result.isSimulated || result.probabilityDistribution == null) {
      throw const PredictionServiceException(
        'An individual ONNX explanation is not available for this result.',
      );
    }
    if (_predicting) {
      throw const PredictionServiceException(
        'The model is busy. Please wait and retry.',
      );
    }
    _predicting = true;
    try {
      final label = switch (result.stressLevel) {
        StressLevel.high => 'High',
        StressLevel.low => 'Low',
        StressLevel.moderate => 'Moderate',
      };
      final probability = result.probabilityDistribution![result.stressLevel];
      if (probability == null) {
        throw const PredictionServiceException(
          'The saved result does not contain its predicted-class probability.',
        );
      }
      return await _explanationService.explain(
        input: result.input,
        predictedClass: label,
        baselineProbability: probability,
      );
    } on PredictionServiceException {
      rethrow;
    } on OnnxModelException catch (error) {
      throw PredictionServiceException(error.message);
    } catch (_) {
      throw const PredictionServiceException(
        'The individual explanation could not be generated. Please retry.',
      );
    } finally {
      _predicting = false;
    }
  }

  StressLevel _levelFor(String label) => switch (label) {
    'High' => StressLevel.high,
    'Low' => StressLevel.low,
    'Moderate' => StressLevel.moderate,
    _ => throw const PredictionServiceException(
      'The model returned an unsupported class label.',
    ),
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
      title: 'Resting heart rate',
      observation: input.restingHeartRate == null
          ? 'Unknown'
          : '${input.restingHeartRate} beats per minute',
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
